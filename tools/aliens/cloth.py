"""Cloth as woven sheets: a grid of points wrapped round a line, thrown into folds.

A sheet's `u` runs round the body (0 at the middle of the back, 0.5 at the front, 0.25 at its left)
and `v` along the line, from its start (0) to its hem (1).
"""

from typing import Callable

import numpy as np
from scipy.interpolate import PchipInterpolator
from solid import bent, ease


def grid(rows: int, columns: int, closed: bool) -> np.ndarray:
    """The triangles of a sheet of `rows` by `columns` points, seen from outside."""
    out = []
    for i in range(rows - 1):
        for k in range(columns if closed else columns - 1):
            a, b = i * columns + k, i * columns + (k + 1) % columns
            c, d = a + columns, b + columns
            out += [(a, c, b), (b, c, d)]
    return np.array(out, dtype=int)


def folds(u: np.ndarray, count: int, seed: int, sharp: float = 0.6) -> np.ndarray:
    """`count` folds round a body, uneven in size and place, from -1 (deep) to 1 (crest)."""
    rng = np.random.default_rng(seed)
    turn = u * 2 * np.pi
    drift = sum(rng.uniform(-0.6, 0.6) * np.sin(k * turn + rng.uniform(0, 6.3)) for k in (1, 2, 3))
    size = 0.75 + 0.25 * np.sin(3 * turn + rng.uniform(0, 6.3))
    wave = np.sin(count * turn + 1.6 * drift)
    return size * (np.sign(wave) * abs(wave) ** sharp)


def wrap(
    line, across, deep, rows: int, columns: int, push: Callable = None, level: bool = True, under: int = 3
) -> dict:
    """A closed sheet round `line`, `across` and `deep` wide (half) at even steps along it.

    `push(u, v, points)` gives how far each point stands out more. `level` keeps the rows flat;
    otherwise they stand square to the line. The hem turns in by `under` rows."""
    v = np.linspace(0, 1, rows)
    places = bent(line, rows)
    knots = np.linspace(0, 1, len(across))
    wide, thick = smoothed(v, knots, across), smoothed(v, knots, deep)
    way = np.gradient(places, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    if level:
        side = np.tile((1.0, 0, 0), (rows, 1))
        ahead = np.tile((0, 0, 1.0), (rows, 1))
    else:
        side = np.cross(way, (0, 0, 1.0))
        side /= np.linalg.norm(side, axis=1, keepdims=True)
        ahead = np.cross(side, way)
        turned = np.sign(ahead[:, 2:3] + 1e-9)
        side, ahead = side * np.sign(side[:, :1] + 1e-9), ahead * turned
    u = np.arange(columns) / columns
    sine, cosine = np.sin(u * 2 * np.pi), -np.cos(u * 2 * np.pi)
    uu, vv = np.tile(u, rows), np.repeat(v, columns)
    out = (sine[None, :, None] * side[:, None] + cosine[None, :, None] * ahead[:, None]).reshape(-1, 3)
    middle = np.repeat(places, columns, axis=0)
    size = (
        sine[None, :, None] * side[:, None] * wide[:, None, None]
        + cosine[None, :, None] * ahead[:, None] * thick[:, None, None]
    ).reshape(-1, 3)
    points = middle + size
    if push is not None:
        points = points + out * push(uu, vv, points)[:, None]
    if under:
        points, uu, vv, rows = _hemmed(points, middle, uu, vv, rows, columns, under)
    tris = grid(rows, columns, True)
    if _volume(points, tris) < 0:
        tris = tris[:, ::-1]
    return {"points": points, "tris": tris, "u": uu, "v": vv}


def smoothed(v: np.ndarray, knots: np.ndarray, values) -> np.ndarray:
    """`values` at `knots`, joined by a line without corners."""
    return PchipInterpolator(knots, np.array(values, float))(v)


def _volume(points: np.ndarray, tris: np.ndarray) -> float:
    a, b, c = (points[tris[:, k]] for k in range(3))
    middle = points.mean(axis=0)
    return float(np.einsum("ij,ij->i", a - middle, np.cross(b - middle, c - middle)).sum())


def _hemmed(points, middle, u, v, rows, columns, under) -> tuple:
    """Turns the last row inward and up, so that the cloth has a thickness and an inside."""
    last, heart = points[-columns:], middle[-columns:]
    up = points[-2 * columns : -columns] - last
    up /= np.linalg.norm(up, axis=1, keepdims=True)
    more = []
    for k in range(1, under + 1):
        inside = last + (heart - last) * min(0.10, 0.045 * k)
        more.append(inside + up * (0.012 * (k - 1) ** 2 - 0.004 * (k == 1)))
    return (
        np.concatenate([points, *more]),
        np.concatenate([u, *[u[-columns:]] * under]),
        np.concatenate([v, *[v[-columns:]] * under]),
        rows + under,
    )


def drape(field: Callable, rows: int, columns: int, thick: float = 0.006) -> dict:
    """An open sheet with two faces: `field(u, v)` gives its points for u and v from 0 to 1."""
    u, v = np.tile(np.linspace(0, 1, columns), rows), np.repeat(np.linspace(0, 1, rows), columns)
    points = field(u, v)
    tris = grid(rows, columns, False)
    from shapes import normals

    facing = normals(points, tris)
    count = len(points)
    edge = [k for k in range(columns)]
    edge += [i * columns + columns - 1 for i in range(1, rows)]
    edge += [(rows - 1) * columns + k for k in range(columns - 2, -1, -1)]
    edge += [i * columns for i in range(rows - 2, 0, -1)]
    rim = []
    for a, b in zip(edge, edge[1:] + edge[:1]):
        rim += [(a, b, a + count), (b, b + count, a + count)]
    return {
        "points": np.concatenate([points, points - facing * thick]),
        "tris": np.concatenate([tris, tris[:, ::-1] + count, np.array(rim, dtype=int)]),
        "u": np.tile(u, 2),
        "v": np.tile(v, 2),
    }


def band(low: float, high: float, soft: float, x: np.ndarray) -> np.ndarray:
    """1 between `low` and `high`."""
    return ease(low - soft, low + soft, x) * (1 - ease(high - soft, high + soft, x))
