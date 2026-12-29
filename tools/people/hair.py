"""Hairstyles, facial hair, brows and accessories, all fitted to the base mesh's head."""

import math

import numpy as np
from mathutils import Vector
from shapes import clip, normals, thin, tree

# The hairline: its height by the angle round the head (0 at the forehead, pi at the nape).
LINE = [(0, 7.98), (0.4, 7.98), (0.75, 7.8), (0.98, 7.55), (1.12, 7.15), (1.45, 7.1), (1.62, 7.42)]
LINE += [(1.95, 7.3), (2.2, 6.95), (2.6, 6.75), (3.15, 6.7)]
BACK = [(0, 8.32), (0.35, 8.4), (0.75, 8.42), (1.0, 8.0), (1.2, 7.4), (1.45, 7.1), (1.62, 7.42)]
BACK += [(1.95, 7.3), (2.2, 6.95), (2.6, 6.75), (3.15, 6.7)]
CROWN = [(0, 8.6), (0.8, 8.5), (1.1, 7.75), (1.3, 7.35), (1.62, 7.45), (1.95, 7.6)]
CROWN += [(2.6, 7.75), (3.15, 7.8)]


def _angle(p: np.ndarray) -> np.ndarray:
    return np.arctan2(abs(p[..., 0]), p[..., 2] - 0.5)


def _above(p: np.ndarray, line: list) -> np.ndarray:
    xs, ys = zip(*line)
    return p[..., 1] - np.interp(_angle(p), xs, ys)


def _step(low: float, high: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3 - 2 * t)


class Barber:
    def __init__(self, points: np.ndarray, head: np.ndarray, detail: float = 1.0):
        """`head` is the triangles of the head's skin; `detail` as for garments.Maker."""
        self.detail = detail
        self.points = points
        self.head = head
        self.facing = normals(points, head)
        self.skin = tree(points, head)

    def _is_ear(self, m: np.ndarray) -> np.ndarray:
        near = (m[:, 2] > 0.28) & (m[:, 2] < 0.68) & (m[:, 1] > 6.75) & (m[:, 1] < 7.42)
        return near & (abs(m[:, 0]) > 0.735)

    def cap(self, thick, line: list, count: int) -> dict:
        """Hair over everything above `line`, as thick as `thick(points, height over the line)`."""
        middle = self.points[self.head].mean(axis=1)
        tris = self.head[~self._is_ear(middle)]
        height = _above(self.points, line)
        away = 0.004 + thick(self.points, height) * _step(-0.02, 0.2, height)
        moved = self.points + self.facing * away[:, None]
        points, left = clip(moved, tris, height)
        points, left = thin(points, left, int(count * self.detail))
        return self._piece(points, left)

    def _piece(self, points: np.ndarray, tris: np.ndarray) -> dict:
        return {"points": points, "tris": tris, "host": self.head}

    def styles(self) -> dict:
        def lock(p):
            return np.sin(p[:, 0] * 14 + p[:, 2] * 5) * np.sin(p[:, 2] * 11 + p[:, 1] * 6)

        def top(p):
            return _step(7.75, 8.3, p[:, 1])

        parted = lambda p: 0.10 + 0.20 * top(p) * (1 - 0.75 * np.exp(-(((p[:, 0] - 0.3) / 0.09) ** 2)))
        sleek = lambda p, h: 0.09 + 0.05 * top(p)
        curl = lambda p, h: 0.27 + 0.09 * np.sin(p[:, 0] * 15) * np.sin(p[:, 1] * 15 + p[:, 2] * 13)
        return {
            "military": self.cap(lambda p, h: 0.035 + 0.13 * top(p), LINE, 420),
            "buzz": self.cap(lambda p, h: np.full(len(p), 0.035), LINE, 380),
            "side": self.cap(lambda p, h: parted(p) + 0.02 * lock(p), LINE, 560),
            "messy": self.cap(lambda p, h: 0.17 + 0.09 * lock(p) + 0.05 * top(p), LINE, 760),
            "curly": self.cap(curl, LINE, 900),
            "receding": self.cap(lambda p, h: 0.08 + 0.02 * lock(p), BACK, 420),
            "bald": self.cap(lambda p, h: np.full(len(p), 0.03), CROWN, 300),
            "long": self.join(self.cap(lambda p, h: 0.15 + 0.03 * top(p), LINE, 520), self.curtain()),
            "ponytail": self.join(self.cap(sleek, LINE, 480), self.tail()),
            "bun": self.join(self.cap(sleek, LINE, 480), self.ball((0, 7.75, -0.55), 0.33)),
        }

    def join(self, *pieces: dict) -> dict:
        points, tris, start = [], [], 0
        for piece in pieces:
            points.append(piece["points"])
            tris.append(piece["tris"] + start)
            start += len(piece["points"])
        return self._piece(np.concatenate(points), np.concatenate(tris))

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

    def tail(self) -> dict:
        path = [(0, 7.72, -0.35), (0, 7.8, -0.6), (0, 7.6, -0.8), (0, 7.1, -0.84), (0, 6.5, -0.78), (0, 6.0, -0.72)]
        return self.tube(path, [0.1, 0.13, 0.19, 0.2, 0.15, 0.03], 8)

    def ball(self, at: tuple, radius: float) -> dict:
        path = [(at[0], at[1] + radius * math.cos(a), at[2]) for a in np.linspace(0.15, 3.0, 6)]
        return self.tube(path, [radius * math.sin(a) for a in np.linspace(0.15, 3.0, 6)], 10)

    def curtain(self) -> dict:
        """Hair hanging from the crown to the shoulders, behind the ears' front."""
        angles = np.linspace(-math.pi + 1.42, math.pi - 1.42, 17)
        rows = np.linspace(7.75, 5.75, 7)
        outer, inner = [], []
        for i, y in enumerate(rows):
            t = i / (len(rows) - 1)
            for a in angles:
                wide = 0.93 + 0.06 * math.sin(t * math.pi) - 0.1 * t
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
        return self._piece(points, tris if way[2] > 0 else tris[:, ::-1])

    def on_face(self, x: float, y: float) -> np.ndarray:
        hit = self.skin.ray_cast(Vector((x, y, 4.0)), Vector((0, 0, -1)))
        return np.array(hit[0]) if hit[0] is not None else np.array([x, y, 1.2])

    def pair(self, spine: list, widths: list, out: float) -> dict:
        mirror = [(-x, y) for x, y in spine]
        return self.join(self.ribbon(spine, widths, out), self.ribbon(mirror, widths, out))

    def brows(self) -> dict:
        xs = [0.1, 0.2, 0.32, 0.44, 0.52]
        return {
            "straight": self.pair(list(zip(xs, [7.52, 7.54, 7.55, 7.54, 7.5])), [0.05, 0.06, 0.055, 0.04, 0.015], 0.03),
            "angled": self.pair(list(zip(xs, [7.53, 7.56, 7.585, 7.565, 7.51])), [0.045, 0.055, 0.05, 0.035, 0.015], 0.03),
            "thick": self.pair(list(zip(xs, [7.52, 7.54, 7.555, 7.54, 7.49])), [0.09, 0.105, 0.1, 0.08, 0.03], 0.04),
        }

    def beards(self) -> dict:
        lip = self.pair([(0.0, 6.79), (0.12, 6.78), (0.24, 6.71), (0.31, 6.6)], [0.1, 0.1, 0.09, 0.03], 0.06)
        p = self.points
        line = np.interp(_angle(p), [0, 0.35, 0.8, 1.2, 1.4], [6.5, 6.62, 6.72, 7.1, 7.2])
        mouth = np.hypot(p[:, 0] / 0.31, (p[:, 1] - 6.62) / 0.13) - 1.0
        under = np.maximum(p[:, 1] - 6.12, (p[:, 2] - 0.95) * 0.5)
        field = np.minimum.reduce([line - p[:, 1], 1.4 - _angle(p), under, p[:, 1] - 6.0])
        field = np.where(p[:, 2] > 1.1, np.minimum(field, mouth), field)
        moved = p + self.facing * (0.005 + 0.1 * _step(0.0, 0.18, field))[:, None]
        tris = self.head[~self._is_ear(p[self.head].mean(axis=1))]
        points, left = clip(moved, tris, field)
        points, left = thin(points, left, int(420 * self.detail))
        return {"moustache": lip, "beard": self.join(self._piece(points, left), lip)}

    def accessories(self) -> dict:
        rims = []
        for s in (-1, 1):
            ring = [
                (s * 0.32 + 0.2 * math.cos(a), 7.28 + 0.155 * math.sin(a), 1.60 - 0.1 * (0.2 * s * math.cos(a) + 0.2))
                for a in np.linspace(0, math.tau, 15)
            ]
            rims.append(self.tube(ring, [0.018] * 15, 4))
            rims.append(self.tube([(s * 0.52, 7.31, 1.55), (s * 0.77, 7.33, 1.0), (s * 0.8, 7.33, 0.5)], [0.018] * 3, 4))
        rims.append(self.tube([(-0.12, 7.31, 1.6), (0, 7.33, 1.63), (0.12, 7.31, 1.6)], [0.018] * 3, 4))
        disc = [(-0.31, y) for y in np.linspace(7.46, 7.12, 6)]
        cover = []
        for i, (x, y) in enumerate(disc):
            half = 0.19 * math.sin(math.pi * (0.16 + 0.68 * i / 5))
            cover += [np.array([x - half, y, 1.40]), np.array([x, y, 1.55]), np.array([x + half, y, 1.5])]
        tris = []
        for i in range(5):
            a = i * 3
            tris += [(a, a + 3, a + 1), (a + 1, a + 3, a + 4), (a + 1, a + 4, a + 2), (a + 2, a + 4, a + 5)]
        strap = [
            self._round_head(a, 7.72 + 0.28 * math.sin(a), 0.03) for a in np.linspace(0, math.tau, 25)
        ]
        patch = self.join(self._piece(np.array(cover), np.array(tris)), self.tube(strap, [0.02] * 25, 4))
        scar = self.ribbon([(-0.52, 7.12), (-0.47, 7.0), (-0.44, 6.88), (-0.38, 6.76)], [0.03, 0.05, 0.05, 0.02], 0.012)
        return {"glasses": self.join(*rims), "patch": patch, "scar": scar}

    def _round_head(self, a: float, y: float, out: float) -> np.ndarray:
        way = Vector((math.sin(a), 0, math.cos(a)))
        hit = self.skin.ray_cast(Vector((0, y, 0.55)) + way * 3, -way)
        return np.array(hit[0] + way * out)


def outward(points: np.ndarray, tris: np.ndarray) -> np.ndarray:
    """Turns the whole closed mesh the right way out."""
    a, b, c = (points[tris[:, k]] for k in range(3))
    return tris if (np.cross(a, b) * c).sum() > 0 else tris[:, ::-1]


def strand_uv(piece: dict) -> np.ndarray:
    p = piece["points"][piece["tris"]]
    around = np.arctan2(p[:, :, 0], 0.5 - p[:, :, 2]) / math.tau
    over = p[:, :, 1] > 8.25
    u = np.where(over.all(axis=1)[:, None], p[:, :, 0] * 0.35, around)
    wrap = u.max(axis=1) - u.min(axis=1) > 0.5
    u = np.where(wrap[:, None] & (u < 0), u + 1, u)
    return np.stack([u, (8.7 - p[:, :, 1]) / 3.6], axis=2)
