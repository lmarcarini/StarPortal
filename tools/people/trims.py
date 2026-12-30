"""What is laid on a head: brows, lashes, glasses, eyepatch, ponytail, ringlets and collars.

Shapes are (points, triangles, uv of each triangle's corners). Units and axes are sculpt.py's, but for
hair, which is made in hair.py's: x, y up, z to the front.
"""

import math

import numpy as np
from mathutils import Vector
from scipy.interpolate import CubicSpline, PchipInterpolator

# Heights over the eye at a brow's inner end, middle, peak and outer end, where along it the peak is,
# and how thick and long it is.
BROWS = {
    "flat": (0.0275, 0.0305, 0.0318, 0.0270, 0.62, 1.0, 1.0),
    "soft": (0.0262, 0.0315, 0.0345, 0.0272, 0.55, 0.92, 0.98),
    "peaked": (0.0268, 0.0312, 0.0362, 0.0282, 0.68, 0.88, 1.0),
    "slanted": (0.0255, 0.0298, 0.0345, 0.0335, 0.80, 1.0, 1.02),
    "heavy": (0.0258, 0.0285, 0.0305, 0.0262, 0.60, 1.45, 1.03),
    "bushy": (0.0255, 0.0305, 0.0335, 0.0268, 0.60, 1.35, 0.94),
}


def tube(path, radii, sides: int = 8, up=(0, -1, 0), flat: float = 1.0) -> tuple:
    """A tube along `path` that does not twist; returns points, triangles and uvs of the points."""
    path = np.asarray(path, float)
    count = len(path)
    way = np.gradient(path, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True) + 1e-12
    radii = np.ones(count) * radii
    across = np.cross(way[0], up)
    if np.linalg.norm(across) < 1e-3:
        across = np.cross(way[0], (1, 0, 0))
    points, tris, uvs = [], [], []
    for i in range(count):
        across = across - way[i] * (across @ way[i])
        across /= np.linalg.norm(across) + 1e-12
        other = np.cross(across, way[i])
        for k in range(sides):
            a = math.tau * k / sides
            points.append(path[i] + radii[i] * (math.cos(a) * across + flat * math.sin(a) * other))
            uvs.append((k / sides, i / (count - 1)))
            if i:
                a, b = (i - 1) * sides + k, (i - 1) * sides + (k + 1) % sides
                tris += [(a, b + sides, b), (a, a + sides, b + sides)]
    return np.array(points), np.array(tris), np.array(uvs)


def lock(path, radii, sides: int, up, wide: float, start: float, long: float, flat: float = 1.0) -> tuple:
    """A tube painted with strands: `wide` of the paint round it from `start`, and `long` along it."""
    points, tris, uvs = tube(path, radii, sides, up, flat)
    corners = uvs[tris].copy()
    around = corners[..., 0]
    seam = (around.max(axis=1) - around.min(axis=1) > 0.5)[:, None]
    around[seam & (around < 0.5)] += 1
    corners[..., 0] = around * wide + start
    corners[..., 1] *= long
    return points, tris, corners


def plain(points, tris, _uvs=None) -> tuple:
    tris = np.asarray(tris)
    return np.asarray(points, float), tris, np.zeros((len(tris), 3, 2))


def join(shapes: list) -> tuple:
    points, tris, uvs, start = [], [], [], 0
    for one, two, three in shapes:
        points.append(one)
        tris.append(two + start)
        uvs.append(three)
        start += len(one)
    return np.concatenate(points), np.concatenate(tris), np.concatenate(uvs)


def mirrored(shape: tuple) -> tuple:
    points, tris, uvs = shape
    return points * (-1, 1, 1), tris[:, ::-1], uvs[:, ::-1]


class Face:
    """The skin things are laid on."""

    def __init__(self, skin, eye: np.ndarray, ball: float):
        """`skin` is its BVH tree."""
        self.skin, self.eye, self.ball = skin, eye, ball

    def at(self, x: float, z: float):
        """The place on the face at x and z seen from the front, or None."""
        return self.skin.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0)))[0]

    def round(self, turn: float, z: float, off: float):
        """The place `turn` round the head from the front, `off` the skin, or None."""
        way = Vector((math.sin(turn), -math.cos(turn), 0))
        hit = self.skin.ray_cast(Vector((0, 0, z)) + way * 0.5, -way)[0]
        return None if hit is None else np.array(hit) + np.array(way) * off

    def clear(self, path, need: float) -> np.ndarray:
        """`path` moved out of the skin until it is `need` off it."""
        path = np.array(path, float)
        for _ in range(8):
            push = np.zeros_like(path)
            for i, point in enumerate(path):
                at, facing = self.skin.find_nearest(Vector(point))[:2]
                off = (point - np.array(at)) @ np.array(facing)
                if off < need:
                    push[i] = np.array(facing) * (need - off)
            path += push
            if abs(push).max() < 1e-5:
                break
        return path


def brow(face: Face, shape: str, thin: bool) -> tuple:
    """Both brows: a low bed with short hairs lying over it."""
    rng = np.random.default_rng(11)
    first, middle, peak, last, where, thick, long = BROWS[shape]
    start, end = 0.0165, 0.0165 + 0.058 * long
    xs = np.linspace(start, end, 15)
    ways = (xs - start) / (end - start)
    zs = PchipInterpolator([0, 0.3, where, 1], [first + 0.0012, middle, peak + (0.0016 if thin else 0), last])(ways)
    half = 0.0044 * thick * (0.78 if thin else 1.12) * np.minimum(1, 0.62 + ways * 2.2)
    half *= 1 - 0.80 * np.clip((ways - 0.35) / 0.65, 0, 1) ** 1.5

    def on(x, z, off):
        return np.array(face.at(x, z) or (x, -0.13, z)) - (0, off, 0)

    points, tris, uvs = [], [], []
    for i in range(15):
        for j, (side, off) in enumerate(
            ((-1, -0.0004), (-0.6, 0.0011), (0, 0.0019), (0.6, 0.0011), (1, -0.0004))
        ):
            points.append(on(xs[i], zs[i] + side * half[i] * 0.82, off))
            uvs.append((ways[i] * 0.5 + side * 0.05, 0.2 + 0.15 * side))
            if i and j < 4:
                a = (i - 1) * 5 + j
                tris += [(a, a + 5, a + 6), (a, a + 6, a + 1)]
    shapes = [(np.array(points), np.array(tris), np.array(uvs)[tris])]
    count = 26 if thick < 1.2 else 32
    for i in range(count):
        t = (i + rng.uniform(0, 0.8)) / count
        x = start + t * (end - start)
        high = np.interp(x, xs, half)
        z = np.interp(x, xs, zs) + rng.uniform(-0.75, 0.45) * high
        tilt = np.interp(t, [0, 0.25, 0.6, 1], [1.25, 0.65, 0.12, -0.18]) + rng.uniform(-0.12, 0.12)
        reach = (0.0085 + 0.35 * high) * rng.uniform(0.8, 1.15) * (1 - 0.35 * t)
        shapes.append(_hair(on, (x, z), tilt, reach, 0.0009 if thick > 1.2 else 0.00075, rng.uniform()))
    one = join(shapes)
    return join([one, mirrored(one)])


def _hair(on, root: tuple, tilt: float, reach: float, half: float, start: float) -> tuple:
    """One short hair of a brow: a pointed blade that lies on the skin."""
    line = [
        (root[0] + reach * s * math.cos(tilt), root[1] + reach * s * math.sin(tilt) * (1 - 0.35 * s))
        for s in (0, 0.5, 1)
    ]
    x, z = -math.sin(tilt) * half, math.cos(tilt) * half
    points = []
    for (at_x, at_z), off in zip(line[:2], (0.0012, 0.0024)):
        points += [on(at_x - x, at_z - z, off), on(at_x + x, at_z + z, off)]
    points.append(on(*line[2], 0.0016))
    tris = np.array([(0, 2, 3), (0, 3, 1), (2, 4, 3)])
    uvs = np.array([(start, 0), (start + 0.01, 0), (start, 0.5), (start + 0.01, 0.5), (start, 1)])
    return np.array(points), tris, uvs[tris]


def lashes(face: Face, thick: float) -> tuple:
    """The dark edge of the upper lids, where they start to cover the eyeball."""
    eye, ball, line = face.eye, face.ball, []

    def front(x, z):
        left = ball**2 - x**2 - (z - eye[2]) ** 2
        return eye[1] - math.sqrt(left) if left > 0 else 9.0

    for x in np.linspace(-0.027, 0.031, 50):
        seen = []
        for z in np.arange(eye[2] - 0.004, eye[2] + 0.022, 0.0005):
            skin = face.at(eye[0] + x, z)
            if skin is None or skin[1] >= front(x, z):
                seen.append(z)
        if seen:
            line.append((eye[0] + x, min(front(x, max(seen)), eye[1] - ball * 0.7), max(seen)))
    path = np.array(line)
    window = np.ones(7) / 7
    path = np.column_stack([np.convolve(np.pad(path[:, i], 3, "edge"), window, "valid") for i in range(3)])
    t = np.linspace(0, 1, len(path))
    radii = (
        (0.0009 + 0.0010 * thick)
        * np.minimum(1, np.minimum(t * 5 + 0.25, (1 - t) * 7 + 0.3))
        * (0.7 + 0.5 * t)
    )
    path[:, 1] -= 0.0028
    path[:, 2] += radii * 0.6
    path, radii = path[::2], radii[::2]
    return join([plain(*tube(path * (s, 1, 1), radii, 6)) for s in (1, -1)])


def glasses(face: Face, need: float = 0.0042) -> tuple:
    """Frames that stand `need` off the lids, cheeks and temples."""
    eye = face.eye
    wide, high, middle, low = 0.0335, 0.0250, eye[0] + 0.0022, -0.0045
    boxy = lambda c: math.copysign(abs(c) ** 0.60, c)
    bow = lambda x: 0.09 * max(0.0, x - middle) + 6 * max(0.0, x - middle) ** 2
    turns = np.linspace(0, math.tau, 49)
    rim = [(middle + wide * boxy(math.cos(a)), low + high * boxy(math.sin(a))) for a in turns]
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
    shapes = [plain(*tube(bridge, 0.0018))]
    for side in (1, -1):
        shapes.append(plain(*tube(np.array(ring) * (side, 1, 1), 0.00195)))
        shapes.append(plain(*tube(arm * (side, 1, 1), 0.00165)))
    return join(shapes)


def patch(face: Face) -> tuple:
    """A domed cover over the left eye, and the string that runs from it round the head."""
    eye, ball = face.eye, face.ball
    count, rings, low = 28, 5, -0.0015
    edge = lambda a, f=1.0: (
        eye[0] + 0.0285 * f * math.cos(a),
        low + 0.0230 * f * (1.0 if math.sin(a) < 0 else 0.86) * math.sin(a),
    )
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
    return join(shapes)


def tail(rng, fine: bool = True) -> tuple:
    """A ponytail over the left shoulder: locks from a band at the crown. Returns the hair, the tone
    of each of its points, and the band."""
    core = [(0.08, 8.02, -0.62), (0.20, 8.16, -0.98), (0.42, 7.98, -1.22), (0.66, 7.45, -1.18)]
    core += [(0.84, 6.80, -0.92), (0.93, 6.15, -0.60), (0.90, 5.55, -0.38)]
    curve, t = CubicSpline(np.arange(7), core), np.linspace(0, 6, 34)
    middle, way = curve(t), curve(t, 1)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.cross(way, (0, 0, 1.0))
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    other, t = np.cross(side, way), t / 6
    body = np.interp(t, [0, 0.05, 0.16, 0.35, 0.6, 0.85, 1], [0.085, 0.10, 0.19, 0.27, 0.25, 0.15, 0.05])
    shapes, tones = [], []
    for ring, count, thick in ((0, 1, 0.85), (0.62, 7, 0.50), (0.95, 11, 0.38)):
        for k in range(count):
            stop = int(34 * (rng.uniform(0.80, 1.0) if ring else 0.97))
            turn = math.tau * (k + rng.uniform(-0.2, 0.2)) / count + ring + 0.9 * t[:stop]
            away = body[:stop] * ring * (1 + 0.06 * np.sin(t[:stop] * 9 + k))
            path = middle[:stop] + away[:, None] * (
                np.cos(turn)[:, None] * side[:stop] + np.sin(turn)[:, None] * other[:stop]
            )
            radii = body[:stop] * thick * np.clip((1 - t[:stop] / t[stop - 1]) * 3.2, 0.05, 1) ** 0.7
            shapes.append(lock(path, radii, 8 if ring else 10, (0, 0, 1), 0.16, rng.uniform(), 0.9))
            tones.append(np.full(len(shapes[-1][0]), rng.uniform(0.80, 1.15)))
    band, at = [], 2
    for off in (-0.022, 0.022):
        ring = [
            middle[at] + way[at] * off + 0.125 * (math.cos(a) * side[at] + math.sin(a) * other[at])
            for a in np.linspace(0, math.tau, 17)
        ]
        band.append(plain(*tube(ring, 0.034, 6, way[at])))
    return join(shapes), np.concatenate(tones), join(band)


def ringlets(spots: list, middle: np.ndarray, size: float, rng, look: dict) -> tuple:
    """A corkscrew of hair at each of `spots`, away from `middle` and then down. `look`: `fall` (0 out,
    1 down), `turns`, `rings` and `sides`. Returns them and the tone of each point."""
    shapes, tones, fall = [], [], look["fall"]
    for spot in spots:
        out = np.asarray(spot) - middle
        out /= np.linalg.norm(out)
        way = out * (1 - fall) + np.array((0, -fall, 0)) + rng.normal(size=3) * 0.35
        way /= np.linalg.norm(way)
        side = np.cross(way, out + rng.normal(size=3) * 0.3)
        side /= np.linalg.norm(side)
        other = np.cross(way, side)
        thick = size * rng.uniform(0.8, 1.2)
        long = thick * 2.6 * rng.uniform(0.8, 1.25)
        t = np.linspace(0, 1, look["rings"])
        turn = rng.uniform(0, math.tau) + rng.choice((-1, 1)) * math.tau * look["turns"] * t
        away = thick * 0.62 * np.interp(t, [0, 0.2, 0.8, 1], [0.55, 1, 0.95, 0.5])
        path = np.asarray(spot) + (t - 0.45)[:, None] * long * way
        path = path + away[:, None] * (np.cos(turn)[:, None] * side + np.sin(turn)[:, None] * other)
        radii = thick * 0.47 * np.interp(t, [0, 0.15, 0.75, 1], [0.6, 1, 0.95, 0.18])
        shapes.append(lock(path, radii, look["sides"], out, 0.10, rng.uniform(), 1.2, 0.85))
        tones.append(np.full(len(shapes[-1][0]), rng.uniform(0.72, 1.12)))
    return join(shapes), np.concatenate(tones)


def collar(neck, line: float, high: float, gap: float, folded: bool) -> tuple:
    """A stand round the neck (its BVH tree) over the height `line`, open by `gap` at the front; one
    that is `folded` has its leaf turned down over it, in points."""
    turns = np.linspace(gap, math.tau - gap, 61)
    points, tris = [], []

    def at(a, up, off):
        way = np.array((math.sin(a), -math.cos(a), 0))
        z = line + up + 0.12 * (-math.cos(a) * 0.06 + 0.02)
        hit = neck.ray_cast(Vector((0, 0, z)) + Vector(way) * 0.4, -Vector(way))[0]
        return (way * 0.06 + (0, 0, z) if hit is None else np.array(hit)) + way * off

    for i, a in enumerate(turns):
        rows = [
            (-0.007, 0.0095),
            (high * 0.45, 0.0072),
            (high, 0.0062),
            (high + 0.0010, 0.0048),
            (high, 0.0030),
        ]
        rows.append((-0.004, 0.0022))
        if folded:
            near = math.exp(-(((min(a, math.tau - a) - gap) / 0.42) ** 2))
            top, drop = high * (1 - 0.38 * near), 0.0225 + 0.015 * near
            rows = [
                (-0.006, 0.0085),
                (top * 0.6, 0.0050),
                (top, 0.0042),
                (top + 0.0012, 0.0058),
                (top, 0.0078),
            ]
            rows += [
                (top * 0.5, 0.0092 + 0.002 * near),
                (top - drop, 0.0098 + 0.004 * near),
                (top - drop - 0.001, 0.0070),
            ]
        points += [at(a, up, off) for up, off in rows]
        count = len(rows)
        for j in range(count - 1) if i else ():
            p = (i - 1) * count + j
            quad = [(p, p + count, p + count + 1), (p, p + count + 1, p + 1)]
            tris += [t[::-1] for t in quad] if folded else quad
    for end in (0, len(turns) - 1) if gap else ():
        for j in range(1, count - 1):
            fan = (end * count, end * count + j, end * count + j + 1)
            tris.append(fan if end == 0 else fan[::-1])
    return plain(points, tris)
