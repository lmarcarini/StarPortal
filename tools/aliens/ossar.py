"""The Ossar: heavy, grey keepers of the Rings, with plates of bone grown over brow, cheek and chin.

Slits for a nose, small gold eyes in deep shadow. They dress for a rite, in bronze and gold: a warden
has a Ring behind the head, an envoy a mitre with chains, an acolyte a hood.
"""

import numpy as np
from cloth import band, drape, folds, smoothed, wrap
from figure import Figure, eyeballs, pair
from solid import Noise, ball, bell, both, carve, ease, hoop, limb, melt, onto, rough, slab

JOINTS = {
    "hips": (0, 1.02, -0.01),
    "spine": (0, 1.17, -0.02),
    "chest": (0, 1.34, -0.03),
    "neck": (0, 1.60, -0.01),
    "head": (0, 1.69, 0.02),
    "shoulder": (0.08, 1.54, -0.02),
    "arm": (0.265, 1.49, -0.02),
    "forearm": (0.395, 1.18, -0.02),
    "hand": (0.480, 0.88, 0.02),
    "fingers": (0.505, 0.785, 0.04),
    "leg": (0.115, 1.00, 0.0),
    "shin": (0.125, 0.54, 0.02),
    "foot": (0.130, 0.09, -0.02),
    "toes": (0.140, 0.025, 0.10),
}
EYE = np.array((0.041, 1.812, 0.112))
NOISE = Noise(37)
RING_AT = np.array((0, 1.820, -0.045))


def _skull():
    return melt(
        0.05,
        ball((0, 1.862, 0.018), (0.092, 0.105, 0.108)),
        ball((0, 1.770, 0.052), (0.070, 0.080, 0.070)),
        both(ball((0.050, 1.778, 0.066), (0.031, 0.024, 0.036))),
        ball((0, 1.708, 0.070), (0.048, 0.032, 0.046)),
        both(limb([(0.070, 1.765, 0.010), (0.040, 1.700, 0.072)], [0.018, 0.016])),
        limb([(0, 1.77, -0.01), (0, 1.60, -0.02)], [0.062, 0.076]),
    )


def head_form():
    x, y, z = EYE
    hollow_cheek = both(ball((0.066, 1.738, 0.088), (0.017, 0.024, 0.022)))
    sockets = both(ball((x + 0.002, y + 0.003, z + 0.022), (0.030, 0.021, 0.030)))
    lids = both(carve(0.003, ball(EYE, 0.0225), ball(EYE + (0.001, -0.002, 0.022), (0.0165, 0.0062, 0.024))))
    bridge = limb([(0, 1.828, 0.122), (0, 1.785, 0.127), (0, 1.768, 0.122)], [0.013, 0.012, 0.011])
    face = melt(0.02, _skull(), bridge)
    face = carve(0.014, face, hollow_cheek, sockets)
    nose = [limb([(s * 0.0065, 1.782, 0.150), (s * 0.0135, 1.758, 0.142)], [0.0036, 0.0050]) for s in (-1, 1)]
    turn = np.linspace(-0.62, 0.62, 13)
    lips = onto(_skull(), np.stack([np.sin(turn) * 0.4, np.full(13, 1.722), 0.03 + np.cos(turn) * 0.4], axis=1), np.stack([-np.sin(turn), 0 * turn, -np.cos(turn)], axis=1))
    ridge = limb(lips, [0.0135] * 13)
    lips = onto(melt(0.012, face, ridge), lips + (0, 0, 0.1), [(0, 0, -1.0)] * 13)
    mouth = limb(lips, [0.0036] * 13)
    teeth = [limb([lips[k] + (0, 0.0105, 0.004), lips[k] - (0, 0.0105, -0.004)], [0.0026, 0.0026]) for k in range(1, 12)]
    face = carve(0.004, melt(0.012, face, ridge), *nose, mouth, *teeth)
    lines = [both(limb([(0.022, 1.800 - 0.012 * k, 0.155), (0.050 + 0.006 * k, 1.786 - 0.016 * k, 0.140), (0.074, 1.782 - 0.02 * k, 0.11)], [0.0012, 0.0030, 0.0012])) for k in range(1)]
    whole = melt(0.006, carve(0.008, face, *lines), lids)
    return rough(whole, lambda p: 0.0016 * NOISE.rough(p, 0.03, 3))


def skin_tone(p, _mesh):
    """Dark hollows (blue); paler ridges (green)."""
    side = abs(p[:, 0:1]) * (1, 0, 0) + p * (0, 1, 1)
    hollow = 1 - ease(0.020, 0.046, np.linalg.norm((side - EYE) / (1.25, 0.9, 1.3), axis=1))
    line = bell(1.722, 0.004, p[:, 1]) * (abs(p[:, 0]) < 0.047) * (p[:, 2] > 0.06)
    nose = 1 - ease(0.004, 0.009, np.hypot(side[:, 0] - 0.010, (p[:, 1] - 1.770) / 2.6))
    dark = np.maximum(np.maximum(hollow * 0.9, line), nose * (p[:, 2] > 0.1))
    return ease(0.15, 0.5, NOISE.rough(p, 0.05, 2)) * 0.35, dark, 0 * dark


def plates(crest: int):
    """The bone on the skull: the brow's cap with one of three crests, the cheeks and the chin."""
    skull = _skull()
    grown = lambda p: skull(p) - 0.0085
    edge = lambda p: 1.840 - 0.10 * np.maximum(0, abs(p[:, 0]) - 0.060) + 0.25 * np.maximum(0, 0.06 - p[:, 2])
    cap = carve(0.010, grown, lambda p: p[:, 1] - edge(p), lambda p: p[:, 2] + 0.050 + 0.4 * (p[:, 1] - 1.95))
    visor = limb([(-0.088, 1.834, 0.058), (-0.050, 1.846, 0.118), (0, 1.841, 0.134), (0.050, 1.846, 0.118), (0.088, 1.834, 0.058)], [0.009, 0.0125, 0.012, 0.0125, 0.009])
    if crest == 0:  # ridges from front to back
        ridge = lambda p: 0.0075 * np.maximum(0, np.cos(p[:, 0] * 108)) ** 2 * ease(1.845, 1.90, p[:, 1])
    elif crest == 1:  # laid over one another
        ridge = lambda p: 0.0050 * ((p[:, 1] * 24 + 0.7 * np.cos(p[:, 0] * 14)) % 1.0) * ease(1.845, 1.87, p[:, 1])
    else:  # one high keel
        ridge = lambda p: 0.020 * bell(0, 0.015, p[:, 0]) * ease(1.85, 1.93, p[:, 1]) + 0.006 * bell(0.045, 0.010, abs(p[:, 0]))
    cap = rough(cap, ridge)
    cheek = both(carve(0.004, lambda p: np.maximum(skull(p) - 0.011, np.linalg.norm((p - (0.074, 1.772, 0.075)) / (1, 1, 1.6), axis=1) - 0.027), ball((0.090, 1.772, 0.135), 0.018)))
    chin = lambda p: np.maximum(skull(p) - 0.012, np.linalg.norm((p - (0, 1.693, 0.10)) / (1.5, 1, 2.2), axis=1) - 0.021)
    whole = melt(0.004, melt(0.008, cap, visor), cheek, chin)
    return rough(whole, lambda p: 0.0011 * NOISE.rough(p, 0.02, 2))


def bone_tone(p, _mesh):
    worn = ease(0.0, 0.5, NOISE.rough(p, 0.035, 3))
    return worn * 0.25, 0 * worn, 0 * worn


def collar():
    """Bronze rings stacked round the neck."""
    rings = [hoop((0, 1.560 + 0.030 * k, -0.010 + 0.006 * k), 0.122 - 0.011 * k, (0.020, 0.0165), (0, 1, 0.10)) for k in range(-1, 4)]
    return melt(0.006, *rings)


def collar_tone(p, _mesh):
    edge = sum(bell(1.575 + 0.030 * k, 0.0035, p[:, 1]) for k in range(-1, 3))
    return 0 * edge, 0.75 * edge, 0 * edge


def shoulder():
    """The left shoulder's shield: a dome of steps with studs round its rim."""
    axis = np.array((0.62, 0.50, 0.60))
    axis /= np.linalg.norm(axis)
    at = np.array((0.262, 1.505, 0.0)) + axis * 0.070
    side = np.cross(axis, (0, 1.0, 0))
    side /= np.linalg.norm(side)
    up = np.cross(side, axis)
    turn = np.stack([side, up, axis])

    def local(form):
        return lambda p: form((p - at) @ turn.T)

    dome = carve(0.003, ball((0, 0, -0.085), (0.150, 0.150, 0.165)), ball((0, 0, -0.092), (0.141, 0.141, 0.158)), lambda q: q[:, 2] + 0.045)

    def steps(q):
        far = np.hypot(q[:, 0], q[:, 1])
        return 0.0050 * ease(0.040, 0.036, far) + 0.0 * far + 0.0045 * band(0.058, 0.068, 0.002, far) + 0.0045 * band(0.086, 0.094, 0.002, far)

    studs = [ball((np.sin(a) * 0.112, np.cos(a) * 0.112, 0.0235), 0.0085) for a in np.arange(12) * np.pi / 6]
    rim = hoop((0, 0, -0.030), 0.139, (0.009, 0.010))
    boss = hoop((0, 0, 0.082), 0.020, 0.0052)
    lame = carve(0.003, ball((0.0, -0.075, -0.075), (0.128, 0.128, 0.140)), ball((0, -0.075, -0.082), (0.121, 0.121, 0.134)), lambda q: q[:, 2] + 0.040)
    return both(local(melt(0.003, rough(dome, steps), *studs, rim, boss, lame)))


def halo():
    """The Ring behind a warden's head."""
    ring = hoop(RING_AT, 0.215, (0.027, 0.014))
    groove = [hoop(RING_AT + (0, 0, 0.014), 0.215 + d, 0.0034) for d in (-0.013, 0.013)]
    studs = [ball(RING_AT + (np.sin(a) * 0.215, np.cos(a) * 0.215, 0.012), (0.0095, 0.0095, 0.008)) for a in np.arange(9) * np.pi / 4.5]
    inner = hoop(RING_AT + (0, 0, 0.004), 0.186, (0.0055, 0.010))
    stem = both(limb([(0.045, 1.56, -0.100), (0.070, 1.60, -0.075), (0.085, 1.632, -0.050)], [0.014, 0.011, 0.012]))
    return melt(0.004, carve(0.003, ring, *groove), *studs, inner, stem)


def halo_tone(p, _mesh):
    far = np.hypot(p[:, 0], p[:, 1] - RING_AT[1])
    turn = np.arctan2(p[:, 0], p[:, 1] - RING_AT[1]) * 4.5 / np.pi
    stud = (np.hypot((turn - np.round(turn)) * np.pi / 4.5 * 0.215, far - 0.215) < 0.011) * (p[:, 2] > RING_AT[2] + 0.011)
    return 0 * far, np.maximum(stud, 1 - ease(0.192, 0.194, far)) * (p[:, 1] > 1.61), 0 * far


def mitre():
    """An envoy's tall cap of bronze, with a gold Ring on its front."""

    def cap(p):
        high = np.clip((p[:, 1] - 1.862) / 0.215, 0, 1.2)
        wide = 0.114 * np.sqrt(np.maximum(1e-4, 1 - np.clip(high, 0, 1) ** 2.3)) + 0.004
        far = np.hypot(p[:, 0], (p[:, 2] - 0.018) / 1.10) - wide
        return np.maximum(far, np.maximum(1.858 - p[:, 1], p[:, 1] - 2.08)) * 0.75

    hollow = ball((0, 1.862, 0.018), (0.104, 0.115, 0.118))
    ribs = lambda p: 0.0042 * abs(np.cos(np.arctan2(p[:, 0], p[:, 2] - 0.018) * 6)) ** 6 * ease(1.90, 1.92, p[:, 1])
    rim = [hoop((0, h, 0.018), 0.1185, (0.0075, 0.007), (0, 1, 0), 1.0) for h in (1.866, 1.893)]
    rim = [lambda p, r=r: r((p - (0, 0, 0.018)) * (1, 1, 0.915) + (0, 0, 0.018)) for r in rim]
    front = onto(cap, [(0, 1.965, 0.5)], [(0, 0, -1)])[0]
    sign = hoop(front + (0, 0, 0.002), 0.026, 0.0062, (0, 0.42, 1))
    top = ball((0, 2.082, 0.018), (0.013, 0.018, 0.013))
    return melt(0.003, carve(0.002, rough(cap, ribs), hollow), *rim, sign, top)


def mitre_tone(p, _mesh):
    low = 1 - ease(1.900, 1.903, p[:, 1])
    sign = band(0.018, 0.034, 0.001, np.hypot(p[:, 0], p[:, 1] - 1.965)) * (p[:, 2] > 0.105)
    return 0 * low, np.maximum(low, np.maximum(sign, ease(2.066, 2.070, p[:, 1]))), 0 * low


def chains():
    parts = []
    for k, turn in enumerate((0.95, 1.22, 1.49, 1.76)):
        at = np.array((np.sin(turn) * 0.121, 1.862, 0.018 + np.cos(turn) * 0.132))
        for i in range(17 - 2 * (k % 2)):
            way = (1, 0, 0.3) if i % 2 else (0.3, 0, 1)
            parts.append(hoop(at - (0, 0.0092 * i + 0.004, 0), 0.0042, 0.0016, way, 0.72))
        parts.append(ball(at - (0, 0.0092 * (17 - 2 * (k % 2)) + 0.008, 0), (0.0055, 0.010, 0.0055)))
    return both(lambda p: np.min([part(p) for part in parts], axis=0))


def hood() -> dict:
    """An acolyte's hood: it stands out round the face and falls on the shoulders."""

    def field(u, v):
        turn = (u - 0.5) * 2  # from the right side over the crown to the left
        over = turn * 2.35
        front = 1 - v
        wide = 0.150 + 0.018 * np.sin(v * np.pi) - 0.018 * v**3
        x = np.sin(over) * wide * (1 + 0.55 * ease(1.5, 2.35, abs(over)))
        y = 1.835 + np.cos(over) * (0.178 - 0.030 * v**2) - 0.075 * ease(1.55, 2.35, abs(over)) * 1.6
        z = 0.128 * front - 0.150 * v + 0.030 * front * np.cos(over) - 0.05 * ease(1.4, 2.35, abs(over)) * front
        sag = 0.006 * np.sin(v * 13 + 5 * abs(turn)) * np.sin(np.pi * v)
        close = 1 - np.sqrt(np.maximum(0, 1 - ease(0.55, 1.0, v) ** 1.5))
        x, y = x * (1 - 1.03 * close), y - (y - 1.84 + 0.20 * ease(1.1, 2.35, abs(over))) * 0.97 * close
        return np.stack([x * (1 + sag * 4), y + sag, z - 0.035 * close], axis=1)

    return drape(field, 80, 150, 0.010)


def cape() -> dict:
    """The hood's lower part, which lies over the shoulders."""

    def field(u, v):
        turn = (0.06 + 0.88 * u) * 2 * np.pi
        knots = np.array([0, 0.25, 0.6, 1])
        ring, deep = smoothed(v, knots, [0.150, 0.215, 0.292, 0.325]), smoothed(v, knots, [0.120, 0.165, 0.200, 0.225])
        high = smoothed(v, knots, [1.690, 1.615, 1.500, 1.330])
        fold = np.sin(u * 2 * np.pi * 10 + 2 * np.sin(u * 8)) * 0.013 * v
        return np.stack([np.sin(turn) * (ring + fold), high, np.cos(turn) * (deep + fold) - 0.02], axis=1)

    return drape(field, 60, 220, 0.009)


def robe() -> dict:
    line = [(0, 1.585, -0.015), (0, 1.50, -0.02), (0, 1.36, -0.02), (0, 1.17, -0.005), (0, 1.03, 0), (0, 0.55, 0), (0, 0.035, -0.01)]

    def push(u, v, p):
        low = 1 - ease(0.10, 1.02, p[:, 1])
        return folds(u, 12, 51) * (0.004 + 0.030 * low) + folds(u, 29, 52, 1.0) * (0.003 + 0.005 * bell(1.06, 0.1, p[:, 1])) + 0.003 * NOISE(p, 0.09)

    return wrap(line, [0.115, 0.215, 0.262, 0.236, 0.232, 0.280, 0.350], [0.105, 0.150, 0.190, 0.178, 0.172, 0.215, 0.285], 170, 260, push)


def sleeve() -> dict:
    top, elbow, wrist = (np.array(JOINTS[n]) for n in ("arm", "forearm", "hand"))
    line = [top + (-0.08, 0.035, 0.01), top + (0.01, -0.03, 0), elbow, elbow * 0.12 + wrist * 0.88]

    def push(u, v, p):
        return folds(u, 6, 61) * (0.003 + 0.018 * v**2) + 0.007 * np.sin(v * 42 + 2 * np.sin(u * 6.28)) * bell(0.6, 0.16, v) + 0.003 * NOISE(p, 0.05)

    return wrap(line, [0.085, 0.092, 0.082, 0.125], [0.095, 0.100, 0.085, 0.130], 80, 90, push, level=False)


def stole(body: dict) -> dict:
    """The strip of bone-white cloth down the left of the front, written over."""
    from figure import landed

    def field(u, v):
        y = 1.538 - v * 1.01
        x = 0.030 + 0.075 * (1 - ease(0, 0.30, v)) + (u - 0.5) * (0.078 + 0.022 * v) + 0.022 * v
        points = landed(body, np.stack([x, y, np.full(len(x), 0.6)], axis=1), (0, 0, -1.0))
        table = points[:, 2].reshape(400, 57)
        for _ in range(12):  # it lies over the folds, not in them
            table = np.maximum(table, (np.roll(table, 1, 1) + np.roll(table, -1, 1)) / 2 * (np.arange(57) % 56 > 0) + table * (np.arange(57) % 56 == 0))
        points[:, 2] = table.max(axis=1).repeat(57) * 0.55 + table.ravel() * 0.45 + 0.010
        return points

    return drape(field, 400, 57, 0.006)


def stole_tone(p, mesh):
    """Marks like the Ring's glyphs (blue) and a gold border (alpha)."""
    u, v = (mesh["u"] - 0.5) * 0.09, mesh["v"] * 1.02
    row = np.floor(v / 0.066)
    y = (v / 0.066 - row - 0.5) * 0.066
    rng = np.random.default_rng(8)
    out = np.zeros(len(p))
    for k in range(16):
        here = row == k
        stem = (abs(u) < 0.0030) & (abs(y) < 0.021)
        at, side = rng.uniform(-0.014, 0.014), rng.choice((-1, 1))
        arm = (abs(y - at) < 0.0032) & (u * side > -0.003) & (u * side < 0.017)
        arm |= (abs(y + at * 0.8) < 0.0032) & (abs(u) < rng.uniform(0.006, 0.018))
        dot = np.hypot(u + side * 0.014, y - 0.013) < 0.0042
        out = np.where(here, stem | arm | dot, out)
    edge = np.maximum(ease(0.040, 0.0415, abs(u)), ease(0.985, 0.990, mesh["v"]))
    return 0 * out, out * 0.9, edge


def girdle():
    """Linked bronze plates round the hips, with a small Ring that hangs in front."""
    parts = []
    for a in np.arange(18) * np.pi / 9 + np.pi / 18:
        at = np.array((np.sin(a) * 0.246, 1.080, np.cos(a) * 0.187 - 0.002))
        facing = np.array((np.sin(a) / 0.246, 0, np.cos(a) / 0.187))
        facing /= np.linalg.norm(facing)
        turn = np.stack([np.cross((0, 1.0, 0), facing), (0, 1.0, 0), facing])
        parts.append(slab(at, (0.036, 0.027, 0.008), 0.005, turn))
        parts.append(ball(at + facing * 0.008, 0.009))
    ring = hoop((0, 0.985, 0.212), 0.040, (0.009, 0.007))
    hang = limb([(0, 1.060, 0.200), (0, 1.022, 0.210)], [0.006, 0.006])
    return melt(0.003, *parts, ring, hang)


def girdle_tone(p, _mesh):
    ring = band(0.030, 0.052, 0.002, np.hypot(p[:, 0], p[:, 1] - 0.985)) * (p[:, 2] > 0.19) * (p[:, 1] < 1.04)
    return 0 * ring, ring, 0 * ring


def hand_form():
    """The left forearm and hand, long-boned and dry."""
    elbow, wrist, knuckle = (np.array(JOINTS[n]) for n in ("forearm", "hand", "fingers"))
    way = (knuckle - wrist) / np.linalg.norm(knuckle - wrist)
    ahead, inward = np.array((0, 0, 1.0)), np.array((-1.0, 0, 0))
    parts = [limb([elbow, wrist, wrist + way * 0.03], [0.044, 0.030, 0.030]), slab(wrist * 0.45 + knuckle * 0.55, (0.015, 0.046, 0.042), 0.014)]
    fingers = []
    for across, long in ((0.036, 0.100), (0.012, 0.115), (-0.013, 0.108), (-0.036, 0.086)):
        foot = knuckle + ahead * across
        one = foot + (way + inward * 0.10) * long * 0.42
        two = one + (way + inward * 0.42) * long * 0.32
        tip = two + (way + inward * 0.75) * long * 0.26
        fingers.append(limb([foot, one, two, tip], [0.0135, 0.0110, 0.0100, 0.0070]))
        fingers += [ball(foot, 0.0165), ball(one, 0.0128), ball(two, 0.0112)]
    thumb = [wrist + way * 0.015 + ahead * 0.028, wrist + way * 0.060 + ahead * 0.062 + inward * 0.012, wrist + way * 0.100 + ahead * 0.070 + inward * 0.034]
    fingers.append(limb(thumb, [0.0185, 0.0135, 0.0085]))
    return rough(melt(0.010, *parts, *fingers), lambda p: 0.0012 * NOISE.rough(p, 0.02, 2))


def bracer():
    """A bronze cuff, and plates on the backs of the fingers' roots."""
    elbow, wrist, knuckle = (np.array(JOINTS[n]) for n in ("forearm", "hand", "fingers"))
    way = (wrist - elbow) / np.linalg.norm(wrist - elbow)
    cuff = [hoop(wrist - way * d, w, (0.007, 0.012), way) for d, w in ((0.012, 0.039), (0.034, 0.041), (0.056, 0.043))]
    plate = slab((wrist + knuckle) / 2 + (0.018, 0, 0), (0.005, 0.030, 0.030), 0.004)
    return melt(0.004, *cuff, plate)


def boot_form():
    x, y, z = JOINTS["foot"]
    shoe = melt(0.03, limb([(x, 0.40, 0.0), (x, 0.10, z), (x + 0.004, 0.055, z + 0.06)], [0.058, 0.048, 0.052]), limb([(x, 0.045, z - 0.03), (x + 0.012, 0.040, z + 0.13), (x + 0.018, 0.034, z + 0.205)], [0.042, 0.050, 0.030]))
    bands = [hoop((x + 0.010, 0.045, z + d), 0.050, (0.006, 0.010), (0.05, 0, 1)) for d in (0.10, 0.135, 0.168)]
    return melt(0.004, shoe, *bands)


def plain(p, _mesh):
    zero = np.zeros(len(p))
    return zero, zero, zero


def hem(low: float, high: float):
    return lambda p, m: (0 * p[:, 0], band(low, high, 0.004, m["v"]), 0 * p[:, 0])


def build() -> Figure:
    figure = Figure("ossar", JOINTS)
    neck, on_head, chest = figure.limbs("chest", "neck", "head", soft=0.04), figure.rigid("head"), figure.rigid("chest")
    box = (-0.13, 1.56, -0.12), (0.13, 2.00, 0.18)
    figure.solid("skin_head", head_form(), *box, 0.0022, (36000, 2300, 380), neck, skin_tone)
    figure.add("eyes", eyeballs(EYE, 0.0205, 0.0140), (4400, 200, 60), on_head, uv=lambda _p, mesh: mesh["corner"])
    for crest in range(3):
        figure.solid(f"bone_{crest}", plates(crest), (-0.13, 1.64, -0.13), (0.13, 2.02, 0.18), 0.0022, (16000, 900, 160), on_head, bone_tone, extra="bone_0" if crest > 0 else False)
    figure.solid("metal_collar", collar(), (-0.21, 1.46, -0.20), (0.21, 1.70, 0.18), 0.0030, (9000, 800, 160), chest, collar_tone)
    figure.add("cloth_robe", robe(), (24000, 2000, 460), figure.skirt(1.03, 0.60), hem(0.962, 0.975))
    figure.add("cloth_sleeves", pair(sleeve()), (12000, 900, 200), figure.limbs("chest", "arm", "forearm", soft=0.07), hem(0.90, 0.945))
    figure.add("stole", pair(stole(robe())), (22000, 900, 140), figure.skirt(1.03, 0.60), stole_tone)
    figure.solid("metal_girdle", girdle(), (-0.28, 0.92, -0.22), (0.28, 1.13, 0.24), 0.0032, (9000, 700, 150), figure.rigid("hips"), girdle_tone)
    arm = figure.limbs("arm", "forearm", "hand", "fingers", soft=0.025)
    low, high = (0.30, 0.62, -0.10), (0.56, 1.24, 0.15)
    figure.solid("skin_hands", [(hand_form(), False), (hand_form(), True)], low, high, 0.0026, (9000, 1100, 220), arm, plain)
    figure.solid("metal_bracers", [(bracer(), False), (bracer(), True)], low, high, 0.0028, (5000, 420, 80), arm, plain)
    figure.solid("metal_boots", both(boot_form()), (-0.22, 0, -0.12), (0.22, 0.44, 0.24), 0.0045, (4000, 600, 120), figure.limbs("shin", "foot", "toes", soft=0.03), plain)
    figure.solid("metal_shoulders", shoulder(), (-0.50, 1.28, -0.18), (0.50, 1.74, 0.24), 0.0034, (20000, 1300, 260), figure.limbs("chest", "shoulder", soft=0.05), plain, extra=True)
    figure.solid("metal_halo", halo(), (-0.26, 1.52, -0.13), (0.26, 2.08, 0.01), 0.0030, (14000, 1100, 220), chest, halo_tone, extra=True)
    figure.solid("metal_mitre", mitre(), (-0.14, 1.84, -0.13), (0.14, 2.12, 0.17), 0.0026, (14000, 900, 160), on_head, mitre_tone, extra=True)
    figure.solid("gold_chains", chains(), (-0.14, 1.66, -0.03), (0.14, 1.88, 0.14), 0.0011, (14000, 700, 60), on_head, extra=True)
    figure.add("cloth_hood", hood(), (12000, 900, 200), on_head, lambda p, m: (0 * p[:, 0], band(0.020, 0.045, 0.004, m["v"]), 0 * p[:, 0]), extra=True)
    figure.add("cloth_cape", cape(), (12000, 800, 160), chest, hem(0.93, 0.955), extra=True)
    return figure
