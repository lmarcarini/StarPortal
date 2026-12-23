"""Turns a rendered frame into the picture: haze round the lamps, bloom, film curve, vignette."""
import sys
import numpy as np
import OpenEXR
from PIL import Image
from scipy.ndimage import gaussian_filter


def read(path):
    ch = {k: c for p in OpenEXR.File(path).parts for k, c in p.channels.items()}
    rgb = z = None
    for k, c in ch.items():
        if k.endswith("Combined") or k.endswith("Combined.RGBA") or k in ("RGBA", "RGB"):
            rgb = c.pixels[..., :3]
        elif "Depth" in k or k.endswith(".Z"):
            z = c.pixels
    if rgb is None:
        pick = {k.split(".")[-1]: c.pixels for k, c in ch.items() if "Combined" in k}
        rgb = np.stack([pick["R"], pick["G"], pick["B"]], -1)
    return np.nan_to_num(rgb.astype(np.float32)), np.asarray(z, np.float32).reshape(rgb.shape[:2])


def haze(z, meta, density):
    """Light scattered to the eye by dusty air: closed form along each ray, stopped at the depth."""
    q = z
    h, w = q.shape
    f = float(meta["lens"]) / 36.0 * w
    u, v = np.meshgrid(np.arange(w) - w / 2 + 0.5, h / 2 - np.arange(h) - 0.5)
    d = np.stack([u / f, v / f, -np.ones_like(u)], -1).astype(np.float32)
    ln = np.linalg.norm(d, axis=-1)
    M = meta["cam"].astype(np.float32)
    d = (d / ln[..., None]) @ M[:3, :3].T
    T = np.minimum(q, 60)
    if True:
        T = T * 1.0  # Cycles' depth is along the ray's axis
        T = T * ln
    out = np.zeros((h, w, 3), np.float32)
    for l in meta["lamps"]:
        r = l[:3] - M[:3, 3]
        t0 = d @ r
        b = np.sqrt(np.maximum((r @ r) - t0 * t0, 1e-4)) + 0.05
        g = (np.arctan((T - t0) / b) + np.arctan(t0 / b)) / b
        out += g[..., None] * l[3:] * density / (4 * np.pi * 4 * np.pi)
    return out


def up(a, shape):
    im = [np.asarray(Image.fromarray(a[..., i].astype(np.float32)).resize((shape[1], shape[0]), Image.BICUBIC)) for i in range(3)]
    return np.stack(im, -1)


def curve(x):
    """Filmic shoulder and toe (Hable-like, then sRGB)."""
    a, b, c, d, e = 2.51, 0.03, 2.43, 0.59, 0.14
    y = np.clip(x * (a * x + b) / (x * (c * x + d) + e), 0, 1)
    return np.where(y <= 0.0031308, y * 12.92, 1.055 * np.power(np.maximum(y, 1e-6), 1 / 2.4) - 0.055)


_vig = {}


def grade(path, exposure=1.25, density=0.05, dust=None):
    rgb, z = read(path + ".exr")
    meta = np.load(path + ".npz")
    add = haze(z, meta, density)
    small = (rgb + add)[2::4, 2::4]
    hot = np.minimum(np.maximum(small - 0.9, 0), 12)
    bloom = 0.10 * gaussian_filter(hot, (3, 3, 0)) + 0.10 * gaussian_filter(hot, (12, 12, 0))
    x = (rgb + add + up(bloom, rgb.shape)) * exposure
    if dust is not None:
        x = dust(x, z, meta)
    h, w = z.shape
    if (h, w) not in _vig:
        yy, xx = np.mgrid[0:h, 0:w]
        r = ((xx / w - 0.5) ** 2 * 1.5 + (yy / h - 0.5) ** 2 * 1.2)
        _vig[(h, w)] = np.clip(1.06 - 1.35 * r, 0, 1)[..., None].astype(np.float32)
    x = np.maximum(x, 0) * _vig[(h, w)]
    y = curve(x)
    lum = y.mean(-1, keepdims=True)
    y = lum + (y - lum) * 0.88
    y = y + (1 - y) * np.array([0.012, 0.014, 0.020])
    return (np.clip(y, 0, 1) * 255 + 0.5).astype(np.uint8)


if __name__ == "__main__":
    for a in sys.argv[1:]:
        Image.fromarray(grade(a)).save(a + ".jpg", quality=92)
