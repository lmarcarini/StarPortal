"""Hairstyles, facial hair, brows and accessories, all fitted to the base mesh's head."""

import math

import numpy as np
from combed import Comb
from locks import Locks
from mathutils import Vector
from scipy.interpolate import CubicSpline, PchipInterpolator
from shapes import clip, normals, thin, tree

# The hairline: its height by the angle round the head (0 at the forehead, pi at the nape).
LINE = [(0, 7.98), (0.4, 7.98), (0.75, 7.8), (0.98, 7.55), (1.12, 7.15), (1.45, 7.1), (1.62, 7.42)]
LINE += [(1.95, 7.3), (2.2, 6.95), (2.6, 6.75), (3.15, 6.7)]
BACK = [(0, 8.32), (0.35, 8.4), (0.75, 8.42), (1.0, 8.0), (1.2, 7.4), (1.45, 7.1), (1.62, 7.42)]
BACK += [(1.95, 7.3), (2.2, 6.95), (2.6, 6.75), (3.15, 6.7)]
CROWN = [(0, 8.6), (0.8, 8.5), (1.1, 7.75), (1.3, 7.35), (1.62, 7.45), (1.95, 7.6)]
CROWN += [(2.6, 7.75), (3.15, 7.8)]

# Messy hair's spikes: across and along the head, how far each leans aside, and its length.
SPIKES = [(-0.55, 0.75, -0.75, 0.42), (-0.3, 0.95, -0.35, 0.5), (-0.02, 1.0, -0.12, 0.58), (0.24, 0.95, 0.2, 0.7)]
SPIKES += [(0.5, 0.8, 0.6, 0.48), (-0.42, 0.45, -0.55, 0.55), (-0.1, 0.55, -0.15, 0.66), (0.2, 0.5, 0.25, 0.74)]
SPIKES += [(0.52, 0.4, 0.8, 0.5), (-0.3, 0.05, -0.45, 0.5), (0.05, 0.05, 0.05, 0.55), (0.38, 0.05, 0.5, 0.52)]


def _angle(p: np.ndarray) -> np.ndarray:
    return np.arctan2(abs(p[..., 0]), p[..., 2] - 0.5)


def _above(p: np.ndarray, line: list) -> np.ndarray:
    xs, ys = zip(*line)
    return p[..., 1] - np.interp(_angle(p), xs, ys)


def _step(low: float, high: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def _sweep(p: np.ndarray, part: float, much: float) -> np.ndarray:
    """A fringe falls lower the farther from the parting at x `part`, in front only."""
    away = p[..., 0] - part
    front = _step(0.5, 1.1, p[..., 2])
    return much * np.clip(abs(away) / 0.9, 0, 1) * np.where(away < 0, 1.0, 0.6) * front


def _parted(part: float):
    """Hair falling to both sides of a parting."""

    def flow(at: np.ndarray) -> np.ndarray:
        side = np.tanh((at[0] - part) * 6)
        return np.array([side, -0.35, 0.55 if at[2] > 0.5 else -0.5])

    return flow


def _upward(at: np.ndarray) -> np.ndarray:
    """Hair standing up and out."""
    return np.array([at[0] * 0.5, 0.5 if at[1] > 7.7 else -0.8, 0.9 if at[1] > 7.7 else -0.3])


def _backward(at: np.ndarray) -> np.ndarray:
    """Hair combed to the back of the crown."""
    return np.array([-at[0] * 0.25, 0.3 * (7.8 - at[1]), -1.0])


class Barber:
    def __init__(self, points: np.ndarray, head: np.ndarray, detail: float = 1.0):
        """`head` is the triangles of the head's skin; `detail` as for garments.Maker."""
        self.detail = detail
        self.points = points
        self.head = head
        self.facing = normals(points, head)
        self.skin = tree(points, head)
        self.locks = Locks(self.skin, detail > 1)

    def _is_ear(self, m: np.ndarray) -> np.ndarray:
        near = (m[:, 2] > 0.28) & (m[:, 2] < 0.68) & (m[:, 1] > 6.75) & (m[:, 1] < 7.42)
        return near & (abs(m[:, 0]) > 0.735)

    def cap(self, thick, line, count: int, solid: float) -> dict:
        """Hair over everywhere `line(points)` is over 0, as thick as `thick(points, line)`; its edge
        frays, and clipped sides (`solid` under 1) let the skin through."""
        middle = self.points[self.head].mean(axis=1)
        tris = self.head[~self._is_ear(middle)]
        height = line(self.points) + 0.1
        away = 0.004 + thick(self.points, height) * _step(-0.02, 0.25, height)
        moved = self.points + self.facing * away[:, None]
        points, left = clip(moved, tris, height)
        points, left = thin(points, left, int(count * self.detail))
        made = self._piece(points, left)
        made["edge"] = np.clip((line(points) + 0.1) / 0.2, 0.0, 1.0)
        made["solid"] = 1.0 - (1.0 - solid) * _step(8.25, 7.5, points[:, 1])
        return made

    def _piece(self, points: np.ndarray, tris: np.ndarray) -> dict:
        return {"points": points, "tris": tris, "host": self.head}

    def styles(self) -> dict:
        """The styles of the drawn portraits (PortraitHairStyle), 1 pixel there being 0.05 here."""
        top = lambda p: _step(7.75, 8.35, p[..., 1])
        depth = lambda side, high: lambda p: side + (high - side) * top(p)
        lock = lambda p: np.sin(p[:, 0] * 14 + p[:, 2] * 5) * np.sin(p[:, 2] * 11 + p[:, 1] * 6)
        flat = lambda high: lambda p, h: np.full(len(p), high)
        fringe = lambda p: _above(p, LINE) + _sweep(p, 0.42, 0.24)
        ragged = lambda p: _above(p, LINE) + _sweep(p, 0.15, 0.12) + 0.05 * np.sin(p[:, 0] * 19)
        plain = lambda p: _above(p, LINE)
        back = lambda p: _above(p, BACK)
        long_line = lambda p: _above(p, LINE) + _sweep(p, 0.2, 0.3)
        side = {"length": 1.25, "wide": 0.3, "thick": depth(0.09, 0.22), "tip": 0.03, "loose": 0.07}
        spikes = {"length": 0.85, "wide": 0.4, "thick": depth(0.11, 0.3), "tip": 0.2, "loose": 0.12}
        # Far away the cap alone has to stand up; nearer the spikes do.
        ridge = lambda p: np.exp(-(((p[..., 0] - 0.12) / 0.42) ** 2)) * (0.3 if self.detail < 0.5 else 0.06)
        tuft = lambda p: 0.1 + (0.13 + ridge(p)) * top(p)
        messy = {**spikes, "thick": tuft, "blunt": 0.25, "tips": lambda p: 0.3 * float(top(p))}
        thin_back = {"length": 0.55, "wide": 0.2, "thick": depth(0.06, 0.12), "tip": 0.02, "loose": 0.03}
        sleek = {"length": 1.5, "wide": 0.2, "thick": depth(0.05, 0.13), "loose": 0.02}
        over = {"length": 1.4, "wide": 0.28, "thick": depth(0.13, 0.19), "loose": 0.06}
        crop = {"length": 0.8, "wide": 0.25, "thick": depth(0.05, 0.17), "tip": 0.03, "loose": 0.09}
        swept = lambda p: _above(p, LINE) + _sweep(p, 0.42, 0.14)
        rough = {
            "crop": self.join(self._grown(swept, 80, _parted(0.42), crop), self.wisps()),
            "wisps": self.wisps(),
            "military": self.cap(lambda p, h: 0.03 + 0.09 * top(p) + 0.015 * lock(p), plain, 420, 0.62),
            "buzz": self.cap(flat(0.03), plain, 380, 0.45),
            "side": self._grown(fringe, 90, _parted(0.42), side),
            "messy": self.join(self._grown(ragged, 62, _upward, messy), *self._spikes()),
            "curly": self._curly(plain),
            "curls": self.join(self._curly(plain), self._balls(self.locks.curls_beside(self._curl_count(110)), 0.22 if self.detail > 1 else 0.17)),
            "receding": self._grown(back, 75, _parted(0.0), thin_back),
            "bald": self.cap(flat(0.02), lambda p: _above(p, CROWN), 300, 0.35),
            "long": self.join(self._grown(long_line, 70, _parted(0.2), over), self._hanging()),
            "ponytail": self.join(self._grown(plain, 75, _backward, sleek), self.tail()),
            "bun": self.join(self._grown(plain, 75, _backward, sleek), self.ball((0.16, 8.62, -0.12), 0.36)),
        }
        return {**rough, **self._combed(plain, back)} if self.locks.fine else rough

    def _combed(self, plain, back) -> dict:
        """The straight styles for portraits, as sheets of combed hair (combed.py) over a thin cap."""
        comb = Comb(self.skin)
        under = self.cap(lambda p, h: np.full(len(p), 0.045), plain, 420, 1.0)
        # Where the hair parts it leaves the brow bare, and its sheets are the hairline.
        bare = lambda x: lambda p: plain(p) - 0.32 * np.exp(-(((p[:, 0] - x) / 0.42) ** 4)) * (p[:, 2] > 0.9)
        parts = {x: self.cap(lambda p, h: np.full(len(p), 0.045), bare(x), 420, 1.0) for x in (0.14, 0.42)}
        sheets = lambda made, *looks: [self._lock(comb.sheet(one, *looks[0], **looks[1])) for one in made]
        short = {"uneven": 0.1, "taper": 0.75}
        side = sheets(comb.parted(0.42, "short"), (15, 0.17, 0.05), short)
        crop = sheets(comb.parted(0.36, "short"), (13, 0.15, 0.055), {"uneven": 0.16, "taper": 0.85})
        falls = comb.parted(0.14, "long")
        long = sheets(falls, (9, 0.17, 0.07), {"uneven": 0.05, "taper": 0.6, "wave": 0.02})

        line = [(0, 15), (20, 17), (40, 12), (57, 2), (70, -14), (88, -12), (108, -30), (140, -42), (180, -46)]
        line = [(-turn, rise) for turn, rise in line[:0:-1]] + line
        tied = lambda at: sheets([comb.gathered(line, np.array(at))], (30, 0.1, 0.035), {"round_it": True, "taper": 0.2, "uneven": 0.0})
        high = [(0, 44), (24, 40), (44, 24), (60, 2), (72, -16), (90, -12), (108, -30), (140, -42), (180, -46)]
        high = [(-turn, rise) for turn, rise in high[:0:-1]] + high
        swept = sheets([comb.gathered(high, np.array((0.0, 7.45, -0.8)))], (26, 0.1, 0.045), {"round_it": True, "taper": 0.3})
        thin_back = self.cap(lambda p, h: np.full(len(p), 0.04), back, 420, 1.0)
        return {
            "side": self.join(parts[0.42], *side),
            "receding": self.join(thin_back, *swept),
            "crop": self.join(parts[0.42], *crop, self.wisps()),
            "long": self.join(parts[0.14], self.curtain(), *long),
            "messy": self.join(parts[0.42], *crop, *self._spikes()),
            "ponytail": self.join(under, *tied((0.1, 8.1, -0.5)), self.tail()),
            "bun": self.join(under, *tied((0.1, 8.5, -0.2)), self.ball((0.12, 8.72, -0.16), 0.34)),
        }

    def _count(self, count: int) -> int:
        """Fewer, never more than twice as many, at other levels of detail."""
        return int(count * min(1.6, self.detail))

    def _spikes(self) -> list:
        """The clumps that stand up on the crown of messy hair: across, along, lean and length."""
        if self.detail < 0.5:
            return []
        if self.locks.fine:
            return self._petals()
        made = []
        for x, z, lean, tall in SPIKES:
            hit = self.skin.ray_cast(Vector((x, 12.0, z)), Vector((0, -1, 0)))
            root = np.array(hit[0])
            way = np.array([lean, 1.0, 0.28 - 0.35 * (0.9 - z)])
            way /= np.linalg.norm(way)
            bend = np.array([0.25 * np.sign(lean), 0.0, 0.12])
            tall *= 0.6
            path = [root + way * tall * t + bend * tall * t * t for t in (-0.1, 0.35, 0.7, 1.0)]
            made.append(self._lock_tube(path, [0.33, 0.33, 0.27, 0.13]))
        return made

    def _petals(self) -> list:
        """The same for portraits: pointed clumps that curl up off the crown."""
        made = []
        for x, z, lean, tall in SPIKES[:4] + SPIKES[5:8]:
            hit = self.skin.ray_cast(Vector((x, 12.0, z - 0.35)), Vector((0, -1, 0)))
            way = np.array([lean * 0.8, 1.0, 0.1])
            way /= np.linalg.norm(way)
            curl = np.array([0.3 * np.sign(lean), -0.12, 0.2])
            ways = np.linspace(-0.12, 1.0, 9)
            path = [np.array(hit[0]) + (way * t + curl * t * t) * tall * 0.72 for t in ways]
            radii = 0.2 * np.sqrt(np.clip(1.0 - ways, 0, 1)) * (0.75 + 0.7 * np.clip(ways, 0, 1)) + 0.012
            piece = self.tube(path, list(radii), 12, 0.7)
            turn = np.arange(len(piece["points"])) % 12 / 12
            piece["uv"] = np.stack([x + turn * 0.4, np.arange(len(turn)) // 12 / 9], 1)[piece["tris"]]
            made.append(piece)
        return made

    def _lock_tube(self, path: list, radii: list) -> dict:
        made = self.tube(path, radii, 9 if self.locks.fine else 5, 0.75)
        start = path[0][0]
        made["uv"] = np.stack([(made["points"][:, 0] - start) * 0.12 + start, made["points"][:, 1] * 0.3], 1)[made["tris"]]
        return made

    def _curl_count(self, count: int) -> int:
        """Fewer, larger and plainer curls everywhere but in portraits."""
        return int(self._count(count) * (0.6 if self.detail > 1 else 0.65))

    def _grown(self, line, count: int, flow, shape: dict) -> dict:
        """A cap with locks over it; far away the cap alone, as thick as both."""
        thick, far = shape["thick"], self.detail < 0.5
        cap = self.cap(lambda p, h: thick(p) * (1.0 if far else 0.55), line, 420, 1.0)
        if far:
            return cap
        wide = shape["wide"] * (1.0 if self.detail > 1 else 1.25)
        grown = self.locks.cover(self._count(count), line, flow, {**shape, "wide": wide})
        return self.join(cap, *(self._lock(one) for one in grown))

    def _curly(self, line) -> dict:
        cap = self.cap(lambda p, h: np.full(len(p), 0.16), line, 380, 1.0)
        spots = self.locks.curl_spots(self._curl_count(130), lambda p: line(p) + 0.06, 0.2)
        return self.join(cap, self._balls(spots, 0.19 if self.detail > 1 else 0.15))

    def _balls(self, spots: list, radius: float) -> dict:
        size = radius * (1.0 if self.detail > 1 else (1.2 if self.detail > 0.5 else 1.5))
        return self.join(*(self._lock(one) for one in self.locks.curls(spots, size, self.detail > 1)))

    def _hanging(self) -> dict:
        count = 44 if self.detail > 1 else (22 if self.detail > 0.5 else 12)
        return self.join(self.curtain(), *(self._lock(one) for one in self.locks.hanging(count, 5.25, 0.17)))

    def _lock(self, made: dict) -> dict:
        return {**self._piece(made["points"], made["tris"]), "uv": made["uv"]}

    def join(self, *pieces: dict) -> dict:
        points, tris, uvs, edges, solid, start = [], [], [], [], [], 0
        for piece in pieces:
            count = len(piece["points"])
            points.append(piece["points"])
            tris.append(piece["tris"] + start)
            uvs.append(strand_uv(piece))
            edges.append(piece.get("edge", np.ones(count)))
            solid.append(piece.get("solid", np.ones(count)))
            start += count
        made = self._piece(np.concatenate(points), np.concatenate(tris))
        made.update(uv=np.concatenate(uvs), edge=np.concatenate(edges), solid=np.concatenate(solid))
        return made

    def tube(self, path: list, radii: list, sides: int = 8, flat: float = 1.0) -> dict:
        """A closed tube along `path`; `flat` squeezes it from the front."""
        path = np.array(path, float)
        points, tris = [], []
        for i, at in enumerate(path):
            way = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            way = way / np.linalg.norm(way)
            across = np.cross(way, (0, 0, 1.0) if abs(way[2]) < 0.9 else (0, 1.0, 0))
            across /= np.linalg.norm(across)
            other = np.cross(way, across)
            for k in range(sides):
                a = math.tau * k / sides
                points.append(at + radii[i] * (math.cos(a) * across + math.sin(a) * flat * other))
            if i:
                for k in range(sides):
                    a, b = (i - 1) * sides + k, (i - 1) * sides + (k + 1) % sides
                    tris += [(a, b, b + sides), (a, b + sides, a + sides)]
        for ring, turn in ((0, -1), (len(path) - 1, 1)):
            centre = len(points)
            points.append(path[ring])
            for k in range(sides):
                a, b = ring * sides + k, ring * sides + (k + 1) % sides
                tris.append((a, b, centre) if turn > 0 else (b, a, centre))
        return self._piece(np.array(points), outward(np.array(points), np.array(tris)))

    def wisps(self) -> dict:
        """Loose strands before the ears and at the nape, for a woman's short or tied hair."""
        made = []
        strands = [((0.7, 7.85, 0.95), (0.79, 7.45, 0.82), (0.8, 7.1, 0.8), (0.76, 6.84, 0.86), 0.13)]
        strands += [((0.6, 7.95, 1.1), (0.73, 7.62, 0.98), (0.77, 7.32, 0.92), (0.76, 7.08, 0.94), 0.09)]
        strands += [((0.5, 7.0, -0.35), (0.5, 6.75, -0.32), (0.47, 6.5, -0.25), (0.42, 6.28, -0.2), 0.16)]
        strands += [((0.2, 6.95, -0.55), (0.2, 6.7, -0.48), (0.17, 6.45, -0.38), (0.14, 6.25, -0.3), 0.18)]
        for *path, wide in strands:
            for side in (1, -1):
                spots, ups = self.locks.laid([np.array(p) * (side, 1, 1) for p in path], 0.06)
                made.append(self._lock(self.locks.blade(spots, ups, wide * 1.4, 0.035)))
        return self.join(*made)

    def tail(self) -> dict:
        path = [(0.1, 8.1, -0.5), (0.55, 8.2, -0.62), (0.98, 7.85, -0.5), (1.12, 7.2, -0.3)]
        path += [(1.08, 6.5, -0.15), (1.0, 5.9, -0.05), (0.98, 5.5, 0.0)]
        radii = [0.1, 0.17, 0.23, 0.25, 0.22, 0.14, 0.03]
        if self.detail > 1:
            places, fine = np.arange(7), np.linspace(0, 6, 31)
            path, radii = CubicSpline(places, path)(fine), PchipInterpolator(places, radii)(fine)
        sides = 36 if self.detail > 1 else 9
        made = self.tube(path, radii, sides)
        ring = np.arange(len(made["points"])) % sides
        if self.detail > 1:  # clumps along it
            count = len(path) * sides
            middle = np.repeat(np.array(path), sides, axis=0)
            swell = 1.0 + 0.1 * np.abs(np.sin(ring[:count] / sides * math.tau * 3.5))[:, None]
            made["points"][:count] = middle + (made["points"][:count] - middle) * swell
        made["uv"] = np.stack([ring * (0.45 / sides), np.arange(len(ring)) // sides * 0.02], 1)[made["tris"]]
        return made

    def ball(self, at: tuple, radius: float) -> dict:
        path = [(at[0], at[1] + radius * math.cos(a), at[2]) for a in np.linspace(0.15, 3.0, 6)]
        return self.tube(path, [radius * math.sin(a) for a in np.linspace(0.15, 3.0, 6)], 10)

    def curtain(self) -> dict:
        """Hair hanging from the crown to the shoulders, behind the ears' front."""
        angles = np.linspace(-math.pi + 1.42, math.pi - 1.42, 49 if self.locks.fine else 17)
        rows = np.linspace(7.75, 5.75, 7)
        outer, inner = [], []
        for i, y in enumerate(rows):
            t = i / (len(rows) - 1)
            for a in angles:
                wide = (0.84 if self.locks.fine else 0.93) + 0.06 * math.sin(t * math.pi) - 0.1 * t
                deep = 1.0 + 0.05 * math.sin(t * math.pi) - 0.04 * t
                wave = 0.02 * math.sin(a * 11)
                spot = np.array([math.sin(a) * (wide + wave), y, 0.45 - math.cos(a) * (deep + wave)])
                outer.append(spot)
                inner.append(spot * (0.86, 1, 0.86) + (0, 0.03, 0.063))
        n, m = len(angles), len(rows)
        tris = []
        for i in range(m - 1):
            for k in range(n - 1):
                a, b, c, d = i * n + k, i * n + k + 1, (i + 1) * n + k + 1, (i + 1) * n + k
                tris += [(a, c, b), (a, d, c)]
                e = n * m
                tris += [(a + e, b + e, c + e), (a + e, c + e, d + e)]
        e = n * m
        for i in range(m - 1):
            for k, turn in ((0, 1), (n - 1, -1)):
                a, d = i * n + k, (i + 1) * n + k
                quad = [(a, a + e, d + e), (a, d + e, d)]
                tris += quad if turn > 0 else [q[::-1] for q in quad]
        for k in range(n - 1):
            a, b = (m - 1) * n + k, (m - 1) * n + k + 1
            tris += [(a, a + e, b + e), (a, b + e, b)]
        return self._piece(np.array(outer + inner), np.array(tris))

    def ribbon(self, spine: list, widths: list, out: float) -> dict:
        """A strip laid on the face along `spine` (x, y), `widths` high and `out` thick."""
        points, tris = [], []
        for i, (x, y) in enumerate(spine):
            for side in (0.5, 0.0, -0.5):
                spot = self.on_face(x, y + side * widths[i])
                points.append(spot + np.array([0, 0, out if side == 0.0 else 0.004]))
            if i:
                a = (i - 1) * 3
                tris += [(a, a + 1, a + 4), (a, a + 4, a + 3)]
                tris += [(a + 1, a + 2, a + 5), (a + 1, a + 5, a + 4)]
        points, tris = np.array(points), np.array(tris)
        way = np.cross(points[tris[0][1]] - points[tris[0][0]], points[tris[0][2]] - points[tris[0][0]])
        made = self._piece(points, tris if way[2] > 0 else tris[:, ::-1])
        made["edge"] = np.tile([0.5, 1.0, 0.5], len(spine))  # frays
        return made

    def on_face(self, x: float, y: float) -> np.ndarray:
        hit = self.skin.ray_cast(Vector((x, y, 4.0)), Vector((0, 0, -1)))
        return np.array(hit[0]) if hit[0] is not None else np.array([x, y, 1.2])

    def pair(self, spine: list, widths: list, out: float) -> dict:
        if self.locks.fine:  # smooth along, with a round inner end
            ways = np.concatenate([[0.0, 0.08, 0.25], np.linspace(0.5, len(spine) - 1, 12)])
            spine = [tuple(spot) for spot in CubicSpline(np.arange(len(spine)), spine)(ways)]
            widths = np.interp(ways, np.arange(len(widths)), widths)
            widths[:3] *= (0.35, 0.65, 0.9)
        mirror = [(-x, y) for x, y in spine]
        return self.join(self.ribbon(spine, widths, out), self.ribbon(mirror, widths, out))

    def brows(self) -> dict:
        xs = [0.1, 0.2, 0.32, 0.44, 0.52]
        fine = [0.13, 0.22, 0.33, 0.45, 0.55]
        return {
            # A woman's: thinner, and arched toward the outer end.
            "fine_straight": self.pair(list(zip(fine, [7.532, 7.545, 7.555, 7.547, 7.505])), [0.053, 0.068, 0.06, 0.042, 0.014], 0.022),
            "fine_angled": self.pair(list(zip(fine, [7.528, 7.547, 7.562, 7.555, 7.51])), [0.053, 0.068, 0.06, 0.042, 0.014], 0.022),
            "fine_thick": self.pair(list(zip(fine, [7.532, 7.546, 7.555, 7.545, 7.5])), [0.06, 0.076, 0.068, 0.05, 0.02], 0.026),
            "straight": self.pair(list(zip(xs, [7.52, 7.535, 7.54, 7.53, 7.5])), [0.06, 0.076, 0.07, 0.053, 0.022], 0.03),
            "angled": self.pair(list(zip(xs, [7.51, 7.525, 7.54, 7.537, 7.5])), [0.06, 0.073, 0.068, 0.05, 0.02], 0.03),
            "thick": self.pair(list(zip(xs, [7.52, 7.54, 7.55, 7.54, 7.5])), [0.083, 0.097, 0.092, 0.073, 0.032], 0.04),
        }

    def beards(self) -> dict:
        lip = self.pair([(0.0, 6.79), (0.12, 6.78), (0.24, 6.71), (0.31, 6.6)], [0.1, 0.1, 0.09, 0.03], 0.06)
        lip["edge"] = np.tile([0.3, 1.0, 0.45], len(lip["points"]) // 3)

        def field(p: np.ndarray) -> np.ndarray:
            line = np.interp(_angle(p), [0, 0.35, 0.8, 1.2, 1.4], [6.5, 6.62, 6.72, 7.1, 7.2])
            mouth = np.hypot(p[:, 0] / 0.31, (p[:, 1] - 6.62) / 0.13) - 1.0
            under = np.maximum(p[:, 1] - 6.2, (p[:, 2] - 1.16) * 0.6)
            sides = np.interp(p[:, 1], [6.1, 6.35, 6.6], [0.6, 1.05, 1.45]) - _angle(p)
            out = np.minimum.reduce([line - p[:, 1], sides, under, p[:, 1] - 6.17])
            return np.where(p[:, 2] > 1.1, np.minimum(out, mouth), out)

        # The outermost part only frays (`edge`), so that the beard grows out of the skin.
        depth = field(self.points) + 0.05
        moved = self.points + self.facing * (0.004 + (0.11 + 0.07 * _step(6.6, 6.35, self.points[:, 1])) * _step(0.03, 0.25, depth))[:, None]
        # The chin's hair hangs a little, over its own frayed end under the jaw.
        chin = _step(6.55, 6.25, self.points[:, 1]) * _step(1.0, 1.25, self.points[:, 2])
        moved[:, 1] -= 0.16 * chin * _step(0.03, 0.25, depth)
        tris = self.head[~self._is_ear(self.points[self.head].mean(axis=1))]
        points, left = clip(moved, tris, depth)
        points, left = thin(points, left, int(420 * self.detail))
        beard = self._piece(points, left)
        beard["edge"] = np.clip((field(points) + 0.05) / 0.16, 0.0, 1.0)
        return {"moustache": lip, "beard": self.join(beard, lip)}

    def accessories(self) -> dict:
        rims = []
        around, sides = (33, 6) if self.locks.fine else (13, 3)
        for s in (-1, 1):
            ring = [
                (s * 0.32 + 0.215 * _boxy(math.cos(a)), 7.25 + 0.165 * _boxy(math.sin(a)), 1.6 - 0.02 * s * math.cos(a))
                for a in np.linspace(0, math.tau, around)
            ]
            rims.append(self.tube(ring, [0.024] * around, sides))
            rims.append(self.tube([(s * 0.52, 7.31, 1.55), (s * 0.77, 7.33, 1.0), (s * 0.8, 7.33, 0.5)], [0.018] * 3, 4))
        rims.append(self.tube([(-0.12, 7.31, 1.6), (0, 7.33, 1.63), (0.12, 7.31, 1.6)], [0.018] * 3, 4))
        disc = [(0.31, y) for y in np.linspace(7.46, 7.12, 6)]
        cover = []
        for i, (x, y) in enumerate(disc):
            half = 0.19 * math.sin(math.pi * (0.16 + 0.68 * i / 5))
            cover += [np.array([x - half, y, 1.5]), np.array([x, y, 1.55]), np.array([x + half, y, 1.40])]
        tris = []
        for i in range(5):
            a = i * 3
            tris += [(a, a + 3, a + 1), (a + 1, a + 3, a + 4), (a + 1, a + 4, a + 2), (a + 2, a + 4, a + 5)]
        strap = [
            self._round_head(a, 7.72 + 0.28 * math.sin(a), 0.03) for a in np.linspace(0, math.tau, 25)
        ]
        patch = self.join(self._piece(np.array(cover), np.array(tris)), self.tube(strap, [0.02] * 25, 4))
        scar = self.ribbon([(0.33, 7.1), (0.4, 6.95), (0.47, 6.78), (0.53, 6.6)], [0.03, 0.05, 0.05, 0.02], 0.012)
        return {"glasses": self.join(*rims), "patch": patch, "scar": scar}

    def _round_head(self, a: float, y: float, out: float) -> np.ndarray:
        way = Vector((math.sin(a), 0, math.cos(a)))
        hit = self.skin.ray_cast(Vector((0, y, 0.55)) + way * 3, -way)
        return np.array(hit[0] + way * out)


def _boxy(x: float) -> float:
    """Turns a ring into a rounded box."""
    return math.copysign(abs(x) ** 0.62, x)


def outward(points: np.ndarray, tris: np.ndarray) -> np.ndarray:
    """Turns the whole closed mesh the right way out."""
    a, b, c = (points[tris[:, k]] for k in range(3))
    return tris if (np.cross(a, b) * c).sum() > 0 else tris[:, ::-1]


def strand_uv(piece: dict) -> np.ndarray:
    if "uv" in piece:
        return piece["uv"]
    p = piece["points"][piece["tris"]]
    around = np.arctan2(p[:, :, 0], 0.5 - p[:, :, 2]) / math.tau
    over = p[:, :, 1] > 8.25
    u = np.where(over.all(axis=1)[:, None], p[:, :, 0] * 0.35, around)
    wrap = u.max(axis=1) - u.min(axis=1) > 0.5
    u = np.where(wrap[:, None] & (u < 0), u + 1, u)
    return np.stack([u, (8.7 - p[:, :, 1]) / 3.6], axis=2)
