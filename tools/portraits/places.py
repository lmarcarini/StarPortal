"""Draws the fixed places that stand behind a caller on the portrait window, as 128x128 pixel art:
the Gate hall (from its plate), the Committee's office and the unknown caller's dark room. The
part a call always shows is the middle 96 columns; the head hides columns 44 to 84.

Run: python3 tools/portraits/places.py   (writes art/portrait_places/*.png)
Bible: docs/content/portraits.md ("Places behind a caller")
"""

import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "portrait_places"
SIZE = 128
# The square of the Gate hall plate shown: the Ring stands behind the caller's shoulder.
HALL_CROP = (250, 60, 1030, 840)
# Steps of the light: flat bands, like the portraits.
STEPS = 12


def lit(image: Image.Image, light: np.ndarray) -> Image.Image:
    data = np.asarray(image.convert("RGB")).astype(float)
    return Image.fromarray(np.clip(data * light, 0, 255).astype("uint8"))


def glow(centre: tuple[float, float], radius: float, floor: float, peak: float) -> np.ndarray:
    ys, xs = np.mgrid[0:SIZE, 0:SIZE]
    away = np.hypot(xs - centre[0], ys - centre[1]) / radius
    share = np.round(np.clip(1.0 - away, 0, 1) ** 1.3 * STEPS) / STEPS
    return (floor + (peak - floor) * share)[..., None]


def gate_hall() -> Image.Image:
    plate = Image.open(ROOT / "art" / "plates" / "gate_hall.png").convert("RGB")
    small = plate.crop(HALL_CROP).resize((SIZE, SIZE), Image.LANCZOS)
    return lit(small, np.full((SIZE, SIZE, 1), 1.25))


def committee_office() -> Image.Image:
    image = Image.new("RGB", (SIZE, SIZE), "#4a3324")
    draw = ImageDraw.Draw(image)
    for x in range(4, SIZE, 20):  # panelled wall
        draw.rectangle((x, 8, x + 15, 70), fill="#543b29", outline="#38261b")
        draw.line((x + 1, 9, x + 14, 9), fill="#6a4c35")
        draw.rectangle((x, 78, x + 15, 127), fill="#4e3626", outline="#38261b")
    draw.rectangle((0, 72, SIZE, 75), fill="#6a4c35")
    draw.line((0, 76, SIZE, 76), fill="#2c1e15")
    draw.rectangle((0, 0, SIZE, 4), fill="#6a4c35")
    draw.line((0, 5, SIZE, 5), fill="#2c1e15")
    # A window with blinds, daylight behind them.
    draw.rectangle((12, 12, 43, 68), fill="#2c1e15")
    draw.rectangle((14, 14, 41, 66), fill="#c9c6a8")
    for y in range(14, 66, 4):
        draw.rectangle((14, y, 41, y + 1), fill="#7f7c68")
        draw.line((14, y + 2, 41, y + 2), fill="#e4dfbd")
    draw.line((20, 14, 20, 66), fill="#5b5747")
    draw.line((35, 14, 35, 66), fill="#5b5747")
    # A bookcase: bound reports, a box file and a brass clock.
    draw.rectangle((86, 14, 127, 127), fill="#2c1e15")
    draw.rectangle((87, 15, 126, 16), fill="#6a4c35")
    spines = ("#6b2f2a", "#33463f", "#7a6238", "#2f3c52", "#59402c", "#7d7763")
    for shelf in range(5):
        top, foot = 19 + shelf * 22, 37 + shelf * 22
        draw.rectangle((88, foot + 1, 126, foot + 3), fill="#5e432f")
        x = 89
        while x < 125:
            pick = (x * 7 + shelf * 5) % 11
            width, drop = 3 + pick % 3, pick % 4
            if shelf == 1 and 102 <= x <= 112:
                x += width  # room for the clock
                continue
            draw.rectangle((x, top + drop, x + width - 1, foot), fill=spines[pick % 6])
            draw.line((x, top + drop, x, foot), fill="#1f1510")
            draw.line((x + 1, top + drop + 3, x + width - 1, top + drop + 3), fill="#a5843f")
            x += width
    draw.ellipse((102, 48, 112, 58), fill="#a5843f")
    draw.ellipse((104, 50, 110, 56), fill="#d8d2bd")
    draw.line((107, 53, 107, 51), fill="#2c1e15")
    draw.line((107, 53, 109, 53), fill="#2c1e15")
    return lit(image, glow((26, 40), 120, 0.55, 1.1))


def dark_room() -> Image.Image:
    image = Image.new("RGB", (SIZE, SIZE), "#0a0d13")
    draw = ImageDraw.Draw(image)
    # Street light through blinds, lying aslant on the wall behind the caller.
    for index in range(9):
        y = 8 + index * 9
        draw.polygon(((14, y + 9), (114, y - 3), (114, y + 1), (14, y + 13)), fill="#5d7189")
    draw.line((66, 0, 62, 96), fill="#0a0d13", width=3)
    soft = image.filter(ImageFilter.GaussianBlur(0.8))
    return lit(soft, glow((84, 40), 78, 0.12, 1.0))


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for place in (gate_hall, committee_office, dark_room):
        place().save(OUT / f"{place.__name__}.png")


if __name__ == "__main__":
    main()
