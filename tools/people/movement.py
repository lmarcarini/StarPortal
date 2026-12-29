"""The movements: idle, walk and work, as turns of each bone about the game's axes.

The walk's leg angles follow the well-known curves of ordinary human walking; the hips are then
placed so that the lower foot is always on the floor.
"""

import math

import numpy as np
from base import BONES, BONE_INDEX

FPS = 15.0
SIDES = (("L", 1.0), ("R", -1.0))
# Degrees over one stride from heel strike, evenly spaced: hip forward, knee bent, toes up.
HIP = [28, 27, 22, 14, 6, -2, -8, -10, -4, 10, 22, 29]
KNEE = [4, 14, 18, 14, 8, 5, 9, 26, 52, 60, 40, 12]
ANKLE = [0, -5, 1, 6, 9, 11, 8, -10, -14, -4, 2, 2]
CURL = 28.0  # degrees the fingers are bent


def turn(axis: str, degrees: float) -> np.ndarray:
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    if axis == "x":
        return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
    if axis == "y":
        return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def curve(table: list, phase: float) -> float:
    """A smooth closed curve through `table` at `phase` (0 to 1)."""
    n = len(table)
    at = (phase % 1.0) * n
    i, t = int(at), at - int(at)
    a, b, c, d = (table[(i + k) % n] for k in (-1, 0, 1, 2))
    return 0.5 * (
        2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3
    )


class Pose:
    """How far every bone is turned from rest, seen from outside (not from its parent)."""

    def __init__(self, rest: dict):
        """`rest` is, for each side, the way the upper arm, forearm and hand point at rest."""
        self.rest = rest
        self.turned = {bone[0]: None for bone in BONES}
        self.lift = 0.0
        self.sway = 0.0

    def set(self, name: str, *turns: np.ndarray) -> None:
        total = np.eye(3)
        for one in turns:
            total = total @ one
        self.turned[name] = total

    def world(self) -> dict:
        out = {}
        for name, parent, *_ in BONES:
            above = out[parent] if parent else np.eye(3)
            own = self.turned[name]
            out[name] = above if own is None else own
        return out


def arms(pose: Pose, swing: dict, bend: dict, out: float = 7.0, roll: float = 0.0) -> None:
    """Hangs each arm `out` degrees from the side, swung forward by `swing` and the elbow bent by
    `bend`; `roll` turns the thumbs in."""
    for side, sign in SIDES:
        upper, lower, hand = pose.rest[side]
        hang = np.array([sign * math.sin(math.radians(out)), -math.cos(math.radians(out)), 0.0])
        straight = np.array([sign * 0.02, -1.0, 0.0])
        forward = turn("x", -swing[side] - bend[side]) @ straight
        turned = about(forward, sign * roll) @ between(lower, forward)
        pose.set(f"shoulder.{side}", turn("z", -sign * 4.0))
        pose.set(f"arm.{side}", between(upper, turn("x", -swing[side]) @ hang))
        pose.set(f"forearm.{side}", turned)
        pose.set(f"hand.{side}", turned)
        palm = np.cross(hand, (0.0, 0.0, 1.0)) * sign
        pose.set(f"fingers.{side}", turned @ about(palm, 0.0) @ about((0.0, 0.0, 1.0), -sign * CURL))


def between(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    """The shortest turn that takes the way `a` to the way `b`."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    return about(np.cross(a, b), math.degrees(math.acos(np.clip(a @ b, -1, 1))))


def about(axis: np.ndarray, degrees: float) -> np.ndarray:
    axis = np.asarray(axis, float)
    axis = axis / max(np.linalg.norm(axis), 1e-9)
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    a = math.radians(degrees)
    return np.eye(3) + math.sin(a) * k + (1 - math.cos(a)) * (k @ k)


def idle(phase: float, rest: dict) -> Pose:
    pose = Pose(rest)
    breath = math.sin(phase * math.tau * 2)
    shift = math.sin(phase * math.tau)
    pose.sway = 0.10 * shift
    pose.set("hips", turn("z", 0.8 * shift))
    pose.set("spine", turn("z", -0.5 * shift) @ turn("x", 0.5 * breath))
    pose.set("chest", turn("z", -0.8 * shift) @ turn("x", -1.0 * breath))
    pose.set("neck", turn("x", 1.0 + 0.4 * breath))
    pose.set("head", turn("y", 5.0 * math.sin(phase * math.tau + 0.8)))
    arms(pose, {"L": 1 + breath, "R": 1 + breath}, {"L": 12, "R": 12}, 10 + 0.5 * breath, 0)
    for side, sign in SIDES:
        spread = turn("z", sign * -4.0)
        pose.set(f"leg.{side}", spread)
        pose.set(f"shin.{side}", spread)
        pose.set(f"foot.{side}", turn("y", sign * 6.0))
    return pose


def walk(phase: float, rest: dict) -> Pose:
    pose = Pose(rest)
    step = math.cos(phase * math.tau)
    pose.sway = 0.18 * math.sin(phase * math.tau)
    pose.set("hips", turn("y", -5 * step) @ turn("x", 3.0))
    pose.set("spine", turn("x", 3.0))
    pose.set("chest", turn("y", 5 * step) @ turn("x", 3.0))
    pose.set("neck", turn("x", 2.0))
    pose.set("head", np.eye(3))
    swing = {"L": -20 * step - 2, "R": 20 * step - 2}
    arms(pose, swing, {s: 20 + 0.4 * swing[s] for s in swing}, 11.0, 0)
    for side, sign in SIDES:
        at = phase + (0.0 if side == "L" else 0.5)
        hip, knee, ankle = curve(HIP, at), curve(KNEE, at), curve(ANKLE, at)
        inward = turn("z", sign * -5.0)
        pose.set(f"leg.{side}", turn("x", -hip) @ inward)
        pose.set(f"shin.{side}", turn("x", -hip + knee) @ inward)
        pose.set(f"foot.{side}", turn("x", -hip + knee - ankle))
        pose.set(f"toes.{side}", turn("x", min(0.0, -hip + knee - ankle)))
    return pose


def work(phase: float, rest: dict) -> Pose:
    pose = idle(phase, rest)
    beat = math.sin(phase * math.tau * 5)
    pose.set("chest", turn("x", 5.0))
    pose.set("neck", turn("x", 12.0))
    pose.set("head", turn("x", 18.0) @ turn("y", 7.0 * math.sin(phase * math.tau)))
    arms(pose, {"L": 22 + beat, "R": 22 - beat}, {"L": 62 + 4 * beat, "R": 62 - 4 * beat}, 9.0, 20)
    return pose


def _seated(phase: float, rest: dict, thigh: float, shin: float, back: float) -> Pose:
    """Sitting still: thighs raised by `thigh`, shins forward by `shin`, leaning by `back`."""
    pose = Pose(rest)
    breath = math.sin(phase * math.tau * 2)
    pose.set("hips", turn("x", 0.4 * back))
    pose.set("spine", turn("x", 0.7 * back + 0.5 * breath))
    pose.set("chest", turn("x", back - breath))
    pose.set("neck", turn("x", 0.7 * back + 2))
    pose.set("head", turn("y", 6.0 * math.sin(phase * math.tau)) @ turn("x", 3.0))
    for side, sign in SIDES:
        apart = turn("y", sign * 7.0)
        pose.set(f"leg.{side}", apart @ turn("x", -thigh))
        pose.set(f"shin.{side}", apart @ turn("x", -shin))
        pose.set(f"foot.{side}", apart)
    return pose


def sit_work(phase: float, rest: dict) -> Pose:
    pose = _seated(phase, rest, 86, 2, 6)
    beat = math.sin(phase * math.tau * 5)
    pose.set("head", turn("x", 12.0) @ turn("y", 7.0 * math.sin(phase * math.tau)))
    arms(pose, {"L": 24 + beat, "R": 24 - beat}, {"L": 62 + 3 * beat, "R": 62 - 3 * beat}, 9, 20)
    return pose


def sit(phase: float, rest: dict) -> Pose:
    pose = _seated(phase, rest, 86, 4, 4)
    arms(pose, {"L": 20, "R": 20}, {"L": 48, "R": 48}, 9.0, 20)
    return pose


def rest_floor(phase: float, rest: dict) -> Pose:
    pose = _seated(phase, rest, 128, 28, 14)
    arms(pose, {"L": 62, "R": 62}, {"L": 14, "R": 14}, 8.0, 15)
    return pose


CYCLES = {
    "idle": (idle, 6.0),
    "walk": (walk, 1.08),
    "work": (work, 4.0),
    "sit_work": (sit_work, 4.0),
    "sit": (sit, 6.0),
    "rest": (rest_floor, 6.0),
}


def quaternion(m: np.ndarray) -> np.ndarray:
    w = math.sqrt(max(0.0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    x, y, z = (m[2, 1] - m[1, 2]), (m[0, 2] - m[2, 0]), (m[1, 0] - m[0, 1])
    return np.array([x / (4 * w), y / (4 * w), z / (4 * w), w])


def bake(name: str, joints: np.ndarray, soles: dict) -> tuple:
    """Times, turns and moves of a movement for a body with `joints`; `soles` are the points under
    each foot ({"foot.L": [...]}) that must not go through the floor (y of the lowest at rest)."""
    make, seconds = CYCLES[name]
    count = max(2, round(seconds * FPS))
    times = np.linspace(0.0, seconds, count + 1)
    turns = {i: np.zeros((count + 1, 4)) for i in range(len(BONES))}
    moves = {0: np.zeros((count + 1, 3))}
    rest = {side: _ways(joints, side) for side, _sign in SIDES}
    floor = min(points[:, 1].min() for points in soles.values())
    for k in range(count + 1):
        pose = make(k / count, rest)
        world = pose.world()
        place = _places(world, joints)
        low = min(
            (place[BONE_INDEX[b]] + (points - joints[BONE_INDEX[b]]) @ world[b].T)[:, 1].min()
            for b, points in soles.items()
        )
        for i, (bone, parent, *_rest) in enumerate(BONES):
            above = world[parent] if parent else np.eye(3)
            q = quaternion(above.T @ world[bone])
            if k and np.dot(q, turns[i][k - 1]) < 0:
                q = -q
            turns[i][k] = q
        moves[0][k] = (joints[0] + np.array([pose.sway, floor - low, 0.0])) * 0.1
    return times, turns, moves


def _ways(joints: np.ndarray, side: str) -> tuple:
    chain = [joints[BONE_INDEX[f"{b}.{side}"]] for b in ("arm", "forearm", "hand", "fingers")]
    return tuple(chain[k + 1] - chain[k] for k in range(3))


def _places(world: dict, joints: np.ndarray) -> list:
    out = []
    for i, (_name, parent, *_rest) in enumerate(BONES):
        if not parent:
            out.append(joints[0])
            continue
        above = BONE_INDEX[parent]
        out.append(out[above] + world[parent] @ (joints[i] - joints[above]))
    return out
