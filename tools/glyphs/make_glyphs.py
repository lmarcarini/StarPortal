#!/usr/bin/env python3
"""Writes the 36 glyph shapes into data/gate/glyphs/*.tres (points and lines only).

The alien script: six base strokes, each paired with one of six small marks, turned and
sometimes mirrored. Curves are sampled into short straight runs so the game draws them
with its line strokes; a point that no line touches is drawn as a dot.
Design: the dial panel mockup (alien neon glyphs). Run from the repository root:
    python3 tools/glyphs/make_glyphs.py
"""

import math
import pathlib
import re

ROOTS = [
    "M28 22 C 78 22, 84 74, 34 80",
    "M50 14 L50 56 M50 56 C 50 72, 32 78, 24 88 M50 56 C 50 72, 68 78, 76 88",
    "M52 50 a6 6 0 1 1 -6 -6 a17 17 0 1 1 17 17 a30 30 0 0 1 -38 -20",
    "M16 40 C 34 22, 50 56, 84 34 M16 64 C 34 46, 50 80, 84 58",
    "M50 88 L50 36 C 50 12, 82 12, 80 36 C 78 50, 60 50, 61 38 M34 58 L50 70",
    "M40 84 C 12 56, 28 16, 52 16 C 76 16, 86 54, 62 70",
]
MARK_LINES = [
    "",
    "",
    "M62 24 a8 8 0 1 0 16 0 a8 8 0 1 0 -16 0",
    "M12 50 L32 50 M68 50 L88 50",
    "M64 86 l7 -9 M74 90 l7 -9 M84 94 l7 -9",
    "M36 48 a14 14 0 0 0 28 0",
]
MARK_DOTS = [[(50, 50)], [(22, 20), (36, 14)], [], [], [], [(50, 72)]]
ROTATIONS = [0, 90, 180, 270, 45, 135, 225, 315, 30, 200]
CURVE_STEPS = 10
ARC_STEP = math.radians(20)
MARGIN = 0.06


def tokens(path):
    return re.findall(r"[MmLlCcAaZz]|-?\d*\.?\d+", path)


def arc_points(start, rx, large, sweep, end):
    """Samples a circular SVG arc from start to end (rx == ry, no rotation)."""
    (x1, y1), (x2, y2) = start, end
    dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    r = max(rx, math.hypot(dx, dy))
    d2 = dx * dx + dy * dy
    k = math.sqrt(max(0.0, (r * r - d2) / d2)) if d2 > 0 else 0.0
    if large == sweep:
        k = -k
    cx = k * dy + (x1 + x2) / 2
    cy = -k * dx + (y1 + y2) / 2
    a1 = math.atan2(y1 - cy, x1 - cx)
    a2 = math.atan2(y2 - cy, x2 - cx)
    delta = a2 - a1
    if sweep and delta < 0:
        delta += 2 * math.pi
    if not sweep and delta > 0:
        delta -= 2 * math.pi
    steps = max(2, math.ceil(abs(delta) / ARC_STEP))
    return [(cx + r * math.cos(a1 + delta * i / steps), cy + r * math.sin(a1 + delta * i / steps)) for i in range(1, steps + 1)]


def parse(path):
    """Returns the polylines of an SVG path that uses M L C A (and relative m l a)."""
    runs, run, pos = [], [], (0.0, 0.0)
    t, i = tokens(path), 0
    cmd = None
    while i < len(t):
        if re.match(r"[A-Za-z]", t[i]):
            cmd = t[i]
            i += 1
        rel = cmd.islower()
        base = pos if rel else (0.0, 0.0)
        up = cmd.upper()
        if up == "M":
            if run:
                runs.append(run)
            pos = (base[0] + float(t[i]), base[1] + float(t[i + 1]))
            run = [pos]
            i += 2
            cmd = "l" if rel else "L"
        elif up == "L":
            pos = (base[0] + float(t[i]), base[1] + float(t[i + 1]))
            run.append(pos)
            i += 2
        elif up == "C":
            p0 = pos
            c = [(base[0] + float(t[i + j]), base[1] + float(t[i + j + 1])) for j in (0, 2, 4)]
            for s in range(1, CURVE_STEPS + 1):
                u = s / CURVE_STEPS
                w = [(1 - u) ** 3, 3 * (1 - u) ** 2 * u, 3 * (1 - u) * u * u, u ** 3]
                pts = [p0] + c
                run.append((sum(w[k] * pts[k][0] for k in range(4)), sum(w[k] * pts[k][1] for k in range(4))))
            pos = c[2]
            i += 6
        elif up == "A":
            end = (base[0] + float(t[i + 5]), base[1] + float(t[i + 6]))
            run.extend(arc_points(pos, float(t[i]), int(t[i + 3]), int(t[i + 4]), end))
            pos = end
            i += 7
        elif up == "Z":
            run.append(run[0])
    if run:
        runs.append(run)
    return runs


def shape(index):
    """The polylines and dots of glyph [index], in the 0..100 drawing box."""
    mark = (index // 6 + index * 5) % 6
    rot = math.radians(ROTATIONS[(index * 7) % 10])
    flip = (index * 11) % 3 == 0

    def turn(p):
        x, y = (100 - p[0], p[1]) if flip else p
        x, y = x - 50, y - 50
        return (50 + x * math.cos(rot) - y * math.sin(rot), 50 + x * math.sin(rot) + y * math.cos(rot))

    runs = [[turn(p) for p in r] for r in parse(ROOTS[index % 6])]
    runs += parse(MARK_LINES[mark]) if MARK_LINES[mark] else []
    return runs, list(MARK_DOTS[mark])


def unit(runs, dots):
    """Fits the drawing into the unit square, keeping its proportions, centred."""
    every = [p for r in runs for p in r] + dots
    xs, ys = [p[0] for p in every], [p[1] for p in every]
    side = max(max(xs) - min(xs), max(ys) - min(ys))
    scale = (1 - 2 * MARGIN) / side
    ox = 0.5 - (min(xs) + max(xs)) / 2 * scale
    oy = 0.5 - (min(ys) + max(ys)) / 2 * scale

    def fit(p):
        return (round(ox + p[0] * scale, 3), round(oy + p[1] * scale, 3))

    return [[fit(p) for p in r] for r in runs], [fit(p) for p in dots]


def points_and_lines(index):
    runs, dots = unit(*shape(index))
    points, lines, edges = [], [], set()
    for run in runs:
        prev = None
        for p in run:
            if prev is not None and points[prev] == p:
                continue
            points.append(p)
            here = len(points) - 1
            if prev is not None:
                edge = (points[prev], p) if points[prev] < p else (p, points[prev])
                if edge not in edges:
                    edges.add(edge)
                    lines += [prev, here]
            prev = here
    points += dots
    return points, lines


def write(path, points, lines):
    text = path.read_text()
    flat = ", ".join("%g, %g" % p for p in points)
    text = re.sub(r"points = PackedVector2Array\([^)]*\)", "points = PackedVector2Array(%s)" % flat, text)
    text = re.sub(r"lines = PackedInt32Array\([^)]*\)", "lines = PackedInt32Array(%s)" % ", ".join(map(str, lines)), text)
    path.write_text(text)


def main():
    folder = pathlib.Path("data/gate/glyphs")
    for index in range(36):
        path = next(folder.glob("glyph_%02d_*.tres" % index))
        write(path, *points_and_lines(index))


if __name__ == "__main__":
    main()
