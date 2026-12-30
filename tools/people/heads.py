"""The pieces of a stylised person's head, and a portrait's shoulders, for one sex and level of detail.

A piece is {points, tris, uv (of each triangle's corners), kind, shapes, tone}: `shapes` is how far
each change of faces.py and SCALPS moves its points, `tone` how light (red) and how inked (green) each
point is, and for the skin how far inside the hairlines.
"""

import math

import masks
import numpy as np
import trims
import wear
from beards import Growth
from faces import changes_of
from hair import Barber, hairlines, to_hair
from sculpt import ease, man, woman
from shapes import Tie, clip, compact, normals, split, thin, thin_painted, tree

# How far hair stands off the scalp: under a style, shaved, and clipped short with a flat top.
SCALPS = ("scalp_hair", "scalp_buzz", "scalp_military")
# Changes that move a piece less than this, in metres, are left out of it.
LEAST = {"hair": 0.0015, "cloth": 0.0015}
# The collar's height under the mouth.
COLLAR = 0.088


class HeadMaker:
    def __init__(self, bodies: dict, sex: str, level: dict):
        """`level`: `head` and `hair` are the most triangles of each, or 0 for all there are, `trim`
        the share of the small things', `eye` the rings of an eyeball and `curls` as for Barber."""
        self.sex, self.level = sex, level
        self.head = woman(bodies) if sex == "female" else man(bodies)
        self.head.clear_eyes()
        self.changes = changes_of(self.head)
        points = self.head.points
        whole = [(f[0], f[k], f[k + 1]) for f in bodies["faces"] for k in range(1, len(f) - 1)]
        self.whole = np.array(whole)
        corners = points[self.whole]
        self.line = self.head.mouth[0] - COLLAR
        near = (corners[..., 2].min(axis=1) > self.line - 0.045) & (abs(corners[..., 0]).max(axis=1) < 0.13)
        self.skin = self.whole[near]
        self.facing = normals(points, self.whole)
        self._add_scalps()

    def _add_scalps(self) -> None:
        points = self.head.points
        inside = ease(0.5, 1.0, hairlines(points)[0])
        top = ease(7.9, 8.4, to_hair(points)[:, 1])
        for name, off in zip(SCALPS, (0.004, 0.0015, 0.003 + 0.008 * top)):
            self.changes[name] = self.facing * (inside * off)[:, None]

    def pieces(self, shoulders: bool) -> dict:
        out = {"head": self._skin(), "eyes": self._eyes()}
        face = trims.Face(tree(self.head.points, self.skin), self.head.eye, self.head.ball)
        out.update(self._hair())
        for name in trims.BROWS:
            out[f"brows_{name}"] = self._trim(trims.brow(face, name, self.sex == "female"), "hair", 0.4)
        out["lashes"] = self._trim(trims.lashes(face, 1.0 if self.sex == "female" else 0.55), "hair", 1.0)
        if self.sex == "male":
            out["beard_beard"] = self._beard(masks.beard_field, 0.010)
            out["beard_moustache"] = self._beard(masks.moustache_field, 0.006)
        for name in wear.GLASSES:
            out[f"wear_glasses_{name}"] = self._glasses(wear.glasses(face, name))
        for name in wear.PATCHES:
            out[f"wear_patch_{name}"] = self._patch(*wear.patch(face, name))
        if shoulders:
            out.update(self._shoulders())
        return out

    def _piece(self, shape: tuple, kind: str, tone: np.ndarray, count: int = 0) -> dict:
        """A piece that follows the head, thinned to `count` triangles."""
        points, tris, uv = shape
        if count and len(tris) > count:
            points, tris, uv, tone = thin_painted(points, tris, uv, tone, count)
        tie = Tie(self.head.points, self.whole if kind == "cloth" else self.skin, points)
        shapes = {}
        for name, change in self.changes.items():
            if name in SCALPS and kind != "skin":
                continue
            moved = tie.follow(change)
            if abs(moved).max() > LEAST.get(kind, 0.0002):
                shapes[name] = moved
        return {"points": points, "tris": tris, "uv": uv, "kind": kind, "tone": tone, "shapes": shapes}

    def _trim(self, shape: tuple, kind: str, ink: float) -> dict:
        tone = np.tile((0.83, ink), (len(shape[0]), 1))
        return self._piece(shape, kind, tone, int(len(shape[1]) * self.level["trim"]))

    def _skin(self) -> dict:
        everywhere = np.ones(len(self.head.points))
        if not self.level["head"]:
            points, tris, shapes = self._cut(self.head.points, self.skin, everywhere)
            tone = self._skin_tone(points)
            uv = masks.place(points, tris)
            return {"points": points, "tris": tris, "uv": uv, "kind": "skin", "tone": tone, "shapes": shapes}
        points, tris = clip(self.head.points, self.skin, everywhere)
        points, tris = thin(points, tris, self.level["head"])
        return self._piece((points, tris, masks.place(points, tris)), "skin", self._skin_tone(points))

    def _cut(self, points: np.ndarray, tris: np.ndarray, field: np.ndarray) -> tuple:
        """`clip` for skin that has been moved to `points`: also what each change does to it."""
        names = [name for name in self.changes if name not in SCALPS or points is self.head.points]
        wide = np.column_stack([points, *(self.changes[name] for name in names)])
        cut, left = clip(wide, tris, field)
        shapes = {name: cut[:, 3 * i + 3 : 3 * i + 6] for i, name in enumerate(names)}
        return cut[:, :3], left, {k: v for k, v in shapes.items() if abs(v).max() > 0.0002}

    def _skin_tone(self, points: np.ndarray) -> np.ndarray:
        lines = hairlines(points)
        return np.column_stack([np.ones(len(points)), ease(0.42, 0.72, lines[0]), ease(0.42, 0.72, lines[1])])

    def _eyes(self) -> dict:
        """The front of both balls; the uv is the place on the iris, 1 at its rim."""
        ball, rings, around = self.head.ball, self.level["eye"], self.level["eye"] * 4 // 3
        gaze = 0.0065 if self.sex == "female" else 0.0085
        points, uvs, tris = [], [], []
        for side in (1, -1):
            start = len(points)
            for i in range(rings + 1):
                a = i / rings * math.pi * 0.62
                for k in range(around):
                    b = math.tau * k / around
                    x, z = ball * math.sin(a) * math.cos(b), ball * math.sin(a) * math.sin(b)
                    points.append(self.head.eye * (side, 1, 1) + (x, -ball * math.cos(a), z))
                    uvs.append(((x - side * gaze) / 0.0150, -z / 0.0150))
                    if i:
                        p, q = start + (i - 1) * around + k, start + (i - 1) * around + (k + 1) % around
                        tris += [(p, q + around, q), (p, p + around, q + around)]
        tris = np.array(tris)
        piece = {"points": np.array(points), "tris": tris, "uv": np.array(uvs)[tris], "kind": "eyes"}
        return {**piece, "tone": np.ones((len(points), 1)), "shapes": {}}

    def _hair(self) -> dict:
        corners = self.head.points[self.whole]
        scalp = self.whole[(corners[..., 2].min(axis=1) > -0.26) & (abs(corners[..., 0]).max(axis=1) < 0.15)]
        styles = Barber(self.head.points, scalp, self.level["curls"]).styles(self.sex)
        out = {}
        for name, (points, tris, uv, light) in styles.items():
            tone = np.column_stack([light / 1.2, np.where(light == 0, 0.95, 0.0)])
            tone[light == 0, 0] = 0.8
            most = 0 if name in ("curls", "curly") else self.level["hair"]
            out[f"hair_{name}"] = self._piece((points, tris, uv), "hair", tone, most)
        return out

    def _beard(self, field, long: float) -> dict:
        """Hair grown out of the skin where `field(head, points)` is over 0, `long` at its longest."""
        head, names = self.head, [name for name in self.changes if name not in SCALPS]
        grow = Growth(head, field, long)
        near = self.skin[field(head, head.points)[self.skin].max(axis=1) > -0.006]
        wide = np.column_stack([head.points, self.facing, *(self.changes[name] for name in names)])
        wide, near = split(*compact(wide, near)[:2])
        points = wide[:, :3].copy()
        wide[:, :3] += wide[:, 3:6] * grow.high(points)[:, None]
        cut, tris = clip(np.column_stack([wide, points]), near, field(head, points))
        uv = grow.place(cut[:, -3:])[tris]
        tone, most = np.tile((0.6, 0.0), (len(cut), 1)), int(self.level["hair"] * 0.3)
        if most and len(tris) > most:
            return self._piece((cut[:, :3], tris, uv), "hair", tone, most)
        locks, roots, light = grow.locks(self.skin, self.facing)
        tie = Tie(head.points, self.skin, roots)
        out = {"kind": "hair", "tone": np.concatenate([tone, np.column_stack([light, 0 * light])])}
        out["points"], out["tris"], out["uv"] = trims.join([(cut[:, :3], tris, uv), locks])
        out["shapes"] = {}
        for i, name in enumerate(names):
            moved = np.concatenate([cut[:, 3 * i + 6 : 3 * i + 9], tie.follow(self.changes[name])])
            if abs(moved).max() > 0.0002:
                out["shapes"][name] = moved
        return out

    def _patch(self, shape: tuple, hem: np.ndarray) -> dict:
        """A cover follows the skin under its edge, `hem`, and not the lids behind it."""
        piece = self._trim(shape, "wear", 0.0)
        points, tie = piece["points"], Tie(self.head.points, self.skin, hem)
        middle = (hem.max(axis=0) + hem.min(axis=0)) / 2
        inside = np.flatnonzero(np.linalg.norm((points - middle)[:, [0, 2]], axis=1) < 0.034)
        near = np.linalg.norm((points[inside, None] - hem[None])[..., [0, 2]], axis=2) + 0.001
        share = near**-2 / (near**-2).sum(axis=1, keepdims=True)
        for name, moved in piece["shapes"].items():
            moved[inside] = share @ tie.follow(self.changes[name])
        return piece

    def _glasses(self, shape: tuple) -> dict:
        """Frames keep their shape: a change of the face only moves them as far forward, and as wide,
        as keeps every one of their points off the skin."""
        piece = self._trim(shape, "wear", 0.0)
        points, moves = piece["points"], piece["shapes"]
        front = points[:, 1] < points[:, 1].min() + 0.03
        piece["shapes"] = {}
        for name, moved in moves.items():
            shift = np.zeros_like(points)
            shift[:, 1] = min(0.0, moved[front, 1].min()) * ease(-0.02, -0.08, points[:, 1])
            side = np.sign(points[:, 0])
            wider = max(0.0, (moved[:, 0] * side)[~front].max())
            shift[:, 0] = side * wider * ease(0.06, 0.09, abs(points[:, 0]))
            if abs(shift).max() > 0.0002:
                piece["shapes"][name] = shift
        return piece

    def _shoulders(self) -> dict:
        """A portrait's uniform, which fronts.py paints, and its collars."""
        points = self.head.points
        under = self.line - (points[:, 2] - 0.12 * (points[:, 1] + 0.02))
        off = points + self.facing * (0.0045 + 0.004 * ease(0, 0.03, under))[:, None]
        corners = points[self.whole]
        near = self.whole[(under[self.whole].max(axis=1) > 0) & (corners[..., 2].min(axis=1) > -0.42)]
        chest, tris, shapes = self._cut(off, near, under)
        bust = {"points": chest, "tris": tris, "uv": np.zeros((len(tris), 3, 2)), "kind": "cloth"}
        out = {"bust": {**bust, "tone": np.tile((1.0, 0.0), (len(chest), 1)), "shapes": shapes}}
        neck = self.whole[
            (corners[..., 2].max(axis=1) < self.head.mouth[0]) & (abs(corners[..., 0]).max(axis=1) < 0.14)
        ]
        neck = tree(points, neck)
        for name, high, gap, folded in (
            ("ring", 0.012, 0, False),
            ("stand", 0.018, 0, False),
            ("shirt", 0.017, 0.10, True),
            ("zipped", 0.017, 0.20, True),
        ):
            shape = trims.collar(neck, self.line, high, gap, folded)
            out[f"collar_{name}"] = self._piece(shape, "cloth", np.tile((1.0, 1.0), (len(shape[0]), 1)))
        return out
