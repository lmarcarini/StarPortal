"""How a beard or a moustache grows out of a face: a bed of hair, and locks that lie over it."""

import numpy as np
from masks import off_lips
from mathutils import Vector
from sculpt import Head, ease
from shapes import tree

STEPS = 4


class Growth:
    def __init__(self, head: Head, field, long: float):
        """Hair where `field(head, points)` is over 0, standing off the skin by `long` at most."""
        self.head, self.field, self.long = head, field, long

    def high(self, points: np.ndarray) -> np.ndarray:
        """How far the bed is over the skin at each place of it."""
        grown, mouth = self.field(self.head, points), self.head.mouth[0]
        chin = 1 + 0.5 * ease(mouth - 0.02, mouth - 0.05, points[:, 2])
        return 0.0008 + self.long * chin * ease(0, 0.012, grown)

    def place(self, points: np.ndarray) -> np.ndarray:
        """The strands' paint: round the face and down it, along the way the hair falls."""
        turn = np.arctan2(points[:, 0], -points[:, 1])
        return np.column_stack([turn * 0.62 - np.sign(turn) * points[:, 2] * 0.5, 0.5 - points[:, 2] * 2.4])

    def _way(self, point: np.ndarray) -> np.ndarray:
        """Which way hair falls: down, away from the middle over the lips, and in under the chin."""
        side, mouth = np.sign(point[0]) or 1.0, self.head.mouth[0]
        over = float(ease(mouth - 0.002, mouth + 0.006, point[2]) * ease(0.045, 0.030, abs(point[0])))
        return np.array([side * (1.2 * over - 0.16 * (1 - over)), 0.0, -1.0 + 0.45 * over])

    def _path(self, skin, point: np.ndarray, long: float) -> tuple:
        """Places on the skin from `point` along the hair's way, and which way is out at each."""
        spots, outs = [], []
        for _ in range(STEPS):
            hit = skin.find_nearest(Vector(point))
            spots.append(np.array(hit[0]))
            outs.append(np.array(hit[1]))
            way = self._way(spots[-1])
            way -= outs[-1] * (way @ outs[-1])
            step = spots[-1] + way / np.linalg.norm(way) * long / (STEPS - 1)
            if off_lips(self.head, step[None])[0] > 0.0004:
                point = step
        return np.array(spots), np.array(outs)

    def locks(self, tris: np.ndarray, facing: np.ndarray) -> tuple:
        """(points, triangles, uvs) of the locks, the skin under each point, and how light it is."""
        points, rng, skin = self.head.points, np.random.default_rng(6), tree(self.head.points, tris)
        corners = points[tris]
        size = np.linalg.norm(np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]), axis=1)
        size *= (self.field(self.head, corners.mean(axis=1)) > 0.0002) * (corners[..., 0].mean(axis=1) > 0)
        made, under, light, new, uvs = [], [], [], [], []
        for index in rng.choice(len(tris), int(size.sum() * 0.5 * 60000), p=size / size.sum()):
            share = rng.dirichlet((1, 1, 1))
            reach = self.long * rng.uniform(0.75, 1.35) + 0.002
            spots, outs = self._path(skin, share @ corners[index], reach)
            across = np.cross(np.gradient(spots, axis=0), outs)
            across /= np.linalg.norm(across, axis=1, keepdims=True) + 1e-9
            t = np.linspace(0, 1, STEPS)[:, None]
            bed = self.high(spots)[:, None]
            line = spots + outs * (np.maximum(bed, bed[0] * (1 - t)) - 0.0007 + 0.0024 * np.sin(t * 2.4))
            half = across * 0.0010 * (1 - t**1.5) * rng.uniform(0.7, 1.2)
            shade, at = rng.uniform(0.48, 0.80), rng.uniform()
            for side in (1, -1):
                start = len(made) * 2 * STEPS
                blade = np.stack([line - half, line + half], axis=1).reshape(-1, 3)
                made.append(blade * (side, 1, 1))
                under.append(np.repeat(spots, 2, axis=0) * (side, 1, 1))
                light.append(np.repeat(shade * (0.72 + 0.28 * t[:, 0]), 2))
                uv = np.column_stack([np.tile((at, at + 0.012), STEPS), np.repeat(t[:, 0] * 0.35, 2)])
                for k in range(0, 2 * STEPS - 2, 2):
                    pair = np.array([(k, k + 1, k + 3), (k, k + 3, k + 2)])
                    pair = pair[: 1 if k == 2 * STEPS - 4 else 2, ::side]
                    new.append(pair + start)
                    uvs.append(uv[pair])
        shape = np.concatenate(made), np.concatenate(new), np.concatenate(uvs)
        return shape, np.concatenate(under), np.concatenate(light)
