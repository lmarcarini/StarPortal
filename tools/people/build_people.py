"""Builds the 3D people: two bodies with a skeleton, clothes, hair and movements, ready for the
game to put together from a person's appearance record (src/ui/portrait/body3d/).

    pip install bpy numpy scipy pillow
    git clone --depth 1 https://github.com/makehumancommunity/makehuman
    curl -O https://download.blender.org/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.4.1.zip
    python tools/people/build_people.py path/to/makehuman/makehuman/data path/to/human_base_meshes_bundle.blend ["" _far _near]

Writes art/3d/people/person_female.glb, person_male.glb and the paint (*.png). The body starts from
MakeHuman's base mesh and shape targets, the head from the stylised bodies of Blender's Human Base
Meshes; both are CC0. The faces, clothes, hair, paint and movements are made here. Each piece is a
mesh of its own with the shapes it follows (faces.py, and the body's age and build) as morph targets;
its vertex colours hold how open the air is or, for hair, how light the lock is (red), and what
heads.py calls the tone, or leather and trousers (green, blue).
"""

import multiprocessing
import os
import sys

import shapes  # noqa: I001  (loads bpy before numpy's friends)
import masks
import numpy as np
from base import BONE_INDEX, BONES, Base
from garments import Maker, garment_uv, smooth
from glb import Glb
from hair import hairlines
from heads import HeadMaker
from mathutils import Vector
from movement import CYCLES, bake
from paint import paint_all
from sculpt import read_bodies
from shapes import Tie

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "3d", "people")
FORK = multiprocessing.get_context("fork")
# The levels of detail, by the end of the file's name: the share of the Gate hall's triangles in the
# clothes, and HeadMaker's level. "_far" is for the base's cut-away, "_near" for portraits, which have
# shoulders of their own and no other clothes.
LEVELS = {
    "": (
        0.85,
        {
            "head": 1700,
            "hair": 2300,
            "trim": 0.3,
            "eye": 8,
            "curls": {"count": 0.17, "size": 1.9, "rings": 5, "sides": 3},
        },
    ),
    "_far": (
        0.36,
        {
            "head": 480,
            "hair": 420,
            "trim": 0.1,
            "eye": 3,
            "curls": {"count": 0.07, "size": 2.6, "rings": 4, "sides": 3},
        },
    ),
    "_near": (
        1.0,
        {
            "head": 0,
            "hair": 0,
            "trim": 1.0,
            "eye": 24,
            "curls": {"count": 1.0, "size": 1.0, "rings": 10, "sides": 5},
        },
    ),
}
WORN = ("top_shirt", "trousers", "boots", "hands", "head", "bust")
# Decimetres of the body to a metre of the stylised head: a head a little larger than life.
SIZE = 7.87
# The height, in the stylised head's metres, at which its neck is put on the body's.
NECK_AT = -0.175
# How far inside its collar a neck stays, in decimetres.
COLLAR_ROOM = 0.07
# Points of the body itself in the base mesh; the eyes and helpers come after.
SKIN_POINTS = 13380
BODIES = {}


def make_clothes(base: Base, detail: float) -> dict:
    """The clothes and hands on the base mesh: {name: {points, tris, host, uv, kind}}."""
    maker = Maker(base.points, base.faces, detail)
    pieces = {}

    def add(name, piece, uv, kind):
        pieces[name] = {**piece, "uv": uv, "kind": kind}

    for name in ("shirt", "jacket", "coat"):
        piece = getattr(maker, name)()
        add(f"top_{name}", piece, garment_uv(piece, "upper"), "cloth")
    for name, kind in (("trousers", "legs"), ("belt", "leather"), ("boots", "leather")):
        piece = getattr(maker, name)()
        add(name, piece, garment_uv(piece, "lower"), kind)
    hands = maker.hands()
    add("hands", hands, np.tile((0.5, 0.98), (len(hands["tris"]), 3, 1)), "skin")
    for piece in pieces.values():
        piece["tie"] = Tie(base.points, piece["host"], piece["points"])
        share = piece["tie"].follow(base.weights)
        piece["bones"] = _tail_weights(piece["points"], share) if piece.get("tail") else share
    return pieces


def _tail_weights(points: np.ndarray, share: np.ndarray) -> np.ndarray:
    """A coat's skirt hangs from the hips and is pushed by the thigh on its side."""
    y, x = points[:, 1], points[:, 0]
    low = smooth(1.7, 0.6, y) * (abs(x) < 2.6)
    legs = smooth(1.2, -1.6, y) * 0.96
    left = smooth(-0.6, 0.6, x)
    hang = np.zeros_like(share)
    hang[:, BONE_INDEX["hips"]] = 1 - legs
    hang[:, BONE_INDEX["leg.L"]] = legs * left
    hang[:, BONE_INDEX["leg.R"]] = legs * (1 - left)
    return share * (1 - low[:, None]) + hang * low[:, None]


def dressed(base: Base, clothes: dict, points: np.ndarray, changes: dict) -> dict:
    """The clothes on a body with `points`: {name: {points, tris, uv, kind, bones, shapes, tone}}."""
    out = {}
    for name, piece in clothes.items():
        tie = piece["tie"]
        ink = float(piece["kind"] == "leather"), float(piece["kind"] == "legs")
        out[name] = {
            "points": tie.follow(points) + tie.away,
            "tris": piece["tris"],
            "uv": piece["uv"],
            "kind": "skin" if piece["kind"] == "skin" else "cloth",
            "bones": piece["bones"],
            "shapes": {shape: tie.follow(change) for shape, change in changes.items()},
            "tone": np.tile((1.0, *ink), (len(piece["points"]), 1)),
        }
    return out


def headed(made: dict, base: Base, points: np.ndarray, joints: np.ndarray, head) -> dict:
    """The pieces of heads.py, put on a body with `points` where its own head is."""
    eyes = np.unique([i for side in "lr" for face in base.faces[f"helper-{side}-eye"] for i in face])
    neck = _middle_of(points[:SKIN_POINTS], joints[BONE_INDEX["neck"], 1] + 0.35)
    own = _middle_of(head.head.points[:, [0, 2, 1]] * (1, 1, -1), NECK_AT)
    to_body = lambda p: p[:, [0, 2, 1]] * (1, 1, -1) * SIZE
    shift = np.array([0, points[eyes, 1].mean(), neck - own * SIZE])
    out = {}
    for name, piece in made.items():
        placed = to_body(piece["points"]) + shift
        out[name] = {
            **piece,
            "points": placed,
            "bones": _head_weights(name, piece["kind"], placed, joints),
            "shapes": {shape: to_body(change) for shape, change in piece["shapes"].items()},
        }
    return out


def tuck(head: dict, top: dict, joints: np.ndarray) -> None:
    """Draws the neck in until it is inside the collar of `top`, whatever build the wearer has."""
    points, low = head["points"], joints[BONE_INDEX["neck"], 1]
    near = np.flatnonzero(points[:, 1] < joints[BONE_INDEX["head"], 1])
    rim = top["points"][top["points"][:, 1] > low, 2]
    middle = np.array([0, 0, (rim.min() + rim.max()) / 2])
    way = (points[near] - middle) * (1, 0, 1)
    far = np.linalg.norm(way, axis=1)
    way /= np.maximum(far, 1e-6)[:, None]
    room = np.full(len(near), np.inf)
    for change in (0, *top["shapes"].values()):
        cloth = shapes.tree(top["points"] + change, top["tris"])
        for i, at in enumerate(near):
            # The neck has few corners, so each keeps clear of what is a little over and under it too.
            # Not quite from the middle, as a ray slips between triangles along the front's seam.
            start = Vector(points[at] * (0, 1, 0) + middle)
            for rise in (0.3, 0.15, 0, -0.15):
                hit = cloth.ray_cast(start + Vector((0.004, rise, 0)), Vector(way[i]))
                if hit[0] is not None:
                    room[i] = min(room[i], hit[3])
    over = np.maximum(0, far - np.maximum(room - COLLAR_ROOM, 0.1))
    over[(over > 0.3) & (points[near, 1] > low + 0.2)] = 0  # the chin, which stands out over a collar
    points[near] -= way * over[:, None]


def _middle_of(points: np.ndarray, height: float) -> float:
    """How far forward the middle of the neck is at `height`."""
    near = (abs(points[:, 1] - height) < 0.012 * max(1.0, abs(height))) & (
        abs(points[:, 0]) < 0.02 * max(1.0, abs(height))
    )
    return float((points[near, 2].min() + points[near, 2].max()) / 2)


def _head_weights(name: str, kind: str, points: np.ndarray, joints: np.ndarray) -> np.ndarray:
    share = np.zeros((len(points), len(BONES)))
    if kind == "cloth":  # a portrait's shoulders
        share[:, BONE_INDEX["chest"]] = 1
        return share
    neck, head = joints[BONE_INDEX["neck"], 1], joints[BONE_INDEX["head"], 1]
    y = points[:, 1]
    if not name.startswith("hair_"):  # what is on the face moves with its skin
        top, low = smooth(head - 0.35, head + 0.35, y), smooth(neck + 0.3, neck - 0.3, y)
    else:  # hanging hair rests on the shoulders
        low = smooth(head - 0.2, head - 1.4, y) * 0.5
        top = 1 - low
    share[:, BONE_INDEX["head"]] = top
    share[:, BONE_INDEX["chest"]] = low
    share[:, BONE_INDEX["neck"]] = np.maximum(0, 1 - top - low)
    return share


def openness_of(pieces: dict) -> None:
    """How shut in each point is by the body and the clothes most people wear; hair is not."""
    around = [name for name in WORN if name in pieces]
    points, tris, start = [], [], 0
    for name in around:
        points.append(pieces[name]["points"])
        tris.append(pieces[name]["tris"] + start)
        start += len(points[-1])
    around = shapes.tree(np.concatenate(points), np.concatenate(tris))
    for piece in pieces.values():
        if piece["kind"] in ("cloth", "skin"):
            facing = shapes.normals(piece["points"], piece["tris"])
            piece["tone"][:, 0] = shapes.openness(piece["points"], facing, around, 2.2)


def write_sex(base: Base, clothes: dict, sex: str, level: str) -> None:
    points, changes = base.shaped(sex)
    boots = clothes["boots"]
    under = boots["tie"].follow(points) + boots["tie"].away
    points = points - (0, under[:, 1].min(), 0)  # feet on the origin
    under = boots["tie"].follow(points) + boots["tie"].away
    joints = base.joints(points)
    near = level == "_near"
    head = HeadMaker(BODIES, sex, LEVELS[level][1])
    pieces = {} if near else dressed(base, clothes, points, changes)
    pieces.update(headed(head.pieces(near), base, points, joints, head))
    if not near:
        for top in ("top_shirt", "top_jacket"):
            tuck(pieces["head"], pieces[top], joints)
    openness_of(pieces)
    out = Glb()
    out.skeleton(BONES, joints)
    for name, piece in pieces.items():
        out.mesh(name, _finished(piece))
    _animate(out, under, joints)
    path = os.path.join(OUT, f"person_{sex}{level}.glb")
    out.write(path)
    most = ", ".join(f"{name} {len(piece['tris'])}" for name, piece in pieces.items())
    print(f"{path}: {os.path.getsize(path) // 1024} KB; triangles: {most}")
    if near:
        masks.paint_face(head.head, head.skin, hairlines, os.path.join(OUT, f"face_{sex}"))


def _finished(piece: dict) -> dict:
    """A piece as glb.py wants it: split where the paint has a seam."""
    points, tris = piece["points"], piece["tris"]
    source, split, uvs = shapes.split_seams(points, tris, piece["uv"])
    facing = shapes.normals(points, tris)
    morphs = {}
    for shape, moved in piece["shapes"].items():
        turned = None
        if piece["kind"] != "hair":  # locks hardly turn, and are most of the file
            turned = (shapes.normals(points + moved, tris) - facing)[source]
        morphs[shape] = (moved[source], turned)
    top = np.argsort(-piece["bones"], axis=1)[:, :4]
    weights = np.take_along_axis(piece["bones"], top, axis=1)
    shade = np.zeros((len(source), 4))
    shade[:, 3] = 1.0
    shade[:, : piece["tone"].shape[1]] = piece["tone"][source]
    return {
        "points": points[source],
        "normals": facing[source],
        "uvs": uvs,
        "shade": np.clip(shade, 0, 1),
        "bones": top[source],
        "weights": (weights / weights.sum(axis=1, keepdims=True))[source],
        "triangles": split,
        "shapes": morphs,
    }


def _animate(out: Glb, under: np.ndarray, joints: np.ndarray) -> None:
    """Bakes every movement; `under` is the boots' points."""
    soles = {}
    for side, sign in (("L", 1), ("R", -1)):
        mine = under[(under[:, 0] * sign > 0) & (under[:, 1] < under[:, 1].min() + 0.35)]
        soles[f"foot.{side}"] = mine[mine[:, 2] < joints[BONE_INDEX[f"toes.{side}"], 2]]
        soles[f"toes.{side}"] = mine[mine[:, 2] >= joints[BONE_INDEX[f"toes.{side}"], 2]]
    soles["hips"] = joints[0] + np.array([(0.5, -1.5, -0.6), (-0.5, -1.5, -0.6)])
    for name in CYCLES:
        out.animation(name, *bake(name, joints, soles))


def write_level(base: Base, level: str) -> None:
    clothes = make_clothes(base, LEVELS[level][0])
    side_by_side([(write_sex, (base, clothes, sex, level)) for sex in ("female", "male")])


def side_by_side(work: list) -> None:
    """Runs each (function, arguments) of `work` in a process of its own; stops if one fails."""
    jobs = [FORK.Process(target=call, args=args) for call, args in work]
    for job in jobs:
        job.start()
    for job in jobs:
        job.join()
    if any(job.exitcode for job in jobs):
        sys.exit("some of the people were not written")


def main() -> None:
    base = Base(sys.argv[1])
    BODIES.update(read_bodies(sys.argv[2]))
    os.makedirs(OUT, exist_ok=True)
    levels = sys.argv[3:] or list(LEVELS)
    side_by_side([(paint_all, (OUT,))] + [(write_level, (base, level)) for level in levels])


if __name__ == "__main__":
    main()
