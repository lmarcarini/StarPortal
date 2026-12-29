"""Paints the uniforms, the face and the hair strands. The game colours them for each person.

Uniforms: red is light and shade (128 leaves the colour as it is), green is where the accent colour
goes and blue the second colour (the shirt under a jacket). Four cells: front and back across, upper
and lower garment down (garments.py). Face: red is shade, green the lips, blue where stubble grows.
"""

import math
import os

import numpy as np
from details import paint_details
from fronts import paint_fronts
from garments import CELL_X, LOWER, UPPER
from PIL import Image, ImageChops, ImageDraw, ImageFilter

CELL = 1024  # painted at twice the size it is saved at


class Sheet:
    def __init__(self):
        size = (CELL * 2, CELL * 2)
        self.layers = {k: Image.new("L", size, 128 if k == "shade" else 0) for k in ("shade", "accent", "second")}

    def _at(self, cell: tuple, x: float, y: float) -> tuple:
        side, layer = cell
        low, high = UPPER if layer == "upper" else LOWER
        across = (x / CELL_X + 1) / 2 + (0 if side == "front" else 1)
        down = (high - y) / (high - low) + (0 if layer == "upper" else 1)
        return across * CELL, down * CELL

    def area(self, cell, points, value=255, on="shade", soft=0.0, both=False):
        for sign in (1, -1) if both else (1,):
            spots = [self._at(cell, x * sign, y) for x, y in points]
            self._stamp(cell, lambda d: d.polygon(spots, fill=255), value, on, soft)

    def line(self, cell, points, value=80, width=0.07, on="shade", soft=0.0, both=False):
        thick = max(1, round(width * (0.5 if on == "shade" else 1.0) * CELL / (2 * CELL_X)))
        for sign in (1, -1) if both else (1,):
            spots = [self._at(cell, x * sign, y) for x, y in points]
            self._stamp(cell, lambda d: d.line(spots, fill=255, width=thick, joint="curve"), value, on, soft)

    def box(self, cell, middle, size, **more):
        (x, y), (w, h) = middle, size
        corners = [(x - w / 2, y - h / 2), (x + w / 2, y - h / 2), (x + w / 2, y + h / 2), (x - w / 2, y + h / 2)]
        self.area(cell, corners, **more)

    def _stamp(self, cell, draw, value, on, soft):
        mask = Image.new("L", self.layers[on].size, 0)
        draw(ImageDraw.Draw(mask))
        if soft:
            mask = mask.filter(ImageFilter.GaussianBlur(soft * CELL / (2 * CELL_X)))
        self.layers[on].paste(value, (0, 0), mask)
        if on != "shade":
            other = "second" if on == "accent" else "accent"
            self.layers[other].paste(0, (0, 0), mask)

    def save(self, path: str) -> None:
        picture = Image.merge("RGB", [self.layers[k] for k in ("shade", "accent", "second")])
        picture.resize((CELL, CELL), Image.LANCZOS).save(path, optimize=True)


FRONT, BACK = ("front", "upper"), ("back", "upper")
LEGS, LEGS_BACK = ("front", "lower"), ("back", "lower")


def cloth() -> Sheet:
    """What every uniform shares: soft folds, seams at the shoulders, creased trousers."""
    s = Sheet()
    for cell in (FRONT, BACK):
        s.line(cell, [(1.75, 5.65), (1.62, 4.9), (1.45, 4.3)], 92, 0.07, both=True)
        s.line(cell, [(1.4, 4.1), (0.8, 3.75)], 110, 0.16, soft=0.1, both=True)
        s.line(cell, [(1.4, 2.9), (0.7, 2.5)], 112, 0.16, soft=0.1, both=True)
        s.line(cell, [(-1.4, 2.15), (0, 2.0), (1.4, 2.15)], 96, 0.2, soft=0.1)
        s.line(cell, [(4.0, 2.95), (3.78, 2.45)], 86, 0.07, both=True)
    for cell in (LEGS, LEGS_BACK):
        s.line(cell, [(0, 1.7), (0, -0.4)], 84, 0.07)
        s.line(cell, [(1.0, 0.6), (1.35, -3.6), (1.75, -7.0)], 146, 0.1, soft=0.05, both=True)
        s.line(cell, [(0.1, -0.35), (0.9, 0.15)], 92, 0.16, soft=0.08, both=True)
        for k in range(3):
            s.line(cell, [(1.0, -3.7 - k * 0.35), (1.9, -3.9 - k * 0.3)], 102, 0.13, soft=0.07, both=True)
    s.line(LEGS, [(1.35, 1.5), (1.7, 0.7)], 84, 0.07, both=True)
    s.box(LEGS_BACK, (0.85, 0.75), (0.8, 0.85), value=112)
    s.box(LEGS_BACK, (-0.85, 0.75), (0.8, 0.85), value=112)
    s.line(BACK, [(0, 5.4), (0, 2.0)], 108, 0.16, soft=0.09)
    s.line(BACK, [(1.3, 4.5), (0.5, 4.2)], 104, 0.14, soft=0.08, both=True)
    return s


def pocket(s: Sheet, x: float, y: float, w: float, h: float, cell=FRONT) -> None:
    s.box(cell, (x, y), (w, h), value=84)
    s.box(cell, (x, y), (w - 0.12, h - 0.12), value=132)
    s.box(cell, (x, y + h / 2 - 0.13), (w, 0.26), value=148)
    s.line(cell, [(x - w / 2, y + h / 2 - 0.28), (x + w / 2, y + h / 2 - 0.28)], 78, 0.06)


def lapels(s: Sheet, low: float, wide: float, soft_edge: int = 82) -> None:
    s.area(FRONT, [(0.42, 6.2), (0, low), (0, low - 0.05), (wide, low + 1.5), (0.85, 5.9)], 146, both=True)
    s.line(FRONT, [(0, low), (wide, low + 1.5), (wide - 0.22, low + 1.6), (0.85, 5.75)], soft_edge, 0.07, both=True)


def zipped() -> Sheet:
    s = cloth()
    s.area(FRONT, [(-0.3, 6.3), (0, 5.45), (0.3, 6.3)], 70)
    s.line(FRONT, [(0, 5.5), (0, 1.5)], 70, 0.1)
    s.line(FRONT, [(0.09, 5.4), (0.09, 1.5)], 156, 0.05)
    s.line(FRONT, [(0.12, 5.35), (0.72, 5.55), (0.62, 6.0)], 78, 0.07, both=True)
    for x in (-0.82, 0.82):
        pocket(s, x, 4.35, 0.82, 0.8)
        pocket(s, x * 1.95, -2.1, 0.8, 1.1, LEGS)
    for cell, x in ((FRONT, -2.3), (BACK, -2.3)):
        s.area(cell, [(x - 0.3, 4.95), (x + 0.12, 5.3), (x + 0.42, 4.88), (x, 4.52)], 255, "accent")
    return s


def coat() -> Sheet:
    s = cloth()
    s.area(FRONT, [(-0.55, 6.4), (0.55, 6.4), (0, 3.75)], 255, "second")
    s.area(FRONT, [(-0.55, 6.4), (0.55, 6.4), (0, 3.75)], 112)
    lapels(s, 3.7, 0.95)
    s.line(FRONT, [(0, 3.75), (0, -4.4)], 70, 0.08)
    for y in (3.3, 2.4, 1.5, 0.6):
        s.box(FRONT, (0.16, y), (0.13, 0.13), value=60)
    for x in (-1.0, 1.0):
        pocket(s, x, 0.35, 0.95, 1.0)
    s.box(FRONT, (0.85, 4.15), (0.62, 0.07), value=70)
    s.box(FRONT, (0.75, 4.3), (0.1, 0.35), on="accent")
    s.box(FRONT, (0.95, 4.28), (0.09, 0.3), value=50)
    s.line(BACK, [(0, 1.2), (0, -4.4)], 74, 0.08)
    s.box(BACK, (0, 1.75), (1.7, 0.3), value=112)
    return s


def shirt() -> Sheet:
    s = cloth()
    s.line(FRONT, [(0, 5.7), (0, 1.5)], 100, 0.3)
    s.area(FRONT, [(-0.14, 5.75), (0.14, 5.75), (0.24, 2.5), (0, 2.05), (-0.24, 2.5)], 255, "accent")
    s.line(FRONT, [(0.26, 5.4), (0.32, 2.4), (0, 1.95), (-0.32, 2.4), (-0.26, 5.4)], 88, 0.07)
    s.area(FRONT, [(0.0, 5.85), (0.5, 5.2), (0.85, 5.75), (0.5, 6.3)], 164, both=True)
    s.line(FRONT, [(0.05, 5.8), (0.5, 5.2), (0.85, 5.75)], 74, 0.07, both=True)
    pocket(s, 0.85, 4.25, 0.7, 0.75)
    s.box(FRONT, (-0.85, 4.3), (0.5, 0.28), value=190)
    return s


def suit() -> Sheet:
    s = cloth()
    s.area(FRONT, [(-0.6, 6.4), (0.6, 6.4), (0, 3.05)], 255, "second")
    s.area(FRONT, [(-0.13, 5.75), (0.13, 5.75), (0.17, 3.7), (0, 3.2), (-0.17, 3.7)], 255, "accent")
    s.line(FRONT, [(0.05, 5.7), (0.45, 5.3), (0.55, 5.8)], 84, 0.06, both=True)
    lapels(s, 3.0, 1.0, 70)
    s.line(FRONT, [(0, 3.05), (0, -0.8)], 66, 0.09)
    for y in (2.75, 1.95):
        s.box(FRONT, (0.17, y), (0.14, 0.14), value=205)
    for x in (-0.95, 0.95):
        s.box(FRONT, (x, 1.15), (0.85, 0.26), value=150)
        s.line(FRONT, [(x - 0.42, 1.0), (x + 0.42, 1.0)], 66, 0.07)
    s.line(FRONT, [(0.7, 4.35), (1.15, 4.42)], 66, 0.09)
    s.line(BACK, [(0, 1.2), (0, -0.8)], 66, 0.08)
    return s


def plain() -> Sheet:
    s = cloth()
    ring = [(0.62 * math.cos(a), 5.95 + 0.62 * math.sin(a)) for a in np.linspace(math.pi, math.tau, 13)]
    s.line(FRONT, ring, 88, 0.26)
    s.line(FRONT, ring, 144, 0.14)
    s.line(BACK, [(-0.7, 5.85), (0.7, 5.85)], 92, 0.12)
    s.box(FRONT, (0.85, 4.45), (0.56, 0.32), on="second")
    s.line(FRONT, [(0.62, 4.42), (1.05, 4.42)], 70, 0.06)
    return s


def vest() -> Sheet:
    s = plain()
    for cell in (FRONT, BACK):
        s.area(cell, [(0, 1.4), (1.6, 1.4), (1.5, 4.2), (1.55, 5.75), (0.75, 6.0), (0.12, 3.9), (0, 3.9)], 255, "accent", both=True)
        s.area(cell, [(0, 1.4), (1.6, 1.4), (1.5, 4.2), (1.55, 5.75), (0.75, 6.0), (0.12, 3.9), (0, 3.9)], 134, both=True)
        s.box(cell, (0, 2.75), (3.4, 0.34), on="second")
        s.line(cell, [(0.95, 5.8), (0.95, 2.75)], 255, 0.3, "second", both=True)
    s.line(FRONT, [(0, 3.9), (0, 1.4)], 66, 0.08)
    return s


# The edge of the open upper lid on the head, a little past its outer corner.
LID = [(0.2, 7.29), (0.22, 7.304), (0.24, 7.319), (0.28, 7.33), (0.32, 7.337), (0.36, 7.337), (0.4, 7.329), (0.43, 7.314), (0.455, 7.304), (0.47, 7.305)]


def face(path: str, out: int) -> None:
    size = 1024
    layers = {k: Image.new("L", (size, size), v) for k, v in (("shade", 128), ("lips", 0), ("stubble", 0))}
    to = lambda x, y: ((x + 1.1) / 2.2 * size, (8.7 - y) / 3.6 * size)

    def stamp(layer, points, value, soft=0.0, width=0):
        for sign in (1, -1):
            mask = Image.new("L", (size, size), 0)
            spots = [to(x * sign, y) for x, y in points]
            draw = ImageDraw.Draw(mask)
            draw.line(spots, fill=255, width=width, joint="curve") if width else draw.polygon(spots, fill=255)
            if soft:
                mask = mask.filter(ImageFilter.GaussianBlur(soft))
            layers[layer].paste(value, (0, 0), mask)

    ring = lambda cx, cy, rx, ry: [(cx + rx * math.cos(a), cy + ry * math.sin(a)) for a in np.linspace(0, math.tau, 25)]
    stamp("shade", ring(0.31, 7.33, 0.27, 0.17), 119, 14)
    stamp("shade", ring(0.31, 7.29, 0.185, 0.085), 106, 6)
    stamp("shade", [(x, y + 0.045) for x, y in LID[1:-1]], 104, 3, 6)
    stamp("shade", LID, 8, 1.2, 9)
    stamp("shade", [(0.16, 7.1), (0.3, 7.05), (0.45, 7.1)], 123, 7, 12)
    stamp("shade", ring(0.085, 6.865, 0.04, 0.02), 82, 3)
    stamp("shade", [(0.13, 7.15), (0.17, 6.95)], 121, 9, 20)
    stamp("shade", [(0.22, 6.92), (0.34, 6.72)], 116, 8, 12)
    stamp("shade", ring(0.0, 6.4, 0.22, 0.04), 100, 8)
    lips = [(0, 6.7), (0.08, 6.72), (0.18, 6.67), (0.27, 6.61), (0.16, 6.51), (0, 6.48)]
    stamp("lips", lips, 255, 3)
    stamp("shade", [(0, 6.605), (0.12, 6.608), (0.26, 6.612)], 62, 2, 7)
    stamp("stubble", [(0, 6.82), (0.3, 6.8), (0.45, 6.75), (0.72, 7.1), (0.72, 6.5), (0.5, 6.1), (0, 5.95)], 255, 26)
    stamp("stubble", ring(0, 6.6, 0.22, 0.07), 0, 6)
    Image.merge("RGB", list(layers.values())).resize((out, out), Image.LANCZOS).save(path, optimize=True)


def marks(path: str) -> None:
    """What age and the job leave on a face, on the same places as `face`: folds (red), tired
    hollows (green) and the scar (blue)."""
    size = 1024
    layers = [Image.new("L", (size, size), 0) for _ in range(3)]
    to = lambda x, y: ((x + 1.1) / 2.2 * size, (8.7 - y) / 3.6 * size)

    def line(layer, points, width, soft, strength=255, both=True):
        mask = Image.new("L", (size, size), 0)
        draw = ImageDraw.Draw(mask)
        for sign in (1, -1) if both else (1,):
            draw.line([to(x * sign, y) for x, y in points], fill=strength, width=width, joint="curve")
        layers[layer] = ImageChops.lighter(layers[layer], mask.filter(ImageFilter.GaussianBlur(soft)))

    def spot(layer, x, y, wide, high, soft, strength):
        mask = Image.new("L", (size, size), 0)
        draw = ImageDraw.Draw(mask)
        for sign in (1, -1):
            a, b = to(sign * x - wide, y + high), to(sign * x + wide, y - high)
            draw.ellipse([*a, *b], fill=strength)
        layers[layer] = ImageChops.lighter(layers[layer], mask.filter(ImageFilter.GaussianBlur(soft)))

    line(0, [(-0.42, 7.84), (-0.2, 7.87), (0.05, 7.85), (0.38, 7.86)], 9, 4, 230, False)
    line(0, [(-0.32, 7.98), (0.0, 7.99), (0.42, 7.97)], 8, 4, 200, False)
    line(0, [(0.05, 7.46), (0.06, 7.62)], 8, 5, 90)
    line(0, [(0.16, 7.14), (0.3, 7.08), (0.45, 7.13)], 9, 4, 230)
    for end in (7.4, 7.28, 7.17):
        line(0, [(0.53, 7.28), (0.66, end)], 5, 3, 120)
    line(0, [(0.16, 6.92), (0.27, 6.78), (0.36, 6.6), (0.37, 6.48)], 13, 5, 255)
    line(0, [(0.3, 6.54), (0.33, 6.36)], 9, 5, 190)
    spot(1, 0.3, 7.14, 0.17, 0.05, 9, 255)
    spot(1, 0.17, 7.27, 0.05, 0.1, 9, 220)
    spot(1, 0.52, 6.78, 0.12, 0.17, 22, 200)
    line(2, [(0.4, 7.0), (0.45, 6.9), (0.49, 6.78)], 9, 2, 200, False)
    line(2, [(0.27, 7.68), (0.31, 7.5)], 11, 2, 255, False)
    Image.merge("RGB", layers).save(path, optimize=True)


def strands(path: str) -> None:
    rng = np.random.default_rng(11)
    wide, high = 256, 128
    line = np.zeros(wide)
    for size, much in ((4, 0.25), (9, 0.4), (22, 0.5), (50, 0.3)):
        spots = rng.normal(size=size)
        line += much * np.interp(np.arange(wide) / wide * size, np.arange(size + 1), np.append(spots, spots[0]))
    rows = [np.roll(line, int(5 * math.sin(y / high * math.tau))) + rng.normal(size=wide) * 0.12 for y in range(high)]
    picture = np.clip(128 + 40 * np.array(rows), 40, 225).astype(np.uint8)
    Image.fromarray(picture).filter(ImageFilter.GaussianBlur(0.6)).save(path, optimize=True)


def paint_all(folder: str) -> None:
    designs = {"zipped": zipped, "coat": coat, "shirt": shirt, "suit": suit, "plain": plain, "vest": vest}
    for name, make in designs.items():
        make().save(os.path.join(folder, f"uniform_{name}.png"))
    face(os.path.join(folder, "face.png"), 512)
    face(os.path.join(folder, "face_near.png"), 1024)
    marks(os.path.join(folder, "marks.png"))
    strands(os.path.join(folder, "hair.png"))
    paint_fronts(folder)
    paint_details(os.path.join(folder, "details.png"))
