"""Bakes the movements of `field.py` for both bodies: art/3d/people/field_female.glb and _male.glb.

    python3 tools/people/build_field.py [art/3d/people]

Needs only numpy. The skeleton is read from person_<sex>.glb, so run it again after build_people.py
changes the bodies. Each file holds that skeleton, with the bones "prop" and "tool" for what is in
the hands, and the movements: no body.
"""

import json
import struct
import sys

import numpy as np
from base import BONE_INDEX, BONES
from field import MOVES, Body
from glb import Glb

FPS = 12.0
THINGS = ("prop", "tool")
PARENTS = {bone[0]: bone[1] for bone in BONES}


def read_joints(path: str) -> dict:
    """Where each bone of the model at `path` turns, in metres."""
    with open(path, "rb") as file:
        raw = file.read()
    (length,) = struct.unpack("<I", raw[12:16])
    nodes = json.loads(raw[20 : 20 + length])["nodes"][: len(BONES)]
    out = {}
    for (name, parent, *_), node in zip(BONES, nodes):
        above = out[parent] if parent else np.zeros(3)
        out[name] = above + np.array(node["translation"])
    return out


def bake(name: str, joints: dict) -> tuple:
    make, seconds = MOVES[name]
    count = round(seconds * FPS)
    times = np.linspace(0.0, seconds, count + 1)
    hips = BONE_INDEX["hips"]
    things = {len(BONES) + i: thing for i, thing in enumerate(THINGS)}
    turns = {i: np.tile([0.0, 0, 0, 1], (count + 1, 1)) for i in range(len(BONES) + len(THINGS))}
    moves = {i: np.zeros((count + 1, 3)) for i in (hips, *things)}
    for k in range(count + 1):
        body = Body(joints, PARENTS)
        make(body, (k / count) % 1.0)
        for i, (bone, parent, *_rest) in enumerate(BONES):
            above = body.turned(parent) if parent else np.eye(3)
            turns[i][k] = _near(quaternion(above.T @ body.turned(bone)), turns[i], k)
        moves[hips][k] = body.hips
        around = body.turned("hips")
        for i, thing in things.items():
            place, turned = body.things.get(thing, (body.hips, np.eye(3)))
            moves[i][k] = around.T @ (place - body.hips)
            turns[i][k] = _near(quaternion(around.T @ turned), turns[i], k)
    return times, turns, moves


def quaternion(m: np.ndarray) -> np.ndarray:
    """The turn `m` as (x, y, z, w); right for half turns too."""
    x, y, z = m[0, 0], m[1, 1], m[2, 2]
    squares = np.array([1 + x - y - z, 1 - x + y - z, 1 - x - y + z, 1 + x + y + z])
    k = int(np.argmax(squares))
    far = 2 * np.sqrt(squares[k])
    a, b, c = m[2, 1], m[0, 2], m[1, 0]
    d, e, f = m[1, 2], m[2, 0], m[0, 1]
    rows = [
        (squares[0], f + c, b + e, a - d),
        (f + c, squares[1], a + d, b - e),
        (b + e, a + d, squares[2], c - f),
        (a - d, b - e, c - f, squares[3]),
    ]
    return np.array(rows[k]) / far


def _near(q: np.ndarray, before: np.ndarray, k: int) -> np.ndarray:
    return -q if k and np.dot(q, before[k - 1]) < 0 else q


def write(folder: str, sex: str) -> None:
    joints = read_joints(f"{folder}/person_{sex}.glb")
    bones = [(bone[0], bone[1]) for bone in BONES] + [(thing, "hips") for thing in THINGS]
    places = np.array([joints[bone[0]] for bone in BONES] + [joints["hips"]] * len(THINGS))
    out = Glb()
    out.doc["asset"]["generator"] = "tools/people/build_field.py"
    out.skeleton(bones, places * 10.0)
    # The game reads a skeleton only where something wears it: one speck of a triangle.
    out.mesh(
        "speck",
        {
            "points": np.eye(3) * 0.001,
            "normals": np.tile([0.0, 1.0, 0.0], (3, 1)),
            "uvs": np.zeros((3, 2)),
            "shade": np.ones((3, 4)),
            "bones": np.zeros((3, 4)),
            "weights": np.tile([1.0, 0, 0, 0], (3, 1)),
            "triangles": np.array([[0, 1, 2]]),
            "shapes": {},
        },
    )
    for name in MOVES:
        out.animation(name, *bake(name, joints))
    out.write(f"{folder}/field_{sex}.glb")


if __name__ == "__main__":
    for each in ("female", "male"):
        write(sys.argv[1] if len(sys.argv) > 1 else "art/3d/people", each)
