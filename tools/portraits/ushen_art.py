"""The pictures of the Ushen (docs/content/first-contact.md): the knocking
channel's scope and the scenes on the Act 1 card. Pixel art at native size.

Output: art/portraits/ushen_knock.png (96 x 96, PortraitPainter.SIZE),
art/portraits/first_contact.png and its two variants (320 x 144). Seeded: re-running makes the same files.

Run:  python3 tools/portraits/ushen_art.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "portraits")
N = 96


def noise(rng, w, h, sx, sy):
    """Smooth noise -1..1 with cells sx by sy pixels."""
    grid = rng.uniform(-1, 1, (int(h / sy) + 3, int(w / sx) + 3)).astype(np.float32)
    im = Image.fromarray(grid).resize((grid.shape[1] * 16, grid.shape[0] * 16), Image.BICUBIC)
    im = im.resize((int(grid.shape[1] * sx), int(grid.shape[0] * sy)), Image.BICUBIC)
    return np.asarray(im)[:h, :w]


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


def scene(name, team=True, figure=True):
    """The meeting: a team before the far Ring at dusk, one figure with a lamp, and the graves'
    lamps up the hill behind it. Without the team it is contact by voice alone; without the
    figure and the lamps, only the far Ring, for any other people."""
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
    for _ in range(420 if figure else 0):  # a lamp beside every stone, smaller up the hill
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
    if figure:
        rgb += glow(fx - 17, fy - 23, 30, 0.42)
        lampbearer(rgb, x, y, fx, fy)
    if team:
        walkers(rgb, x, y)
    save(rgb, name)


def lampbearer(rgb, x, y, fx, fy):
    """The figure, dark against the dusk, its near side lit by the lamp it holds out."""
    h, w = x.shape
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


def walkers(rgb, x, y):
    """The team, lit from behind by the wormhole."""
    h, w = x.shape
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


def save(rgb, name):
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    knock()
    scene("first_contact")
    scene("first_contact_voice", team=False)
    scene("first_contact_others", team=False, figure=False)
