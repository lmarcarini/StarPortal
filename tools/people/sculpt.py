"""The two stylised base bodies and the tools that shape their heads.

The bodies are `GEO-body_female_stylized` and `GEO-body_male_stylized` of Blender's Human Base Meshes
(blender.org, CC0), which share one mesh. Units are metres; the front is -y, up is z and the eyes are
at height 0.
"""

import bpy
import numpy as np
from scipy.interpolate import PchipInterpolator

BODIES = {"female": "GEO-body_female_stylized", "male": "GEO-body_male_stylized"}
# Points of the mesh on the middle of the mouth: where the lips meet, and their upper and lower edge.
LIPS_MEET, LIP_TOP, LIP_LOW = (807, 776), 783, (780, 782)


def ease(low: float, high: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def read_bodies(path: str) -> dict:
    """{sex: {points, eye (points of the left eyeball)}} and the "faces" both share."""
    bpy.ops.wm.open_mainfile(filepath=path, use_scripts=False)
    out = {}
    for sex, name in BODIES.items():
        thing = bpy.data.objects[name]
        out[sex] = {"points": _points_of(thing), "eye": _points_of(bpy.data.objects[name + ".eye.L"])}
        out["faces"] = [list(face.vertices) for face in thing.data.polygons]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return out


def _points_of(thing) -> np.ndarray:
    flat = np.empty(len(thing.data.vertices) * 3)
    thing.data.vertices.foreach_get("co", flat)
    placed = np.array(thing.matrix_world)
    root = np.array((thing.parent or thing).matrix_world)[:3, 3]
    return flat.reshape(-1, 3) @ placed[:3, :3].T + placed[:3, 3] - root


class Head:
    """One sex's body while its head is being shaped. Every change is soft and on both sides."""

    def __init__(self, body: dict, sex: str):
        self.sex = sex
        self.points = body["points"].copy()
        ball = body["eye"]
        self.eye = (ball.min(axis=0) + ball.max(axis=0)) / 2
        self.ball = np.ptp(ball[:, 0]) / 2 * 0.985
        self.points -= (0, 0, self.eye[2])
        self.eye = self.eye - (0, 0, self.eye[2])
        self.mouth = np.zeros(2)  # its height and half its width

    def copy(self) -> "Head":
        twin = Head.__new__(Head)
        twin.__dict__.update(
            {k: np.copy(v) if k in ("points", "eye", "mouth") else v for k, v in vars(self).items()}
        )
        return twin

    def share(self, at, reach, hold: float = 0.0) -> np.ndarray:
        """How much each point belongs to the place `at`: 1 within `hold` of its `reach`, 0 past it."""
        folded = self.points.copy()
        folded[:, 0] = abs(folded[:, 0])
        away = np.linalg.norm((folded - np.array(at, float)) / (np.array(reach, float) * np.ones(3)), axis=1)
        return 1 - ease(hold, 1, away)

    def move(self, at, reach, by, hold: float = 0.0) -> None:
        share = self.share(at, reach, hold)[:, None]
        x = self.points[:, :1]
        side = np.sign(x + 1e-9) * np.minimum(1, abs(x) / 0.006)
        rest = np.tile(np.array(by[1:], float), (len(x), 1))
        self.points += share * np.concatenate([side * by[0], rest], axis=1)

    def scale(self, at, reach, by, hold: float = 0.0) -> None:
        share = self.share(at, reach, hold)[:, None]
        middle = np.tile(np.array(at, float), (len(self.points), 1))
        middle[:, 0] *= np.where(self.points[:, 0] < 0, -1, 1)
        self.points += share * (self.points - middle) * (np.array(by, float) - 1)

    def heights(self, old: list, new: list) -> None:
        """Moves the heights `old` (from the top) to `new`, evenly between them."""
        z = self.points[:, 2]
        curve = PchipInterpolator(old[::-1], new[::-1])
        inside = curve(np.clip(z, old[-1], old[0]))
        self.points[:, 2] = np.where(
            z > old[0], z + new[0] - old[0], np.where(z < old[-1], z + new[-1] - old[-1], inside)
        )

    def widths(self, heights: list, wanted: list) -> None:
        """Makes the face's outline `wanted` metres half wide at each of `heights` (from the top)."""
        now = []
        for height in heights:
            band = (abs(self.points[:, 2] - height) < 0.007) & (self.points[:, 1] < -0.06)
            now.append(abs(self.points[band, 0]).max())
        z, high, low = self.points[:, 2], heights[0], heights[-1]
        curve = PchipInterpolator(heights[::-1], (np.array(wanted) / now)[::-1])
        change = (curve(np.clip(z, low, high)) - 1) * ease(high + 0.03, high, z) * ease(low - 0.03, low, z)
        self.points[:, 0] *= 1 + change * (1 - ease(-0.06, 0.01, self.points[:, 1]))

    def set_eyes(self, by, open_to, tilt: float = 0.0) -> None:
        """Moves the eyes, scales their opening (across, up) and lifts the outer corners."""
        at = self.eye + (0, -self.ball * 0.8, 0)
        self.move(at, 0.062, by, 0.034 / 0.062)
        self.eye = self.eye + np.array(by)
        at = at + np.array(by)
        share = self.share(at, 0.052, 0.42)
        across = abs(self.points[:, 0]) - at[0]
        self.points[:, 2] += share * ((self.points[:, 2] - at[2]) * (open_to[1] - 1) + across * tilt)
        self.points[:, 0] += np.where(self.points[:, 0] < 0, -1, 1) * share * across * (open_to[0] - 1)
        self.clear_eyes()

    def clear_eyes(self, gap: float = 0.0012) -> None:
        """Lays skin that would be in the eyeballs over them (as PersonEyes does in the game)."""
        reach = self.ball + gap
        for side in (1, -1):
            middle = self.eye * (side, 1, 1)
            way = self.points - middle
            away = np.linalg.norm(way, axis=1)
            front = way[:, 1] < 0
            inside = front & (away < reach) & (away > reach * 0.55)
            rim = front & (away >= reach) & (away < reach + 0.012)
            eased = reach + (away - reach) * ease(0, 0.012, away - reach)
            for part, wanted in ((inside, np.full(len(away), reach)), (rim, eased)):
                self.points[part] = middle + way[part] / away[part][:, None] * wanted[part][:, None]

    def set_ears(self, by, move) -> None:
        middle = np.array((0.1, 0.0, -0.005))
        side = np.where(self.points[:, 0] < 0, -1, 1)
        folded = self.points.copy()
        folded[:, 0] = abs(folded[:, 0])
        away = np.linalg.norm((folded - middle)[:, 1:], axis=1)
        share = ease(0.093, 0.112, folded[:, 0]) * (1 - ease(0.055, 0.075, away))
        wanted = (folded - middle) * np.array(by) + middle + np.array(move)
        folded += (wanted - folded) * share[:, None]
        folded[:, 0] *= side
        self.points = folded

    def lips_meet(self) -> float:
        return float(self.points[list(LIPS_MEET), 2].mean())


def woman(bodies: dict) -> Head:
    head = Head(bodies["female"], "female")
    head.set_ears((0.62, 0.70, 0.70), (-0.004, 0.004, -0.004))
    head.set_eyes((0.0025, 0.002, 0), (0.98, 0.80), 0.13)
    head.scale((0, -0.150, -0.036), (0.034, 0.05, 0.034), (0.74, 0.93, 1.0), 0.2)
    head.heights(
        [0.16, 0.02, -0.018, -0.052, -0.078, -0.128, -0.168],
        [0.170, 0.02, -0.018, -0.070, -0.099, -0.152, -0.222],
    )
    head.widths(
        [0.05, 0, -0.04, -0.070, -0.099, -0.124, -0.143], [0.099, 0.101, 0.099, 0.093, 0.080, 0.063, 0.043]
    )
    head.scale((0, -0.146, -0.099), (0.050, 0.05, 0.030), (1.14, 0.9, 1.0), 0.3)
    head.mouth = np.array((-0.099, 0.029))
    return head


def man(bodies: dict) -> Head:
    head = Head(bodies["male"], "male")
    head.set_ears((0.62, 0.74, 0.78), (-0.004, 0.004, -0.004))
    head.set_eyes((0.0045, 0.002, 0), (0.86, 0.62), 0.04)
    head.scale((0, -0.155, -0.040), (0.062, 0.055, 0.045), (0.70, 0.90, 1.0), 0.45)
    head.heights(
        [0.165, 0.02, -0.018, -0.056, -0.088, -0.160, -0.195],
        [0.176, 0.02, -0.018, -0.072, -0.106, -0.174, -0.238],
    )
    head.widths(
        [0.05, 0, -0.04, -0.072, -0.108, -0.135, -0.160], [0.102, 0.104, 0.101, 0.095, 0.087, 0.073, 0.050]
    )
    head.mouth = np.array((-0.106, 0.034))
    return head
