"""What a team does out on a world: guarding, taking photos, reading a tablet and the like.

Every movement says where the thing in the person's hands is ("prop"), and the arms reach for it, so
the hands never let go of it. "tool" is a second, smaller thing in the right hand. Lengths are
metres; the numbers fit the man's body and are scaled to any other.
"""

import math

import numpy as np
from movement import Pose, about, between, turn

MAN_NECK = 1.505  # height of the man's neck joint
KNEE = 0.06  # from the knee's joint to the floor when kneeling
ANKLE = 0.092
EYES = np.array([0.0, 0.065, 0.085])  # from the skull's joint to between the eyes
CURL = 32.0  # degrees the fingers are bent
SIGN = {"L": 1.0, "R": -1.0}
X, Y, Z = np.eye(3)


def ease(low: float, high: float, x: float) -> float:
    t = min(1.0, max(0.0, (x - low) / (high - low)))
    return t * t * (3 - 2 * t)


def hold(phase: float, start: float, stop: float, soft: float = 0.06) -> float:
    """1 from `start` to `stop` of the movement, 0 outside, with soft ends."""
    return ease(start - soft, start, phase) * (1 - ease(stop, stop + soft, phase))


def wave(phase: float, times: int, ahead: float = 0.0) -> float:
    return math.sin((phase * times + ahead) * math.tau)


class Body:
    """One moment of a movement, built from the floor up: legs, back and head, then the hands."""

    def __init__(self, joints: dict, parents: dict):
        self.joints = joints
        self.parents = parents
        self.size = joints["neck"][1] / MAN_NECK
        self.pose = Pose({})
        self.hips = joints["hips"].copy()
        self.things = {}

    def turned(self, bone: str) -> np.ndarray:
        while bone:
            own = self.pose.turned[bone]
            if own is not None:
                return own
            bone = self.parents[bone]
        return np.eye(3)

    def place(self, bone: str) -> np.ndarray:
        above = self.parents[bone]
        if not above:
            return self.hips
        return self.place(above) + self.turned(above) @ (self.joints[bone] - self.joints[above])

    def at(self, bone: str, *offset: float) -> np.ndarray:
        """The point `offset` from a joint, turning with its bone."""
        return self.place(bone) + self.turned(bone) @ (np.array(offset) * self.size)

    def eyes(self, forward: float) -> np.ndarray:
        return self.at("head", *(EYES + np.array([0.0, 0.0, forward])))

    def back(self, lean: float, side: float = 0.0, breath: float = 0.0) -> None:
        """Leans forward by `lean` and turns to the left by `side`, both in degrees at the chest."""
        for bone, share in (("hips", 0.3), ("spine", 0.65), ("chest", 1.0), ("neck", 1.0)):
            moved = breath if bone == "chest" else 0.0
            self.pose.set(bone, turn("y", side * share) @ turn("x", lean * share - moved))

    def look(self, side: float, down: float) -> None:
        self.pose.set("neck", turn("y", 0.5 * side + 0.5 * self._side()) @ turn("x", 0.5 * down + 4))
        self.pose.set("head", turn("y", side) @ turn("x", down))

    def _side(self) -> float:
        forward = self.turned("chest") @ Z
        return math.degrees(math.atan2(forward[0], forward[2]))

    def stand(self, apart: float = 5.0, bend: float = 0.0) -> None:
        for side, sign in SIGN.items():
            outward = turn("z", sign * (apart - 8.0))
            self.pose.set(f"leg.{side}", outward @ turn("x", -bend))
            self.pose.set(f"shin.{side}", outward @ turn("x", bend))
            self.pose.set(f"foot.{side}", turn("y", sign * 8.0))
        self._settle(ANKLE)

    def kneel(self) -> None:
        """The right knee on the floor, the left foot in front."""
        thigh = self.joints["shin.L"][1] - self.joints["leg.L"][1]
        shin = self.joints["foot.L"][1] - self.joints["shin.L"][1]
        drop = KNEE * self.size - thigh * math.cos(math.radians(4)) + shin - ANKLE * self.size
        raised = math.degrees(math.acos(np.clip(drop / -thigh, -1.0, 1.0)))
        self.pose.set("leg.L", turn("y", 10) @ turn("x", -raised))
        self.pose.set("shin.L", turn("y", 4))
        self.pose.set("foot.L", turn("y", 8))
        self.pose.set("leg.R", turn("y", -12) @ turn("x", 4))
        self.pose.set("shin.R", turn("y", -6) @ turn("x", 100))
        self.pose.set("foot.R", turn("x", 66))
        self.pose.set("toes.R", turn("x", 18))
        self._settle(None)

    def kneel_low(self) -> None:
        """Both knees on the floor, sitting back towards the heels."""
        for side, sign in SIGN.items():
            self.pose.set(f"leg.{side}", turn("y", sign * 9) @ turn("x", -24))
            self.pose.set(f"shin.{side}", turn("y", sign * 4) @ turn("x", 99))
            self.pose.set(f"foot.{side}", turn("x", 66))
            self.pose.set(f"toes.{side}", turn("x", 18))
        self._settle(None)

    def _settle(self, ankle) -> None:
        """Moves the hips up or down until the feet (or the right knee) are on the floor."""
        if ankle is None:
            low = self.place("shin.R")[1] - KNEE * self.size
        else:
            low = min(self.place(f"foot.{s}")[1] - self.joints[f"foot.{s}"][1] for s in SIGN)
        self.hips = self.hips - np.array([0.0, low, 0.0])

    def put(self, thing: str, place: np.ndarray, turned: np.ndarray) -> None:
        self.things[thing] = (place, turned)

    def grip(self, side: str, thing: str, offset: tuple, along: tuple, palm: tuple, **how) -> None:
        """Puts the wrist at `offset` from `thing`, the fingers pointing `along` and the palm facing
        `palm`, all as the thing is turned."""
        place, turned = self.things[thing]
        self.reach(
            side,
            place + turned @ (np.array(offset) * self.size),
            turned @ np.array(along, float),
            turned @ np.array(palm, float),
            **how,
        )

    def reach(self, side, wrist, along, palm, elbow=(0.35, -1.0, -0.25), curl=CURL) -> None:
        """Bends the arm so that the wrist is at `wrist`, the elbow towards `elbow` (x: outward)."""
        sign = SIGN[side]
        self.pose.set(f"shoulder.{side}", self.turned("chest") @ turn("z", -sign * 4.0))
        names = [f"{b}.{side}" for b in ("arm", "forearm", "hand", "fingers")]
        rest = [self.joints[names[k + 1]] - self.joints[names[k]] for k in range(3)]
        start = self.place(names[0])
        pole = self.turned("chest") @ np.array([sign * elbow[0], elbow[1], elbow[2]])
        joint, wrist = _elbow(start, wrist, [np.linalg.norm(r) for r in rest[:2]], pole)
        upper, lower = joint - start, wrist - joint
        hinge, rest_hinge = np.cross(upper, lower), np.cross(rest[0], rest[1])
        self.pose.set(names[0], frame(upper, hinge) @ frame(rest[0], rest_hinge).T)
        straight = frame(lower, hinge) @ frame(rest[1], rest_hinge).T
        palm_rest = np.cross(rest[2], Z) * sign
        hand = frame(along, palm) @ frame(rest[2], palm_rest).T
        # The forearm twists most of the way with the hand, as real ones do.
        bent = between(straight @ rest[1], hand @ rest[1])
        self.pose.set(names[1], _share(hand @ (bent @ straight).T, lower, 0.6) @ straight)
        self.pose.set(names[2], hand)
        across = np.cross(rest[2], palm_rest)
        self.pose.set(names[3], hand @ about(across, curl))

    def hang(self, side: str, forward: float = 3.0, out: float = 0.10) -> None:
        """Lets the arm hang beside the body."""
        sign = SIGN[side]
        joint = self.place(f"arm.{side}")
        wrist = joint + np.array([sign * out, -0.49, 0.01 * forward]) * self.size
        self.reach(side, wrist, (0, -1, 0.15), (-sign, 0, 0), (0.4, 0.0, -1.0), 24)

    def on_knee(self) -> None:
        """Rests the left forearm on the raised knee."""
        knee = self.place("shin.L") + np.array([0.0, 0.075, 0.03]) * self.size
        self.reach("L", knee, (-0.35, -0.35, 1), (0, -1, -0.3), (1.0, -0.3, -0.4), 40)


def frame(along: np.ndarray, beside: np.ndarray) -> np.ndarray:
    a = np.asarray(along, float) / np.linalg.norm(along)
    b = np.asarray(beside, float) - a * (a @ beside)
    b = b / np.linalg.norm(b)
    return np.column_stack([a, b, np.cross(a, b)])


def _elbow(start, wrist, lengths, pole) -> tuple:
    """Where the elbow goes, and the wrist, drawn nearer when the arm is too short."""
    way = wrist - start
    far = np.linalg.norm(way)
    way = way / far
    far = min(far, 0.985 * sum(lengths))
    along = (far**2 + lengths[0] ** 2 - lengths[1] ** 2) / (2 * far)
    off = math.sqrt(max(0.0, lengths[0] ** 2 - along**2))
    side = pole - way * (way @ pole)
    return start + way * along + side / np.linalg.norm(side) * off, start + way * far


def _share(turned: np.ndarray, axis: np.ndarray, share: float) -> np.ndarray:
    """The part of a turn that is about `axis`, made `share` as large."""
    axis = axis / np.linalg.norm(axis)
    across = frame(axis, X if abs(axis[0]) < 0.9 else Y)[:, 1]
    moved = turned @ across
    moved = moved - axis * (axis @ moved)
    angle = math.atan2(axis @ np.cross(across, moved), across @ moved)
    return about(axis, math.degrees(angle) * share)


# The movements. The phase goes from 0 to 1 and every one ends as it starts.


def photo(b: Body, t: float) -> None:
    """Three pictures, a step to the side between them, then a look at the camera's screen."""
    down = hold(t, 0.64, 0.90)
    side = 14 * (hold(t, 0.20, 0.38, 0.05) - hold(t, 0.44, 0.60, 0.05))
    b.back(3 + 3 * down, side, wave(t, 3))
    b.look(side, 2 + 24 * down)
    b.stand(7, 3)
    raised, low = b.eyes(0.075), b.at("chest", 0.0, 0.16, 0.30)
    tilt = turn("y", side) @ turn("x", 34 * down)
    b.put("prop", raised + (low - raised) * down, tilt)
    b.grip("R", "prop", (-0.095, -0.075, -0.05), (0.15, 0.7, 0.7), (1, 0, 0.1), elbow=(0.7, -1, 0))
    b.grip("L", "prop", (0.05, -0.115, 0.0), (-0.3, 0.45, 0.85), (-0.5, 0.8, 0), elbow=(0.3, -1, 0))


def scan(b: Body, t: float) -> None:
    """Looks slowly along the horizon through binoculars, and once over them."""
    down = hold(t, 0.80, 0.92)
    side = 32 * wave(t, 1)
    b.back(1, 0.6 * side, wave(t, 3))
    b.look(side, 1)
    b.stand(9)
    raised, low = b.eyes(0.055), b.at("chest", 0.0, 0.20, 0.25)
    b.put("prop", raised + (low - raised) * down, turn("y", side) @ turn("x", 25 * down))
    for hand, sign in SIGN.items():
        b.grip(
            hand, "prop", (sign * 0.085, -0.075, -0.01), (-sign * 0.25, 0.75, 0.6),
            (-sign, 0.1, 0.1), elbow=(0.7, -1, 0),
        )


def guard(b: Body, t: float) -> None:
    """A rifle held low across the body; the eyes go from side to side."""
    side = 38 * (hold(t, 0.12, 0.34, 0.09) - hold(t, 0.56, 0.80, 0.09))
    b.back(2, 0.35 * side, wave(t, 3))
    b.look(side, 2)
    b.stand(11, 2)
    across = b.turned("chest") @ turn("z", -2) @ turn("y", 62) @ turn("x", 32)
    b.put("prop", b.at("chest", -0.02, 0.07, 0.21), across)
    b.grip("R", "prop", (-0.035, -0.10, -0.13), (0.2, 0.5, 0.85), (1, 0.2, 0), elbow=(0.9, -1, -0.5))
    b.grip("L", "prop", (0.08, -0.052, 0.17), (-1, -0.05, 0.3), (0, 1, 0), elbow=(0.7, -1, 0), curl=62)


def tablet(b: Body, t: float) -> None:
    """Reads a tablet, taps and swipes it, and looks up twice at what it is about."""
    up = hold(t, 0.30, 0.40, 0.05) + hold(t, 0.78, 0.90, 0.05)
    b.back(3, 3 * wave(t, 1), wave(t, 3))
    b.look(10 * up, 30 - 30 * up)
    b.stand(5)
    b.put("prop", b.at("chest", 0.03, 0.06, 0.31), b.turned("chest") @ turn("x", 44))
    b.grip("L", "prop", (0.15, -0.06, 0.045), (-0.8, 0.35, 0.1), (-0.2, 0.1, -1), elbow=(0.5, -1, -0.3))
    swipe, tap = hold(t, 0.50, 0.68, 0.04) * wave(t, 12), max(0.0, wave(t, 14)) * (1 - up)
    place = (-0.07 + 0.045 * swipe, -0.095 + 0.03 * wave(t, 2), -0.062 + 0.014 * tap - 0.05 * up)
    b.grip("R", "prop", place, (0.35, 0.9, 0.06), (0.15, -0.05, 1), elbow=(0.6, -1, -0.3), curl=14)


def notes(b: Body, t: float) -> None:
    """Writes on a clipboard, line after line, looking up at the subject between them."""
    up = hold(t, 0.22, 0.34, 0.05) + hold(t, 0.66, 0.80, 0.05)
    b.back(4, -4, wave(t, 3))
    b.look(-4 + 8 * up, 32 - 34 * up)
    b.stand(4)
    b.put("prop", b.at("chest", 0.05, 0.05, 0.29), b.turned("chest") @ turn("x", 54))
    b.grip("L", "prop", (0.15, -0.09, 0.045), (-0.8, 0.35, 0.1), (-0.2, 0.1, -1), elbow=(0.5, -1, -0.3))
    along = (t * 6) % 1.0
    line = along if along < 0.85 else (1 - along) / 0.15 * 0.85
    place = (-0.10 + 0.07 * line, -0.07 + 0.006 * wave(t, 40) * (1 - up), -0.075 - 0.03 * up)
    b.grip("R", "prop", place, (0.45, 0.75, 0.12), (0.9, -0.3, 0.3), elbow=(0.6, -1, -0.3), curl=45)
    _in_hand(b, b.things["prop"][1] @ np.array([-0.25, -0.35, 1.0]))


def _in_hand(b: Body, way: np.ndarray) -> None:
    """Puts the tool in the right fist, its tip along `way`."""
    knuckles = (b.joints["fingers.R"] - b.joints["hand.R"]) * 0.85
    made = frame(-np.asarray(way, float), X)
    turned = np.column_stack([made[:, 1], made[:, 0], -made[:, 2]])
    b.put("tool", b.place("hand.R") + b.turned("hand.R") @ knuckles, turned)


def look(b: Body, t: float) -> None:
    """Shades the eyes with a hand to see something far off, then points at it."""
    point = hold(t, 0.55, 0.78, 0.07)
    b.back(-2 + 3 * point, -6 + 5 * wave(t, 1), wave(t, 3))
    b.look(6 * wave(t, 1), -9)
    b.stand(7)
    hip = b.at("hips", 0.17, 0.10, 0.02)
    b.reach("L", hip, (-0.75, -0.55, 0.35), (-0.6, 0.0, -0.8), (1.0, 0.0, -0.5), 20)
    brow = b.at("head", -0.15, 0.115, 0.115)
    far = b.place("arm.R") + np.array([0.04, 0.07, 0.50]) * b.size
    mid = np.array([-0.16, 0.0, 0.10]) * math.sin(point * math.pi) * b.size
    along = np.array([0.95, 0.15, 0.25]) * (1 - point) + np.array([-0.05, 0.1, 1.0]) * point
    palm = np.array([0.0, -0.9, 0.3]) * (1 - point) + np.array([0.5, -0.8, 0.0]) * point
    b.reach("R", brow + (far - brow) * point + mid, along, palm, (1.0, -0.6, 0.0), 6 + 10 * point)


def greet(b: Body, t: float) -> None:
    """Looks up and waves."""
    b.back(-3, 0, wave(t, 2))
    b.look(-4, -16)
    b.stand(6)
    b.hang("L")
    swing = wave(t, 4)
    hand = b.at("chest", -0.34 - 0.05 * swing, 0.47, 0.13)
    b.reach("R", hand, (-0.28 * swing - 0.05, 1, 0.1), (0, -0.1, 1), (1.0, -0.8, 0.1), 8)


def radio(b: Body, t: float) -> None:
    """Talks into a radio and listens, the other hand on the hip."""
    away = hold(t, 0.55, 0.85)
    b.back(1, 6 * wave(t, 1), wave(t, 3))
    b.look(10 * wave(t, 1, 0.1), 6 + 3 * wave(t, 7) * (1 - away))
    b.stand(6)
    b.reach("L", b.at("hips", 0.17, 0.10, 0.02), (-0.75, -0.55, 0.35), (-0.6, 0.0, -0.8), (1, 0, -0.5), 20)
    near, off = b.at("head", -0.05, 0.0, 0.17), b.at("head", -0.14, -0.06, 0.16)
    b.put("prop", near + (off - near) * away, b.turned("head") @ turn("x", -12) @ turn("z", 12))
    b.grip("R", "prop", (-0.05, -0.085, 0.02), (0.25, 0.75, 0.45), (0.9, 0.1, -0.4), elbow=(0.5, -1, 0.1), curl=45)


def scope(b: Body, t: float) -> None:
    """Bends to an instrument on a tripod, turns its knobs, and looks up over it once."""
    up = hold(t, 0.62, 0.80)
    b.back(20 - 12 * up, 0, 0.6 * wave(t, 3))
    b.look(0, 12 - 14 * up)
    b.stand(8, 6)
    eye = np.array([0.0, 1.43 * b.size, 0.50 * b.size])
    b.put("prop", eye, np.eye(3))
    knob = 0.5 + 0.5 * wave(t, 5)
    b.grip("R", "prop", (-0.13, -0.10, -0.06), (0.55, 0.3 + 0.3 * knob, 0.7), (0.8, -0.3, -0.3), curl=40)
    b.grip("L", "prop", (0.13, -0.17, -0.07), (-0.5, 0.3, 0.8), (-0.8, 0.5, 0), curl=40)


def laptop(b: Body, t: float) -> None:
    """Kneels at a laptop on its case and types."""
    up = hold(t, 0.44, 0.56, 0.05)
    b.kneel_low()
    b.back(17 - 6 * up, 0, 0.6 * wave(t, 3))
    b.look(5 * wave(t, 1), 24 - 24 * up)
    for side, sign in SIGN.items():
        beat = wave(t, 17 if sign > 0 else 21) * (1 - up)
        key = np.array([sign * 0.085, 0.44 + 0.012 * beat, 0.37 + 0.01 * wave(t, 5)]) * b.size
        b.reach(side, key, (-0.2 * sign, -0.12, 1), (0, -1, -0.1), (0.5, -1, -0.5), 26 + 6 * beat)


def sample(b: Body, t: float) -> None:
    """Kneels, scoops up earth with a trowel and taps it into a jar."""
    dig = hold(t, 0.06, 0.40)
    b.kneel()
    b.back(36 + 12 * dig, -4 * dig, 0.5 * wave(t, 3))
    b.look(-8 * dig, 42 + 4 * dig)
    b.put("prop", np.array([0.05, 0.41, 0.47]) * b.size, turn("x", 8))
    b.grip("L", "prop", (0.07, -0.03, -0.085), (-0.15, 0.1, 1), (-1, 0, 0), elbow=(0.9, -0.6, 0), curl=65)
    scoop = wave(t, 9) * dig
    ground = np.array([-0.20, 0.235 + 0.02 * scoop, 0.43 + 0.05 * scoop])
    jar = np.array([-0.13, 0.50 + 0.012 * wave(t, 16) * (1 - dig), 0.38])
    b.reach("R", (jar + (ground - jar) * dig) * b.size, (0.35 - 0.3 * dig, -0.3 - 0.4 * dig, 0.8), (1, 0, 0.1), (0.9, -0.5, -0.4), 55)
    down = np.array([0.75 - 0.75 * dig, -0.35 - 0.55 * dig, 0.55])
    _in_hand(b, down)


def brush(b: Body, t: float) -> None:
    """Kneels and brushes the dust off something in the ground, bending closer to see it."""
    close = hold(t, 0.62, 0.86)
    b.kneel()
    b.back(44 + 5 * close, 0, 0.5 * wave(t, 3))
    b.look(4 * wave(t, 1), 48)
    b.on_knee()
    sweep = wave(t, 11) * (1 - close)
    wrist = np.array([-0.13 + 0.07 * sweep, 0.27 + 0.05 * close, 0.48 + 0.04 * wave(t, 2)]) * b.size
    b.reach("R", wrist, (0.15 * sweep + 0.1, -0.5, 0.8), (1, -0.1, 0), (0.9, -0.5, -0.4), 52)
    _in_hand(b, np.array([0.1 - 0.35 * sweep, -0.9, 0.42]))


def kit(b: Body, t: float) -> None:
    """Kneels at an open case and works in it with both hands."""
    b.kneel_low()
    b.back(30, 4 * wave(t, 1), 0.5 * wave(t, 3))
    b.look(7 * wave(t, 1), 40)
    lift = hold(t, 0.35, 0.60)
    for side, sign in SIGN.items():
        x = sign * (0.13 - 0.03 * wave(t, 2, 0.25 * sign)) - sign * 0.04 * lift
        y = 0.33 + 0.03 * wave(t, 3, 0.2 * sign) + 0.13 * lift
        z = 0.41 + 0.04 * wave(t, 2, 0.3 * sign) - 0.05 * lift
        b.reach(side, np.array([x, y, z]) * b.size, (-0.4 * sign, -0.6 + 0.4 * lift, 0.7), (-sign, -0.4, 0), (0.8, -0.8, -0.3), 40)


# Name: (movement, seconds).
MOVES = {
    "photo": (photo, 9.0),
    "scan": (scan, 10.0),
    "guard": (guard, 9.0),
    "tablet": (tablet, 9.0),
    "notes": (notes, 9.0),
    "look": (look, 8.0),
    "greet": (greet, 3.0),
    "radio": (radio, 8.0),
    "scope": (scope, 9.0),
    "laptop": (laptop, 9.0),
    "sample": (sample, 8.0),
    "brush": (brush, 8.0),
    "kit": (kit, 8.0),
}
