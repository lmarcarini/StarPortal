"""The body everything is made from: MakeHuman's base mesh, shape targets, joints and weights.

All of that data is CC0 (LICENSE.md, section C, of github.com/makehumancommunity/makehuman). Only
the data files are read; none of MakeHuman's code is used. Units are decimetres, +Y up, +Z the way
the person faces, +X the person's left.
"""

import json
import os

import numpy as np

UNITS = "expression/units/caucasian/"
RACES = ("african", "asian", "caucasian")

# Our bones: name, parent, the MakeHuman bones whose weights it takes, the joint it turns about.
BONES = [
    ("hips", None, ("root", "pelvis.L", "pelvis.R", "spine05"), "root"),
    ("spine", "hips", ("spine04", "spine03"), "spine04"),
    ("chest", "spine", ("spine02", "spine01", "breast.L", "breast.R"), "spine02"),
    ("neck", "chest", ("neck01", "neck02", "neck03"), "neck01"),
    ("head", "neck", ("head",), "head"),
]
for _s in ("L", "R"):
    BONES += [
        (f"shoulder.{_s}", "chest", (f"clavicle.{_s}", f"shoulder01.{_s}"), f"clavicle.{_s}"),
        (f"arm.{_s}", f"shoulder.{_s}", (f"upperarm01.{_s}", f"upperarm02.{_s}"), f"upperarm01.{_s}"),
        (f"forearm.{_s}", f"arm.{_s}", (f"lowerarm01.{_s}", f"lowerarm02.{_s}"), f"lowerarm01.{_s}"),
        (f"hand.{_s}", f"forearm.{_s}", (f"wrist.{_s}",), f"wrist.{_s}"),
        (f"fingers.{_s}", f"hand.{_s}", (), f"finger3-1.{_s}"),
        (f"leg.{_s}", "hips", (f"upperleg01.{_s}", f"upperleg02.{_s}"), f"upperleg01.{_s}"),
        (f"shin.{_s}", f"leg.{_s}", (f"lowerleg01.{_s}", f"lowerleg02.{_s}"), f"lowerleg01.{_s}"),
        (f"foot.{_s}", f"shin.{_s}", (f"foot.{_s}",), f"foot.{_s}"),
        (f"toes.{_s}", f"foot.{_s}", (), f"toe2-1.{_s}"),
    ]
BONE_INDEX = {bone[0]: i for i, bone in enumerate(BONES)}

# The shapes a person's record can ask for: name to {target file: weight}. "l-" targets bring
# their "r-" twin. {sex} is filled in.
SHAPES = {
    "head_round": {"head/head-round": 0.9, "head/head-fat-incr": 0.25},
    "head_oval": {"head/head-oval": 0.7},
    "head_square": {"head/head-square": 0.9},
    "head_long": {"head/head-rectangular": 0.6, "head/head-scale-vert-incr": 0.45},
    "face_width": {"head/head-scale-horiz-incr": 0.35},
    "jaw_narrow": {"chin/chin-width-decr": 0.8, "chin/chin-triangle": 0.4},
    "jaw_broad": {"chin/chin-width-incr": 0.7, "chin/chin-height-incr": 0.2},
    "jaw_angular": {"chin/chin-bones-incr": 0.9, "chin/chin-prominent-incr": 0.4},
    "eyes_small": {"eyes/l-eye-scale-decr": 0.5},
    "eyes_round": {"eyes/l-eye-height2-incr": 0.45, "eyes/l-eye-scale-incr": 0.2},
    "eyes_narrow": {"eyes/l-eye-height2-decr": 0.6},
    "nose_short": {"nose/nose-scale-vert-decr": 0.6, "nose/nose-point-up": 0.4},
    "nose_long": {"nose/nose-scale-vert-incr": 0.3, "nose/nose-scale-depth-incr": 0.25},
    "nose_wide": {"nose/nose-scale-horiz-incr": 0.7, "nose/nose-flaring-incr": 0.5},
    "mouth_thin": {
        "mouth/mouth-upperlip-height-decr": 0.7,
        "mouth/mouth-lowerlip-height-decr": 0.7,
        "mouth/mouth-scale-horiz-decr": 0.2,
    },
    "mouth_wide": {"mouth/mouth-scale-horiz-incr": 0.7},
    # What the record does not say; the game draws these from the person's own seed, -1 to 1.
    "own_smile": {"mouth/mouth-angles-up": 0.3},
    "own_brows": {UNITS + "eyebrows-left-up": 0.35},
    "own_gap": {"eyes/l-eye-trans-out": 0.2},
    "own_slant": {"eyes/l-eye-corner2-up": 0.6},
    "own_bridge": {"nose/nose-hump-incr": 0.3, "nose/nose-width1-incr": 0.3},
    "own_cheeks": {"cheek/l-cheek-bones-incr": 0.6, "cheek/l-cheek-volume-decr": 0.4},
    "own_chin": {"chin/chin-height-incr": 0.35, "chin/chin-prominent-incr": 0.3},
    "own_lips": {"mouth/mouth-lowerlip-volume-incr": 0.5, "mouth/mouth-upperlip-volume-incr": 0.5},
}
# A composed face at rest, as in the drawn portraits: a level mouth and quiet, deep-set eyes.
CALM = {
    "eyes/l-eye-scale-incr": 1.4,
    UNITS + "eye-left-closure": 0.0,
    "nose/nose-scale-depth-decr": 0.15,
    "nose/nose-scale-horiz-decr": 0.45,
    "forehead/forehead-nubian-incr": 0.15,
    "eyebrows/eyebrows-trans-backward": 0.35,
    "mouth/mouth-angles-up": 0.7,
    "eyes/l-eye-corner2-up": 0.5,
    "eyes/l-eye-height2-incr": 0.5,
    UNITS + "eyebrows-left-inner-up": 0.05,
    "eyes/l-eye-push1-in": 0.15,
    "eyes/l-eye-trans-in": 0.12,
}


# What makes the average woman's face hers, over MakeHuman's own difference: a smaller jaw and chin,
# a flat brow ridge under fine brows, almond eyes, a finer nose and fuller lips.
HERS = {
    "chin/chin-width-decr": 0.7,
    "chin/chin-triangle": 0.25,
    "chin/chin-bones-decr": 0.8,
    "chin/chin-prominent-decr": 0.3,
    "eyebrows/eyebrows-trans-backward": 0.7,
    "forehead/forehead-nubian-incr": 0.25,
    "nose/nose-scale-horiz-decr": 0.35,
    "nose/nose-hump-decr": 0.5,
    "nose/nose-point-up": 0.1,
    "nose/nose-scale-depth-decr": 0.2,
    "eyes/l-eye-scale-incr": 0.4,
    "eyes/l-eye-corner2-up": 0.7,
    "cheek/l-cheek-bones-incr": 0.35,
    "cheek/l-cheek-volume-incr": 0.35,
    "mouth/mouth-lowerlip-volume-incr": 0.8,
    "mouth/mouth-lowerlip-height-incr": 0.5,
    "mouth/mouth-upperlip-height-incr": 0.5,
    "mouth/mouth-scale-horiz-decr": 0.3,
    "mouth/mouth-upperlip-volume-incr": 0.45,
    "mouth/mouth-cupidsbow-incr": 0.4,
}


# Points of the body itself in the base mesh; the eyes and helpers come after.
SKIN_POINTS = 13380


class Base:
    """The base mesh with one sex's shape, and the difference each of SHAPES makes to it."""

    def __init__(self, data: str):
        self.data = data
        self.points, self.faces = _read_obj(os.path.join(data, "3dobjs", "base.obj"))
        rig = json.load(open(os.path.join(data, "rigs", "default.mhskel")))
        self.rig = rig
        self.weights = self._weights()

    def target(self, path: str) -> np.ndarray:
        out = np.zeros_like(self.points)
        with open(os.path.join(self.data, "targets", path + ".target")) as lines:
            for line in lines:
                if line.startswith("#") or not line.strip():
                    continue
                index, x, y, z = line.split()[:4]
                out[int(index)] = (float(x), float(y), float(z))
        return out

    def _macro(self, sex: str, age: str, body: str) -> np.ndarray:
        total = self.target(f"macrodetails/universal-{sex}-{age}-{body}")
        for race in RACES:
            total = total + self.target(f"macrodetails/{race}-{sex}-{age}") / len(RACES)
        return total

    def shaped(self, sex: str) -> tuple:
        """The average adult of `sex`, and {shape: difference}."""
        average = "averagemuscle-averageweight"
        adult = self._macro(sex, "young", average)
        ideal = self.target(f"macrodetails/proportions/{sex}-young-{average}-idealproportions")
        shapes = {
            "older": 0.75 * (self._macro(sex, "old", average) - adult),
            "slim": 0.7 * (self._macro(sex, "young", "averagemuscle-minweight") - adult),
            "broad": 0.6 * (self._macro(sex, "young", "maxmuscle-averageweight") - adult)
            + 0.25 * (self._macro(sex, "young", "averagemuscle-maxweight") - adult),
        }
        for name, parts in SHAPES.items():
            shapes[name] = self._mix(parts)
        whole = self.points + adult + 0.6 * ideal + self._mix(CALM)
        if sex == "female":
            whole = whole + self._mix(HERS)
            shapes["older"] = shapes["older"] * 0.75
            for name in ("jaw_broad", "jaw_angular"):
                shapes[name] = shapes[name] * 0.45
        return self._bigger_head(self._almond_eyes(whole)), shapes

    def _mix(self, parts: dict) -> np.ndarray:
        total = np.zeros_like(self.points)
        for path, weight in parts.items():
            total += weight * self.target(path)
            for left, right in (("/l-", "/r-"), ("-left-", "-right-")):
                if left in path:
                    total += weight * self.target(path.replace(left, right))
        return total

    def _almond_eyes(self, whole: np.ndarray) -> np.ndarray:
        """Lids a little farther apart, the outer corner a little higher; the eyeballs stay round."""
        out = whole.copy()
        for sign in (1, -1):
            away = np.hypot(self.points[:, 0] * sign - 0.31, self.points[:, 1] - 7.28)
            share = np.clip((0.36 - away) / 0.2, 0, 1) * (self.points[:, 2] > 1.0)
            share[SKIN_POINTS:] = 0
            share = (share * share * (3 - 2 * share))[:, None]
            middle = np.average(whole, axis=0, weights=share[:, 0])
            off = whole - middle
            out[:, 1:2] += share * (off[:, 1:2] * 0.02 + off[:, 0:1] * sign * 0.09 - 0.008)
        return out

    def _bigger_head(self, points: np.ndarray) -> np.ndarray:
        """A head a little larger than life, so that faces read from across the Gate hall."""
        grown = np.clip((self.points[:, 1] - 5.9) / 0.5, 0.0, 1.0) * (abs(self.points[:, 0]) < 1.3)
        middle = points[(self.points[:, 1] > 6.0) & (self.points[:, 1] < 6.2)].mean(axis=0)
        return points + (points - middle) * 0.09 * grown[:, None]

    def joints(self, points: np.ndarray) -> np.ndarray:
        """Where each of BONES turns, for a body with `points`."""
        out = []
        for _name, _parent, _sources, at in BONES:
            head = self.rig["bones"][at]["head"]
            out.append(points[self.rig["joints"][head]].mean(axis=0))
        return np.array(out)

    def _weights(self) -> np.ndarray:
        """(vertices, bones) of the body; helper geometry is filled in by nearest body vertex."""
        table = json.load(open(os.path.join(self.data, "rigs", "default_weights.mhw")))["weights"]
        owner = {}
        for name, _parent, sources, _at in BONES:
            for source in sources:
                owner[source] = name
        out = np.zeros((len(self.points), len(BONES)))
        for source, pairs in table.items():
            bone = owner.get(source) or _fallback(source)
            for index, weight in pairs:
                out[int(index), BONE_INDEX[bone]] += weight
        from scipy.spatial import cKDTree

        body = np.unique(np.concatenate([np.array(f) for f in self.faces["body"]]))
        far, near = cKDTree(self.points[body]).query(self.points, k=4)
        share = 1.0 / np.maximum(far, 1e-4)
        share /= share.sum(axis=1, keepdims=True)
        smooth = (out[body][near] * share[..., None]).sum(axis=1)
        helpers = np.ones(len(self.points), bool)
        helpers[body] = False
        out[helpers] = smooth[helpers]
        return out / np.maximum(out.sum(axis=1, keepdims=True), 1e-9)


def _fallback(source: str) -> str:
    side = source[-1]
    if source.startswith(("finger1", "metacarpal")):
        return f"hand.{side}"
    if source.startswith("finger"):
        return f"fingers.{side}"
    if source.startswith("toe"):
        return f"toes.{side}"
    return "head"


def _read_obj(path: str) -> tuple:
    points, faces, group = [], {}, ""
    for line in open(path):
        if line.startswith("v "):
            points.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("g "):
            group = line.split()[1]
        elif line.startswith("f "):
            face = [int(part.split("/")[0]) - 1 for part in line.split()[1:]]
            faces.setdefault(group, []).append(face)
    return np.array(points), faces
