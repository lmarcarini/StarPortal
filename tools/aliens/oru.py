"""The Oru: low, broad traders of rivers and seas, with smooth wet skin and no neck to speak of.

Dark above and pale at the throat, small eyes far apart under heavy lids, a mouth from cheek to
cheek and a fin at each side of the head. They wear what they trade: a patched coat, beads, rings.
"""

import numpy as np
from cloth import band, drape, folds, wrap
from figure import Figure, eyeballs, landed, pair
from solid import Noise, ball, bell, bent, both, carve, ease, hoop, limb, melt, onto, rough, slab

JOINTS = {
    "hips": (0, 0.62, -0.01),
    "spine": (0, 0.76, -0.02),
    "chest": (0, 0.92, -0.02),
    "neck": (0, 1.09, 0.01),
    "head": (0, 1.15, 0.03),
    "shoulder": (0.09, 1.05, -0.01),
    "arm": (0.285, 1.00, -0.01),
    "forearm": (0.425, 0.76, -0.01),
    "hand": (0.505, 0.535, 0.04),
    "fingers": (0.530, 0.455, 0.06),
    "leg": (0.135, 0.58, 0.0),
    "shin": (0.155, 0.33, 0.02),
    "foot": (0.165, 0.08, -0.02),
    "toes": (0.180, 0.025, 0.09),
}
EYE = np.array((0.128, 1.335, 0.158))
MOUTH = 1.225
NOISE = Noise(23)


def _bare_head():
    whole = melt(
        0.09,
        ball((0, 1.335, 0.015), (0.172, 0.128, 0.165)),
        ball((0, 1.235, 0.040), (0.215, 0.105, 0.182)),
        both(ball((0.120, 1.225, 0.050), (0.098, 0.085, 0.125))),
    )
    throat = ball((0, 1.120, 0.060), (0.190, 0.095, 0.150))
    return melt(0.05, whole, throat)


def _lip(across: np.ndarray, low: float = 0.0, form=None) -> np.ndarray:
    """Places on the line of the mouth, `across` from -1 to 1, or `low` metres under it."""
    side = np.sin(across * 1.42)
    height = MOUTH + 0.012 * np.cos(across * np.pi) - 0.034 * abs(across) ** 5 - low
    starts = np.stack([side * 0.5, height, 0.045 + np.cos(across * 1.42) * 0.5], axis=1)
    return onto(form or _bare_head(), starts, starts * (-1, 0, -1) + (0, 0, 0.045))


def head_form():
    bulge = both(ball(EYE - (0.004, -0.004, 0.024), (0.054, 0.048, 0.050)))
    pouch = both(limb(_lip(np.array((0.66, 0.50, 0.34)), -0.066) + (0, 0, 0.0), [0.008, 0.015, 0.006]))
    nose = both(ball(_lip(np.array((0.115, 0.2)), -0.060)[0], (0.017, 0.011, 0.012)))
    over = bent([EYE + (-0.050, 0.030, 0.018), EYE + (-0.004, 0.037, 0.012), EYE + (0.036, 0.018, -0.028)], 14)
    brow = both(limb(over, 0.006 + 0.007 * np.sin(np.linspace(0.3, 2.9, 14))))
    turn = np.linspace(-0.93, 0.93, 41)
    upper = limb(_lip(turn, -0.017), np.interp(abs(turn), [0, 0.8, 1], [0.013, 0.014, 0.005]))
    lower = limb(_lip(turn, 0.022), np.interp(abs(turn), [0, 0.8, 1], [0.019, 0.016, 0.005]))
    corner = both(ball(_lip(np.array((0.985, 0.985)), 0.010)[0], (0.022, 0.034, 0.026)))
    face = melt(0.030, _bare_head(), bulge, pouch, nose, brow, upper, lower, corner)
    slit = limb(_lip(turn, 0, face), np.interp(abs(turn), [0, 0.9, 1], [0.0065, 0.0055, 0.003]))
    nostril = both(ball(_lip(np.array((0.105, 0.2)), -0.056, face)[0] + (0, 0, 0.002), (0.0075, 0.0045, 0.010), 20))
    chin = [limb(_lip(np.linspace(-w, w, 17), d, face), [0.0035] * 17) for w, d in ((0.62, 0.062), (0.54, 0.088), (0.44, 0.112))]
    crease = both(limb(_lip(np.array((0.80, 0.70, 0.52, 0.34)), -0.092, face), [0.002, 0.004, 0.0035, 0.002]))
    face = carve(0.010, face, slit, *chin, crease)
    face = carve(0.006, face, nostril)
    sockets = both(ball(EYE + (0.003, -0.002, 0.012), (0.034, 0.024, 0.032)))
    lids = both(carve(0.004, ball(EYE - (0, 0, 0.002), 0.0385), ball(EYE + (0.004, -0.013, 0.040), (0.046, 0.0165, 0.040))))
    whole = melt(0.010, carve(0.012, face, sockets), lids)
    return rough(whole, lambda p: 0.0032 * NOISE.rough(p, 0.05, 3) + 0.0011 * NOISE(p, 0.011))


def skin_tone(p, _mesh):
    """The pale throat (green), blotches (blue) and stripes (alpha)."""
    side = np.clip(abs(p[:, 0]) / 0.2, 0, 1.2)
    edge = MOUTH - 0.010 - 0.030 * side**4 + 0.012 * NOISE(p, 0.035)
    pale = 1 - ease(-0.010, 0.012, p[:, 1] - edge)
    pale *= ease(-0.10, 0.03, p[:, 2])
    blotch = ease(0.10, 0.28, NOISE.rough(p, 0.085, 3)) * (1 - pale)
    ring = np.sin(p[:, 0] * 52 + 1.4 * NOISE(p, 0.10))
    stripes = ease(0.45, 0.75, abs(ring)) * ease(1.27, 1.33, p[:, 1]) * (1 - pale)
    return pale, blotch * 0.85, stripes * 0.8


def limb_tone(p, _mesh):
    dark = ease(0.10, 0.28, NOISE.rough(p, 0.085, 3))
    return 0 * dark, dark * 0.85, 0 * dark


def fin(long: float) -> dict:
    """The left fin: a fan of six rays with a ruffled skin between them."""
    root = np.array((0.198, 1.262, 0.005))

    def field(u, v):
        turn = -0.85 + 2.15 * u
        ray = u * 5
        tip = 2 * abs(ray - np.round(ray))
        reach = long * (0.78 + 0.32 * np.sin(np.pi * (0.12 + 0.80 * u))) * (1 - 0.22 * tip**2)
        out = 0.010 + v * reach
        wave = 0.012 * np.cos(ray * 2 * np.pi) * v - 0.050 * v**1.6 + 0.010 * np.sin(u * 7) * v
        return root + np.stack([np.cos(turn) * out, np.sin(turn) * out, wave], axis=1)

    return drape(field, 26, 121, 0.004)


def fin_tone(p, mesh):
    ray = mesh["u"] * 5
    bone = 1 - ease(0.10, 0.24, 2 * abs(ray - np.round(ray)))
    return bone * (1 - 0.6 * mesh["v"]), ease(0.72, 1.0, mesh["v"]) * 0.7, 0 * bone


def fin_rings(long: float, index: int):
    """The gold ring at place `index` along the fin's edge."""
    turn = (-0.42, 0.22, 0.86)[index]
    at = np.array((0.198, 1.262, 0.005)) + np.array((np.cos(turn), np.sin(turn), 0)) * long * 0.68 - (0, 0, 0.022)
    return both(hoop(at, 0.0135, 0.0034, (0.25, 0.1, 1)))


def whiskers():
    out = []
    for across, long in ((0.60, 0.135),):
        start = _lip(np.array((across, across)), -0.020)[0]
        line = bent([start, start + (0.010, -0.02, 0.026), start + (0.018, -0.35 * long - 0.02, 0.032), start + (0.030, -long, 0.012)], 14)
        out.append(both(limb(line, np.linspace(0.0100, 0.0028, 14))))
    return melt(0.004, *out)


def hand_form():
    """The left forearm and its broad, webbed hand."""
    elbow, wrist, knuckle = (np.array(JOINTS[n]) for n in ("forearm", "hand", "fingers"))
    way = (knuckle - wrist) / np.linalg.norm(knuckle - wrist)
    ahead, inward = np.array((0, 0, 1.0)), np.array((-1.0, 0, 0))
    parts = [limb([elbow, wrist, knuckle], [0.060, 0.042, 0.040]), ball(knuckle - way * 0.02, (0.030, 0.052, 0.054))]
    for across, long in ((0.040, 0.105), (0.0, 0.120), (-0.040, 0.100)):
        foot = knuckle + ahead * across
        middle = foot + way * long * 0.5 + ahead * across * 0.35 + inward * 0.006
        tip = foot + way * long + ahead * across * 0.55 + inward * 0.030
        parts.append(limb([foot, middle, tip], [0.021, 0.018, 0.013]))
        parts.append(ball(tip, 0.017))
    web = slab(knuckle + way * 0.035 + inward * 0.004, (0.0035, 0.040, 0.050), 0.003)
    thumb = [wrist + way * 0.02 + ahead * 0.03, wrist + way * 0.06 + ahead * 0.082 + inward * 0.012, wrist + way * 0.10 + ahead * 0.098 + inward * 0.034]
    parts += [limb(thumb, [0.026, 0.019, 0.013]), ball(thumb[-1], 0.0165), web]
    return melt(0.020, *parts)


def foot_form():
    x, y, z = JOINTS["foot"]
    parts = [limb([(0.150, 0.45, 0.0), (x, 0.12, z), (x + 0.006, 0.060, z + 0.05)], [0.082, 0.062, 0.058])]
    for across, long in ((-0.072, 0.175), (0.0, 0.205), (0.072, 0.180)):
        tip = (x + 0.02 + across, 0.022, z + long)
        parts += [limb([(x + across * 0.3, 0.050, z + 0.05), tip], [0.036, 0.017]), ball(tip, 0.021)]
    parts.append(slab((x + 0.012, 0.018, z + 0.110), (0.062, 0.010, 0.055), 0.008))
    return melt(0.030, *parts)


def coat() -> dict:
    """From under the chin over the belly to the knees, held by a sash."""
    line = [(0, 1.165, 0.005), (0, 1.10, -0.01), (0, 0.98, -0.02), (0, 0.80, -0.01), (0, 0.64, 0), (0, 0.44, 0), (0, 0.235, 0)]

    def push(u, v, p):
        low = 1 - ease(0.20, 0.66, p[:, 1])
        crest = folds(u, 13, 31) * (0.004 + 0.026 * low) + folds(u, 31, 32, 1.0) * (0.003 + 0.005 * bell(0.66, 0.08, p[:, 1]))
        edge = 0.010 * band(0.482, 0.530, 0.005, u)
        return crest + edge - 0.016 * bell(0.645, 0.035, p[:, 1]) + 0.004 * NOISE(p, 0.08)

    return wrap(line, [0.165, 0.225, 0.300, 0.335, 0.325, 0.350, 0.385], [0.150, 0.190, 0.232, 0.285, 0.270, 0.285, 0.315], 200, 380, push)


# Where the sewn-on patches are: the middle and half-size in u and height, and which cloth.
PATCHES = ((0.375, 0.955, 0.024, 0.040, 1), (0.640, 0.900, 0.022, 0.045, 0), (0.585, 0.430, 0.026, 0.055, 1), (0.330, 0.500, 0.028, 0.045, 0), (0.10, 0.80, 0.030, 0.060, 1), (0.90, 0.46, 0.034, 0.055, 0), (0.70, 0.34, 0.018, 0.036, 1))


def coat_tone(p, mesh):
    u, y = mesh["u"], p[:, 1]
    sewn, stitch = np.zeros((2, len(p))), np.zeros(len(p))
    for at, high, wide, tall, which in PATCHES:
        out = np.maximum(abs(u - at) / wide, abs(y - high) / tall)
        sewn[which] = np.maximum(sewn[which], 1 - ease(0.96, 1.04, out))
        dash = np.sin((u - at) * 420 + (y - high) * 330) > -0.1
        stitch = np.maximum(stitch, band(0.99, 1.13, 0.03, out) * dash)
    hem = band(0.955, 0.985, 0.008, mesh["v"])
    return sewn[0], np.maximum(sewn[1], hem), np.maximum(stitch, 0.7 * band(0.4775, 0.4815, 0.0012, u) * (y < 1.12))


def sleeve() -> dict:
    top, elbow, wrist = (np.array(JOINTS[n]) for n in ("arm", "forearm", "hand"))
    line = [top + (-0.10, 0.045, 0), top + (0.0, 0.0, 0), elbow, elbow * 0.3 + wrist * 0.7]

    def push(u, v, p):
        crumple = 0.010 * np.sin(v * 40 + 2.5 * np.sin(u * 6.28)) * bell(0.62, 0.2, v)
        return crumple + folds(u, 6, 41) * 0.008 * v**2 + 0.004 * NOISE(p, 0.05)

    return wrap(line, [0.095, 0.108, 0.088, 0.084], [0.110, 0.122, 0.094, 0.090], 70, 90, push, level=False)


def sash():
    turn = np.linspace(0, 2 * np.pi, 73)
    rings = []
    for k, rise in enumerate((0.022, -0.004, -0.030)):
        place = np.stack([np.sin(turn) * (0.321 + 0.004 * k), 0.650 + rise + 0.008 * np.sin(3 * turn + k), np.cos(turn) * (0.268 + 0.004 * k)], axis=1)
        rings.append(limb(place, [0.020] * len(place)))
    knot = np.array((-0.150, 0.645, 0.262))
    tails = [limb(bent([knot, knot + (dx, -0.10, 0.030), knot + (dx * 1.6, -0.24, 0.032)], 9), np.linspace(0.016, 0.026, 9)) for dx in (-0.030, 0.026)]
    whole = melt(0.012, *rings, ball(knot, (0.036, 0.032, 0.030)), *tails)
    return rough(whole, lambda p: 0.0035 * np.sin(p[:, 1] * 260 + 3 * NOISE(p, 0.06)))


def pouch():
    """A leather bag and a pair of scales' weights on the left hip."""
    at = np.array((0.262, 0.560, 0.205))
    turn = np.array([(0.79, 0, -0.61), (0, 1, 0), (0.61, 0, 0.79)])
    bag = melt(0.02, slab(at, (0.062, 0.058, 0.032), 0.026, turn), slab(at + (0.012, 0.026, 0.018), (0.066, 0.034, 0.030), 0.012, turn))
    return rough(bag, lambda p: 0.002 * NOISE(p, 0.02))


def strings(coat_mesh: dict) -> list:
    """Three strings of beads over the breast, each longer: [(form, places)]."""
    out = []
    for k, (wide, drop) in enumerate(((0.150, 0.045), (0.182, 0.098), (0.212, 0.158))):
        t = np.linspace(-1, 1, 400)
        line = np.stack([t * wide, 1.098 - 0.022 * k - drop * (1 - abs(t) ** 2.1), np.full(400, 0.6)], axis=1)
        line = landed(coat_mesh, line, (0, 0, -1.0)) + (0, 0, 0.006)
        kernel = np.ones(41) / 41
        line[:, 2] = np.convolve(np.pad(line[:, 2], 20, mode="edge"), kernel, mode="valid") + 0.003
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
        size = 0.0100 + 0.0008 * k
        count = int(far[-1] / (size * 1.92))
        places = np.stack([np.interp(np.linspace(0, far[-1], count), far, line[:, c]) for c in range(3)], axis=1)
        out.append((places, size))
    return out


def beads_form(places: np.ndarray, size: float):
    def form(p):
        from scipy.spatial import cKDTree

        return cKDTree(places).query(p)[0] - size

    return form


def beads_tone(places: np.ndarray, pattern: str):
    """Each bead's colour by the letters of `pattern`: i(vory), r(ed), t(eal), g(old)."""

    def tone(p, _mesh):
        from scipy.spatial import cKDTree

        kinds = np.array([pattern[k % len(pattern)] for k in cKDTree(places).query(p)[1]])
        return tuple((kinds == letter).astype(float) for letter in "rtg")

    return tone


def coins():
    """A chain of coins across the brow."""
    head, parts = head_form(), []
    turn = np.linspace(-1.05, 1.05, 13)
    for k, t in enumerate(turn):
        start = np.array((np.sin(t) * 0.5, 1.432 - 0.030 * t**2, 0.02 + np.cos(t) * 0.5))
        way = np.array((-np.sin(t), -0.10, -np.cos(t)))
        at = onto(head, [start], [way])[0]
        facing = -way + (0, 0.35, 0)
        hang = at - (0, 0.013, 0) - way * 0.003
        parts.append(hoop(hang, 0.006, (0.0075, 0.0028), facing))
        parts.append(ball(at - way * 0.003, 0.0055))
    chain = onto(head, [(np.sin(t) * 0.5, 1.434 - 0.030 * t**2, 0.02 + np.cos(t) * 0.5) for t in np.linspace(-1.5, 1.5, 60)], [(-np.sin(t), -0.10, -np.cos(t)) for t in np.linspace(-1.5, 1.5, 60)])
    parts.append(limb(chain, [0.0036] * 60))
    return melt(0.002, *parts)


def plain(p, _mesh):
    zero = np.zeros(len(p))
    return zero, zero, zero


def build() -> Figure:
    figure = Figure("oru", JOINTS)
    skull = figure.limbs("chest", "neck", "head", soft=0.05)
    on_head = figure.rigid("head")
    figure.solid("skin_head", head_form(), (-0.27, 1.00, -0.18), (0.27, 1.50, 0.26), 0.0034, (44000, 2600, 420), skull, skin_tone)
    figure.add("eyes", eyeballs(EYE, 0.0350, 0.0205), (4400, 260, 60), on_head, uv=lambda _p, mesh: mesh["corner"])
    figure.solid("skin_whiskers", whiskers(), (-0.24, 1.04, 0.05), (0.24, 1.26, 0.27), 0.0022, (3000, 260, 0), on_head, limb_tone, extra=True)
    for index, long in enumerate((0.105, 0.125, 0.150)):
        figure.add(f"fin_{index}", pair(fin(long)), (9000, 620, 140), on_head, fin_tone, extra="fin_1" if index != 1 else False)
        rings = [fin_rings(long, k) for k in range(index + 1)]
        figure.solid(f"gold_fin_{index}", melt(0.0, *rings), (-0.36, 1.18, -0.06), (0.36, 1.42, 0.03), 0.0018, (2400, 240, 0), on_head, extra=True)
    arm = figure.limbs("arm", "forearm", "hand", "fingers", soft=0.03)
    low, high = (0.34, 0.27, -0.10), (0.62, 0.84, 0.20)
    figure.solid("skin_hands", [(hand_form(), False), (hand_form(), True)], low, high, 0.0030, (8000, 1000, 220), arm, limb_tone)
    figure.solid("skin_feet", both(foot_form()), (-0.30, 0, -0.12), (0.30, 0.50, 0.24), 0.0045, (5000, 800, 180), figure.limbs("shin", "foot", "toes", soft=0.03), limb_tone)
    body = coat()
    skirt = figure.skirt(0.62, 0.34)
    figure.add("cloth_coat", body, (30000, 2200, 520), skirt, coat_tone)
    figure.add("cloth_sleeves", pair(sleeve()), (11000, 900, 200), figure.limbs("chest", "arm", "forearm", soft=0.07), lambda p, m: (0 * p[:, 0], band(0.90, 0.955, 0.01, m["v"]), 0 * p[:, 0]))
    figure.solid("sash", sash(), (-0.40, 0.36, -0.33), (0.40, 0.74, 0.36), 0.0045, (8000, 700, 140), skirt, plain)
    figure.solid("leather_pouch", pouch(), (0.14, 0.44, 0.10), (0.40, 0.66, 0.34), 0.0035, (3000, 260, 60), figure.rigid("hips"), plain)
    for k, (places, size) in enumerate(strings(body)):
        figure.solid(f"beads_{k}", beads_form(places, size), places.min(axis=0) - 0.02, places.max(axis=0) + 0.02, 0.0020, (14000, 700, 90), figure.rigid("chest"), beads_tone(places, ("iir", "g", "ti")[k]), extra=k > 1)
    figure.solid("gold_coins", coins(), (-0.24, 1.33, -0.02), (0.24, 1.48, 0.24), 0.0018, (6000, 420, 40), on_head, extra=True)
    return figure
