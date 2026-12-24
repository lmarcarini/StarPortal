"""Cuts the opening video together from the rendered pictures.

    python film.py RENDERS HALL OUT.mkv [first last [stills_dir]]

Between two rendered pictures of a still scene the camera's in-between places are made by moving
the pictures through their depth (reproject), so only some frames need rendering.
"""
import glob
import math
import os
import re
import subprocess
import sys

import cv2
import numpy as np

from grade import curve, haze, read

W, H, FPS = 1920, 1080, 24
K = H / 720  # sizes in pixels below are for a picture 720 high
LIFT = 1.5  # shadows are stored lifted (see picture_out); opening_film.gdshader puts them back
CUT = [("tunnel", 132), ("find", 144), ("dig", 264), ("marks", 120), ("reveal", 240), ("hall", 156), ("title", 120)]
HAZE = dict(tunnel=0.05, find=0.05, dig=0.032, marks=0.05, reveal=0.03)
STILL = 116
RENDERS, HALL = sys.argv[1], sys.argv[2]


def sstep(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


_cache = {}


def key(shot, f):
    """Rendered picture f of a shot: colour, depth, camera and lamps."""
    k = (shot, f)
    if k not in _cache:
        while len(_cache) > 9:
            _cache.pop(next(iter(_cache)))
        p = "%s/%s_%04d" % (RENDERS, shot, f)
        rgb, z = read(p + ".exr")
        m = np.load(p + ".npz")
        _cache[k] = (rgb, np.minimum(z, 200.0), dict(cam=m["cam"].astype(np.float32), lens=float(m["lens"]), lamps=m["lamps"]))
    return _cache[k]


_keys = {}


def keys(shot):
    if shot not in _keys:
        _keys[shot] = sorted(int(re.search(r"_(\d+)\.npz", p).group(1)) for p in glob.glob("%s/%s_*.npz" % (RENDERS, shot)))
    return _keys[shot]


U, V = np.meshgrid(np.arange(W, dtype=np.float32) + 0.5 - W / 2, H / 2 - np.arange(H, dtype=np.float32) - 0.5)


def reproject(pic, cam):
    """The picture as seen from camera matrix cam: colour, depth and where it could be seen."""
    rgb, z, meta = pic
    A, B = meta["cam"], cam
    if np.abs(A - B).max() < 1e-5:
        return rgb, z, np.ones((H, W), np.float32)
    f = meta["lens"] / 36.0 * W
    M = np.linalg.inv(B) @ A
    p = np.stack([U / f * z, V / f * z, -z], -1) @ M[:3, :3].T + M[:3, 3]
    d = np.maximum(-p[..., 2], 1e-3)
    x, y = p[..., 0] / d * f + W / 2 - 0.5, H / 2 - 0.5 - p[..., 1] / d * f
    # the depth seen from there: nearest wins
    out = np.full(H * W, 1e6, np.float32)
    x0, y0 = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
    order = np.argsort(-d.ravel(), kind="stable")
    for dx in (0, 1):
        for dy in (0, 1):
            i, j = (x0 + dx).ravel()[order], (y0 + dy).ravel()[order]
            ok = (i >= 0) & (i < W) & (j >= 0) & (j < H)
            t = np.full(H * W, 1e6, np.float32)
            t[j[ok] * W + i[ok]] = d.ravel()[order][ok]
            np.minimum(out, t, out=out)
    zt = out.reshape(H, W)
    hole = zt > 1e5
    if hole.any():
        filled = np.where(hole, 0, zt)
        for _ in range(12):
            g = cv2.dilate(filled, np.ones((5, 5), np.uint8))
            filled = np.where(filled == 0, g, filled)
        zt = np.where(filled == 0, 60.0, filled).astype(np.float32)
    I = np.linalg.inv(A) @ B
    q = np.stack([U / f * zt, V / f * zt, -zt], -1) @ I[:3, :3].T + I[:3, 3]
    e = np.maximum(-q[..., 2], 1e-3)
    mx, my = (q[..., 0] / e * f + W / 2 - 0.5).astype(np.float32), (H / 2 - 0.5 - q[..., 1] / e * f).astype(np.float32)
    c = cv2.remap(rgb, mx, my, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    zs = cv2.remap(z, mx, my, cv2.INTER_NEAREST, borderMode=cv2.BORDER_REPLICATE)
    seen = (np.abs(zs - e) < 0.04 * e + 0.03) & (mx > 0) & (mx < W - 1) & (my > 0) & (my < H - 1)
    seen = cv2.GaussianBlur((seen & ~hole).astype(np.float32), (5, 5), 0)
    return np.maximum(c, 0), zt, np.clip(seen * 2 - 1, 0.002, 1)


def camera_at(shot, f):
    """The shot's camera at any frame (the same paths as shots.py)."""
    def lerp(a, b, t):
        return np.array(a, float) * (1 - t) + np.array(b, float) * t
    roll = 0.0
    if shot == "tunnel":
        k = f / 132
        eye, at = lerp((-0.15, -8.6, 1.42), (-0.05, -6.3, 1.36), k), np.array((0.05, 0, 1.72))
    elif shot == "find":
        k, th = sstep(f / 144), (f - 34) / FPS
        shake = 0.012 * math.exp(-abs(th) * 9) * (th >= 0) * math.sin(f * 2.4)
        eye, at, roll = lerp((-2.25, -3.35, 2.12), (-2.52, -2.35, 2.16), k), np.array((-2.62 + 0.08 * (1 - k), -0.4, 2.1 + shake)), shake
    elif shot == "dig":
        k = sstep(f / 264)
        eye, at = lerp((-1.7, -9.0, 1.75), (0.0, -14.6, 1.95), k), lerp((-1.7, 0, 2.75), (0, 0, 3.95), k)
    elif shot == "marks":
        k = f / 120
        a = math.radians(-62 + 44 * (k * 0.75 + sstep(k) * 0.25))
        p = lambda r, y, da: np.array((r * math.sin(a + da), y, 4.12 + r * math.cos(a + da)))
        eye, at, roll = p(3.15, -1.75, -0.16), p(3.32, -0.35, 0.10), -a * 0.55
    else:
        k = sstep(min(f / STILL, 1) * 0.5 + 0.5) * 2 - 1
        eye, at = lerp((1.1, -10.2, 1.1), (0.0, -15.2, 1.6), k), lerp((0.3, 0, 4.4), (0, 0, 3.95), k)
    z = eye - at
    z /= np.linalg.norm(z)
    x = np.cross((0, 0, 1), z)
    x /= np.linalg.norm(x)
    y = np.cross(z, x)
    c, s = math.cos(roll), math.sin(roll)
    M = np.eye(4, dtype=np.float32)
    M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = x * c + y * s, y * c - x * s, z, eye
    return M


def scene(shot, f):
    """Linear colour, depth and lamps of a shot at frame f."""
    cam = camera_at(shot, f)
    ks = keys(shot)
    if shot == "dig":
        pick, blend = [min(f // 5 * 5 + 2, ks[-1])], [1.0]
    elif shot == "tunnel" or (shot == "find" and f < 60):
        pick, blend = [max(k for k in ks if k <= f)], [1.0]
    else:
        a, b = max(k for k in ks if k <= f), min([k for k in ks if k >= f] or [ks[-1]])
        t = 0 if a == b else (f - a) / (b - a)
        pick, blend = [a, b], [1 - t, t]
    num = den = 0
    zt = None
    for k, w in zip(pick, blend):
        if w <= 0:
            continue
        pic = key(shot, k)
        c, z, seen = reproject(pic, cam)
        g = (w * seen)[..., None]
        num, den = num + c * g, den + g
        if zt is None or w > 0.5:
            zt, lamps = z, pic[2]["lamps"]
    lamps = lamps.copy()
    return num / den, zt, dict(cam=cam, lens=pic[2]["lens"], lamps=lamps)


ORDER_AT = [5.4, 5.9, 6.3, 7.0, 7.6]  # lamps die, seconds into the reveal
LAST = 9.1


def failing(t, off):
    """How bright a dying lamp is: it sags, catches once, and goes. Gentle on purpose: under
    three changes a second."""
    return float(np.interp(t, [off - 0.45, off - 0.28, off - 0.16, off], [1.0, 0.45, 0.70, 0.0]))


def reveal_end(f):
    """The camera at rest: a mix of the pictures with 0 to 5 lamps dead."""
    t = f / FPS
    on = [failing(t, a) for a in ORDER_AT]
    pics = [key("reveal", 1000 + i) for i in range(6)]
    rgb = pics[5][0].copy()
    for i in range(5):
        rgb += on[i] * np.maximum(pics[i][0] - pics[i + 1][0], 0)
    lamps = pics[0][2]["lamps"].copy()
    for i, group in enumerate([2, 4, 3, 1, 0]):
        lamps[group, 3:] *= on[i]
    last = failing(t, LAST)
    return rgb * last, pics[0][1], dict(cam=pics[0][2]["cam"], lens=pics[0][2]["lens"], lamps=lamps * [1, 1, 1, last, last, last])


# ------------------------------------------------------------ dust in the air
_r = np.random.default_rng(77)
MOTES = _r.random((2600, 3)).astype(np.float32)
BRIGHT = (0.04 + _r.random(2600) ** 5).astype(np.float32)
DRIFT = _r.normal(0, 1, (2600, 3)).astype(np.float32)


def motes(shape, z, meta, t, near, far, gain):
    """Specks drifting between near and far metres, lit by the lamps, hidden by what is in front."""
    M = meta["cam"]
    f = meta["lens"] / 36.0 * W
    depth = near + (far - near) * MOTES[:, 2]
    p = np.stack([(MOTES[:, 0] - 0.5) * 1.3 * W / f * depth, (MOTES[:, 1] - 0.5) * 1.4 * H / f * depth, -depth], -1)
    base = _first.setdefault(id(shape), M)
    world = p @ base[:3, :3].T + base[:3, 3]
    world = world + DRIFT * 0.035 * t + np.sin(t * 0.7 + MOTES * 20) * 0.03 + np.array([0.02, 0, -0.03]) * t
    q = (world - M[:3, 3]) @ M[:3, :3]
    d = -q[:, 2]
    ok = d > 0.25
    x, y = (q[:, 0] / np.maximum(d, 0.1) * f + W / 2), (H / 2 - q[:, 1] / np.maximum(d, 0.1) * f)
    ok &= (x > 1) & (x < W - 2) & (y > 1) & (y < H - 2)
    x, y, d, world, own = x[ok], y[ok], d[ok], world[ok], BRIGHT[ok]
    vis = d < z[y.astype(int), x.astype(int)]
    light = np.zeros((len(d), 3), np.float32)
    for l in meta["lamps"]:
        r2 = ((world - l[:3]) ** 2).sum(1) + 0.05
        light += l[3:] / r2[:, None]
    s = (gain * own * vis / (d * d) ** 0.5)[:, None] * np.minimum(light, 60)
    out = np.zeros((H, W, 3), np.float32)
    fx, fy = x - np.floor(x), y - np.floor(y)
    for dx, wx in ((0, 1 - fx), (1, fx)):
        for dy, wy in ((0, 1 - fy), (1, fy)):
            np.add.at(out, (y.astype(int) + dy, x.astype(int) + dx), s * (wx * wy)[:, None])
    return cv2.GaussianBlur(out, (0, 0), 0.8 * K) * K * K


_first = {}
_noise = cv2.GaussianBlur(np.random.default_rng(5).random((H + int(400 * K), W + int(400 * K))).astype(np.float32), (0, 0), 34 * K)
_noise = (_noise - _noise.min()) / (_noise.max() - _noise.min())


def puff(f):
    """The cloud of salt thrown out as the face breaks (frame 34 of the find)."""
    t = (f - 34) / FPS
    if t < 0 or t > 4:
        return None
    r = 90 + 330 * (1 - math.exp(-t * 2.4))
    g = np.exp(-(((U / K) ** 2 + (V / K + 40 * t) ** 2) / (r * r)))
    o = int((30 + t * 45) * K)
    n = _noise[o:o + H, o // 2:o // 2 + W] * 0.6 + cv2.resize(_noise[o // 2:o // 2 + H // 2, o:o + W // 2], (W, H)) * 0.4
    return (g * np.clip(n * 2 - 0.45, 0, 1) * 0.75 * min(t / 0.08, 1) * math.exp(-t * 1.25))[..., None]


_yy, _xx = np.mgrid[0:H, 0:W].astype(np.float32)
VIGNETTE = np.clip(1.06 - 1.35 * ((_xx / W - 0.5) ** 2 * 1.5 + (_yy / H - 0.5) ** 2 * 1.2), 0, 1)[..., None]


def develop(rgb, z, meta, shot, f, exposure):
    fog = haze(z, meta, HAZE[shot])
    x = rgb + fog
    span = dict(tunnel=(0.6, 7.0), find=(0.4, 2.0), dig=(1.5, 9.0), marks=(0.3, 1.2), reveal=(1.5, 10.0))[shot]
    x = x + motes(MOTES if shot == "tunnel" else _spans.setdefault(shot, [shot]), z, meta, f / FPS, *span, dict(tunnel=0.09, find=0.012, dig=0.02, marks=0.003, reveal=0.02)[shot] * 0.35)
    if shot == "find":
        p = puff(f)
        if p is not None:
            x = x * (1 - p) + p * np.array([0.30, 0.20, 0.125], np.float32)
    small = cv2.resize(x, (W // 4, H // 4), interpolation=cv2.INTER_AREA)
    hot = np.minimum(np.maximum(small - 0.9, 0), 12)
    bloom = 0.10 * cv2.GaussianBlur(hot, (0, 0), 3 * K) + 0.10 * cv2.GaussianBlur(hot, (0, 0), 12 * K)
    x = (x + cv2.resize(bloom, (W, H), interpolation=cv2.INTER_CUBIC)) * exposure
    y = curve(np.maximum(x, 0) * VIGNETTE)
    lum = y.mean(-1, keepdims=True)
    y = lum + (y - lum) * 0.88
    return y + (1 - y) * np.array([0.012, 0.014, 0.020], np.float32)


_spans = {}


def flicker(f, seed=0.0):
    t = f / FPS
    return 1 + 0.035 * math.sin(t * 9.1 + seed) + 0.02 * math.sin(t * 23.7 + 2 * seed)


def hall(f):
    """Today: the lights strike in three banks, left, right, then the Ring's own."""
    p = "%s/hall_%04d.png" % (HALL, min(f, 155))
    y = cv2.imread(p)[..., ::-1].astype(np.float32) / 255
    t = f / FPS

    def strike(at):
        return float(np.interp(t - at, [0, 0.04, 0.16, 0.42], [0.0, 0.55, 0.42, 1.0]))
    a, b, c = strike(0.4), strike(1.2), strike(2.0)
    side = 1 / (1 + np.exp(-(_xx - W / 2) / (70 * K)))
    ring = np.exp(-(((_xx - W / 2) / (330 * K)) ** 4 + ((_yy - 320 * K) / (330 * K)) ** 4))
    m = (a * (1 - side) + b * side) * (1 - ring) + ring * (0.10 * a + 0.10 * b + 0.80 * c)
    y = y * m[..., None] ** 0.8
    out = 1 - sstep((t - 5.7) / 0.75)
    return y * out


def picture(shot, f):
    if shot == "title":
        return np.zeros((H, W, 3), np.float32)
    if shot == "hall":
        return hall(f)
    exposure = 1.25
    if shot == "reveal" and f >= STILL:
        rgb, z, meta = reveal_end(f)
    else:
        rgb, z, meta = scene(shot, f)
    if shot == "tunnel":
        exposure *= sstep((f - 4) / 34) * flicker(f)
    elif shot == "find":
        exposure *= 1.25 * flicker(f, 1.0)
    elif shot == "dig":
        exposure *= (1.45 - 0.30 * sstep(f / 60)) * (1 + 0.05 * math.sin((f // 5) * 2.39) * (1 - f / 330))
        if f >= 60:
            exposure *= np.interp(f, [60, 67], [0.55, 1.0])  # the first work light warms up
    elif shot == "marks":
        exposure *= 1.1 * min(sstep(f / 10), 1)
    y = develop(rgb, z, meta, shot, f, exposure)
    if shot == "reveal" and f / FPS > LAST:
        y = y * max(0.0, 1 - (f / FPS - LAST) / 0.4)
    return y


def picture_out(y):
    """8 bits, shadows lifted: Theora turns dark, even places to blocks when they are stored as
    they are. No grain here, it would cost most of the bitrate: the game adds it."""
    y = np.clip(y, 0, 1) ** (1 / LIFT) * 255
    return (y + 0.5).astype(np.uint8)


def main():
    total = sum(n for _, n in CUT)
    first, last = (int(sys.argv[4]), int(sys.argv[5])) if len(sys.argv) > 5 else (0, total)
    stills = sys.argv[6] if len(sys.argv) > 6 else None
    enc = None
    if not stills:
        enc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, H), "-r", str(FPS), "-i", "-", "-c:v", "ffv1", "-pix_fmt", "yuv444p", sys.argv[3]], stdin=subprocess.PIPE)
    at = 0
    want = eval(os.environ["ONLY"]) if "ONLY" in os.environ else None
    for shot, n in CUT:
        for f in range(n):
            if first <= at < last and (want is None or (shot, f) in want):
                y = picture(shot, f)
                if stills:
                    cv2.imwrite("%s/%s_%03d.jpg" % (stills, shot, f), np.clip(y * 255 + 0.5, 0, 255).astype(np.uint8)[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 92])
                else:
                    enc.stdin.write(picture_out(y).tobytes())
            at += 1
    if enc:
        enc.stdin.close()
        enc.wait()


if __name__ == "__main__":
    main()
