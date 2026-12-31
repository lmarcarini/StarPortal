"""How each people stands and walks: the staff's movements (tools/people/movement.py) slowed down,
bent and widened to suit the body."""

import math

import movement
import numpy as np
from movement import Pose, arms, between, turn

SIDES = movement.SIDES


def standing(seconds_breath: float, breath_size: float, arms_out: float, bend: float, apart: float):
    """Standing: a slow breath, a slow look round, the arms `arms_out` degrees from the side."""

    def pose_at(phase: float, rest: dict) -> Pose:
        pose = Pose(rest)
        breath = math.sin(phase * math.tau * seconds_breath)
        shift = math.sin(phase * math.tau)
        pose.sway = 0.08 * shift
        pose.set("hips", turn("z", 0.5 * shift))
        pose.set("spine", turn("x", 0.6 * breath * breath_size))
        pose.set("chest", turn("x", -1.0 * breath * breath_size))
        pose.set("neck", turn("x", 0.6 * breath))
        pose.set("head", turn("y", 7.0 * math.sin(phase * math.tau + 0.8)) @ turn("x", 0.8 * breath))
        arms(pose, {"L": 2 + breath, "R": 2 + breath}, {"L": bend, "R": bend}, arms_out + 0.5 * breath, 0)
        for side, sign in SIDES:
            pose.set(f"leg.{side}", turn("z", sign * apart))
            pose.set(f"shin.{side}", turn("z", sign * apart * 0.5))
            pose.set(f"foot.{side}", turn("y", sign * 8.0))
        return pose

    return pose_at


def walking(stride: float, swing: float, rock: float, arms_out: float, bend: float, apart: float):
    """The staff's walk with `stride` and `swing` shares of its reach, rocking `rock` degrees."""

    def pose_at(phase: float, rest: dict) -> Pose:
        pose = Pose(rest)
        step = math.cos(phase * math.tau)
        side_step = math.sin(phase * math.tau)
        pose.sway = 0.04 * rock * side_step
        pose.set("hips", turn("y", -3 * step) @ turn("z", -0.4 * rock * side_step))
        pose.set("spine", turn("x", 2.0) @ turn("z", 0.5 * rock * side_step))
        pose.set("chest", turn("y", 3 * step) @ turn("x", 2.0) @ turn("z", rock * side_step))
        pose.set("neck", turn("x", 1.0) @ turn("z", 0.3 * rock * side_step))
        pose.set("head", turn("x", 1.5 * math.cos(phase * math.tau * 2)))
        forward = {"L": -14 * swing * step - 2, "R": 14 * swing * step - 2}
        arms(pose, forward, {s: bend + 0.4 * forward[s] for s in forward}, arms_out, 0)
        for side, sign in SIDES:
            at = phase + (0.0 if side == "L" else 0.5)
            hip = movement.curve(movement.HIP, at) * stride
            knee = movement.curve(movement.KNEE, at) * (0.4 + 0.6 * stride)
            ankle = movement.curve(movement.ANKLE, at) * stride
            wide = turn("z", sign * apart)
            pose.set(f"leg.{side}", turn("x", -hip) @ wide)
            pose.set(f"shin.{side}", turn("x", -hip + knee) @ wide)
            pose.set(f"foot.{side}", turn("x", -hip + knee - ankle))
            pose.set(f"toes.{side}", turn("x", min(0.0, -hip + knee - ankle)))
        return pose

    return pose_at


def holding(make):
    """`make` with the right hand held out before the breast, its palm up and level."""

    def pose_at(phase: float, rest: dict) -> Pose:
        pose = make(phase, rest)
        sway = turn("x", 1.5 * math.sin(phase * math.tau))
        upper, lower, hand = rest["R"]
        pose.set("arm.R", between(upper, np.array((-0.34, -0.90, 0.26))))
        pose.set("forearm.R", between(lower, sway @ np.array((0.12, 0.62, 0.66))))
        way = hand / np.linalg.norm(hand)
        palm = np.array((1.0, 0.0, 0.0)) - way * way[0]
        palm /= np.linalg.norm(palm)
        ahead, up = np.array((0.42, 0.0, 0.91)), np.array((0.0, 1.0, 0.0))
        ahead /= np.linalg.norm(ahead)
        at_rest = np.stack([way, palm, np.cross(way, palm)], axis=1)
        held = np.stack([ahead, up, np.cross(ahead, up)], axis=1)
        for bone in ("hand.R", "fingers.R"):
            pose.set(bone, held @ at_rest.T)
        return pose

    return pose_at


def _all(stand, walk, stride_seconds: float, extra: dict = None) -> dict:
    return {"idle": (stand, 8.0), "walk": (walk, stride_seconds), **(extra or {})}


_USHEN = standing(1.0, 1.4, 10.0, 16.0, -2.0), walking(0.72, 0.5, 1.4, 9.0, 18.0, -3.0)
CYCLES = {
    "ushen": _all(*_USHEN, 1.7, {"idle_held": (holding(_USHEN[0]), 8.0), "walk_held": (holding(_USHEN[1]), 1.7)}),
    "oru": _all(standing(2.0, 1.6, 20.0, 26.0, 5.0), walking(0.75, 0.9, 5.0, 21.0, 26.0, 4.0), 1.05),
    "ossar": _all(standing(1.0, 1.0, 12.0, 14.0, 2.0), walking(0.85, 0.45, 2.0, 12.0, 16.0, 1.0), 1.4),
}
