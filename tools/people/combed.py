"""Combed hair for the portraits: sheets of hair that follow a few guide lines from the root to the
tip, grooved into clumps that taper off at their ends."""

import math

import numpy as np
from locks import CENTRE
from mathutils import Vector
from scipy.interpolate import CubicSpline

ALONG = 22  # rings from the root to the tip
CLUMP = 6  # points across one clump


class Comb:
    def __init__(self, skin, seed: int = 3):
        """`skin` is the BVH tree of the head."""
        self.skin = skin
        self.rng = np.random.default_rng(seed)

    def scalp(self, turn: float, rise: float, away: float = 0.0) -> np.ndarray:
        """The place on the head `turn` degrees from the front toward the person's left, and `rise`
        degrees up, seen from the skull's middle."""
        a, b = math.radians(turn), math.radians(rise)
        way = np.array([math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)])
        hit = self.skin.ray_cast(Vector(CENTRE + way * 4), Vector(-way))
        return np.array(hit[0]) + way * away

    def guide(self, places: list, away: float = 0.0) -> np.ndarray:
        """A line through `places`: (turn, rise) on the head, or (x, y, z) in the open."""
        fine = []
        for one, two in zip(places[:-1], places[1:]):
            if len(one) == 2 and len(two) == 2:
                fine += [one, middle(one, two)]
            else:
                fine.append(one)
        fine.append(places[-1])
        spots = [self.scalp(*place, away) if len(place) == 2 else np.array(place, float) for place in fine]
        return even(np.array(spots), ALONG)

    def sheet(self, guides: list, clumps: int, lift: float, groove: float = 0.045, **more) -> dict:
        """Hair through `guides`, side by side, `lift` over them. `more`: `round_it` joins the last
        guide to the first, `taper` is how pointed the tips are, `uneven` how much their lengths
        differ, `wave` how far they swing."""
        round_it, taper = more.get("round_it", False), more.get("taper", 0.7)
        lines = np.array([one if len(one) == ALONG else even(one, ALONG) for one in guides])
        places = np.linspace(0, 1, len(lines))
        across = CubicSpline(places, lines, axis=0, bc_type="natural")
        edges = np.cumsum(np.concatenate([[0], self.rng.uniform(0.65, 1.35, clumps)]))
        edges /= edges[-1]
        points, uvs = [], []
        ways = np.linspace(0, 1, ALONG)
        for c in range(clumps):
            low, high = edges[c], edges[c + 1]
            reach = 1.0 - more.get("uneven", 0.08) * self.rng.uniform(0, 1)
            swing, high_up = self.rng.uniform(0, math.tau), self.rng.uniform(0.75, 1.2)
            for k in range(CLUMP):
                s = k / (CLUMP - 1) * 2 - 1
                narrow = 1.0 - taper * smooth(0.72, 1.0, ways)
                place = (low + high) / 2 + s * (high - low) / 2 * 1.04 * narrow
                along = CubicSpline(ways, np.array([across(np.clip(p, 0, 1))[i] for i, p in enumerate(place)]))
                line = along(ways * reach)
                way = np.gradient(line, axis=0)
                out = _outward(line)
                side = np.cross(way, out)
                side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-6)
                rim = 1.0 if round_it else min(1.0, 5 * min(np.mean(place), 1 - np.mean(place)) + 0.35)
                high_here = lift * rim * smooth(-0.35, 0.25, ways) * (1 - 0.55 * smooth(0.75, 1.0, ways))
                dome = groove * high_up * (math.sqrt(max(0.0, 1 - 0.96 * s * s)) - 0.4)
                wave = more.get("wave", 0.0) * np.sin(ways * 6 + swing * 0.2) * smooth(0.35, 0.7, ways)
                points.append(line + out * (high_here + dome * smooth(-0.1, 0.25, ways))[:, None] + side * wave[:, None])
                uvs.append(np.stack([np.full(ALONG, (low + high) / 2 * 1.4 + s * 0.02), ways], axis=1))
        tris = []
        for c in range(clumps):
            for k in range(CLUMP - 1):
                a, b = (c * CLUMP + k) * ALONG, (c * CLUMP + k + 1) * ALONG
                for i in range(ALONG - 1):
                    tris += [(a + i, b + i, b + i + 1), (a + i, b + i + 1, a + i + 1)]
        points, uvs = np.concatenate(points), np.concatenate(uvs)
        tris = np.array(tris).reshape(clumps, -1, 3)
        for c in range(clumps):
            a, b, d = (points[tris[c, :, k]] for k in range(3))
            if (np.cross(b - a, d - a) * _outward(a)).sum() < 0:
                tris[c] = tris[c, :, ::-1]
        tris = tris.reshape(-1, 3)
        return {"points": points, "tris": tris, "uv": uvs[tris]}

    def parted(self, part: float, ends: str) -> list:
        """The guides of both sides of a parting at x `part`: the person's right, then left. `ends`
        is "short", "neck" or "long"."""
        tops = [(part, z) for z in (1.16, 0.85, 0.45, 0.05, -0.25)]
        roots = []
        for x, z in tops:
            hit = self.skin.ray_cast(Vector((x, 12.0, z)), Vector((0, -1, 0)))
            way = np.array(hit[0]) - CENTRE
            flat = math.hypot(way[0], way[2])
            roots.append((math.degrees(math.atan2(way[0], way[2])), math.degrees(math.atan2(way[1], flat))))
        sides = []
        for sign in (-1, 1):
            made = []
            for i, (turn, rise) in enumerate(roots):
                made.append(self._fall(i, sign, turn, rise, ends))
            sides.append(made)
        if ends == "short":
            sides.append(self._behind())
        return sides

    def _behind(self) -> list:
        """The guides of short hair that falls from the crown over the back of the head."""
        turns = (108, 126, 145, 163, 180, -163, -145, -126, -108)
        falls = [[(turn, 66), (turn, 38), (turn, 8), (turn, -36 + abs(180 - abs(turn)) / 9)] for turn in turns]
        return [self.guide(fall) for fall in falls]

    def _fall(self, i: int, sign: int, turn: float, rise: float, ends: str) -> np.ndarray:
        """Guide `i` of 5, from the front to the back, falling to the side `sign`."""
        crossing = sign * turn < 0  # the fringe goes over the forehead to the far side
        over = [(30, 16), (54, 24), (82, 32), (112, 34), (150, 30)][i]
        temple = [(50, -5), (66, 0), (88, 4), (118, 0), (155, -4)][i]
        if i == 0 and ends != "short":
            over, temple = (22, 13), (45, 1)
        if ends == "short":
            low = [(65, -17), (77, -19), (95, -15), (128, -34), (176, -40)][i]
        else:
            low = [(64, -10), (76, -18), (95, -22), (125, -30), (172, -34)][i]
        path = [(turn, rise)]
        if crossing and i == 0 and ends == "short":
            path += [(-sign * 2, 11), (sign * 18, 3), (sign * 36, -5), (sign * 54, -12), (sign * 66, -19)]
            return self.guide(path)
        path += [(sign * over[0], over[1]), (sign * temple[0], temple[1]), (sign * low[0], low[1])]
        if ends == "short":
            return self.guide(path)
        path.pop()
        x, z = [(0.66, 0.98), (0.84, 0.86), (0.95, 0.5), (0.8, -0.1), (0.25, -0.6)][i]
        path.append((sign * (0.78, 0.86, 0.94, 0.86, 0.25)[i], 7.2, (0.98, 0.86, 0.45, -0.1, -0.62)[i]))
        path.append((sign * x, 6.7, z))
        if ends == "long":
            path.append((sign * x * 1.05, 6.1, z * 0.96 + 0.12))
            path.append((sign * x * 0.98, 5.25, z * 0.8 + 0.3))
        return self.guide(path)

    def gathered(self, hairline: list, tie: np.ndarray) -> list:
        """Guides from all round the hairline, (turn, rise), to the place `tie` at the back."""
        way = tie - CENTRE
        at = (math.degrees(math.atan2(way[0], way[2])), math.degrees(math.atan2(way[1], math.hypot(way[0], way[2]))))
        out = []
        for turn, rise in hairline:
            start = self.scalp(turn, rise) - CENTRE
            end = self.scalp(*at) - CENTRE
            spots = []
            for t in np.linspace(0, 1, 9):
                mix = start * (1 - t) + end * t + np.array([0, 0.25, 0]) * math.sin(t * math.pi) * (1 if rise > -5 else 0)
                mix /= np.linalg.norm(mix)
                hit = self.skin.ray_cast(Vector(CENTRE + mix * 4), Vector(-mix))
                spots.append(np.array(hit[0]))
            out.append(even(np.array(spots), ALONG))
        return out


def middle(one: tuple, two: tuple) -> tuple:
    """The (turn, rise) halfway between two, the short way over the head."""
    way = np.zeros(3)
    for turn, rise in (one, two):
        a, b = math.radians(turn), math.radians(rise)
        way += (math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b))
    return math.degrees(math.atan2(way[0], way[2])), math.degrees(math.atan2(way[1], math.hypot(way[0], way[2])))


def smooth(low: float, high: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def even(spots: np.ndarray, count: int) -> np.ndarray:
    """`count` places evenly along the smooth line through `spots`."""
    far = np.concatenate([[0], np.cumsum(np.maximum(np.linalg.norm(np.diff(spots, axis=0), axis=1), 1e-4))])
    return CubicSpline(far / far[-1], spots)(np.linspace(0, 1, count))


def _outward(line: np.ndarray) -> np.ndarray:
    """The way out of the head at each place, level under the ears."""
    way = line - CENTRE
    way[:, 1] = np.where(way[:, 1] < 0, way[:, 1] * 0.15, way[:, 1])
    return way / np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
