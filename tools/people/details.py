"""Paints what the drawn portraits wear on the chest (portrait_outfit_kit.gd) for the 3D ones: badge,
stripe, stethoscope and the like, one below the other in details.png. Each strip covers the drawn
portrait's whole width and its rows from TOP down, so its places are the drawn portrait's pixels."""

from PIL import Image, ImageDraw, ImageFilter

WIDE, TOP, ROWS, SCALE = 96, 70, 28, 6
FINE = 4  # painted this many times larger
CX = 48
DARK, STEEL, PRINT = "#2c3036", "#9aa0a6", "#464e5a"


class Strip:
    def __init__(self):
        self.up = 0.0  # rows everything is moved up
        size = (WIDE * SCALE * FINE, ROWS * SCALE * FINE)
        self.picture = Image.new("RGBA", size, (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.picture)

    def _at(self, points: list) -> list:
        return [(x * SCALE * FINE, (y - self.up - TOP) * SCALE * FINE) for x, y in points]

    def area(self, points: list, ink: str) -> None:
        self.draw.polygon(self._at(points), fill=ink)

    def box(self, x: float, y: float, w: float, h: float, ink: str, radius: float = 0.6) -> None:
        a, b = self._at([(x, y), (x + w, y + h)])
        self.draw.rounded_rectangle([*a, *b], radius * SCALE * FINE, fill=ink)

    def line(self, points: list, wide: float, ink: str) -> None:
        self.draw.line(self._at(points), fill=ink, width=round(wide * SCALE * FINE), joint="curve")

    def disc(self, x: float, y: float, r: float, ink: str) -> None:
        a, b = self._at([(x - r, y - r), (x + r, y + r)])
        self.draw.ellipse([*a, *b], fill=ink)

    def finished(self) -> Image.Image:
        """The strip with a dark edge and the shadow it throws on the cloth."""
        mask = self.picture.getchannel("A")
        near = mask.filter(ImageFilter.GaussianBlur(0.35 * SCALE * FINE)).point(lambda v: min(255, v * 2))
        thrown = Image.new("L", mask.size, 0)
        thrown.paste(mask.filter(ImageFilter.GaussianBlur(0.7 * SCALE * FINE)), (SCALE * FINE, SCALE * FINE))
        under = Image.new("RGBA", mask.size, (8, 9, 12, 255))
        under.putalpha(Image.composite(near.point(lambda v: v * 7 // 10), thrown.point(lambda v: v // 2), near))
        whole = Image.alpha_composite(under, self.picture)
        return whole.resize((WIDE * SCALE, ROWS * SCALE), Image.LANCZOS)


def badge(ink: str, print_ink: str, up: float = 0.0) -> Strip:
    s = Strip()
    s.up = up
    s.box(CX + 15, 87.5, 11, 7, ink)
    s.box(CX + 16.6, 89.4, 2.6, 3, print_ink, 0.2)
    s.line([(CX + 20.6, 90), (CX + 24.4, 90)], 0.8, print_ink)
    s.line([(CX + 20.6, 92), (CX + 23.2, 92)], 0.8, print_ink)
    return s


def stripe() -> Strip:
    s = Strip()
    s.box(0, 86.6, 96, 4.2, "#c27a1e", 0)
    s.box(0, 88.2, 96, 1.0, "#d8d8cc", 0)
    return s


def stethoscope() -> Strip:
    s = Strip()
    for side in (-1, 1):
        rows = [(CX + 0.5 + side * (12.5 - k * k / 90), 72 + k) for k in range(0, 20)]
        s.line(rows, 1.5, DARK)
    s.disc(CX - 7.2, 92.4, 3.1, STEEL)
    s.disc(CX - 7.2, 92.4, 1.9, "#c3c8cc")
    return s


def straps(ink: str) -> Strip:
    s = Strip()
    for side in (-1, 1):
        points = [(14, 70), (20, 70), (19.5, 98), (13.5, 98)]
        s.area([(CX + 0.5 + side * x, y) for x, y in points], ink)
    return s


def radio() -> Strip:
    s = straps("#3a3a2c")
    s.box(CX + 12.8, 82, 7.4, 12, "#33343a")
    for y in (84.6, 86.4):
        s.line([(CX + 14.4, y), (CX + 18.4, y)], 0.8, "#121216")
    s.disc(CX + 17.6, 90.4, 0.8, "#c44632")
    return s


def tags() -> Strip:
    s = Strip()
    s.line([(CX - 9, 74), (CX, 88.4), (CX + 9, 74)], 0.8, STEEL)
    s.box(CX - 2.2, 87.8, 4.6, 7.4, STEEL, 1.4)
    s.line([(CX - 0.9, 90.4), (CX + 1.1, 90.4)], 0.6, "#5c6268")
    s.line([(CX - 0.9, 92.2), (CX + 1.1, 92.2)], 0.6, "#5c6268")
    return s


def pens() -> Strip:
    s = Strip()
    s.line([(CX + 20, 90.4), (CX + 30.5, 90.4)], 0.9, "#8c8a82")
    s.line([(CX + 22.4, 87), (CX + 22.4, 90.2)], 1.3, "#283c78")
    s.line([(CX + 25.6, 87), (CX + 25.6, 90.2)], 1.3, "#962824")
    return s


def patch(ink: str, light: str, x: float) -> Strip:
    s = Strip()
    s.box(x, 86.6, 8, 8, ink)
    s.line([(x + 1.8, 90.4), (x + 6.2, 90.4)], 1.1, light)
    return s


def cross() -> Strip:
    s = Strip()
    s.box(12, 85.6, 10, 10, "#d8d2c4")
    s.box(16, 87.4, 2.2, 6.6, "#962824", 0)
    s.box(13.8, 89.6, 6.6, 2.2, "#962824", 0)
    return s


def pips(ribbons: bool) -> Strip:
    s = Strip()
    for side in (-1, 1):
        for k in range(3):
            s.disc(CX + 0.5 + side * (22 + k * 4), 84.6 + k * 0.9, 0.9, "#c9a35a")
    for i in range(8 if ribbons else 0):
        ink = ("#a03a2c", "#2f5f86", "#c9a35a", "#5a7a3a")[(i * 3 + i // 4) % 4]
        s.box(CX + 19 + (i % 4) * 3, 87.6 + (i // 4) * 2.6, 2.8, 2.1, ink, 0)
    return s


def paint_details(path: str) -> None:
    """In the order of PersonDetails.STRIPS."""
    strips = [badge("#d8d2c4", PRINT), badge("#c27a1e", "#4a2e0c", 2.5), badge("#2f5f86", "#b8d0e2")]
    strips += [stripe(), stethoscope(), radio(), straps("#46545c"), tags(), pens()]
    strips += [patch("#7a2e24", "#d08a78", 13), patch("#c27a1e", "#f2c98c", 13), patch("#2f5f86", "#9cc0dc", CX - 3.5)]
    strips += [cross(), pips(False), pips(True)]
    sheet = Image.new("RGBA", (WIDE * SCALE, ROWS * SCALE * len(strips)), (0, 0, 0, 0))
    for i, strip in enumerate(strips):
        sheet.paste(strip.finished(), (0, i * ROWS * SCALE))
    sheet.save(path, optimize=True)
