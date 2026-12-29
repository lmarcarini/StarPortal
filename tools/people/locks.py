"""Locks and curls: hair as a few hundred chunky shapes over a cap, so that a style keeps the
uneven outline it has in the drawn portraits (src/ui/portrait/portrait_hair_style.gd)."""

import math

import numpy as np
from mathutils import Vector
from scipy.interpolate import CubicSpline

CENTRE = np.array([0.0, 7.7, 0.3])
# Where a hanging lock's side of the head is, by height.
RINGS = np.array([0.0, 0.3, 0.7, 1.0])
WIDTHS = np.array([0.6, 1.0, 0.9, 0.15])
LIFTS = np.array([0.35, 1.0, 0.95, 0.7])


def sphere(count: int) -> np.ndarray:
    """`count` ways spread evenly over a ball."""
    k = np.arange(count) + 0.5
    up = 1 - 2 * k / count
    turn = math.pi * (1 + math.sqrt(5)) * k
    flat = np.sqrt(1 - up**2)
    return np.stack([np.cos(turn) * flat, up, np.sin(turn) * flat], axis=1)


class Locks:
    """Grows locks on a head's skin."""

    def __init__(self, skin, fine: bool = False, seed: int = 5):
        """`skin` is the BVH tree of the head; `fine` locks are for portraits."""
        self.fine = fine
        self.skin = skin
        self.rng = np.random.default_rng(seed)

    def roots(self, count: int, height) -> list:
        """About `count` places on the scalp where `height(point)` is over 0, and how far."""
        out = []
        for way in sphere(count * 2):
            hit = self.skin.ray_cast(Vector(CENTRE + way * 4), Vector(-way))
            if hit[0] is None:
                continue
            at = np.array(hit[0])
            over = float(height(at[None])[0])
            if over > 0.03:
                out.append((at, over))
        return out

    def _out(self, at: np.ndarray, away: float) -> tuple:
        """The place `away` over the skin nearest to `at`, and the way out of it there."""
        hit = self.skin.find_nearest(Vector(at))
        spot, facing = np.array(hit[0]), np.array(hit[1])
        if facing @ (spot - CENTRE) < 0:
            facing = -facing
        blend = facing + (spot - CENTRE) / np.linalg.norm(spot - CENTRE)
        facing = blend / np.linalg.norm(blend)
        return spot + facing * away, facing

    def path(self, root: np.ndarray, flow, length: float, thick: float, tip: float, height) -> tuple:
        """The middle of a lock from `root`, following `flow(point)` close to the skin; `tip` lifts
        its end off the head."""
        steps = 8
        at, spots, ups = root, [], []
        for k in range(steps + 1):
            t = k / steps
            away = thick * float(np.interp(t, RINGS, LIFTS)) + tip * max(0.0, t - 0.45) ** 1.5
            spot, facing = self._out(at, away)
            spots.append(spot)
            ups.append(facing)
            way = flow(at)
            way = way - facing * (way @ facing)
            if at[2] > 0.5 and height(at[None])[0] < 0.0:
                way = way * 0.0  # the fringe ends at the hairline
            at = self._out(at + way / max(np.linalg.norm(way), 0.05) * length / steps, 0.0)[0]
        keep = [0, 3, 6, 8]
        return np.array(spots)[keep], np.array(ups)[keep]

    def laid(self, places: list, away: float) -> tuple:
        """`places` put `away` over the skin nearest to them, and the ways out of it."""
        pairs = [self._out(place, away) for place in places]
        return np.array([p[0] for p in pairs]), np.array([p[1] for p in pairs])

    def blade(self, spots: np.ndarray, ups: np.ndarray, wide: float, deep: float, blunt=0.0) -> dict:
        """A lock along `spots`: rounded across and, where `fine`, along."""
        if self.fine:
            ways, places = np.linspace(0, len(spots) - 1, len(spots) * 2 - 1), np.arange(len(spots))
            spots, ups = CubicSpline(places, spots)(ways), CubicSpline(places, ups)(ways)
        arc = np.linspace(-1.25, 1.25, 5 if self.fine else 3)
        points, uvs, tris = [], [], []
        start = self.rng.uniform(0, 1)
        rings, across_count = len(spots), len(arc)
        for i in range(rings):
            way = spots[min(i + 1, rings - 1)] - spots[max(i - 1, 0)]
            across = np.cross(way, ups[i])
            across /= max(np.linalg.norm(across), 1e-6)
            t = i / (rings - 1)
            half = wide * 0.5 * float(np.interp(t, RINGS, np.maximum(WIDTHS, blunt)))
            for turn in arc:
                up = 1.4 * math.cos(turn) - 0.4
                points.append(spots[i] + across * math.sin(turn) * half + ups[i] * up * deep)
                uvs.append((start + math.sin(turn) * 0.03, t * 0.75))
            if i:
                a = (i - 1) * across_count
                for k in range(across_count - 1):
                    b = a + k + across_count
                    tris += [(a + k, a + k + 1, b + 1), (a + k, b + 1, b)]
        points, tris = np.array(points), np.array(tris)
        middle = tris[across_count // 2 - 1 if not self.fine else 4]
        normal = np.cross(points[middle[1]] - points[middle[0]], points[middle[2]] - points[middle[0]])
        if normal @ ups[0] < 0:
            tris = tris[:, ::-1]
        return {"points": points, "tris": tris, "uv": np.array(uvs)[tris]}

    def cover(self, count: int, height, flow, shape: dict) -> list:
        """Locks all over the scalp. `shape`: length, wide, thick(point), tip and loose."""
        out = []
        for root, _over in self.roots(count, height):
            loose = shape.get("loose", 0.0)
            some = lambda much: 1 + self.rng.uniform(-much, much)
            lean = self.rng.normal(size=3) * loose
            spots, ups = self.path(
                root,
                lambda at, lean=lean: flow(at) + lean,
                shape["length"] * some(0.3),
                shape["thick"](root) * some(0.12 + loose * 0.3),
                shape.get("tip", 0.0) * max(0.2, some(0.7)) * shape.get("tips", lambda p: 1.0)(root),
                height,
            )
            out.append(self.blade(spots, ups, shape["wide"] * some(0.25), 0.055, shape.get("blunt", 0.0)))
        return out

    def hanging(self, count: int, low: float, out_by: float) -> list:
        """Long locks from the parting past the ears to about `low`, leaving the face free."""
        out = []
        for k in range(count):
            t = (k + 0.5) / count
            turn = 0.9 + (math.tau - 1.8) * t  # round the head from one temple to the other
            wide = 0.86 + out_by
            deep = 0.98 + out_by * 0.6
            end = low + self.rng.uniform(-0.25, 0.3)
            wave = self.rng.uniform(0, math.tau)
            spots, ups = [], []
            for y in np.linspace(8.05, end, 8):
                s = (8.05 - y) / (8.05 - low)
                swell = 1 + 0.1 * s + 0.02 * math.sin(s * 7 + wave)
                front = 0.35 * max(0.0, s - 0.45) * max(0.0, math.cos(turn) + 0.3)
                top = 0.8 + 0.2 * math.sin(min(1.0, s * 2.2) * math.pi / 2)
                x = math.sin(turn) * wide * swell * top
                spots.append(np.array([x, y, 0.3 + math.cos(turn) * deep * swell * top + front]))
                ups.append(np.array([math.sin(turn), 0.1, math.cos(turn)]))
            out.append(self.blade(np.array(spots), np.array(ups), math.tau / count * 2.2, 0.06, 0.6))
        return out

    def curls(self, spots: list, radius: float, round_ones: bool) -> list:
        """Balls of hair at `spots`."""
        out = []
        corners, faces = _ball() if round_ones else _gem()
        for at in spots:
            size = radius * self.rng.uniform(0.78, 1.15)
            turned = corners @ _any_turn(self.rng)
            uv = np.stack([turned[:, 0] * 0.1 + self.rng.uniform(0, 1), turned[:, 1] * 0.3], axis=1)
            out.append({"points": at + turned * size, "tris": faces, "uv": uv[faces]})
        return out

    def curl_spots(self, count: int, height, away: float) -> list:
        return [self._out(at, away * self.rng.uniform(0.7, 1.1))[0] for at, _ in self.roots(count, height)]

    def curls_beside(self, count: int) -> list:
        """Places of the curls that stand off beside and behind the neck."""
        out = []
        for k in range(count):
            y = self.rng.uniform(6.15, 7.9)
            side = -1 if k % 2 else 1
            reach = 0.86 + 0.24 * _swell(y) + self.rng.uniform(-0.12, 0.04)
            out.append(np.array([side * reach, y, self.rng.uniform(-0.15, 0.5)]))
        for _k in range(count // 2):
            x = self.rng.uniform(-0.85, 0.85)
            out.append(np.array([x, self.rng.uniform(6.2, 7.6), -0.6 + 0.25 * x * x]))
        return out


def _swell(y: float) -> float:
    return math.sin(np.clip((8.1 - y) / 2.1, 0, 1) * math.pi) ** 0.6


def _any_turn(rng) -> np.ndarray:
    q, _r = np.linalg.qr(rng.normal(size=(3, 3)))
    return q if np.linalg.det(q) > 0 else -q


def _gem() -> tuple:
    """Eight faces, for a ball seen from afar."""
    p = [(1, 0, 0), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0, -1, 0), (0, 0, -1)]
    f = [(0, 1, 2), (1, 3, 2), (3, 4, 2), (4, 0, 2), (1, 0, 5), (3, 1, 5), (4, 3, 5), (0, 4, 5)]
    return np.array(p, float) * 1.15, np.array(f)


def _ball() -> tuple:
    g = (1 + math.sqrt(5)) / 2
    p = [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g)]
    p += [(g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2)]
    f += [(10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5)]
    f += [(2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    points = [np.array(one, float) / math.hypot(1, g) for one in p]
    halves, faces = {}, []

    def half(a: int, b: int) -> int:
        key = (min(a, b), max(a, b))
        if key not in halves:
            halves[key] = len(points)
            spot = points[a] + points[b]
            points.append(spot / np.linalg.norm(spot))
        return halves[key]

    for a, b, c in f:
        ab, bc, ca = half(a, b), half(b, c), half(c, a)
        faces += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
    return np.array(points), np.array(faces)
