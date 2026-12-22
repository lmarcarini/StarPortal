"""Builds the Spine (the first artefact) in Blender and exports it for the game.

Run with Blender 4.2 or later (or the `bpy` Python module):
    blender --background --python tools/artefacts/build_spine.py
    python tools/artefacts/build_spine.py            (with `pip install bpy`)

Writes art/3d/artefacts/spine.glb (what the game loads) and
art/3d/artefacts/source/spine.blend (to open and tweak in Blender).

Conventions:
- Metres. Origin on the floor under the column, up +Y, the glyph plates face glTF +Z.
- One node per vertebra, "Disc00" (bottom) to "Disc35" (top), number = glyph index. Each
  origin is the disc's own centre on the light, so the game can turn a disc about its local
  +Y without it leaving the column. The discs never touch each other.
- "SpineLight" is the thread of light through the holes. Glyph strokes use the material
  "SpineGlyph" in every disc, so the game can light one disc's mark by overriding it.
"""

import glob
import math
import os
import re

import bpy  # noqa: I001  (bpy must load before bmesh)
import bmesh
import mathutils

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_GLB = os.path.join(ROOT, "art", "3d", "artefacts", "spine.glb")
OUT_BLEND = os.path.join(ROOT, "art", "3d", "artefacts", "source", "spine.blend")
GLYPHS = os.path.join(ROOT, "data", "gate", "glyphs", "glyph_*.tres")

COUNT = 36
FLOOR_GAP = 0.22
HEIGHT = 4.0
THICK = 0.052
HOLE = 0.075
SIDES = 96
GLYPH_SIDE = 0.078


def material(name, colour, metallic, roughness, emission=None, strength=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*colour, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = strength
    return m


def load_glyphs():
    """The 36 glyphs as (points, line index pairs), read from the game's own data."""
    found = []
    for path in sorted(glob.glob(GLYPHS)):
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
        nums = re.search(r"points = PackedVector2Array\(([^)]*)\)", text).group(1)
        flat = [float(n) for n in nums.split(",") if n.strip()]
        lines = re.search(r"lines = PackedInt32Array\(([^)]*)\)", text)
        idx = [int(n) for n in lines.group(1).split(",") if n.strip()] if lines else []
        found.append((list(zip(flat[::2], flat[1::2])), list(zip(idx[::2], idx[1::2]))))
    return found


def curve(t):
    """Centre of the column at t (0 bottom, 1 top), Blender coordinates: a slow S."""
    y = 0.34 * math.sin(math.pi * (1.55 * t - 0.1)) * (0.45 + 0.75 * t)
    x = 0.17 * math.sin(math.pi * 2.0 * t)
    return mathutils.Vector((x, y, FLOOR_GAP + HEIGHT * t))


def girth(t):
    """Size of a vertebra along the column: narrow foot, broad chest, small crown."""
    return 0.50 + 0.80 * math.sin(math.pi * min(1.0, 0.16 + 0.80 * t)) ** 1.4


def lobe(a, centre, width):
    gap = (a - centre + math.pi) % (2 * math.pi) - math.pi
    return math.exp(-((gap / width) ** 2))


def outline(a, t):
    """Radius at angle a (0 = +x, -90 degrees = the front) of the vertebra at t, girth 1."""
    deg = math.radians
    r = 0.235
    r += (0.24 + 0.16 * math.sin(math.pi * t)) * lobe(a, deg(90), 0.17)  # the back spur
    for side in (28.0, 152.0):  # wings, swept back
        r += (0.12 + 0.10 * math.sin(math.pi * t)) * lobe(a, deg(side), 0.20)
    for side in (-28.0, 208.0):  # short front horns
        r += 0.055 * lobe(a, deg(side), 0.15)
    return r


def build_plate(bm, size, glyph):
    """The front scale: a thin slanted tile with the disc's glyph raised on it."""
    half_w, half_h, thick = 0.082, 0.062, 0.014
    front = 0.235 * size + 0.030
    slant = math.radians(38.0)
    place = mathutils.Matrix.Translation((0.0, -front, 0.0)) @ mathutils.Matrix.Rotation(
        math.pi / 2 - slant, 4, "X"
    )
    corner = 0.026
    pts = [
        (-half_w + corner, -half_h), (half_w - corner, -half_h), (half_w, -half_h + corner),
        (half_w * 0.86, half_h), (-half_w * 0.86, half_h), (-half_w, -half_h + corner),
    ]
    top = [bm.verts.new(place @ mathutils.Vector((x, y, thick))) for x, y in pts]
    low = [bm.verts.new(place @ mathutils.Vector((x, y, 0.0))) for x, y in pts]
    bm.faces.new(top).material_index = 0
    bm.faces.new(low[::-1]).material_index = 0
    for k in range(len(pts)):
        j = (k + 1) % len(pts)
        bm.faces.new((low[k], low[j], top[j], top[k])).material_index = 0
    points, lines = glyph
    at = [((p[0] - 0.5) * GLYPH_SIDE, (0.42 - p[1]) * GLYPH_SIDE) for p in points]
    joined = {i for pair in lines for i in pair}
    bars = [(at[a], at[b]) for a, b in lines]
    bars += [(p, p) for i, p in enumerate(at) if i not in joined]
    for a, b in bars:
        stroke(bm, place, a, b, thick)


def stroke(bm, place, a, b, base):
    width, relief = 0.0032, 0.003
    a, b = mathutils.Vector(a), mathutils.Vector(b)
    along = (b - a).normalized() if (b - a).length > 1e-6 else mathutils.Vector((1.0, 0.0))
    side = mathutils.Vector((-along.y, along.x)) * width
    ends = [a - along * width - side, b + along * width - side,
            b + along * width + side, a - along * width + side]
    top = [bm.verts.new(place @ mathutils.Vector((p.x, p.y, base + relief))) for p in ends]
    low = [bm.verts.new(place @ mathutils.Vector((p.x, p.y, base - 0.001))) for p in ends]
    bm.faces.new(top).material_index = 2
    for k in range(4):
        bm.faces.new((low[k], low[(k + 1) % 4], top[(k + 1) % 4], top[k])).material_index = 2


def build_disc(index, glyph, mats):
    t = index / (COUNT - 1)
    size = girth(t)
    bm = bmesh.new()
    # (height, how much of the outline, inset from it): a thin edge round a thicker body
    half = THICK / 2
    layers = [(-half * 0.8, 0.62), (-half * 0.55, 0.82), (-half * 0.12, 1.0),
              (half * 0.12, 1.0), (half * 0.55, 0.82), (half, 0.60)]
    rings = []
    hole = HOLE * (0.75 + 0.25 * size)
    for z, share in layers:
        ring = []
        for k in range(SIDES):
            a = 2 * math.pi * k / SIDES
            r = hole + (outline(a, t) * size - hole) * share
            droop = 0.10 * max(0.0, r - 0.22) ** 1.2  # wings and spur hang a little
            ring.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r, z - droop)))
        rings.append(ring)
    for z in (half * 0.7, -half * 0.6):  # the hole's lit lip
        rings.append([bm.verts.new((math.cos(2 * math.pi * k / SIDES) * hole,
                                    math.sin(2 * math.pi * k / SIDES) * hole, z))
                      for k in range(SIDES)])
    for i in range(len(rings)):
        low, high = rings[i], rings[(i + 1) % len(rings)]
        for k in range(SIDES):
            j = (k + 1) % SIDES
            f = bm.faces.new((low[k], low[j], high[j], high[k]))
            f.material_index = 1 if i == len(rings) - 2 else 0
            f.smooth = True
    build_plate(bm, size, glyph)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("Disc%02d" % index)
    bm.to_mesh(mesh)
    bm.free()
    for m in mats:
        mesh.materials.append(m)
    obj = bpy.data.objects.new("Disc%02d" % index, mesh)
    bpy.context.collection.objects.link(obj)
    ahead = curve(min(1.0, t + 0.01)) - curve(max(0.0, t - 0.01))
    lean = mathutils.Vector((0.0, 0.0, 1.0)).rotation_difference(ahead.normalized())
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = lean.slerp(mathutils.Quaternion(), 0.25)
    obj.location = curve(t)
    return obj


def build_light(mat):
    path = bpy.data.curves.new("SpineLight", "CURVE")
    path.dimensions = "3D"
    path.bevel_depth = 0.014
    path.bevel_resolution = 3
    path.use_fill_caps = True
    line = path.splines.new("POLY")
    steps = 72
    line.points.add(steps)
    for i in range(steps + 1):
        p = curve(-0.025 + 1.05 * i / steps)
        line.points[i].co = (*p, 1.0)
        line.points[i].radius = 0.25 + 0.75 * math.sin(math.pi * i / steps) ** 0.5
    temp = bpy.data.objects.new("SpineLightPath", path)
    bpy.context.collection.objects.link(temp)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(temp.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(temp)
    mesh.name = "SpineLight"
    mesh.materials.clear()
    mesh.materials.append(mat)
    obj = bpy.data.objects.new("SpineLight", mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    metal = material("SpineMetal", (0.055, 0.058, 0.066), 0.85, 0.34)
    lip = material("SpineLip", (0.45, 0.33, 0.18), 0.9, 0.3)
    glyph = material("SpineGlyph", (0.5, 0.36, 0.2), 0.6, 0.35, (1.0, 0.50, 0.16), 1.6)
    light = material("SpineLight", (0.1, 0.1, 0.1), 0.0, 0.3, (0.55, 0.85, 1.0), 9.0)
    glyphs = load_glyphs()
    assert len(glyphs) == COUNT
    for index in range(COUNT):
        build_disc(index, glyphs[index], [metal, lip, glyph])
    build_light(light)


def main():
    build()
    os.makedirs(os.path.dirname(OUT_BLEND), exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB, export_format="GLB", export_apply=True, export_yup=True,
        export_cameras=False, export_lights=False,
    )
    print("wrote", OUT_GLB)


if __name__ == "__main__":
    main()
