"""The pictures of the Ushen (docs/content/first-contact.md): their portrait, the knocking
channel's scope and the scene on the Act 1 card. Pixel art at native size, in the staff portraits'
manner (docs/content/portraits.md): forms lit from the upper left in flat bands of colour.

Output: art/portraits/ushen_tender.png and ushen_knock.png (96 x 96, PortraitPainter.SIZE),
art/portraits/first_contact.png (320 x 144). Seeded: re-running makes the same files.

Run:  python3 tools/portraits/ushen_art.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "portraits")
N = 96
KEY = np.array([-0.5, -0.6, 0.62])  # the light from the upper left

BARK = ["1a1210", "2c1f1a", "443127", "5f4636", "7d6048", "9c7c5d", "bb9b76", "d6bb93"]
ROBE = ["0f1218", "181d26", "232b37", "303a48", "3f4b5a", "52606e", "697782", "84918f"]
CLOTH = ["2a1613", "43211a", "612f22", "82422c", "a35a39", "c0774c", "d79a68", "e9bd8c"]
BRASS = ["241708", "3f290e", "634116", "8c6121", "b58632", "d6ab4c", "efcf78", "fff0b8"]
NAVY = [(9, 12, 20), (15, 20, 32)]


def ramp(names):
    return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in names], float)


def noise(rng, w, h, sx, sy):
    """Smooth noise -1..1 with cells sx by sy pixels."""
    grid = rng.uniform(-1, 1, (int(h / sy) + 3, int(w / sx) + 3)).astype(np.float32)
    im = Image.fromarray(grid).resize((grid.shape[1] * 16, grid.shape[0] * 16), Image.BICUBIC)
    im = im.resize((int(grid.shape[1] * sx), int(grid.shape[0] * sy)), Image.BICUBIC)
    return np.asarray(im)[:h, :w]


class Canvas:
    """Layers of relief painted back to front."""

    def __init__(self):
        self.y, self.x = np.mgrid[0:N, 0:N].astype(float)
        depth = (self.y / N)[..., None]
        self.rgb = np.array(NAVY[0]) * (1 - depth) + np.array(NAVY[1]) * depth
        self.lamp = None

    def egg(self, cx, cy, rx, ry, tilt=0.0, height=1.0):
        """Height of an ellipsoid; nan outside it."""
        c, s = np.cos(tilt), np.sin(tilt)
        u = ((self.x - cx) * c + (self.y - cy) * s) / rx
        v = (-(self.x - cx) * s + (self.y - cy) * c) / ry
        r = 1 - u * u - v * v
        return np.where(r > 0, np.sqrt(np.clip(r, 0, None)) * min(rx, ry) * height, np.nan)

    def paint(self, z, colours, dark=0.0, outline=True):
        """Light the relief z and lay it over the picture in the bands of colours."""
        inside = ~np.isnan(z)
        flat = np.where(inside, z, 0)
        gy, gx = np.gradient(flat)
        gx, gy = np.clip(gx, -2, 2), np.clip(gy, -2, 2)
        size = np.sqrt(gx * gx + gy * gy + 1)
        light = (-gx * KEY[0] - gy * KEY[1] + KEY[2]) / size
        tone = 0.18 + 0.62 * np.clip(light, 0, 1) - dark
        warm = np.zeros((N, N))
        if self.lamp is not None:
            dx, dy = self.lamp[0] - self.x, self.lamp[1] - self.y
            far = np.sqrt(dx * dx + dy * dy) + 1
            facing = np.clip((-gx * dx / far - gy * dy / far + 0.55) / size, 0, 1)
            warm = facing * np.clip(1 - far / 62, 0, 1) ** 1.3
        tone = np.clip(tone + warm * 0.55, 0, 0.999)
        lit = ramp(colours)[(tone * 8).astype(int)]
        glow = np.round(warm * 4)[..., None] / 4
        lit = lit * (1 - 0.3 * glow) + np.array([255, 176, 84]) * 0.3 * glow
        if outline:
            solid = np.pad(inside, 1)
            edge = inside & ~(solid[:-2, 1:-1] & solid[2:, 1:-1] & solid[1:-1, :-2] & solid[1:-1, 2:])
            lit[edge] = ramp(colours)[0]
        self.rgb = np.where(inside[..., None], lit, self.rgb)


def over(*parts):
    """The highest of several relief parts."""
    stack = np.stack([np.where(np.isnan(p), -99, p) for p in parts])
    top = stack.max(axis=0)
    return np.where(top < -90, np.nan, top)


def tender():
    """Head and shoulders of an Ushen: stooped, bark skin, a cloth over the mouth, a lamp."""
    rng = np.random.default_rng(41)
    c = Canvas()
    c.lamp = (74, 72)
    far = np.sqrt((c.x - 74) ** 2 + (c.y - 72) ** 2)
    halo = np.round(np.clip(1 - far / 50, 0, 1) ** 1.6 * 6)[..., None] / 6
    c.rgb = c.rgb + halo * np.array([92, 54, 20])
    folds = np.sin(c.x * 0.55 + noise(rng, N, N, 22, 30) * 3) * 1.1
    # the hump of the back rises behind the hood: it stands bent forward
    c.paint(over(c.egg(33, 68, 38, 40), c.egg(50, 108, 60, 44)) + folds, ROBE, 0.14)
    grain = noise(rng, N, N, 2.6, 15) * 1.3 + noise(rng, N, N, 5, 8) * 0.5
    around = np.arctan2(c.y - 52, c.x - 49)
    c.paint(c.egg(47, 45, 25, 37, 0.06, 0.8) + np.sin(around * 15) * 0.7, ROBE, 0.02)
    mouth = c.egg(50, 45, 17, 29, 0.05)
    c.rgb[~np.isnan(mouth)] = (10, 9, 13)
    # the face: long and narrow, a furrowed brow, deep sockets, a flat ridge for a nose
    plates = np.abs(np.sin(c.x * 0.62 + noise(rng, N, N, 9, 14) * 1.7)) ** 0.5 * 1.7
    face = c.egg(50, 41, 14, 27, 0.05, 0.9) + plates
    brow = 2.6 * np.exp(-((c.y - 33 - 0.035 * (c.x - 50) ** 2) / 2.2) ** 2)
    furrow = 0.8 * np.sin((c.y - 0.03 * (c.x - 50) ** 2) * 1.5) * np.clip((31 - c.y) / 5, 0, 1)
    nose = 2.0 * np.exp(-((c.x - 50.5) / 2.2) ** 2) * np.clip((c.y - 31) / 8, 0, 1)
    eyes = ((41, 41), (59, 41))
    sockets = sum(-4.6 * np.exp(-((c.x - ex) / 4.0) ** 2 - ((c.y - ey) / 3.6) ** 2) for ex, ey in eyes)
    c.paint(face + brow + furrow + nose + sockets + grain * 0.8, BARK)
    for ex, ey in eyes:  # round dark eyes, a thin amber ring, the lamp shining in them
        for dx in range(-3, 4):
            for dy in range(-3, 4):
                size = dx * dx + dy * dy * 1.1
                if size <= 11:
                    c.rgb[ey + dy, ex + dx] = (150, 88, 32) if size > 7 and dy > 0 else (12, 8, 9)
        c.rgb[ey - 1:ey + 1, ex + 1] = (255, 226, 160)
        c.rgb[ey + 1, ex] = (120, 66, 26)
    # the cloth: hung across the face from the hood, falling to a point on the chest
    dx = c.x - 50
    top = 48.5 + 0.018 * dx ** 2
    half = 17.5 - 0.62 * np.clip(c.y - 64, 0, None)
    drape = np.sqrt(np.clip(1 - (dx / 19) ** 2, 0, None)) * 11
    drape = drape + 1.0 * np.sin((c.y - 0.05 * dx ** 2) * 0.85 + noise(rng, N, N, 12, 12)) + nose * 1.2
    veil = np.where((c.y > top) & (np.abs(dx) < half), drape, np.nan)
    c.paint(veil, CLOTH, 0.02)
    hem = ~np.isnan(veil) & ((c.y < top + 1.6) | (np.abs(dx) > half - 1.6) & (c.y > 64))
    c.rgb[hem & ((c.x + c.y) % 4 < 2)] = ramp(CLOTH)[7]
    c.rgb[hem & ((c.x + c.y) % 4 >= 2)] = ramp(CLOTH)[5]
    # the near shoulder and the sleeve, then the long hand round the lamp
    c.paint(over(c.egg(14, 96, 25, 22), c.egg(98, 100, 22, 24)) + folds, ROBE, 0.12)
    lamp_body = np.where(np.abs(c.x - 74) < 9 - 0.12 * (c.y - 80), c.egg(74, 84, 11, 9), np.nan)
    flame = ((c.x - 74) / 3.6) ** 2 + ((c.y - 69 + 0.12 * (c.x - 74) ** 2) / 8.5) ** 2
    c.paint(lamp_body, BRASS)
    c.paint(c.egg(74, 76, 7, 2.6), BRASS, -0.15)
    c.rgb[flame < 1.0] = (240, 130, 36)
    c.rgb[flame < 0.55] = (255, 204, 96)
    c.rgb[flame < 0.2] = (255, 247, 214)
    for k in range(4):  # four long fingers
        c.paint(over(c.egg(64 + k * 6.2, 90 + abs(k - 1.4), 3.0, 8.5, 0.12 * (1.5 - k)),
                     c.egg(65 + k * 5.8, 82.5 + abs(k - 1.4), 2.3, 4.5, 0.2 * (1.5 - k))), BARK)
    save(c.rgb, "ushen_tender")


def knock():
    """The scope of the open channel: three knocks, a pause, three more."""
    y, x = np.mgrid[0:N, 0:N]
    rgb = np.zeros((N, N, 3)) + (8, 12, 10)
    rgb[(x % 16 == 8) | (y % 16 == 0)] = (16, 26, 21)
    rng = np.random.default_rng(3)
    wave = rng.uniform(-0.8, 0.8, N)
    for at in (12, 22, 32, 58, 68, 78):
        t = np.arange(N) - at
        ring = np.where(t >= 0, np.exp(-np.clip(t, 0, 99) / 2.4) * np.cos(t * 2.3), 0)
        wave += ring * rng.uniform(26, 31)
    tops = np.round(48 - wave).astype(int)
    for i in range(N):
        a, b = sorted((tops[i], tops[max(i - 1, 0)]))
        rgb[a:b + 1, i] = (224, 158, 62)
        rgb[max(a - 1, 0), i] = np.maximum(rgb[max(a - 1, 0), i], (96, 64, 26))
        rgb[min(b + 1, N - 1), i] = np.maximum(rgb[min(b + 1, N - 1), i], (96, 64, 26))
    save(rgb, "ushen_knock")


def scene():
    """The meeting: a team before the far Ring at dusk, one figure with a lamp, and the graves'
    lamps up the hill behind it."""
    w, h = 320, 144
    rng = np.random.default_rng(12)
    y, x = np.mgrid[0:h, 0:w].astype(float)
    stops = np.array([(10, 13, 28), (22, 25, 48), (48, 41, 66), (98, 64, 74), (150, 92, 76)], float)
    band = np.clip(y / 100, 0, 0.999) * 4 + (((x + 2 * y) % 4) / 4 - 0.5) * 0.18
    level = np.round(np.clip(band, 0, 4) * 4) / 4
    low = np.floor(level).astype(int).clip(0, 3)
    rgb = stops[low] + (stops[low + 1] - stops[low]) * (level - low)[..., None]
    for _ in range(70):
        rgb[rng.integers(0, 46), rng.integers(0, w)] = rng.choice([110, 160, 220]) * np.array([1, 0.97, 0.9])
    hill = 104 - 46 * np.exp(-((np.arange(w) - 262) / 74) ** 2) + noise(rng, w, 1, 9, 1)[0] * 1.6
    ground = 112 + noise(rng, w, 1, 14, 1)[0] * 1.2
    back = 92 + noise(rng, w, 1, 40, 1)[0] * 7
    rgb[y > back] = (43, 36, 56)
    rgb[y > hill] = (27, 24, 40)
    # the Ring, its open wormhole and the light it throws
    cx, cy, r = 84, 76, 42
    d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
    ripple = np.sin(d * 0.55 + noise(rng, w, h, 13, 13) * 2.4)
    pool = np.stack([70 + 34 * ripple, 128 + 40 * ripple, 176 + 40 * ripple], -1)
    pool = np.round(pool / 20) * 20 * (1.15 - 0.5 * (d / r))[..., None]
    rgb = np.where((d < r - 5)[..., None], pool, rgb)
    metal = (d >= r - 5) & (d < r + 3)
    rgb[metal] = (30, 32, 42)
    rgb[metal & (d < r - 3.4)] = (92, 130, 156)
    angle = np.arctan2(y - cy, x - cx)
    rgb[metal & (np.abs(d - r) < 1.2) & (np.sin(angle * 36) > 0.35)] = (66, 76, 92)
    rgb[metal & (d > r + 1.8) & (y < cy)] = (74, 70, 88)
    front = y > ground
    rgb[front] = (15, 14, 24)
    shine = np.clip(1 - np.abs(x - cx) / (26 + (y - 112) * 1.7), 0, 1) * np.clip(1 - (y - 110) / 34, 0, 1)
    shine = (np.round(shine * 5) / 5)[..., None]
    rgb = np.where(front[..., None], rgb + shine * np.array([46, 82, 104]), rgb)

    def glow(px, py, size, strength):
        g = np.clip(1 - np.sqrt((x - px) ** 2 + (y - py) ** 2) / size, 0, 1) ** 1.7
        return (np.round(g * 6) / 6)[..., None] * np.array([250, 158, 62]) * strength

    spots = []
    for _ in range(420):  # a lamp beside every stone, smaller up the hill
        px = int(rng.uniform(176, 319))
        py = int(hill[px] + 2 + rng.uniform(0, 1) ** 1.2 * (110 - hill[px]))
        if all(abs(px - a) + 2 * abs(py - b) > 7 for a, b in spots):
            spots.append((px, py))
    for px, py in spots:
        near = (py - 58) / 54
        tall = 2 + int(near * 3)
        rgb[py - tall:py + 1, max(px - 3, 0):max(px - 1, 0)] = (60, 54, 72)
        rgb += glow(px, py, 3 + 4 * near, 0.38)
        rgb[py, px] = (255, 214, 130)
    # the figure: tall, bent, robed, holding out its lamp
    fx, fy = 158, 124
    rgb += glow(fx - 17, fy - 23, 30, 0.42)
    dark = np.zeros((h, w), bool)
    spine = fx - 7 * np.clip((fy - 20 - y) / 18, 0, 1) ** 1.6
    robe = (np.abs(x - spine) < 4.4 + np.clip(y - fy + 38, 0, 99) * 0.1) & (y > fy - 36) & (y <= fy)
    hump = ((x - fx + 3) / 6.6) ** 2 + ((y - fy + 33) / 7) ** 2 < 1
    head = ((x - fx + 10) / 3.6) ** 2 + ((y - fy + 38) / 5.4) ** 2 < 1
    arm = (np.abs(y - (fy - 26 + (fx - x) * 0.17)) < 1.3) & (x > fx - 16) & (x < fx)
    dark |= robe | hump | head | arm
    rgb[dark] = (13, 11, 17)
    rim = dark & ~np.roll(dark, 1, axis=1)
    rgb[rim & (y < fy - 6)] = (204, 124, 54)
    rgb[fy - 23:fy - 19, fx - 18:fx - 15] = (120, 78, 30)
    rgb[fy - 27:fy - 23, fx - 17:fx - 16] = (255, 232, 160)
    rgb[fy - 25:fy - 23, fx - 18:fx - 15] = (255, 200, 96)
    # the team, lit from behind by the wormhole
    for px, py, tall in ((119, 124, 23), (103, 122, 22), (92, 123, 21), (74, 121, 22)):
        body = np.zeros((h, w), bool)
        body[py - tall + 6:py - 8, px - 3:px + 4] = True
        body[py - 9:py + 1, px - 3:px] = True
        body[py - 9:py + 1, px + 1:px + 4] = True
        body[py - tall + 7:py - 10, px - 6:px - 2] = True  # the pack
        body |= ((x - px - 0.5) / 2.7) ** 2 + ((y - py + tall - 3) / 3.3) ** 2 < 1
        rgb[body] = (15, 17, 25)
        rgb[body & ~np.roll(body, 1, axis=1)] = (88, 138, 166)
        if px == 119:
            rgb[body & ~np.roll(body, -1, axis=1)] = (176, 110, 52)
    save(rgb, "first_contact")


def save(rgb, name):
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    tender()
    knock()
    scene()
