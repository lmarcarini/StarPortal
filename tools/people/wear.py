"""What people wear on their face: glasses in several frames, and covers for a lost eye. The shapes are
as in trims.py."""

import math

import numpy as np
from scipy.interpolate import CubicSpline
from sculpt import ease
from trims import Face, join, plain, tube

# Half a lens's width and height, how round it is (1) or square, and how thick the rim is above and below.
GLASSES = {
    "square": (0.0335, 0.0250, 0.60, 0.00195, 0.00195),
    "round": (0.0290, 0.0280, 1.0, 0.00150, 0.00150),
    "aviator": (0.0340, 0.0285, 0.82, 0.00140, 0.00140),
    "browline": (0.0330, 0.0250, 0.68, 0.00370, 0.00110),
    "cat": (0.0325, 0.0225, 0.76, 0.00290, 0.00210),
    "thick": (0.0325, 0.0235, 0.52, 0.00340, 0.00340),
}
PATCHES = ("round", "shield", "pad")


def _rim(shape: str, turn: float) -> tuple:
    """Where a lens's edge is at `turn` from its outer end, against its middle."""
    wide, high, square = GLASSES[shape][:3]
    boxy = lambda c: math.copysign(abs(c) ** square, c)
    x, z = boxy(math.cos(turn)), boxy(math.sin(turn))
    if shape == "aviator":  # a drop that hangs outward
        return wide * (x * (1 - 0.22 * max(0.0, -z)) + 0.10 * max(0.0, -z)), high * z * (
            1.12 if z < 0 else 0.84
        )
    if shape == "cat":
        return wide * x, high * z + 0.0085 * max(0.0, x) ** 2 * max(0.0, z + 0.4)
    return wide * x, high * z


def glasses(face: Face, shape: str, need: float = 0.0042) -> tuple:
    """Frames that stand `need` off the lids, cheeks and temples."""
    eye, (wide, _high, _square, thick, under) = face.eye, GLASSES[shape]
    middle, low = eye[0] + 0.0022, -0.0045
    bow = lambda x: 0.09 * max(0.0, x - middle) + 6 * max(0.0, x - middle) ** 2
    turns = np.linspace(0, math.tau, 49)
    rim = [(middle + x, low + z) for x, z in (_rim(shape, a) for a in turns)]
    radii = under + (thick - under) * ease(-0.25, 0.25, np.sin(turns))
    fronts = [eye[1] - face.ball - 0.0055]
    for share in (1, 0.92):
        for x, z in rim:
            x, z = middle + (x - middle) * share, low + (z - low) * share
            skin = face.at(x, z)
            if skin is not None:
                fronts.append(skin[1] - bow(x) - need)
    y = min(fronts)
    ring = [(x, y + bow(x), z) for x, z in rim]
    hinge = (middle + wide - 0.0005, y + bow(middle + wide), 0.0060)
    past = [(middle + wide + 0.006, y + 0.022, 0.0068), (0.098, -0.090, 0.0078), (0.103, -0.055, 0.0088)]
    past += [(0.106, -0.020, 0.0092), (0.106, 0.006, 0.0070)]
    arm = CubicSpline(np.arange(6), np.vstack([hinge, face.clear(past, 0.0036)]))(np.linspace(0, 5, 26))
    arm = face.clear(arm, 0.0034)
    arm[0] = hinge
    inner = middle - wide + 0.0008
    bridge = []
    for x in np.linspace(-inner, inner, 11):
        skin = face.at(x, 0.0055)
        bridge.append((x, min(y - 0.0008, skin[1] - 0.004), 0.0045 + 0.0035 * (1 - (x / inner) ** 2)))
    shapes = [plain(*tube(bridge, min(thick, 0.0026)))]
    for side in (1, -1):
        shapes.append(plain(*tube(np.array(ring) * (side, 1, 1), radii)))
        shapes.append(plain(*tube(arm * (side, 1, 1), 0.0004 + thick * 0.65)))
    return join(shapes)


def _hem(shape: str, turn: float) -> tuple:
    """Where a cover's edge is at `turn`, against its middle."""
    x, z = math.cos(turn), math.sin(turn)
    if shape == "pad":
        x, z = (math.copysign(abs(c) ** 0.42, c) for c in (x, z))
        return 0.0285 * x, 0.0225 * z
    if shape == "shield":  # flat over the brow, and pointed below
        x *= 1 - 0.30 * max(0.0, -z) ** 1.5
        return 0.0300 * x, 0.0290 * z if z < 0 else 0.0205 * z**0.55
    return 0.0285 * x, 0.0230 * z * (1.0 if z < 0 else 0.86)


def _tapes(face: Face) -> list:
    """Two strips that hold a pad on the skin."""
    out = []
    for high, lean in ((0.0165, 0.10), (-0.0185, -0.06)):
        path = []
        for x in np.linspace(0.012, 0.098, 18):
            spot = face.at(x, high + lean * (x - face.eye[0]))
            left = (face.ball + 0.0034) ** 2 - (x - face.eye[0]) ** 2 - (high - face.eye[2]) ** 2
            over = face.eye[1] - math.sqrt(left) if left > 0 else 9.0
            path.append((x, min(spot[1] - 0.0012, over - 0.0014), high + lean * (x - face.eye[0])))
        path = face.clear(path, 0.0012)
        points, tris, uvs = tube(path, 0.0042, 8, (0, -1, 0), 0.22)
        out.append(plain(points, tris, uvs))
    return out


def patch(face: Face, shape: str) -> tuple:
    """A domed cover over the left eye, and the string that runs from it round the head; or a pad of
    gauze with two tapes. Returns the shape, and the edge of the cover."""
    eye, ball = face.eye, face.ball
    count, rings, low = 28, 5, -0.0015

    def edge(a: float, f: float = 1.0) -> tuple:
        x, z = _hem(shape, a)
        return eye[0] + f * x, low + f * z

    turns = [math.tau * k / count for k in range(count)]
    hems = [(face.at(*edge(a)) or (0, eye[1] - ball))[1] - 0.0022 for a in turns]
    top = eye[1] - ball - 0.0060
    points, tris = [(eye[0], top, low)], []
    for ring in range(1, rings + 1):
        for k, turn in enumerate(turns):
            x, z = edge(turn, ring / rings)
            fall = (ring / rings) ** 2.2
            y = top * (1 - fall) + hems[k] * fall
            skin = face.at(x, z)
            y = min(y, skin[1] - 0.0016) if skin is not None else y
            left = (ball + 0.0032) ** 2 - (x - eye[0]) ** 2 - (z - eye[2]) ** 2
            points.append((x, min(y, eye[1] - math.sqrt(left)) if left > 0 else y, z))
            a, b = 1 + (ring - 1) * count + k, 1 + (ring - 1) * count + (k + 1) % count
            tris += [(0, a, b)] if ring == 1 else [(a - count, a, b), (a - count, b, b - count)]
    hem = np.array(points[-count:] + [points[-count]])
    shapes = [plain(points, tris), plain(*tube(hem, 0.0013, 6))]
    if shape == "pad":
        return join([*shapes, *_tapes(face)]), hem
    # The string leaves the cover at its upper inner and its outer end.
    way = lambda p: math.atan2(p[0], -p[1])
    inner, outer = hem[int(count * 0.40)], hem[int(count * 0.03)]
    over = CubicSpline(
        *zip((-1.62, 0.060), (-1.2, 0.066), (-0.7, 0.060), (-0.25, 0.045), (way(inner), inner[2]))
    )
    back = CubicSpline(*zip((way(outer), outer[2]), (1.05, 0.010), (1.35, 0.026), (1.62, 0.034)))
    first = [face.round(a, float(over(a)), 0.0016) for a in np.linspace(-1.62, way(inner) - 0.05, 26)]
    last = [face.round(a, float(back(a)), 0.0016) for a in np.linspace(way(outer) + 0.05, 1.62, 26)]
    for line in ([*first, inner], [outer, *last]):
        line = [spot for spot in line if spot is not None]
        shapes.append(plain(*tube(face.clear(line, 0.0010), 0.0019, 6)))
    return join(shapes), hem
