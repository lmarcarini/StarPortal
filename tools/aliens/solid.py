"""Solid forms as distance fields: each is a function from points (n, 3) to how far outside the form
they are, in metres. Forms are melted together, carved and roughened, then skinned with triangles.

+Y is up, +Z the way the body faces, +X its left. `both` makes a form of the left side one of both.
"""

from typing import Callable

import numpy as np
from skimage.measure import marching_cubes

Form = Callable[[np.ndarray], np.ndarray]
# Points along each side of the blocks that space is searched in.
BLOCK = 12


def ease(low: float, high: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def bell(middle: float, width: float, x: np.ndarray) -> np.ndarray:
    return np.exp(-(((x - middle) / width) ** 2))


def ball(at, size, tilt: float = 0.0) -> Form:
    """An egg of half-widths `size` round `at`, its top tipped forward by `tilt` degrees."""
    at, size = np.array(at, float), np.array(size, float) * np.ones(3)
    c, s = np.cos(np.radians(tilt)), np.sin(np.radians(tilt))

    def form(p):
        q = p - at
        if tilt:
            q = np.stack([q[:, 0], c * q[:, 1] + s * q[:, 2], c * q[:, 2] - s * q[:, 1]], axis=1)
        far = np.linalg.norm(q / size, axis=1)
        slope = np.linalg.norm(q / size**2, axis=1)
        return np.where(far < 1e-6, -size.min(), far * (far - 1) / np.maximum(slope, 1e-9))

    return form


def limb(places, widths, melt: float = 0.0) -> Form:
    """A rod through `places`, `widths` thick (half) at each."""
    places = [np.array(place, float) for place in places]

    def piece(p, a, b, wa, wb):
        way = b - a
        t = np.clip(((p - a) @ way) / (way @ way), 0, 1)
        return np.linalg.norm(p - a - t[:, None] * way, axis=1) - (wa + (wb - wa) * t)

    def form(p):
        out = None
        for k in range(len(places) - 1):
            here = piece(p, places[k], places[k + 1], widths[k], widths[k + 1])
            out = here if out is None else _melted(out, here, melt)
        return out

    return form


def bent(places, count: int = 12) -> np.ndarray:
    """A smooth line through `places`, as `count` places."""
    places = np.array(places, float)
    full = np.concatenate([[2 * places[0] - places[1]], places, [2 * places[-1] - places[-2]]])
    out = []
    for at in np.linspace(0, len(places) - 1, count):
        i = min(int(at), len(places) - 2)
        t = at - i
        a, b, c, d = full[i : i + 4]
        out.append(
            0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3)
        )
    return np.array(out)


def hoop(at, across: float, thick, facing=(0, 0, 1), squash: float = 1.0) -> Form:
    """A ring `across` from its middle, `thick` (outward, along its axis) or round."""
    at, axis = np.array(at, float), np.array(facing, float)
    axis = axis / np.linalg.norm(axis)
    thick = np.array(thick, float) * np.ones(2)

    def form(p):
        q = p - at
        along = q @ axis
        out = np.linalg.norm((q - along[:, None] * axis) * (1, squash, 1), axis=1) - across
        far = np.sqrt((out / thick[0]) ** 2 + (along / thick[1]) ** 2)
        return (far - 1) * thick.min()

    return form


def slab(at, half, round_by: float = 0.0, turn: np.ndarray = None) -> Form:
    """A box with half-sides `half`; the rows of `turn` are its own axes."""
    at, half = np.array(at, float), np.array(half, float) - round_by

    def form(p):
        q = p - at
        if turn is not None:
            q = q @ turn.T
        out = abs(q) - half
        return np.linalg.norm(np.maximum(out, 0), axis=1) + np.minimum(out.max(axis=1), 0) - round_by

    return form


def onto(form: Form, starts, ways, reach: float = 1.0) -> np.ndarray:
    """Where the lines from `starts` along `ways` first meet `form`."""
    at = np.array(starts, float)
    ways = np.array(ways, float) * np.ones_like(at)
    ways = ways / np.linalg.norm(ways, axis=1, keepdims=True)
    gone = np.zeros(len(at))
    for _ in range(80):
        step = form(at) * 0.7
        gone += step
        at = at + ways * np.where(gone < reach, step, 0)[:, None]
    return at


def _melted(a: np.ndarray, b: np.ndarray, by: float) -> np.ndarray:
    if by <= 0:
        return np.minimum(a, b)
    h = np.maximum(by - abs(a - b), 0) / by
    return np.minimum(a, b) - h * h * by * 0.25


def melt(by: float, *forms: Form) -> Form:
    """The forms joined, with the hollow between them filled `by` metres."""

    def form(p):
        out = forms[0](p)
        for other in forms[1:]:
            out = _melted(out, other(p), by)
        return out

    return form


def carve(by: float, form: Form, *holes: Form) -> Form:
    """`form` without `holes`, whose edges are rounded `by` metres."""

    def left(p):
        out = form(p)
        for hole in holes:
            out = -_melted(-out, hole(p), by)
        return out

    return left


def shell(form: Form, thick: float) -> Form:
    return lambda p: abs(form(p)) - thick / 2


def both(form: Form) -> Form:
    return lambda p: form(p * (0, 1, 1) + abs(p) * (1, 0, 0))


def rough(form: Form, by: Callable[[np.ndarray], np.ndarray]) -> Form:
    """`form` with its skin moved out by `by(points)` metres."""
    return lambda p: form(p) - by(p)


def skin(form: Form, low, high, step: float) -> tuple:
    """The skin of `form` between the corners `low` and `high`: points and triangles."""
    low, high = np.array(low, float), np.array(high, float)
    blocks = np.maximum(1, np.ceil((high - low) / (step * BLOCK)).astype(int))
    middles = np.stack(np.meshgrid(*[np.arange(n) for n in blocks], indexing="ij"), axis=-1).reshape(-1, 3)
    far = form(low + (middles + 0.5) * step * BLOCK)
    near = abs(far) < step * BLOCK * 2.2
    shape = blocks * BLOCK
    grid = np.repeat(np.repeat(np.repeat(far.reshape(blocks), BLOCK, 0), BLOCK, 1), BLOCK, 2)
    inner = np.stack(np.meshgrid(*[np.arange(BLOCK)] * 3, indexing="ij"), axis=-1).reshape(-1, 3)
    cells = (middles[near][:, None] * BLOCK + inner[None]).reshape(-1, 3)
    for part in np.array_split(cells, max(1, len(cells) // 400000)):
        grid[part[:, 0], part[:, 1], part[:, 2]] = form(low + part * step)
    grid = np.pad(grid, 1, constant_values=step)
    points, tris, _facing, _values = marching_cubes(grid, 0.0)
    del shape
    return low + (points - 1) * step, tris[:, ::-1].astype(int)


class Noise:
    """Smooth lumps between -1 and 1, the same every time."""

    def __init__(self, seed: int):
        rng = np.random.default_rng(seed)
        self.table = rng.uniform(-1, 1, 4096)
        self.order = rng.permutation(4096)

    def _at(self, cell: np.ndarray) -> np.ndarray:
        x, y, z = cell.astype(np.int64).T
        return self.table[self.order[(self.order[(self.order[x & 4095] + y) & 4095] + z) & 4095]]

    def __call__(self, p: np.ndarray, size) -> np.ndarray:
        """The lumps at `p`, `size` metres across (one, or one for each axis)."""
        q = p / (np.array(size, float) * np.ones(3))
        cell = np.floor(q)
        t = q - cell
        t = t * t * (3 - 2 * t)
        out = np.zeros(len(p))
        for i in range(8):
            corner = np.array((i & 1, i >> 1 & 1, i >> 2 & 1))
            share = np.prod(np.where(corner, t, 1 - t), axis=1)
            out += share * self._at(cell + corner)
        return out

    def rough(self, p: np.ndarray, size, layers: int = 3) -> np.ndarray:
        size = np.array(size, float)
        return sum(self(p + 7.3 * k, size / 2**k) / 2**k for k in range(layers)) / (2 - 0.5 ** (layers - 1))

    def cracks(self, p: np.ndarray, size) -> np.ndarray:
        """1 along thin wandering lines, 0 between them."""
        return np.clip(1 - 5 * abs(self(p, size)), 0, 1)
