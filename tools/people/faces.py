"""What makes one face differ from another: changes of a neutral head (sculpt.py) that the game adds
up, each as strongly as a person's record asks (PersonLook.shapes). Each works on either sex."""

import numpy as np
from sculpt import Head, ease


def groove(head: Head, line: list, reach: float, deep: float) -> None:
    """A soft fold along `line` (x, y, z) on both sides."""
    head.points[:, 1] += deep * (1 - ease(0, reach, away_from(head.points, line)))


def away_from(points: np.ndarray, line: list) -> np.ndarray:
    """How far each point, folded to one side, is from `line`."""
    folded = points.copy()
    folded[:, 0] = abs(folded[:, 0])
    best = np.full(len(folded), 9.0)
    for a, b in zip(line[:-1], line[1:]):
        a, b = np.array(a, float), np.array(b, float)
        t = np.clip(((folded - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        best = np.minimum(best, np.linalg.norm(folded - a - t[:, None] * (b - a), axis=1))
    return best


def lids(head: Head, open_to: float, tilt: float = 0.0) -> None:
    at = head.eye + np.array((0, -head.ball * 0.8, 0))
    share = head.share(at, 0.052, 0.42)
    across = abs(head.points[:, 0]) - at[0]
    head.points[:, 2] += share * ((head.points[:, 2] - at[2]) * (open_to - 1) + across * tilt)


def nose(head: Head, wide=1.0, long=0.0, out=0.0, bridge=0.0, tip=0.0) -> None:
    low = -0.052 if head.sex == "female" else -0.055
    head.scale((0, -0.150, low), (0.055, 0.055, 0.034), (wide, 1, 1), 0.45)
    head.move((0, -0.160, low - 0.003), (0.030, 0.05, 0.026), (0, -out, tip), 0.2)
    head.move((0, -0.150, -0.012), (0.017, 0.04, 0.034), (0, -bridge, 0), 0.1)
    head.move((0, -0.155, low - 0.008), (0.036, 0.05, 0.022), (0, 0, -long), 0.3)


def lips(head: Head, full=1.0, wide=1.0, out=0.0) -> None:
    head.scale((0, -0.146, head.mouth[0]), (0.052, 0.05, 0.026), (wide, 1, full), 0.3)
    head.move((0, -0.15, head.mouth[0]), (0.036, 0.04, 0.022), (0, -out, 0), 0.2)


def outline(head: Head, wide: tuple, chin: float = 0.0) -> None:
    """Scales the face's width at the cheekbones, cheeks, jaw and chin, and lengthens the chin."""
    heights = [-0.02, -0.065, head.mouth[0] - 0.012, head.mouth[0] - 0.044]
    z = head.points[:, 2]
    change = np.interp(z, heights[::-1], wide[::-1]) - 1
    change *= ease(heights[-1] - 0.05, heights[-1], z) * (1 - ease(-0.02, 0.03, z))
    head.points[:, 0] *= 1 + change * (1 - ease(-0.06, 0.02, head.points[:, 1]))
    if chin:
        head.move((0, -0.13, head.mouth[0] - 0.050), (0.05, 0.05, 0.045), (0, 0, -chin), 0.2)


def older(head: Head) -> None:
    mouth = head.mouth[0]
    lids(head, 0.86, -0.10)
    head.move((0.055, -0.12, 0.022), (0.036, 0.05, 0.020), (0, -0.001, -0.0035))
    head.move((0.060, -0.105, -0.052), (0.034, 0.05, 0.034), (-0.003, 0.006, -0.002))
    head.move((0.056, -0.085, mouth - 0.018), (0.030, 0.05, 0.028), (0.003, -0.003, -0.007))
    groove(
        head,
        [(0.021, -0.145, -0.052), (0.034, -0.135, mouth + 0.008), (0.037, -0.125, mouth - 0.014)],
        0.011,
        0.0035,
    )
    groove(head, [(0.030, -0.13, -0.026), (0.050, -0.125, -0.031), (0.064, -0.115, -0.022)], 0.008, 0.0020)
    lips(head, 0.78, 1.03)
    nose(head, 1.06, 0.004, 0.002, 0.002)
    head.move((0.112, 0, -0.03), (0.03, 0.05, 0.03), (0, 0, -0.005))
    head.move((0, -0.10, mouth - 0.075), (0.05, 0.06, 0.035), (0, -0.004, -0.004))


def broad(head: Head) -> None:
    outline(head, (1.05, 1.08, 1.09, 1.12))
    head.scale((0, 0, 0.05), (0.17, 0.2, 0.17), (1.03, 1, 1))
    nose(head, 1.12)
    lips(head, 1, 1.06)
    head.move((0.062, -0.10, -0.06), (0.04, 0.05, 0.04), (0.003, -0.004, 0))
    neck = (1 - ease(-0.13, -0.10, head.points[:, 2])) * ease(-0.30, -0.20, head.points[:, 2])
    head.points[:, :2] *= (1 + 0.08 * neck)[:, None]


def slim(head: Head) -> None:
    outline(head, (0.97, 0.93, 0.91, 0.93), 0.005)
    nose(head, 0.84, 0.003, 0.002, 0.004)
    head.move((0.062, -0.10, -0.035), (0.026, 0.04, 0.018), (0.002, -0.003, 0.001))
    lips(head, 0.95, 0.96)


def fold(head: Head) -> None:
    """Smooth, full upper lids that come down over the eyes and their inner corners."""
    eye = head.eye
    # Men's eyes are less open to begin with.
    lids(head, 0.76 if head.sex == "female" else 0.96, 0.03)
    head.move((eye[0], -0.135, 0.019), (0.036, 0.045, 0.013), (0, -0.0060, -0.0030), 0.2)
    head.move((eye[0] - 0.026, -0.135, 0.004), (0.013, 0.04, 0.012), (0.0010, -0.0035, -0.0015), 0.2)
    head.move((0, -0.145, 0.032), (0.08, 0.05, 0.020), (0, 0.003, 0))


def deep(head: Head) -> None:
    """Eyes set back under a firm brow."""
    head.move((head.eye[0] - 0.004, -0.14, 0.033), (0.048, 0.045, 0.014), (0, -0.0060, -0.0030), 0.2)
    head.move((head.eye[0] - 0.020, -0.135, 0.014), (0.018, 0.04, 0.014), (0, 0.0050, 0), 0.1)
    lids(head, 0.86)


def almond(head: Head) -> None:
    """Long eyes whose outer corners are high."""
    at = head.eye + np.array((0, -head.ball * 0.8, 0))
    share = head.share(at, 0.052, 0.42)
    x = head.points[:, 0].copy()
    head.points[:, 0] += np.sign(x) * share * (abs(x) - at[0]) * 0.06
    lids(head, 0.94, 0.12)


def nose_arch(head: Head) -> None:
    """A strong nose with a hump on its bridge and a tip that points down."""
    low = -0.052 if head.sex == "female" else -0.055
    head.move((0, -0.150, -0.022), (0.019, 0.05, 0.026), (0, -0.0090, 0), 0.15)
    head.move((0, -0.150, 0.002), (0.017, 0.04, 0.018), (0, -0.0040, 0), 0.1)
    head.move((0, -0.165, low), (0.024, 0.05, 0.020), (0, -0.0025, -0.0055), 0.2)
    nose(head, 0.95, 0.008)


def nose_high(head: Head) -> None:
    """A narrow nose, straight from the brow."""
    nose(head, 0.76, 0.003, 0.0035)
    head.move((0, -0.145, 0.002), (0.016, 0.04, 0.026), (0, -0.0075, 0), 0.15)


def nose_low(head: Head) -> None:
    """A low bridge between the eyes, and a small nose."""
    nose(head, 1.06, -0.007, -0.0045, -0.0035)
    head.move((0, -0.145, 0.000), (0.026, 0.045, 0.026), (0.0012, 0.0060, 0), 0.2)


def nose_round(head: Head) -> None:
    """A full, round tip."""
    low = -0.052 if head.sex == "female" else -0.055
    head.scale((0, -0.155, low), (0.034, 0.045, 0.026), (1.30, 1, 1.16), 0.35)
    head.move((0, -0.165, low), (0.026, 0.05, 0.020), (0, -0.0020, 0.0010), 0.2)


def full_lips(head: Head) -> None:
    lips(head, 1.50, 1.08, 0.0065)
    head.move((0, -0.14, head.mouth[0]), (0.050, 0.05, 0.036), (0, -0.0020, 0))


def high_cheeks(head: Head) -> None:
    """Wide, high cheekbones over leaner cheeks."""
    outline(head, (1.08, 1.045, 0.965, 0.95))
    head.move((0.072, -0.105, -0.028), (0.034, 0.05, 0.024), (0.0045, -0.0055, 0.001), 0.15)


def flat_face(head: Head) -> None:
    """Less relief between the middle of the face and its sides."""
    head.move((0.052, -0.13, -0.034), (0.040, 0.05, 0.030), (0, -0.0050, 0), 0.2)
    head.move((0, -0.150, 0.030), (0.060, 0.05, 0.030), (0, 0.0035, 0))
    nose(head, 1.0, -0.001, -0.0020)


def big_eyes(head: Head) -> None:
    at = head.eye + np.array((0, -head.ball * 0.8, 0))
    share = head.share(at, 0.055, 0.42)
    x = head.points[:, 0].copy()
    head.points[:, 2] += share * (head.points[:, 2] - at[2]) * 0.16
    head.points[:, 0] += np.sign(x) * share * (abs(x) - at[0]) * 0.05


def brow(head: Head) -> None:
    head.move((0.040, -0.14, 0.026), (0.05, 0.045, 0.018), (0, -0.006, -0.002), 0.2)
    head.move((0, -0.14, 0.024), (0.03, 0.04, 0.016), (0, -0.003, 0))


def cheeks(head: Head) -> None:
    head.move((0.058, -0.115, -0.052), (0.034, 0.045, 0.028), (0.003, -0.006, 0.001))
    outline(head, (1.02, 1.06, 1.04, 1.0))


CHANGES = {
    "face_older": older,
    "face_broad": broad,
    "face_slim": slim,
    "face_long": lambda head: outline(head, (0.97, 0.94, 0.935, 0.94), 0.013),
    "face_flat": flat_face,
    "face_brow": brow,
    "face_cheeks": cheeks,
    "face_chin": lambda head: outline(head, (1, 1, 1.03, 1.06), 0.010),
    "eyes_big": big_eyes,
    "eyes_fold": fold,
    "eyes_deep": deep,
    "eyes_almond": almond,
    "eyes_droop": lambda head: lids(head, 0.92, -0.18),
    "eyes_narrow": lambda head: lids(head, 0.80, 0.03),
    "nose_hooked": lambda head: nose(head, 0.95, 0.004, 0.004, 0.007),
    "nose_button": lambda head: nose(head, 0.92, -0.005, -0.002, -0.003, 0.003),
    "nose_wide": lambda head: nose(head, 1.32 if head.sex == "female" else 1.20, bridge=-0.001),
    "nose_arch": nose_arch,
    "nose_high": nose_high,
    "nose_low": nose_low,
    "nose_round": nose_round,
    "mouth_thin": lambda head: lips(head, 0.66, 1.0),
    "lips_full": full_lips,
    "cheeks_high": high_cheeks,
    "jaw_wide": lambda head: outline(head, (1.0, 1.05, 1.12, 1.14)),
    "jaw_slim": lambda head: outline(head, (1.0, 0.96, 0.89, 0.85), 0.004),
    "mouth_wide": lambda head: lips(head, 1.06, 1.14),
}


def changes_of(neutral: Head) -> dict:
    """{name: how far each point goes at full strength}."""
    out = {}
    for name, change in CHANGES.items():
        head = neutral.copy()
        change(head)
        out[name] = head.points - neutral.points
    return out
