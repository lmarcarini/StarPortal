"""Paints the fronts of the uniforms for the portraits: collars, lapels, ties and seams, seen straight
from the front and laid flat on the chest by studio_cloth.gdshader, so that they stay crisp whatever
the body under them does. Places are the drawn portrait's pixels: across from the middle, and down
from the collar's line. Red is light and shade (128 leaves the colour as it is), green the accent
colour, blue the second colour."""

import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

WIDE, UP, DOWN, SCALE = 96, 8, 32, 10  # pixels across, over and under the line, and paint per pixel
FINE = 2  # painted this many times larger
LINE = 76  # the shade of a seam


class Front:
    def __init__(self):
        size = (WIDE * SCALE * FINE, (UP + DOWN) * SCALE * FINE)
        self.layers = {name: Image.new("L", size, 128 if name == "shade" else 0) for name in ("shade", "accent", "second")}

    def _mask(self, points: list, wide: float = 0.0, both: bool = True, soft: float = 0.0) -> Image.Image:
        mask = Image.new("L", self.layers["shade"].size, 0)
        draw, k = ImageDraw.Draw(mask), SCALE * FINE
        for sign in (1, -1) if both else (1,):
            spots = [((WIDE / 2 + x * sign) * k, (y + UP) * k) for x, y in points]
            if wide:
                draw.line(spots, fill=255, width=round(wide * k), joint="curve")
                for x, y in (spots[0], spots[-1]):
                    r = wide * k / 2
                    draw.ellipse([x - r, y - r, x + r, y + r], fill=255)
            else:
                draw.polygon(spots, fill=255)
        return mask.filter(ImageFilter.GaussianBlur(soft * k)) if soft else mask

    def ink(self, mask: Image.Image, colour: str) -> None:
        """Gives `mask` a colour: "accent", "second" or "top" (the uniform's own)."""
        for name in ("accent", "second"):
            self.layers[name].paste(255 if name == colour else 0, (0, 0), mask)
        self.layers["shade"].paste(128, (0, 0), mask)

    def shade(self, value: int, mask: Image.Image) -> None:
        self.layers["shade"].paste(value, (0, 0), mask)

    def seam(self, points: list, wide: float = 0.35, value: int = LINE, both: bool = True) -> None:
        """A seam: a thin dark line with a soft hollow round it."""
        self.shade(112, self._mask(points, wide * 4, both, 0.5))
        self.shade(value, self._mask(points, wide, both, 0.08))

    def fold(self, points: list, wide: float, value: int, both: bool = True) -> None:
        self.shade(value, self._mask(points, wide, both, wide * 0.55))

    def laid(self, points: list, colour: str = "top", light: int = 136, both: bool = True) -> None:
        """A layer of cloth on top of what is there: its shadow, then itself with a lit edge."""
        shape = self._mask(points, both=both)
        thrown = self._mask([(x, y + 0.9) for x, y in points], both=both, soft=0.7)
        self.shade(58, thrown.point(lambda v: v * 3 // 4))
        self.shade(50, self._mask(points + points[:1], 0.55, both, 0.1))
        self.ink(shape, colour)
        self.shade(light, shape)
        inner = shape.filter(ImageFilter.GaussianBlur(0.8 * SCALE * FINE)).point(lambda v: max(0, 255 - v) // 2)
        self.shade(light + 34, ImageChops.multiply(inner, shape))

    def saved(self, path: str) -> None:
        whole = Image.merge("RGB", list(self.layers.values()))
        whole.resize((WIDE * SCALE, (UP + DOWN) * SCALE), Image.LANCZOS).save(path, optimize=True)


def base() -> Front:
    """The shoulder seams and soft folds that every uniform has."""
    f = Front()
    f.fold([(18, 9), (27, 14), (31, 24)], 3.0, 112)
    f.fold([(9, 20), (18, 25), (27, 28)], 3.0, 116)
    f.fold([(12, 13), (22, 17)], 2.6, 140)
    f.seam([(31.5, 11), (30, 18), (30.5, 32)], 0.3, 88)
    return f


def _tie(f: Front, top: float, low: float) -> None:
    f.laid([(-1.9, top + 3.4), (1.9, top + 3.4), (3.2, low), (-3.2, low)], "accent", 122, False)
    f.laid([(-2.4, top), (2.4, top), (1.8, top + 3.8), (-1.8, top + 3.8)], "accent", 134, False)


def _shirt_collar(f: Front, colour: str) -> None:
    f.laid([(0.6, 1.6), (9.5, -6), (13.2, -3.4), (11.6, 7.2), (8.8, 8.2)], colour, 146)


def shirt() -> Front:
    f = base()
    f.seam([(3.9, 6), (3.9, 32)], 0.25, 96)
    _tie(f, 1.8, 33)
    _shirt_collar(f, "top")
    return f


def zipped() -> Front:
    f = base()
    f.ink(f._mask([(-3.4, -8), (3.4, -8), (0.5, 5.5), (-0.5, 5.5)], both=False), "top")
    f.shade(34, f._mask([(-4.4, -8), (4.4, -8), (0.4, 6), (-0.4, 6)], both=False, soft=0.1))
    f.seam([(0, 5), (0, 33)], 0.7, 56, False)
    f.shade(150, f._mask([(0.9, 7), (0.9, 33)], 0.3, False, 0.1))
    f.laid([(1.0, 5.2), (6.4, -7), (12.8, -3.6), (13.0, 4.6), (9.4, 7.6)], "top", 138)
    f.seam([(10, 19.5), (23, 18.7)], 0.3, 88)
    f.seam([(10, 22.2), (16.5, 23.4), (23, 21.4)], 0.3, 92)
    return f


def _lapels(f: Front, low: float, colour: str = "top") -> None:
    """A jacket's collar and lapels, closed at `low`."""
    f.laid([(0.2, low), (7.6, -7), (12.5, -6), (15.0, 5.4), (18.6, 8.2), (13.8, 14.4)], colour, 138)
    f.seam([(9.0, 5.0), (15.2, 5.8)], 0.3, 70)


def suit() -> Front:
    f = base()
    f.ink(f._mask([(-10, -8), (10, -8), (0, 34)], both=False), "second")
    f.shade(116, f._mask([(-10, -8), (10, -8), (0, 34)], both=False))
    _tie(f, 1.8, 33)
    f.laid([(0.6, 1.6), (8, -6), (10.4, -2.4), (8.2, 6.6), (6.4, 7.2)], "second", 142)
    _lapels(f, 33)
    return f


def blazer() -> Front:
    f = base()
    under = f._mask([(-11, -8), (11, -8), (0, 36)], both=False)
    f.ink(under, "second")
    f.fold([(-9, 3.4), (-4, 5.4), (0, 5.8), (4, 5.4), (9, 3.4)], 0.8, 86, False)
    _lapels(f, 34)
    return f


def coat() -> Front:
    f = base()
    f.ink(f._mask([(-13, -8), (13, -8), (4, 36), (-4, 36)], both=False), "second")
    f.fold([(-9, 2.6), (-4, 4.8), (0, 5.2), (4, 4.8), (9, 2.6)], 0.7, 90, False)
    f.laid([(4.6, 33), (8.2, -7), (13.2, -6), (15.6, 5.4), (19.4, 8.4), (15.0, 14.8), (9.4, 33)], "top", 136)
    f.seam([(9.6, 5.0), (15.8, 5.8)], 0.3, 78)
    return f


def _ring(f: Front) -> None:
    ring = [(0, 6.0), (4, 5.4), (7.6, 3.4), (10.2, 0), (11.4, -4)]
    f.fold(ring, 2.6, 142)
    f.seam([(x * 1.12, y + 1.5) for x, y in ring], 0.3, 78)


def plain() -> Front:
    f = base()
    _ring(f)
    return f


def tunic() -> Front:
    """The Kindred's: a slit at the throat, laced across."""
    f = base()
    f.ink(f._mask([(-9, -6), (9, -6), (0.7, 13), (-0.7, 13)], both=False), "top")
    f.shade(44, f._mask([(-3.0, -6), (3.0, -6), (0.5, 12), (-0.5, 12)], both=False, soft=0.2))
    f.seam([(3.6, -6), (1.1, 13)], 0.35, 84)
    for k in range(4):
        y, wide = 1.4 + k * 2.9, 3.1 - k * 0.45
        f.shade(60, f._mask([(-wide, y + 0.6), (wide, y + 0.9)], 0.7, False, 0.2))
        f.ink(f._mask([(-wide, y), (wide, y + 0.3)], 0.62, False), "second")
        f.shade(122, f._mask([(-wide, y), (wide, y + 0.3)], 0.62, False))
    return f


def vest() -> Front:
    f = plain()
    f.laid([(9.2, -7), (22.5, 0), (24.5, 12), (25.5, 34), (3.6, 34), (6.4, 14)], "accent", 132)
    band = f._mask([(13.4, -3), (18.0, -1), (18.4, 34), (12.4, 34)])
    f.ink(band, "second")
    f.shade(138, band)
    return f


def paint_fronts(folder: str) -> None:
    made = {"zipped": zipped, "coat": coat, "shirt": shirt, "suit": suit, "blazer": blazer, "plain": plain, "tunic": tunic, "vest": vest}
    for name, make in made.items():
        make().saved(os.path.join(folder, f"front_{name}.png"))
