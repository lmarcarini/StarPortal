"""The Kindred's own clothes, worn over the 3D staff's bodies (they are people like us): a woven
shawl with the pattern of a hearth, an amber pin, a leather belt; an elder's collar of raw wool, a
carter's kerchief and straps. The tunic under them is the staff's coat (tools/people/).

The shawl's two halves cross on the chest, the wearer's right one on top. "Down" is how far a place
lies under the edge of its half.
"""

import numpy as np
from figure import DRAFT, Figure
from host import Host
from solid import Noise, ball, ease, hoop, limb, melt, onto, rough

NOISE = Noise(31)
# The height of the collar's line, half the neck's width, and a body's size beside a man's.
SEXES = {"male": (1.479, 0.085, 1.0), "female": (1.353, 0.060, 0.88)}
# The slope of the shawl's edge on the chest, and of its stripes.
EDGE, STRIPE = np.radians(43), np.radians(27)


class Dress:
    """The clothes on one of a person's models: `is_near` is the portrait's."""

    def __init__(self, sex: str, is_near: bool):
        self.collar, self.neck, self.size = SEXES[sex]
        self.host = Host(f"person_{sex}{'_near' if is_near else ''}", "bust" if is_near else "top_coat")
        self.is_near = is_near
        self.low = np.array((-0.236, self.collar - 0.150, -0.10)) if is_near else np.array((-0.50, self.collar - 0.52, -0.19))
        self.high = np.array((0.236, self.collar + 0.07, 0.22)) if is_near else np.array((0.50, self.collar + 0.12, 0.29))
        self.low[0] *= self.size
        self.high[0] *= self.size
        self.skin, self.cloth = self.host.forms(0.013, self.low, self.high, 0.005 if is_near else 0.008)
        self.step = (0.0026 if is_near else 0.0050) * DRAFT
        self.middle = 0.030

    def over(self, p):
        """How far `p` lies over the cloth and over its filled hollows, but for its high collar."""
        return np.maximum(np.minimum(self.cloth(p), self.skin(p) + 0.002), p[:, 1] - self.collar - 0.030)

    def down(self, p, side: int, slope: float):
        """How far `p` lies under the edge of the half on `side` (-1 is the wearer's right)."""
        across = side * p[:, 0]
        return np.sin(slope) * across + np.cos(slope) * (self.collar - 0.004 - p[:, 1])

    def top(self, p):
        """1 where the right half shows on top of the left one."""
        ends = 0.055 + 1.05 * (self.collar - p[:, 1] - 0.046)
        front = ease(self.middle - 0.02, self.middle + 0.02, p[:, 2])
        return (p[:, 0] < np.where(p[:, 2] > self.middle, ends, 0)) & (front >= 0)

    def half(self, side: int):
        """One half of the shawl."""

        def form(p):
            front = ease(0.0, 0.05, p[:, 2] - self.middle)
            depth = self.collar - p[:, 1]
            edge = self.down(p, side, EDGE)
            open_neck = np.where(p[:, 2] > self.middle, edge, 1.0)
            fold = np.sin(edge * 95 + 2.2 * NOISE(p, 0.11) + side) * (0.45 + 0.55 * NOISE(p, 0.16) ** 2)
            fold += 0.7 * np.sin(edge * 43 + 3.0 * NOISE(p, 0.15))
            roll = np.exp(-((edge - 0.008) ** 2) / 0.00012) * front
            thick = 0.0105 + 0.0030 * fold + 0.0030 * roll + (0.0085 * front if side < 0 else 0.0)
            across = side * p[:, 0]
            past = (0.055 + 1.05 * (depth - 0.046)) if side < 0 else np.full(len(p), 0.06)
            inner = across + (past * front + 0.004 * (1 - front))
            hem = 0.385 * self.size - 0.45 * abs(p[:, 0]) - 0.89 * depth
            hem = hem + 0.10 * ease(0.03, 0.16, abs(p[:, 0])) * ease(0.20, 0.10, depth)
            sides = np.stack([thick - self.over(p), self.skin(p) + 0.004, open_neck, inner, hem])
            return -_least(sides, 0.004)

        return form

    def wool(self, shawl):
        turn = np.linspace(-2.25, 2.25, 34)
        wide, deep = self.neck + 0.042 * self.size, 0.083 * self.size
        spots = np.stack([wide * np.sin(turn), np.full(34, self.collar + 0.16), 0.028 - deep * np.cos(turn)], axis=1)
        line = onto(melt(0.02, shawl, self.cloth), spots, (0, -1, 0), 0.4) + (0, 0.007, 0)
        thick = 0.0215 * self.size * ease(2.5, 1.7, abs(turn)) + 0.007
        roll = limb(line, thick)
        rng = np.random.default_rng(5)
        tufts = []
        for _ in range(230):
            k = rng.integers(0, 34)
            way = rng.normal(size=3) + (0, 0.5, 0)
            tufts.append((line[k] + way / np.linalg.norm(way) * thick[k] * 0.92, rng.uniform(0.0055, 0.0095)))
        places, sizes = np.array([t[0] for t in tufts]), np.array([t[1] for t in tufts])

        def form(p):
            out = roll(p)
            close = out < 0.03
            near = np.linalg.norm(p[close][:, None] - places[None], axis=2) - sizes
            out[close] = np.minimum(out[close], near.min(axis=1))
            return out

        return rough(form, lambda p: 0.0020 * NOISE.rough(p, 0.009, 2))

    def pin(self, shawl):
        spot = np.array([(0.040, self.collar - 0.038 - 0.004, 0.4)])
        at = onto(shawl, spot, (0, 0, -1))[0]
        near = [onto(shawl, spot + off, (0, 0, -1))[0] for off in ((0.014, 0, 0), (0, 0.014, 0))]
        facing = np.cross(near[0] - at, near[1] - at)
        facing = facing / np.linalg.norm(facing)
        facing = facing * 0.7 + np.array((0, 0, 1)) * 0.3
        at = at + facing * 0.003
        ring = hoop(at, 0.0150, (0.0032, 0.0034), facing)
        cup = hoop(at, 0.0095, (0.0022, 0.0040), facing)
        bar = limb([at + (-0.020, 0.012, 0.001), at + (0.021, -0.013, 0.001)], [0.0014, 0.0011])
        return at, melt(0.002, ring, cup, bar), ball(at + facing * 0.0015, (0.0098, 0.0098, 0.0072))

    def kerchief(self):
        turn = np.linspace(0, 2 * np.pi, 41)
        loose = 0.0 if self.is_near else 0.022  # the whole figure has a high collar
        wide, deep = self.neck + 0.004 + loose, 0.066 * self.size + 0.002 + loose
        dip = 0.010 * np.cos(turn) + 0.010
        ring = np.stack([wide * np.sin(turn), self.collar + dip, 0.031 - deep * np.cos(turn)], axis=1)
        roll = limb(ring, 0.0125 + 0.0025 * np.sin(turn * 7 + 1))

        def bib(p):
            depth = self.collar - p[:, 1]
            low = 0.088 * self.size - depth - 0.92 * abs(p[:, 0])
            fold = np.cos(p[:, 0] * 190 / (1 + 6 * np.clip(depth, 0, 1))) + 0.8 * NOISE(p, 0.05)
            thick = 0.0085 + 0.0024 * fold
            inside = [thick - self.over(p), self.skin(p) + 0.004, low, p[:, 2] - 0.02, depth + 0.012]
            return -_least(np.stack(inside), 0.004)

        front = np.array((0, self.collar - 0.006, 0.031 + deep + 0.010))
        knot = melt(0.004, ball(front, (0.015, 0.012, 0.011)), limb([front, front + (0.030, -0.034, 0.012)], [0.006, 0.0095]))
        knot = melt(0.004, knot, limb([front, front + (-0.024, -0.040, 0.012)], [0.006, 0.0095]))
        return rough(melt(0.006, roll, bib, knot), lambda p: 0.0012 * NOISE.rough(p, 0.02, 2))

    def band_on(self, inside, thick: float):
        """A strip of leather where `inside(p)` is more than nothing."""
        return lambda p: -_least(np.stack([thick - self.over(p), self.over(p) + 0.004, inside(p)]), 0.002)

    def straps(self):
        def inside(p):
            low = p[:, 1] - (self.collar - 0.43 * self.size)
            neck = np.hypot(p[:, 0] / (self.neck + 0.012), (p[:, 2] - 0.03) / 0.078) - 1
            off = np.where(p[:, 1] > self.collar - 0.03, neck * 0.08, 1.0)
            return np.minimum(np.minimum(0.0165 - abs(abs(p[:, 0]) - 0.104 * self.size), low), off)

        return self.band_on(inside, 0.0085 if self.is_near else 0.0120)

    def belt(self):
        middle = self.collar - 0.415 * self.size

        def inside(p):
            return np.minimum(0.021 - abs(p[:, 1] - middle), 0.26 * self.size - abs(p[:, 0]))

        spot = onto(self.cloth, [(0, middle, 0.29)], (0, 0, -1))[0] + (0, 0, 0.012)
        return spot, self.band_on(inside, 0.0115), hoop(spot, 0.026, (0.004, 0.003), squash=1.0)

    def weave(self, points, mesh):
        """The uv of each corner: along the stripes and down across them, in metres
        (alien_ink.gdshaderinc weaves the pattern there). Each triangle is of one half."""
        middles = points[mesh["tris"]].mean(axis=1)
        p = points[mesh["tris"]].reshape(-1, 3)
        side = np.repeat(np.where(self.top(middles), -1, 1), 3)
        down = np.where(side < 0, self.down(p, -1, STRIPE), self.down(p, 1, STRIPE)) + 0.004
        along = side * p[:, 0] * -np.cos(STRIPE) + (self.collar - p[:, 1]) * np.sin(STRIPE) + 0.9 * p[:, 2]
        return np.stack([along, down], axis=1).reshape(-1, 3, 2)


def _least(parts: np.ndarray, by: float) -> np.ndarray:
    """The least of `parts` at each place, its corners rounded `by` metres."""
    out = parts[0]
    for other in parts[1:]:
        h = np.maximum(by - abs(out - other), 0) / by
        out = np.minimum(out, other) - h * h * by * 0.25
    return out


def _dressed(sex: str, is_near: bool) -> Figure:
    dress = Dress(sex, is_near)
    figure = Figure(f"kindred_{sex}", dress.host.joints())
    figure.host = dress.host

    def counts(near: int, hall: int = 0, far: int = 0) -> tuple:
        return (near, 0, 0) if is_near else (0, hall, far)

    def bones(points):
        return dress.host.tie(points).follow(dress.host.bones)

    def solid(name, form, step, many, at=None, **more):
        """`at`: the middle of something small."""
        low, high = (dress.low, dress.high) if at is None else (at - 0.03, at + 0.03)
        figure.solid(name, form, low, high, step, many, bones, extra=True, **more)

    figure.add("host", {"points": dress.host.points, "tris": dress.host.tris}, (0, 0, 0), bones)
    shawl = melt(0.0, dress.half(-1), dress.half(1))
    solid("weave_shawl", shawl, dress.step, counts(26000, 3400, 600), uv=dress.weave)
    solid("wool_collar", dress.wool(shawl), dress.step * 0.8, counts(18000, 1600, 260))
    solid("kerchief_neck", dress.kerchief(), dress.step * 0.8, counts(11000, 1000, 200))
    solid("leather_straps", dress.straps(), 0.0016 if is_near else 0.0039, counts(6000, 700, 160))
    at, ring, amber = dress.pin(shawl)
    solid("metal_pin", ring, 0.0007, counts(6000, 400, 40), at=at)
    solid("amber_pin", amber, 0.0008, counts(3000, 200, 30), at=at)
    if not is_near:
        at, belt, buckle = dress.belt()
        solid("leather_belt", belt, 0.0039, counts(0, 800, 140))
        solid("metal_buckle", buckle, 0.002, counts(0, 300, 40), at=at)
    for level in ("_near",) if is_near else ("", "_far"):
        figure.ready[level] = {"hair_long": _long_hair(level)} if sex == "male" else {}
        if not is_near:
            figure.ready[level].update(_tunic(sex, level, dress))
    return figure


def _tunic(sex: str, level: str, dress: Dress) -> dict:
    """The staff's coat with a wider skirt, and trousers that are narrower under it, so that the
    legs stay inside when they stride. They stand in for the staff's own pieces."""
    coat = Host(f"person_{sex}{level}", "top_coat", False)
    legs = Host(f"person_{sex}{level}", "trousers", False)
    hem, waist = coat.points[:, 1].min(), dress.collar - 0.44 * dress.size
    joints = coat.joints()
    p = coat.points
    skirt = ease(waist, hem, p[:, 1]) * (abs(p[:, 0]) < 0.33 * dress.size)
    out = (p - (0, 0, joints["hips"][2] + 0.05)) * (1, 0, 1)
    coat.points = p + out / np.linalg.norm(out, axis=1, keepdims=True) * 0.040 * skirt[:, None]
    p = legs.points
    under = ease(hem - 0.03, hem + 0.10, p[:, 1])[:, None]
    leg, shin = joints["leg.L"], joints["shin.L"]
    along = np.clip((leg[1] - p[:, 1]) / (leg[1] - shin[1]), 0, 1)[:, None]
    axis = (leg + (shin - leg) * along) * np.stack([np.sign(p[:, 0]), 0 * along[:, 0], 0 * along[:, 0] + 1], axis=1)
    legs.points = p + (axis - p) * (1, 0, 1) * under * 0.30
    return {"top_coat": coat.piece(), "trousers": legs.piece()}


def _long_hair(level: str) -> dict:
    """The women's long hair on a man's head: only the Kindred's elders wear it so."""
    hair = Host(f"person_female{level}", "hair_long", False)
    hers, his = Host(f"person_female{level}", "head"), Host(f"person_male{level}", "head")
    size = np.ptp(his.points, axis=0) / np.ptp(hers.points, axis=0)
    points = (hair.points - hers.points.min(axis=0)) * size + his.points.min(axis=0)
    tie = his.tie(points)
    hair.points = points
    hair.pushed = {name: tie.follow(his.pushed[name]) for name in hair.pushed if name in his.pushed}
    return hair.piece()


def build() -> list:
    """Each sex's portrait clothes, and those of the whole body."""
    return [_dressed(sex, is_near) for sex in SEXES for is_near in (True, False)]
