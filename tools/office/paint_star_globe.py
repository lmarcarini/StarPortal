"""Paints the star globe's sky (art/3d/office/star_globe.png) for the director's desk.

    python tools/office/paint_star_globe.py            (needs Pillow)

A dark blue sky, 1024 x 512 by longitude and latitude: a grid of thin gold lines, stars, and made
up constellations. The same seed always paints the same sky.
"""

import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "3d", "office", "star_globe.png")
W, H, S = 1024, 512, 3
GOLD = (222, 178, 92)


def main():
    rng = random.Random(27)
    big = Image.new("RGB", (W * S, H * S), (13, 27, 62))
    haze = Image.new("L", big.size, 0)
    soft = ImageDraw.Draw(haze)
    # the band of the galaxy, waving round the globe
    for k in range(260):
        x = k / 260 * W * S
        y = H * S * (0.5 + 0.2 * math.sin(k / 260 * math.tau)) + rng.gauss(0, 30)
        r = rng.uniform(30, 90)
        soft.ellipse((x - r, y - r, x + r, y + r), fill=rng.randint(20, 70))
    haze = haze.filter(ImageFilter.GaussianBlur(40))
    big = Image.composite(Image.new("RGB", big.size, (72, 104, 158)), big, haze)
    d = ImageDraw.Draw(big)
    for k in range(12):
        x = k / 12 * W * S
        d.line((x, 0, x, H * S), fill=(74, 88, 112), width=3)
    for k in range(1, 6):
        y = k / 6 * H * S
        d.line((0, y, W * S, y), fill=GOLD if k == 3 else (74, 88, 112), width=5 if k == 3 else 3)
    for _ in range(700):
        x, y = rng.uniform(0, W * S), H * S * (0.5 + math.asin(rng.uniform(-1, 1)) / math.pi)
        r = rng.choice((1.5, 2, 2, 3, 4))
        d.ellipse((x - r, y - r, x + r, y + r), fill=(206, 214, 226))
    for k in range(16):
        x, y = (k + rng.uniform(0.2, 0.8)) / 16 * W * S, rng.uniform(0.2, 0.8) * H * S
        way = rng.uniform(0, math.tau)
        dots = [(x, y)]
        for _ in range(rng.randint(3, 5)):
            way += rng.uniform(-1.1, 1.1)
            step = rng.uniform(50, 110)
            dots.append((dots[-1][0] + math.cos(way) * step, dots[-1][1] + math.sin(way) * step * 0.8))
        d.line(dots, fill=GOLD, width=4)
        for a, b in dots:
            r = rng.uniform(8, 13)
            d.ellipse((a - r, b - r, a + r, b + r), fill=(250, 222, 150))
    big.resize((W, H), Image.LANCZOS).save(OUT, optimize=True)


main()
