"""Builds the 3D people: two bodies with a skeleton, clothes, hair and movements, ready for the
game to put together from a person's appearance record (src/ui/portrait/body3d/).

    pip install bpy numpy scipy pillow
    git clone --depth 1 https://github.com/makehumancommunity/makehuman
    python tools/people/build_people.py path/to/makehuman/makehuman/data ["" _far _near]

Writes art/3d/people/person_female.glb, person_male.glb and the paint (*.png). The body starts from
MakeHuman's base mesh and shape targets, which are CC0; the clothes, hair, paint and movements are
made here. Each piece is a mesh of its own with the shapes of base.SHAPES as morph targets;
its vertex colours hold how open the air is (red), leather or brows (green) and trousers
(blue).
"""

import multiprocessing
import os
import sys

import shapes  # noqa: I001  (loads bpy before numpy's friends)
import numpy as np
from base import BONE_INDEX, BONES, Base
from garments import Maker, eye_uv, garment_uv, head_uv, smooth
from glb import Glb
from hair import Barber, strand_uv
from movement import CYCLES, bake
from paint import paint_all

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "3d", "people")
FORK = multiprocessing.get_context("fork")
# The levels of detail, by the end of the file's name: the share of the Gate hall's triangles, and
# the pieces left out. "_far" is for the base's cut-away, "_near" for portraits (head and chest).
LEVELS = {
    "": (1.0, ()),
    "_far": (0.36, ()),
    "_near": (6.0, ("trousers", "belt", "boots", "hands")),
}
FACE_ONLY = ("head", "eyes", "hair", "beard", "brows", "wear")


def make_pieces(base: Base, detail: float) -> dict:
    """Every piece on the base mesh: {name: {points, tris, host, uv, kind}}."""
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
    hands, head, eyes = maker.hands(), maker.head(), maker.eyeballs()
    add("hands", hands, np.full((len(hands["tris"]), 3, 2), 0.02), "skin")
    add("head", head, head_uv(head), "skin")
    add("eyes", eyes, eye_uv(eyes), "eyes")
    barber = Barber(base.points, head["host"], detail)
    for prefix, group in (
        ("hair", barber.styles()),
        ("beard", barber.beards()),
        ("brows", barber.brows()),
        ("wear", barber.accessories()),
    ):
        for name, piece in group.items():
            add(f"{prefix}_{name}", piece, strand_uv(piece), prefix)
    return pieces


def bone_weights(base: Base, piece: dict, tie) -> tuple:
    share = tie.follow(base.weights)
    if piece.get("tail"):
        share = _tail_weights(piece["points"], share)
    if piece["kind"] in ("hair", "beard", "brows", "wear", "eyes"):
        share[:] = 0
        share[:, BONE_INDEX["head"]] = 1
        drop = smooth(6.6, 5.6, piece["points"][:, 1]) * 0.5
        share[:, BONE_INDEX["head"]] -= drop
        share[:, BONE_INDEX["chest"]] += drop
    top = np.argsort(-share, axis=1)[:, :4]
    weights = np.take_along_axis(share, top, axis=1)
    return top, weights / weights.sum(axis=1, keepdims=True)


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


def openness_of(pieces: dict) -> None:
    """How shut in each point is by the body and the clothes most people wear."""
    worn = ("top_shirt", "trousers", "boots", "hands", "head")
    points, tris, start = [], [], 0
    for name in worn:
        points.append(pieces[name]["points"])
        tris.append(pieces[name]["tris"] + start)
        start += len(points[-1])
    around = shapes.tree(np.concatenate(points), np.concatenate(tris))
    for piece in pieces.values():
        facing = shapes.normals(piece["points"], piece["tris"])
        piece["open"] = shapes.openness(piece["points"], facing, around, 2.2)


def stiff(points: np.ndarray, moved: np.ndarray) -> np.ndarray:
    """`moved` as an even stretch and turn of `points`, so that a frame does not bend with the face."""
    known = np.column_stack([points, np.ones(len(points))])
    return known @ np.linalg.lstsq(known, moved, rcond=None)[0]


def write_sex(base: Base, pieces: dict, sex: str, level: str) -> None:
    points, changes = base.shaped(sex)
    boots = pieces["boots"]
    # Feet on the origin.
    points = points - (0, (boots["tie"].follow(points) + boots["tie"].away)[:, 1].min(), 0)
    joints = base.joints(points)
    out = Glb()
    out.skeleton(BONES, joints)
    count = 0
    for name, piece in pieces.items():
        if name in LEVELS[level][1]:
            continue
        tie, tris, kind = piece["tie"], piece["tris"], piece["kind"]
        placed = tie.follow(points) + tie.away
        if name == "wear_glasses":
            placed = stiff(piece["points"], placed)
        source, split, uvs = shapes.split_seams(placed, tris, piece["uv"])
        facing = shapes.normals(placed, tris)
        morphs = {}
        for shape, change in changes.items():
            on_face = "_" in shape
            if on_face and piece["kind"] not in FACE_ONLY and name != "head":
                continue
            if kind == "hair" and shape.split("_")[0] not in ("head", "face", "older", "slim", "broad"):
                continue
            moved = tie.follow(change)
            if name == "wear_glasses":
                moved = stiff(piece["points"], moved)
            if abs(moved).max() < 0.002:
                continue
            turned = None
            if kind != "hair":  # locks hardly turn, and are most of the file
                turned = (shapes.normals(placed + moved, tris) - facing)[source]
            morphs[shape] = (moved[source], turned)
        bones, weights = piece["skin"]
        shade = np.ones((len(source), 4))
        shade[:, 0] = piece["open"][source]
        shade[:, 1] = float(kind in ("leather", "brows"))
        shade[:, 2] = float(kind == "legs")
        if "edge" in piece:
            shade[:, 2] = piece["edge"][source]
            shade[:, 3] = piece.get("solid", np.ones(len(placed)))[source]
        elif kind in ("hair", "beard", "brows", "wear"):
            shade[:, 2] = 1.0
        out.mesh(
            name,
            {
                "points": placed[source],
                "normals": facing[source],
                "uvs": uvs,
                "shade": shade,
                "bones": bones[source],
                "weights": weights[source],
                "triangles": split,
                "shapes": morphs,
            },
        )
        count += len(split)
    _animate(out, boots["tie"].follow(points) + boots["tie"].away, joints)
    path = os.path.join(OUT, f"person_{sex}{level}.glb")
    out.write(path)
    print(f"{path}: {count} triangles in all pieces, {os.path.getsize(path) // 1024} KB, {points[:13380, 1].max() / 10:.2f} m tall")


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
    pieces = make_pieces(base, LEVELS[level][0])
    openness_of(pieces)
    for name, piece in pieces.items():
        piece["tie"] = shapes.Tie(base.points, piece["host"], piece["points"])
        piece["skin"] = bone_weights(base, piece, piece["tie"])
        print(f"{name:16s} {len(piece['tris']):5d} triangles")
    side_by_side([(write_sex, (base, pieces, sex, level)) for sex in ("female", "male")])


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
    os.makedirs(OUT, exist_ok=True)
    levels = sys.argv[2:] or list(LEVELS)
    side_by_side([(paint_all, (OUT,))] + [(write_level, (base, level)) for level in levels])


if __name__ == "__main__":
    main()
