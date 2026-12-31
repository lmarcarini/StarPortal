"""The Ushen: tall, stooped tenders of dead worlds, with bark for skin.

The back rises behind the head, the skull splits into a crown of splinters, and a cloth covers the
mouth. Four long fingers and four toes. Some carry a lit oil lamp in the right hand.
"""

import numpy as np
from cloth import band, drape, folds, smoothed, wrap
from figure import Figure, eyeballs, pair
from solid import Noise, ball, bell, bent, both, carve, ease, limb, melt, rough

JOINTS = {
    "hips": (0, 1.02, -0.06),
    "spine": (0, 1.22, -0.10),
    "chest": (0, 1.42, -0.15),
    "neck": (0, 1.72, -0.02),
    "head": (0, 1.78, 0.10),
    "shoulder": (0.05, 1.68, -0.12),
    "arm": (0.215, 1.62, -0.10),
    "forearm": (0.385, 1.23, -0.09),
    "hand": (0.50, 0.87, -0.03),
    "fingers": (0.535, 0.765, -0.01),
    "leg": (0.10, 1.00, -0.05),
    "shin": (0.115, 0.54, 0.0),
    "foot": (0.12, 0.09, -0.04),
    "toes": (0.13, 0.025, 0.09),
}
EYE = np.array((0.051, 1.895, 0.196))
MIDDLE = np.array((0, 1.88, 0.125))  # of the head
NOISE = Noise(11)


def grain(p: np.ndarray, turn: np.ndarray = None) -> np.ndarray:
    """The bark's ridges and furrows, running up and down: about -1 to 1."""
    bends = NOISE(p, (0.06, 0.12, 0.06)) * 0.012
    q = p + np.stack([bends, 0 * bends, bends], axis=1)
    furrows = 1 - 2.2 * abs(NOISE(q, (0.017, 0.13, 0.017)))
    fine = NOISE(q, (0.007, 0.05, 0.007))
    return 0.8 * furrows + 0.35 * fine


def _splinters(tall: float, seed: int):
    """The crown: the skull's bark, broken off in long splinters round its rim."""
    rng = np.random.default_rng(seed)
    out = []
    for ring, count, rise in ((0.073, 17, 1.0), (0.050, 11, 0.8), (0.022, 5, 0.62)):
        for k in range(count):
            turn = 2 * np.pi * (k + rng.uniform(-0.3, 0.3)) / count
            way = np.array((np.sin(turn), 0, np.cos(turn) * 1.12))
            high = tall * rise * rng.uniform(0.35, 1.0) * (1 + 0.35 * (np.cos(turn) < -0.2))
            foot = MIDDLE + way * ring + (0, 0.085, 0)
            tip = foot + way * rng.uniform(-0.004, 0.018) + (rng.uniform(-0.01, 0.01), 0.03 + high, 0)
            wide = rng.uniform(0.009, 0.015)
            middle = (foot + tip) / 2 + way * rng.uniform(0, 0.006)
            out.append(limb([foot, middle, tip], [wide * 1.25, wide * 0.85, 0.0025]))
    return melt(0.010, *out)


def head_form(tall: float, seed: int):
    x, y, z = MIDDLE
    skull = melt(
        0.05,
        ball((0, y + 0.03, z - 0.005), (0.079, 0.105, 0.092)),
        ball((0, y - 0.060, z + 0.004), (0.062, 0.080, 0.072)),
        both(ball((0.050, y - 0.035, z + 0.040), (0.026, 0.036, 0.030))),
        limb([(0, y - 0.09, z - 0.01), (0, 1.74, 0.02), (0, 1.60, -0.10)], [0.050, 0.052, 0.07]),
    )
    brow = both(limb([(0.012, y + 0.030, z + 0.086), (0.052, y + 0.050, z + 0.080), (0.082, y + 0.030, z + 0.040)], [0.012, 0.017, 0.010]))
    ridge = limb([(0, y + 0.06, z + 0.080), (0, y + 0.005, z + 0.093), (0, y - 0.055, z + 0.087)], [0.007, 0.010, 0.007])
    sockets = both(ball(EYE + (0.002, -0.002, 0.012), (0.031, 0.026, 0.026)))
    lids = both(carve(0.004, ball(EYE - (0, 0, 0.001), 0.0320), ball(EYE + (0.002, -0.0075, 0.034), (0.034, 0.0175, 0.034), 6)))
    face = carve(0.016, melt(0.014, melt(0.022, skull, brow, ridge), _splinters(tall, seed)), sockets)
    whole = melt(0.006, face, lids)

    def bark(p):
        near_eye = np.linalg.norm((abs(p[:, 0:1]) * (1, 0, 0) + p * (0, 1, 1) - EYE) / (1.2, 1, 1), axis=1)
        calm = ease(0.022, 0.05, near_eye) * 0.85 + 0.15
        return grain(p) * 0.0035 * calm

    return rough(whole, bark)


def bark_tone(p, _mesh):
    """Lichen (green), dark furrows (blue); alpha is not used."""
    patches = NOISE.rough(p, 0.075, 3) + 0.5 * NOISE(p, 0.012)
    high = ease(1.80, 2.0, p[:, 1])
    lichen = ease(0.20, 0.42, patches + 0.16 * high)
    folded = abs(p[:, 0:1]) * (1, 0, 0) + p * (0, 1, 1)
    hollow = 1 - ease(0.026, 0.056, np.linalg.norm((folded - EYE) / (1.15, 1, 1.3), axis=1))
    dark = np.maximum(ease(0.15, -0.75, -grain(p) * -1) * 0.55, 0.75 * hollow)
    return lichen * (1 - hollow), dark, 0 * dark


def hand_form(holds: bool):
    """The left forearm and hand; one that `holds` a bowl has its fingers curled up round it."""
    elbow, wrist, knuckle = (np.array(JOINTS[n]) for n in ("forearm", "hand", "fingers"))
    way = (knuckle - wrist) / np.linalg.norm(knuckle - wrist)
    ahead = np.array((0, 0, 1.0))
    parts = [
        limb([elbow, elbow * 0.45 + wrist * 0.55, wrist, knuckle], [0.036, 0.030, 0.022, 0.026]),
        limb([wrist, knuckle + ahead * 0.030], [0.018, 0.015]),
        limb([wrist, knuckle - ahead * 0.030], [0.018, 0.015]),
    ]
    inward = np.array((-1.0, 0.1, 0))
    fingers = []
    for k, (across, long) in enumerate(((0.034, 0.155), (0.002, 0.180), (-0.031, 0.160))):
        foot = knuckle + ahead * across
        curl = (0.12, 0.42) if holds else (0.10, 0.34)
        one = foot + (way + inward * curl[0] + ahead * across * 1.2) * long * 0.36
        two = one + (way + inward * curl[1]) * long * 0.30
        tip = two + (way * (0.55 if holds else 0.9) + inward * (curl[1] + (0.65 if holds else 0.35))) * long * 0.30
        fingers.append(limb([foot, one, two, tip], [0.0145, 0.0125, 0.0105, 0.0055], 0.004))
        fingers += [ball(place, wide) for place, wide in ((one, 0.0150), (two, 0.0125))]
    thumb = [wrist + way * 0.03 + ahead * 0.02, wrist + way * 0.075 + ahead * 0.060 - (0.018, 0, 0)]
    thumb.append(thumb[1] + way * 0.055 + ahead * 0.018 + inward * (0.045 if holds else 0.020))
    fingers.append(limb(thumb, [0.017, 0.0135, 0.0060]))
    whole = melt(0.012, *parts, *fingers)
    return rough(whole, lambda p: grain(p) * 0.0026)


def foot_form():
    x, y, z = JOINTS["foot"]
    parts = [limb([(x, 0.42, 0.0), (x, y + 0.02, z), (x + 0.004, 0.045, z + 0.06)], [0.040, 0.032, 0.036])]
    for k, across in enumerate((-0.042, -0.014, 0.015, 0.044)):
        start = (x + across * 0.4, 0.045, z + 0.055)
        parts.append(limb([start, (x + across, 0.032, z + 0.135), (x + across * 1.35, 0.014, z + 0.215 - 0.02 * abs(k - 1.4))], [0.022, 0.017, 0.008]))
    parts.append(limb([(x, 0.05, z), (x, 0.025, z - 0.055)], [0.032, 0.018]))
    return rough(melt(0.018, *parts), lambda p: grain(p) * 0.003)


def robe() -> dict:
    """From the shoulders over the bent back to the ankles, gathered by a cord."""
    line = [(0, 1.735, -0.055), (0, 1.60, -0.115), (0, 1.42, -0.125), (0, 1.20, -0.085), (0, 1.03, -0.055), (0, 0.55, -0.03), (0, 0.075, -0.03)]

    def push(u, v, p):
        low = 1 - ease(0.10, 1.05, p[:, 1])
        waist = bell(1.12, 0.10, p[:, 1])
        deep = 0.007 + 0.034 * low
        big = folds(u + 0.012 * np.sin(5 * v), 11, 5) * deep
        small = folds(u, 27, 8, 1.0) * (0.004 + 0.006 * waist)
        cord = -0.012 * bell(1.115, 0.018, p[:, 1]) + 0.010 * bell(1.165, 0.03, p[:, 1])
        return big + small + cord + 0.004 * NOISE(p, 0.09)

    sheet = wrap(line, [0.075, 0.225, 0.235, 0.205, 0.205, 0.262, 0.325], [0.07, 0.165, 0.180, 0.155, 0.150, 0.205, 0.265], 170, 260, push)
    hem = sheet["v"] > 0.93
    sheet["points"][hem, 1] += 0.012 * NOISE(sheet["points"][hem] * (1, 0, 1), 0.05)
    return sheet


def mantle() -> dict:
    """The heavy cloth over the hump: it rises behind the head and opens at the front."""

    def field(u, v):
        turn = (0.115 + 0.77 * u) * 2 * np.pi - np.pi  # from the left front round the back
        side, back = np.sin(turn), np.cos(turn)
        knots = np.array([0, 0.12, 0.35, 0.65, 1])
        ring = smoothed(v, knots, [0.085, 0.130, 0.215, 0.278, 0.315])
        deep = smoothed(v, knots, [0.080, 0.105, 0.150, 0.200, 0.235])
        rise = 0.155 * ease(-0.55, 0.9, back)
        high = smoothed(v, knots, [1.800, 1.825, 1.765, 1.585, 1.320]) + rise * (1 - 0.65 * v)
        long = 0.16 * ease(0.1, 1.0, back) * v
        fold = np.sin(u * 2 * np.pi * 9 + 2.2 * np.sin(u * 9)) * (0.003 + 0.018 * v**1.3)
        fold += np.sin(u * 2 * np.pi * 21 + 3 * np.sin(u * 7)) * 0.0035 * v
        x = side * (ring + fold)
        z = -back * (deep + fold) - 0.110 - 0.055 * ease(0, 1, back) * bell(0.45, 0.45, v)
        return np.stack([x, high - long, z], axis=1)

    return drape(field, 90, 260, 0.009)


def sleeve() -> dict:
    """The left sleeve, wide at the wrist."""
    top, elbow, wrist = (np.array(JOINTS[n]) for n in ("arm", "forearm", "hand"))
    line = [top + (-0.05, 0.02, 0.01), top + (0.03, -0.06, 0), elbow, elbow * 0.35 + wrist * 0.65 + (0.01, 0, 0)]

    def push(u, v, p):
        elbow_folds = 0.007 * np.sin(v * 46 + 3 * np.sin(u * 6.28)) * bell(0.60, 0.16, v)
        return folds(u, 6, 21) * (0.002 + 0.016 * v**2) + elbow_folds + 0.004 * NOISE(p, 0.05)

    return wrap(line, [0.080, 0.080, 0.068, 0.092], [0.085, 0.083, 0.070, 0.098], 80, 90, push, level=False)


def veil() -> dict:
    """The cloth over the mouth and neck."""
    line = [(0, 1.860, 0.134), (0, 1.80, 0.132), (0, 1.73, 0.085), (0, 1.665, 0.035)]

    def push(u, v, p):
        front = 0.5 - 0.5 * np.cos(u * 2 * np.pi)
        sag = np.sin(v * 15 + 2.4 * np.cos(u * 2 * np.pi) + 1.2 * np.sin(u * 4 * np.pi)) * 0.0075 * ease(0.08, 0.35, v)
        rolled = 0.004 * bell(0.02, 0.03, v)
        return sag + rolled + 0.006 * front * bell(0.25, 0.2, v) + 0.0025 * folds(u, 8, 3) * v

    out = wrap(line, [0.087, 0.088, 0.092, 0.125], [0.103, 0.100, 0.098, 0.120], 90, 200, push, under=0)
    p = out["points"]
    back = 1 - ease(-0.05, 0.12, p[:, 2] - 0.05)
    p[:, 1] += 0.020 * back * (1 - out["v"])  # tied a little higher behind
    return out


def kerchief() -> dict:
    """The veil's lower end: it lies on the breast and comes to a point."""

    def field(u, v):
        across = (u - 0.5) * 2
        drop = 0.085 + 0.205 * (1 - abs(across) ** 1.25)
        wide = 0.118 + 0.040 * ease(0, 0.4, v)
        turn = across * 1.32
        x = np.sin(turn) * wide * (1 + 0.16 * v) * (1 - 0.35 * v * abs(across))
        y = 1.735 - 0.03 * across**2 - v * drop
        z = -0.055 + np.cos(turn) * (0.128 + 0.049 * ease(0, 0.4, v)) + 0.030 * (1 - v) * np.cos(turn)
        sag = np.sin(v * 16 - 5 * (1 - across**2) + 0.8 * np.sin(across * 5)) * 0.0085 * (1 - 0.5 * v)
        return np.stack([x, y, z + sag], axis=1)

    return drape(field, 70, 120, 0.006)


def cord() -> dict:
    turn = np.linspace(0, 2 * np.pi, 61)[:-1]
    ring = np.stack([np.sin(turn) * 0.216, 1.112 + 0.012 * np.cos(turn), -0.072 + np.cos(turn) * 0.166], axis=1)
    parts = [ring, bent([(0.045, 1.10, 0.10), (0.05, 1.00, 0.125), (0.046, 0.90, 0.137)], 12)]
    return parts


def lamp(figure: Figure) -> None:
    """A small clay bowl with a flame, on the right hand's palm: its own up is the palm's way."""
    wrist, knuckle = (np.array(JOINTS[n]) * (-1, 1, 1) for n in ("hand", "fingers"))
    ahead = (knuckle - wrist) / np.linalg.norm(knuckle - wrist)
    up = np.array(PALM) - ahead * (ahead @ np.array(PALM))
    up /= np.linalg.norm(up)
    axes = np.stack([np.cross(up, ahead), up, ahead])
    at = knuckle + ahead * 0.030 + up * 0.052

    def held(form):
        return lambda p: form((p - at) @ axes.T)

    bowl = carve(0.004, ball((0, 0, 0), (0.054, 0.030, 0.054)), ball((0, 0.022, 0), (0.046, 0.029, 0.046)), lambda q: 0.014 - q[:, 1])
    spout = carve(0.003, limb([(0, 0.004, 0.036), (0, 0.013, 0.074)], [0.015, 0.010]), limb([(0, 0.020, 0.02), (0, 0.024, 0.08)], [0.009, 0.006]))
    figure.solid("clay_lamp", held(melt(0.010, bowl, spout)), at - 0.10, at + 0.10, 0.0022, (2600, 260, 60), figure.rigid("hand.R"), extra=True)
    foot = np.array((0, 0.018, 0.068))
    flame = melt(0.010, ball(foot + (0, 0.016, 0), (0.0115, 0.018, 0.0115)), limb([foot + (0, 0.020, 0), foot + (0.002, 0.048, 0), foot + (-0.001, 0.070, 0)], [0.0085, 0.0052, 0.0008]))

    def tip(p, _mesh):
        high = ((p - at) @ axes.T)[:, 1]
        return 1 - ease(foot[1] + 0.012, foot[1] + 0.05, high), 0 * high, 0 * high

    figure.solid("glow_flame", held(flame), at - 0.13, at + 0.13, 0.0016, (700, 80, 24), figure.rigid("hand.R"), tip, extra=True)


# The way the right hand's palm looks at rest.
PALM = (1.0, 0.0, 0.0)


def plain(p, _mesh):
    zero = np.zeros(len(p))
    return zero, zero, zero


def trimmed(low: float):
    """A stitched border (green) from `low` of its length on."""

    def tone(p, mesh):
        v, u = mesh["v"], mesh["u"]
        edge = band(low, low + 0.035, 0.006, v) + band(low + 0.055, low + 0.068, 0.004, v)
        return edge, 0 * u, 0 * u

    return tone


def build() -> Figure:
    figure = Figure("ushen", JOINTS)
    neck = figure.limbs("chest", "neck", "head", soft=0.05)
    for index, (name, tall) in enumerate((("low", 0.045), ("mid", 0.075), ("high", 0.125))):
        figure.solid(f"skin_head_{name}", head_form(tall, 4 + index), (-0.13, 1.60, -0.05), (0.13, 2.27, 0.27), 0.0026, (34000, 2600, 420), neck, bark_tone, extra="skin_head_mid" if index != 1 else False)
    balls = eyeballs(EYE, 0.0285, 0.0195)
    figure.add("eyes", balls, (4400, 260, 60), figure.rigid("head"), uv=lambda _p, mesh: mesh["corner"])
    arm = figure.limbs("arm", "forearm", "hand", "fingers", soft=0.03)
    low, high = (0.30, 0.52, -0.17), (0.60, 1.30, 0.13)
    for name, holds in (("hands", False), ("hand_lamp", True)):
        forms = [(hand_form(False), False), (hand_form(holds), True)]
        figure.solid(f"skin_{name}", forms, low, high, 0.0026, (9000, 1100, 220), arm, bark_tone, extra="skin_hands" if holds else False)
    figure.solid("skin_feet", both(foot_form()), (-0.24, 0, -0.16), (0.24, 0.46, 0.24), 0.004, (4000, 700, 160), figure.limbs("shin", "foot", "toes", soft=0.03), bark_tone)
    figure.add("cloth_robe", robe(), (22000, 2000, 460), figure.skirt(1.05, 0.60), plain)
    figure.add("cloth_mantle", mantle(), (16000, 1300, 260), figure.limbs("spine", "chest"), lambda p, m: (0 * p[:, 0], 0.8 * band(0.93, 0.955, 0.006, m["v"]), 0 * p[:, 0]))
    figure.add("cloth_sleeves", pair(sleeve()), (12000, 900, 200), figure.limbs("chest", "arm", "forearm", soft=0.07), lambda p, m: (0 * p[:, 0], 0.8 * band(0.92, 0.95, 0.008, m["v"]), 0 * p[:, 0]))
    figure.add("veil_wrap", veil(), (14000, 700, 160), neck, trimmed(0.045))
    figure.add("veil_kerchief", kerchief(), (9000, 500, 100), figure.rigid("chest"), trimmed(0.90))
    ring, hanging = cord()
    ropes = melt(0.004, limb(list(ring) + [ring[0]], [0.0095] * (len(ring) + 1)), limb(list(hanging), [0.0085] * len(hanging)), limb([hanging[0] + (0.02, 0, 0), hanging[5] + (0.032, 0.03, 0.0), hanging[9] + (0.036, 0.035, 0)], [0.0085] * 3), ball(hanging[0] + (0.008, 0, 0.006), 0.019), ball(hanging[-1], (0.013, 0.02, 0.013)), ball(hanging[9] + (0.036, 0.03, 0), (0.013, 0.02, 0.013)))
    figure.solid("cord", ropes, (-0.25, 0.85, -0.27), (0.25, 1.17, 0.18), 0.004, (4000, 380, 80), figure.skirt(1.02, 0.45), plain)
    lamp(figure)
    return figure

