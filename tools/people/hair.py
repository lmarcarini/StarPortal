"""Hairstyles on a stylised head: sheets of combed hair (combed.py), ringlets and tails (trims.py).

They are made in measures of their own, an eighth of a metre each with y up and z to the front, in
which the head of combed.py and locks.py has its place.
"""

import numpy as np
import trims
from combed import ALONG, CLUMP, Comb
from locks import CENTRE, Locks
from shapes import tree
from trims import lock  # noqa: F401  (a style is a list of such shapes)

SCALE, UP, AHEAD = 8.0, 7.28, 0.35
# The hairline: its height by the angle round the head (0 at the forehead, pi at the nape).
LINE = [(0, 7.98), (0.4, 7.98), (0.75, 7.8), (0.98, 7.55), (1.12, 7.15), (1.45, 7.1), (1.62, 7.42)]
LINE += [(1.95, 7.3), (2.2, 6.95), (2.6, 6.75), (3.15, 6.7)]
BACK = [(0, 8.32), (0.35, 8.4), (0.75, 8.42), (1.0, 8.0), (1.2, 7.4), (1.45, 7.1), (1.62, 7.42)]
BACK += [(1.95, 7.3), (2.2, 6.95), (2.6, 6.75), (3.15, 6.7)]
CROWN = [(0, 8.6), (0.8, 8.5), (1.1, 7.75), (1.3, 7.35), (1.62, 7.45), (1.95, 7.6)]
CROWN += [(2.6, 7.75), (3.15, 7.8)]
# Where hair that is tied or combed back starts: (turn, rise) in degrees, from the front.
TIED = [(0, 15), (20, 17), (40, 12), (57, 2), (70, -14), (88, -12), (108, -30), (140, -42), (180, -46)]
RECEDED = [(0, 46), (24, 42), (44, 26), (60, 4), (72, -16), (90, -12), (108, -30), (140, -42), (180, -46)]
PARTING = 0.42


def to_hair(points: np.ndarray) -> np.ndarray:
    x, y, z = points.T
    return np.column_stack([x * SCALE, z * SCALE + UP, AHEAD - y * SCALE])


def from_hair(points: np.ndarray) -> np.ndarray:
    x, y, z = points.T
    return np.column_stack([x / SCALE, (AHEAD - z) / SCALE, (y - UP) / SCALE])


def above(points: np.ndarray, line: list) -> np.ndarray:
    """How far each point (in hair's measures) is over the hairline `line`."""
    xs, ys = zip(*line)
    return points[:, 1] - np.interp(np.arctan2(abs(points[:, 0]), points[:, 2] - 0.5), xs, ys)


def hairlines(points: np.ndarray) -> list:
    """How far inside the three hairlines each place of the skin is: 0.5 at the line, 1 well in."""
    p = to_hair(points)
    ear = (abs(p[:, 2] - 0.36) < 0.34) & (p[:, 1] > 6.65) & (p[:, 1] < 7.62) & (abs(p[:, 0]) > 0.80)
    scalp = (p[:, 1] > 6.45) & ~ear
    return [np.clip(0.5 + above(p, line) * 2.5, 0, 1) * scalp for line in (LINE, BACK, CROWN)]


class Barber:
    """Styles for one head; each is (points, triangles, uvs, tone of each point), in metres."""

    def __init__(self, points: np.ndarray, scalp: np.ndarray, curls: dict):
        """`scalp` is the triangles of the head; `curls`: how many ringlets, of what `size` against
        those of a portrait, and their `rings` and `sides`."""
        self.skin = tree(to_hair(points), scalp)
        self.curls = curls

    def styles(self, sex: str) -> dict:
        back = [self._gathered(TIED, (0.1, 8.1, -0.5))]
        hair, tone, band = trims.tail(np.random.default_rng(3))
        styles = {
            "side": self._sheets(self._parted(PARTING, "short"), (9, 0.18, 0.075), uneven=0.06, taper=0.55),
            "crop": self._sheets(
                self._parted(PARTING * 0.8, "short"), (8, 0.17, 0.085), uneven=0.16, taper=0.9
            ),
            "messy": self._sheets(
                self._parted(-PARTING * 0.7, "short"), (7, 0.23, 0.12), uneven=0.24, taper=0.9, wave=0.035
            ),
        }
        if sex == "male":
            receding = [self._gathered(RECEDED, (0, 7.45, -0.8))]
            styles["receding"] = self._tied(receding, (18, 0.09, 0.055), 0.3)
            styles["curly"] = self._curly()
            return {name: _in_metres(style) for name, style in styles.items()}
        styles["ponytail"] = [
            *self._tied(back, (20, 0.10, 0.055), 0.2),
            (*hair, tone),
            (*band, np.zeros(len(band[0]))),
        ]
        up = [self._gathered(TIED, (0.1, 8.5, -0.2))]
        styles["bun"] = [*self._tied(up, (20, 0.10, 0.055), 0.2), self._bun((0.12, 8.78, -0.22), 0.36)]
        styles["curls"] = [*self._curly(), self._beside()]
        styles["long"] = [*self._falling("long"), self._curtain(5.75)]
        styles["bob"] = [*self._falling("neck"), self._curtain(6.44)]
        return {name: _in_metres(style) for name, style in styles.items()}

    def _parted(self, part: float, ends: str) -> list:
        return Comb(self.skin).parted(part, ends)

    def _gathered(self, line: list, tie: tuple) -> list:
        whole = [(-turn, rise) for turn, rise in line[:0:-1]] + line
        return Comb(self.skin).gathered(whole, np.array(tie))

    def _falling(self, ends: str) -> list:
        return self._sheets(
            self._parted(PARTING * 0.4, ends), (8, 0.17, 0.08), uneven=0.03, taper=0.5, wave=0.018
        )

    def _tied(self, guides: list, look: tuple, taper: float) -> list:
        """Hair combed to one place; its first points lie in the skin, so that it grows out of it."""
        made = self._sheets(guides, look, round_it=True, taper=taper, uneven=0.0)
        points = made[0][0]
        deep = 1 - np.clip(np.arange(len(points)) % ALONG / 4, 0, 1)
        out = points - CENTRE
        points -= deep[:, None] * out / np.linalg.norm(out, axis=1, keepdims=True) * 0.10
        return made

    def _sheets(self, guides: list, look: tuple, **more) -> list:
        """`look`: how many clumps, how far over the skin, and how deep the grooves between them."""
        comb, out = Comb(self.skin), []
        for guide in guides:
            sheet = comb.sheet(guide, *look, **more)
            clump = np.arange(len(sheet["points"])) // (CLUMP * ALONG)
            tone = comb.rng.uniform(0.84, 1.12, clump.max() + 1)[clump]
            out.append((sheet["points"], sheet["tris"], sheet["uv"], tone))
        return out

    def _ringlets(self, spots: list, size: float, fall: float, turns: float, seed: int) -> tuple:
        look = {"fall": fall, "turns": turns, "rings": self.curls["rings"], "sides": self.curls["sides"]}
        shape, tone = trims.ringlets(
            spots, CENTRE, size * self.curls["size"], np.random.default_rng(seed), look
        )
        return (*shape, tone)

    def _curly(self) -> list:
        locks, many = Locks(self.skin), self.curls["count"]
        low = locks.curl_spots(int(250 * many), lambda p: above(p, LINE) + 0.03, 0.13)
        high = locks.curl_spots(int(150 * many), lambda p: above(p, LINE) - 0.15, 0.27)
        return [self._ringlets(low + high, 0.12, 0.45, 1.5, 5)]

    def _beside(self) -> tuple:
        spots = Locks(self.skin).curls_beside(int(110 * self.curls["count"]))
        return self._ringlets(spots, 0.135, 0.85, 2.1, 6)

    def _bun(self, at: tuple, radius: float) -> tuple:
        """Coils of hair wound into a knot."""
        shapes, tones, rng = [], [], np.random.default_rng(8)
        for i in range(7):
            low, turn = rng.uniform(-0.45, 0.45), rng.uniform(0, 6.28)
            a = np.linspace(0, 5.2, 22) + turn
            wide = radius * np.sqrt(1 - low**2) * 0.68
            path = (
                np.column_stack([np.cos(a) * wide, low * radius + 0.05 * np.sin(a + i), np.sin(a) * wide])
                + at
            )
            radii = radius * 0.42 * np.clip(np.minimum(a - a[0], a[-1] - a) * 1.5 + 0.25, 0, 1)
            shapes.append(lock(path, radii, 9, (0, 1, 0), 0.22, rng.uniform(), 1.6))
            tones.append(np.full(len(shapes[-1][0]), rng.uniform(0.84, 1.12)))
        return (*trims.join(shapes), np.concatenate(tones))

    def _curtain(self, low: float) -> tuple:
        """Hair hanging behind the ears' front from the crown to the height `low`."""
        turns, rows = np.linspace(-np.pi + 1.42, np.pi - 1.42, 49), np.linspace(0, 1, 7)
        points, uvs = [], []
        for shrink in (1.0, 0.86):
            for t in rows:
                wide = 0.84 + 0.06 * np.sin(t * np.pi) - 0.1 * t + 0.02 * np.sin(turns * 11)
                deep = 1.0 + 0.05 * np.sin(t * np.pi) - 0.04 * t + 0.02 * np.sin(turns * 11)
                y = np.full(49, 7.75 + (low - 7.75) * t)
                points.append(
                    np.column_stack([np.sin(turns) * wide * shrink, y, 0.45 - np.cos(turns) * deep * shrink])
                )
                uvs.append(np.column_stack([turns * 0.45, np.full(49, 0.35 + 0.6 * t)]))
        tris = []
        for side in (0, 1):
            for i in range(len(rows) - 1):
                for k in range(48):
                    a = (side * len(rows) + i) * 49 + k
                    quad = [(a, a + 50, a + 1), (a, a + 49, a + 50)]
                    tris += [t[::-1] for t in quad] if side else quad
        inner = len(rows) * 49
        for k in range(48):  # the lower edge
            a = inner - 49 + k
            tris += [(a, a + inner, a + 1), (a + 1, a + inner, a + inner + 1)]
        tris = np.array(tris)
        return np.concatenate(points), tris, np.concatenate(uvs)[tris], np.full(2 * inner, 0.8)


def _in_metres(style: list) -> tuple:
    """One shape of a style's pieces."""
    points, tris, uvs = trims.join([piece[:3] for piece in style])
    return from_hair(points), tris, uvs, np.concatenate([piece[3] for piece in style])
