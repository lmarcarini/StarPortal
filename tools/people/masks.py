"""The paint of a face, and the strands and pores every person shares.

A face's paint is laid round the head (`place`): it holds where things are, not colours, so that one
paint serves every skin and hair. face_<sex>_a: the lips, the flush and the shade of the lids and of
the line between the lips; _b: the folds of age and the beard; _c: how far inside three
hairlines each place is (0.5 at the line): the common one, a receding one and a bald crown; _d: scars.py.
"""

import math
import os

import numpy as np
import scars
from faces import away_from
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from sculpt import LIP_LOW, LIP_TOP, Head, ease

SIDE = 1024
TOP, HIGH = 0.19, 0.44  # the paint's upper edge, and the height it covers


def place(points: np.ndarray, tris: np.ndarray) -> np.ndarray:
    """The uv of each triangle's corners: the turn round the head, and the height."""
    corners = points[tris]
    turn = np.arctan2(corners[..., 0], -corners[..., 1]) / math.tau
    wraps = (turn.max(axis=1) - turn.min(axis=1) > 0.5)[:, None]
    turn = np.where(wraps & (turn < 0), turn + 1, turn)
    return np.stack([turn + 0.5, (TOP - corners[..., 2]) / HIGH], axis=2)


def off_lips(head: Head, points: np.ndarray) -> np.ndarray:
    """About how far outside the lips each point is, and under 0 on them."""
    (mouth, wide), x, z = head.mouth, abs(points[:, 0]), points[:, 2]
    off = np.where(z > mouth, (z - mouth) / 0.0110, (mouth - z) / 0.0165)
    return (np.hypot(x / (wide * 1.06), off) - 1) * 0.011


def beard_field(head: Head, points: np.ndarray) -> np.ndarray:
    """Over 0 where a full beard grows."""
    mouth, x, z = head.mouth[0], abs(points[:, 0]), points[:, 2]
    turn = np.arctan2(x, -points[:, 1])
    up = [mouth + 0.021, mouth + 0.015, mouth + 0.004, mouth + 0.010, mouth + 0.030, -0.030, -0.005]
    high = np.interp(turn, [0, 0.22, 0.40, 0.62, 0.95, 1.25, 1.5], up)
    down = [mouth - 0.078, mouth - 0.066, mouth - 0.036, mouth - 0.004, mouth + 0.02]
    low = np.interp(turn, [0, 0.5, 0.9, 1.2, 1.5], down)
    return np.minimum.reduce(
        [high - z, z - low, off_lips(head, points), (1.40 - turn) * 0.1, (-0.035 - points[:, 1]) * 0.7]
    )


def moustache_field(head: Head, points: np.ndarray) -> np.ndarray:
    mouth, x, z = head.mouth[0], abs(points[:, 0]), points[:, 2]
    low = z - mouth - 0.0080 + 0.10 * np.maximum(0, x - 0.022)
    return np.minimum.reduce([low, mouth + 0.022 - z - 0.25 * x, 0.036 - x, -0.08 - points[:, 1]])


def layers(head: Head, p: np.ndarray, hairline) -> list:
    """The twelve values at the places `p`, 0 to 1, in the order of the paint's channels."""
    x, z, front = abs(p[:, 0]), p[:, 2], p[:, 1] < -0.055
    (mouth, wide), meet = head.mouth, head.lips_meet()
    top = head.points[LIP_TOP, 2] - meet + 0.0035
    low = meet - head.points[list(LIP_LOW), 2].mean() + 0.0005
    along = np.clip(x / wide, 0, 1)
    upper = top * (1 - along**2.4) * (1 - 0.16 * np.exp(-((x / 0.004) ** 2)))
    lower = low * (1 - along**2.6)
    off = np.where(z > meet, (z - meet) / np.maximum(upper, 1e-4), (meet - z) / np.maximum(lower, 1e-4))
    lips = (1 - ease(0.72, 1.12, off)) * (x < wide) * front

    spot = lambda dx, dz, w, h: np.exp(-(((x - dx) / w) ** 2) - ((z - dz) / h) ** 2) * front
    flush = np.maximum(spot(0.058, -0.045, 0.024, 0.022), 0.8 * spot(0, mouth + 0.045, 0.020, 0.014))
    flush = np.maximum(flush, 0.7 * ease(0.100, 0.112, x) * (abs(z + 0.005) < 0.05) * (p[:, 1] > -0.03))
    eye = head.eye
    lid = 0.6 * spot(eye[0], eye[2] + 0.013, 0.026, 0.010)
    lid = np.maximum(lid, 0.9 * ease(0.0018, 0.0004, abs(z - meet)) * (x < wide * 0.96) * front)

    flat, on = p * (1, 0, 1), lambda px, pz: (px, 0, pz)
    fold = lambda line, reach, much: much * np.exp(-((away_from(flat, line) / reach) ** 2)) * front
    marks = [
        fold([on(0.024, mouth + 0.040), on(0.036, mouth + 0.012), on(0.040, mouth - 0.012)], 0.0028, 0.95)
    ]
    for up in (0.060, 0.074, 0.088):
        marks.append(fold([on(0, up), on(0.022, up + 0.002), on(0.044, up - 0.002)], 0.0020, 0.66))
    for a in (0.008, -0.001, -0.010):
        marks.append(fold([on(0.078, a * 0.6), on(0.090, a * 1.5)], 0.0017, 0.72))
    marks.append(fold([on(0.030, -0.024), on(0.050, -0.029), on(0.066, -0.021)], 0.0030, 0.42))
    marks.append(fold([on(0.007, 0.022), on(0.008, 0.040)], 0.0020, 0.6))
    beard = ease(-0.012, 0.012, beard_field(head, p)) * front
    return [lips, flush, lid, np.maximum.reduce(marks), beard, 0 * x, *hairline(p), *scars.layers(head, p)]


def paint_face(head: Head, tris: np.ndarray, hairline, path: str) -> None:
    """Writes `path`_a.png, _b.png, _c.png and _d.png; `hairline(points)` gives those of _c."""
    where = np.zeros((SIDE, SIDE, 3))
    far = np.zeros((SIDE, SIDE))
    for corners, uv in zip(head.points[tris], place(head.points, tris) * SIDE):
        for shift in (0, SIDE) if uv[:, 0].max() > SIDE else (0,):
            _fill(where, far, corners, uv - (shift, 0))
    nearest = distance_transform_edt(far == 0, return_distances=False, return_indices=True)
    where = where[nearest[0], nearest[1]]
    values = np.stack(layers(head, where.reshape(-1, 3), hairline), axis=1).reshape(SIDE, SIDE, 12)
    values = (np.clip(values, 0, 1) * 255).astype(np.uint8)
    for i, letter in enumerate("abcd"):
        Image.fromarray(values[..., i * 3 : i * 3 + 3]).save(f"{path}_{letter}.png", optimize=True)


def _fill(where: np.ndarray, far: np.ndarray, corners: np.ndarray, uv: np.ndarray) -> None:
    """Writes the places of one triangle into the paint, unless something farther out covers them."""
    low = np.maximum(np.floor(uv.min(axis=0)).astype(int), 0)
    high = np.minimum(np.ceil(uv.max(axis=0)).astype(int) + 1, SIDE)
    (ax, ay), (bx, by), (cx, cy) = uv
    area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
    if abs(area) < 1e-9 or (high <= low).any():
        return
    y, x = np.mgrid[low[1] : high[1], low[0] : high[0]] + 0.5
    b = ((x - ax) * (cy - ay) - (y - ay) * (cx - ax)) / area
    c = ((bx - ax) * (y - ay) - (by - ay) * (x - ax)) / area
    inside = (b > -0.02) & (c > -0.02) & (b + c < 1.02)
    spots = corners[0] + b[..., None] * (corners[1] - corners[0]) + c[..., None] * (corners[2] - corners[0])
    out = np.hypot(spots[..., 0], spots[..., 1]) + 0.001
    part = (slice(low[1], high[1]), slice(low[0], high[0]))
    inside &= out > far[part]
    where[part][inside] = spots[inside]
    far[part][inside] = out[inside]


def paint_shared(folder: str) -> None:
    """hair.png: a strand's light (red), its slope (green), and freckles (blue). pores.png: the
    skin's slope across and down, and its blotches."""
    rng, n = np.random.default_rng(4), 1024
    high = np.zeros((n, n))
    for count, much in ((24, 1.0), (60, 0.9), (140, 0.8), (300, 0.55)):
        knots, x = rng.normal(size=count), np.arange(n) / n * count
        i, t = x.astype(int), ease(0, 1, x - np.floor(x))
        high += much * (knots[i % count] * (1 - t) + knots[(i + 1) % count] * t)[None, :]
    long = gaussian_filter(rng.normal(size=(n, n)), (120, 1.6), mode="wrap")
    high += long / long.std() * 0.55
    y, x = np.mgrid[0:n, 0:n]
    bend = 7 * np.sin(y / n * math.tau) + 3 * np.sin(y / n * 3 * math.tau + x / n * math.tau)
    high = map_coordinates(high, [y, x + bend], order=1, mode="grid-wrap")
    high = (high - high.mean()) / high.std()
    slope = np.roll(high, -1, 1) - np.roll(high, 1, 1)
    freckles = np.zeros((n, n))
    for _ in range(900):
        size, much = rng.uniform(2.5, 6.5), rng.uniform(0.35, 1.0)
        off = [np.minimum(abs(a - b), n - abs(a - b)) for a, b in zip((x, y), rng.uniform(0, n, 2))]
        spot = off[0] ** 2 + (off[1] * rng.uniform(0.8, 1.25)) ** 2
        freckles = np.maximum(freckles, much * np.exp(-spot / size**2))
    _save([0.5 + high * 0.17, 0.5 + slope / slope.std() * 0.16, freckles], folder, "hair.png")

    n = 512
    noise = lambda soft: (lambda a: a / a.std())(gaussian_filter(rng.normal(size=(n, n)), soft, mode="wrap"))
    skin = np.minimum(noise(1.3), 0.8) * 0.7 + noise(3.2) * 0.5
    blotch = noise(34) + 0.35 * noise(12)
    slopes = [0.5 + (np.roll(skin, -1, axis) - np.roll(skin, 1, axis)) * 0.22 for axis in (1, 0)]
    _save([*slopes, 0.5 + blotch / blotch.std() * 0.17], folder, "pores.png")


def _save(channels: list, folder: str, name: str) -> None:
    stacked = (np.clip(np.stack(channels, axis=2), 0, 1) * 255).astype(np.uint8)
    Image.fromarray(stacked).save(os.path.join(folder, name), optimize=True)
