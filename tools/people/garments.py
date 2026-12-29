"""The clothes, hands and head: regions of the base mesh, moved out from the skin.

Everything is measured on the base mesh as MakeHuman ships it (see base.py): the neck is at about
y 6, the belt at y 1.7, the crotch at y -0.4, the knee at y -4 and the floor at y -8.2.
"""

import numpy as np
from shapes import clip, compact, normals, thin, triangles

# The paint of a uniform (paint.py) has four cells: upper or lower garment, front or back.
CELL_X = 5.4
UPPER = (-4.6, 6.8)
LOWER = (-8.6, 2.8)
BELT = 1.75


def smooth(low: float, high: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def bump(middle: float, width: float, x: np.ndarray) -> np.ndarray:
    return np.exp(-(((x - middle) / width) ** 2))


class Maker:
    def __init__(self, points: np.ndarray, faces: dict, detail: float = 1.0):
        """`detail` is the share of the Gate hall's triangles each piece gets."""
        self.detail = detail
        self.points = points
        self.tights = triangles(faces["helper-tights"])
        self.skirt = triangles(faces["helper-skirt"])
        self.body = triangles(faces["body"])
        self.eyes = triangles(faces["helper-l-eye"] + faces["helper-r-eye"])

    def _cut(self, tris: np.ndarray, keep) -> np.ndarray:
        middle = self.points[tris].mean(axis=1)
        return tris[keep(middle)]

    def _garment(self, tris: np.ndarray, away, field: np.ndarray, count: int) -> dict:
        """The region of `tris` where `field` is over 0, moved out by `away(points)` and thinned to
        `count` triangles."""
        facing = normals(self.points, tris)
        moved = self.points + facing * away(self.points)[:, None]
        points, left = clip(moved, tris, field)
        points, left = thin(points, left, int(count * self.detail))
        return {"points": points, "tris": left, "host": tris}

    def _below_neck(self) -> np.ndarray:
        """Over 0 for what is below the collar's edge, which dips at the front."""
        p = self.points
        edge = 6.1 - 0.3 * smooth(0.2, 0.9, p[:, 2])
        return np.where(abs(p[:, 0]) < 1.2, edge - p[:, 1], 1.0)

    def shirt(self) -> dict:
        """Tucked into the belt; also jackets and coveralls with a belt."""
        field = np.minimum(self._below_neck(), self.points[:, 1] - (BELT - 0.05))
        away = lambda p: _torso(p) + 0.05 * bump(BELT + 0.55, 0.4, p[:, 1])
        return self._garment(self.tights, away, field, 1500)

    def jacket(self) -> dict:
        """Hangs over the hips."""
        field = np.minimum(self._below_neck(), self.points[:, 1] + 0.05)
        flare = lambda p: _torso(p) + 0.07 + 0.10 * smooth(1.8, -0.1, p[:, 1])
        return self._garment(self.tights, flare, field, 1500)

    def coat(self) -> dict:
        """A lab coat to the knee: the upper body, and the skirt below the belt."""
        y = self.points[:, 1]
        flare = lambda p: _torso(p) + 0.08 + 0.12 * smooth(1.5, -1.0, p[:, 1])
        top = self._garment(self.tights, flare, np.minimum(self._below_neck(), y - 1.45), 1300)
        tail = self._garment(self.skirt, flare, np.minimum(1.6 - y, y + 3.7), 420)
        return {
            "points": np.concatenate([top["points"], tail["points"]]),
            "tris": np.concatenate([top["tris"], tail["tris"] + len(top["points"])]),
            "host": np.concatenate([self.tights, self.skirt]),
            "tail": True,
        }

    def trousers(self) -> dict:
        def away(p):
            y = p[:, 1]
            loose = 0.07 + 0.09 * smooth(-0.5, -2.5, y) + 0.07 * bump(-6.3, 0.7, y)
            folds = 0.035 * np.sin(y * 9 + p[:, 0] * 3 + p[:, 2] * 4)
            return loose + folds * (bump(-4.0, 0.7, y) + bump(-6.3, 0.8, y)) + 0.02

        y = self.points[:, 1]
        return self._garment(self.tights, away, np.minimum(BELT + 0.1 - y, y + 7.1), 1300)

    def belt(self) -> dict:
        away = lambda p: 0.2 - 1.2 * (p[:, 1] - BELT) ** 2
        field = 0.2 - abs(self.points[:, 1] - BELT)
        return self._garment(self.tights, away, field, 300)

    def boots(self) -> dict:
        def away(p):
            return 0.09 + 0.05 * bump(-6.6, 0.15, p[:, 1]) + 0.05 * smooth(-7.8, -8.1, p[:, 1])

        out = self._garment(self.tights, away, -6.55 - self.points[:, 1], 620)
        low = out["points"][:, 1] < -8.02
        out["points"][low, 1] = -8.3
        return out

    def hands(self) -> dict:
        field = abs(self.points[:, 0]) - 3.72
        return self._garment(self.body, lambda p: np.full(len(p), 0.015), field, 900)

    def head(self) -> dict:
        p = self.points
        tris = self._cut(self.body, lambda m: (m[:, 1] > 5.35) & (abs(m[:, 0]) < 1.25))
        middle = p[tris].mean(axis=1)
        flat = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
        from_middle = middle - np.stack(
            [middle[:, 0] * 0, middle[:, 1], np.full(len(middle), 0.7)], axis=1
        )
        inside = (flat * from_middle).sum(axis=1) < 0
        mouth = (abs(middle[:, 0]) < 0.62) & (middle[:, 1] < 7.0) & (middle[:, 1] > 6.2)
        socket = (middle[:, 2] < 1.33) & (abs(abs(middle[:, 0]) - 0.31) < 0.135)
        socket &= (abs(middle[:, 1] - 7.29) < 0.17) & (middle[:, 2] > 1.05)
        tris = tris[~((inside & mouth & (middle[:, 2] > 0.55)) | socket)]
        return self._garment(tris, lambda q: np.zeros(len(q)), np.ones(len(p)), 2300)

    def eyeballs(self) -> dict:
        points, tris, _used = compact(self.points, self.eyes)
        return {"points": points, "tris": tris, "host": self.eyes}


def _torso(p: np.ndarray) -> np.ndarray:
    """How far a shirt stands off the skin: the collar, folds at the elbows, a cuff."""
    x, y = abs(p[:, 0]), p[:, 1]
    out = 0.055 + 0.03 * smooth(1.7, 2.6, x)
    out += 0.09 * smooth(5.72, 5.98, y) * (x < 1.0)
    along = (x - 1.8) * 0.75 + (5.4 - y) * 0.66
    sleeve = smooth(1.7, 2.2, x)
    out += sleeve * 0.035 * np.sin(along * 11 + p[:, 2] * 5) * (0.3 + bump(1.9, 0.6, along))
    out += sleeve * 0.02 * bump(3.6, 0.2, along) - 0.05 * smooth(2.4, 3.6, along) * sleeve
    return out


def garment_uv(piece: dict, layer: str) -> np.ndarray:
    """The uv of each triangle's corners: the paint seen straight from the front or the back."""
    points, tris = piece["points"], piece["tris"]
    a, b, c = (points[tris[:, k]] for k in range(3))
    front = np.cross(b - a, c - a)[:, 2] >= 0
    low, high = UPPER if layer == "upper" else LOWER
    x = (points[tris][:, :, 0] / CELL_X + 1) / 2
    y = (high - points[tris][:, :, 1]) / (high - low)
    u = np.where(front[:, None], x * 0.5, 0.5 + x * 0.5)
    v = np.clip(y, 0.004, 0.996) * 0.5 + (0.0 if layer == "upper" else 0.5)
    return np.stack([u, v], axis=2)


def head_uv(piece: dict) -> np.ndarray:
    points, tris = piece["points"], piece["tris"]
    a, b, c = (points[tris[:, k]] for k in range(3))
    front = np.cross(b - a, c - a)[:, 2] >= -1e-4
    p = points[tris]
    u, v = (p[:, :, 0] + 1.1) / 2.2, (8.7 - p[:, :, 1]) / 3.6
    plain = np.stack([np.full_like(u, 0.02), np.full_like(v, 0.02)], axis=2)
    return np.where((front & (p[:, :, 2].mean(axis=1) > 0.55))[:, None, None], np.stack([u, v], 2), plain)


def eye_uv(piece: dict) -> np.ndarray:
    p = piece["points"][piece["tris"]]
    side = np.sign(p[:, :, 0].mean(axis=1))[:, None]
    return np.stack([(p[:, :, 0] - side * 0.31) / 0.14, (p[:, :, 1] - 7.285) / 0.14], axis=2)
