"""The scars a face can have: three layers of paint, each with one scar on either half of the face. The
game shows one of the six and may turn the face's paint round, so that it is on the other side
(PersonWear). A layer is 1 in the middle of a scar and falls off to its rim."""

import numpy as np
from faces import away_from
from sculpt import Head

REACH = 0.0052


def _line(spots: list, wide: float = 1.0) -> tuple:
    return [np.array((x, 0, z), float) for x, z in spots], wide


def _stitched(spots: list, marks: list) -> list:
    """A cut with the marks of its stitches across it at (x, z, lean)."""
    out = [_line(spots)]
    for x, z, lean in marks:
        out.append(_line([(x - 0.0060, z - lean * 0.0060), (x + 0.0060, z + lean * 0.0060)], 0.52))
    return out


def shapes(head: Head) -> list:
    """The (left, right) scars of each layer: lines on the face seen from the front, by how wide."""
    mouth, eye = head.mouth[0], head.eye[0]
    cheek = [(0.046, -0.026), (0.053, -0.045), (0.066, -0.070)]
    marks = [(0.0487, -0.034, 0.35), (0.0545, -0.048, 0.45), (0.0610, -0.060, 0.55)]
    through = [
        _line([(eye - 0.010, 0.056), (eye - 0.004, 0.036), (eye - 0.001, 0.021)]),
        _line([(eye + 0.004, -0.021), (eye + 0.008, -0.040), (eye + 0.007, -0.052)], 1.1),
    ]
    claws = [
        _line(
            [(0.040 + i * 0.0135, -0.022 - i * 0.003), (0.047 + i * 0.0125, -0.066 + abs(i - 1) * 0.008)],
            0.85,
        )
        for i in range(3)
    ]
    brow = [(0.016, 0.082), (0.026, 0.068), (0.023, 0.060), (0.036, 0.046), (0.041, 0.037)]
    lip = [
        _line(
            [(0.020, mouth + 0.026), (0.017, mouth + 0.010), (0.021, mouth - 0.010), (0.016, mouth - 0.034)],
            0.95,
        )
    ]
    crescent = [(0.082, 0.004), (0.086, -0.022), (0.078, -0.048), (0.060, -0.068), (0.046, -0.076)]
    return [(_stitched(cheek, marks), through), (claws, [_line(brow)]), (lip, [_line(crescent, 1.15)])]


def layers(head: Head, points: np.ndarray) -> list:
    """The three layers at the places `points`."""
    flat, front, out = points * (1, 0, 1), points[:, 1] < -0.04, []
    ragged = 1 + 0.12 * np.sin(points[:, 2] * 420) + 0.07 * np.sin(points[:, 2] * 1100 + 1)
    for pair in shapes(head):
        layer = np.zeros(len(points))
        for side, lines in zip((1, -1), pair):
            for line, wide in lines:
                # Narrower toward its ends.
                end = np.minimum(*(np.linalg.norm(flat * (side, 1, 1) - line[i], axis=1) for i in (0, -1)))
                thin = 0.45 + 0.55 * np.clip(end / 0.016, 0, 1) if wide > 0.6 else 1.0
                away = away_from(flat, line) / (REACH * wide * ragged * thin)
                layer = np.maximum(layer, np.clip(1 - away, 0, 1) * (points[:, 0] * side > 0) * front)
        out.append(layer)
    return out
