"""Where curls grow: places all over a head's scalp and beside its neck."""

import math

import numpy as np
from mathutils import Vector

CENTRE = np.array([0.0, 7.7, 0.3])


def sphere(count: int) -> np.ndarray:
    """`count` ways spread evenly over a ball."""
    k = np.arange(count) + 0.5
    up = 1 - 2 * k / count
    turn = math.pi * (1 + math.sqrt(5)) * k
    flat = np.sqrt(1 - up**2)
    return np.stack([np.cos(turn) * flat, up, np.sin(turn) * flat], axis=1)


class Locks:
    """Finds places for curls on a head's skin."""

    def __init__(self, skin, seed: int = 5):
        """`skin` is the BVH tree of the head."""
        self.skin = skin
        self.rng = np.random.default_rng(seed)

    def roots(self, count: int, height) -> list:
        """About `count` places on the scalp where `height(point)` is over 0, and how far."""
        out = []
        for way in sphere(count * 2):
            hit = self.skin.ray_cast(Vector(CENTRE + way * 4), Vector(-way))
            if hit[0] is None:
                continue
            at = np.array(hit[0])
            over = float(height(at[None])[0])
            if over > 0.03:
                out.append((at, over))
        return out

    def _out(self, at: np.ndarray, away: float) -> tuple:
        """The place `away` over the skin nearest to `at`, and the way out of it there."""
        hit = self.skin.find_nearest(Vector(at))
        spot, facing = np.array(hit[0]), np.array(hit[1])
        if facing @ (spot - CENTRE) < 0:
            facing = -facing
        blend = facing + (spot - CENTRE) / np.linalg.norm(spot - CENTRE)
        facing = blend / np.linalg.norm(blend)
        return spot + facing * away, facing

    def curl_spots(self, count: int, height, away: float) -> list:
        return [self._out(at, away * self.rng.uniform(0.7, 1.1))[0] for at, _ in self.roots(count, height)]

    def curls_beside(self, count: int) -> list:
        """Places of the curls that stand off beside and behind the neck."""
        out = []
        for k in range(count):
            y = self.rng.uniform(6.15, 7.9)
            side = -1 if k % 2 else 1
            reach = 0.86 + 0.24 * _swell(y) + self.rng.uniform(-0.12, 0.04)
            out.append(np.array([side * reach, y, self.rng.uniform(-0.15, 0.5)]))
        for _k in range(count // 2):
            x = self.rng.uniform(-0.85, 0.85)
            out.append(np.array([x, self.rng.uniform(6.2, 7.6), -0.6 + 0.25 * x * x]))
        return out


def _swell(y: float) -> float:
    return math.sin(np.clip((8.1 - y) / 2.1, 0, 1) * math.pi) ** 0.6
