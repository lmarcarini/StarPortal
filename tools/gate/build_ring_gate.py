"""Builds the Ring (the gate) model in Blender and exports it for the Gate hall.

Run with Blender 4.2 or later (or the `bpy` Python module):
    blender --background --python tools/gate/build_ring_gate.py
    python tools/gate/build_ring_gate.py            (with `pip install bpy`)

Writes art/3d/gate/ring_gate.glb (what the game loads) and art/3d/gate/source/ring_gate.blend
(to open and tweak in Blender; re-export by running this script again).

Conventions (match src/scenes/stations/ring/ring_mesh.gd):
- Metres. Centred on the origin, facing the camera along glTF +Z (Blender -Y), up +Y.
- Angles are clockwise from the top, seen from the front.
- Lock parts are modelled once, in the top position (angle 0); the game places eight copies
  at 22.5 + 45 * i degrees. LockBolt and the jaws move: the bolt slides toward the centre when
  its seal locks, the jaws close on the lens. Each jaw's origin is its hinge.
- The glyph track is separate so it can spin while the Ring dials; the game draws the 36
  glyphs on its front face (z = 0.35).
"""

import math
import os

import bpy  # noqa: I001  (bpy must load before bmesh)
import bmesh
import mathutils

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_GLB = os.path.join(ROOT, "art", "3d", "gate", "ring_gate.glb")
OUT_BLEND = os.path.join(ROOT, "art", "3d", "gate", "source", "ring_gate.blend")

R_IN = 2.9
SEGMENTS = 144
# where the hall's pedestal top is, in the Ring's frame (ring centre 4.9 m up, pedestal 0.9 m)
PEDESTAL_Y = -4.0
LOCK_ANGLES = [22.5 + 45.0 * i for i in range(8)]


def to_blender(x, y, d):
    """Game-frame point (x right, y up, d toward the camera) to Blender coordinates."""
    return (x, -d, y)


def polar(r, a_deg, d):
    a = math.radians(a_deg)
    return to_blender(math.sin(a) * r, math.cos(a) * r, d)


# ---------------------------------------------------------------- materials


def material(name, colour, metallic, roughness, emission=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*colour, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 1.0
    return m


# ---------------------------------------------------------------- mesh helpers


def new_object(name, bm, mats, origin=(0.0, 0.0, 0.0), bevel=0.012):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for m in mats:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if origin != (0.0, 0.0, 0.0):
        o = to_blender(*origin)
        mesh.transform(mathutils.Matrix.Translation((-o[0], -o[1], -o[2])))
        obj.location = o
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(35)
        mod.harden_normals = True
    for poly in mesh.polygons:
        poly.use_smooth = True
    return obj


def revolve(bm, profile, a0, a1, steps, mat_index=0, cap=True):
    """Sweeps a closed (r, d) profile from angle a0 to a1 (degrees). Full turns are not capped."""
    full = abs(a1 - a0) >= 359.999
    count = steps if full else steps + 1
    rings = []
    for s in range(count):
        a = a0 + (a1 - a0) * s / steps
        rings.append([bm.verts.new(polar(r, a, d)) for r, d in profile])
    n = len(profile)
    pairs = [(i, i + 1) for i in range(count - 1)]
    if full:
        pairs.append((count - 1, 0))
    for i, j in pairs:
        for k in range(n):
            f = bm.faces.new((rings[i][k], rings[i][(k + 1) % n], rings[j][(k + 1) % n], rings[j][k]))
            f.material_index = mat_index
    if cap and not full:
        bm.faces.new(rings[0]).material_index = mat_index
        bm.faces.new(list(reversed(rings[-1]))).material_index = mat_index


def prism(bm, outline, d0, d1, mat_index=0):
    """Extrudes a 2D (x, y) outline in the game frame from depth d0 to d1."""
    front = [bm.verts.new(to_blender(x, y, d1)) for x, y in outline]
    back = [bm.verts.new(to_blender(x, y, d0)) for x, y in outline]
    n = len(outline)
    bm.faces.new(front).material_index = mat_index
    bm.faces.new(list(reversed(back))).material_index = mat_index
    for k in range(n):
        f = bm.faces.new((front[k], back[k], back[(k + 1) % n], front[(k + 1) % n]))
        f.material_index = mat_index


def rect(cx, cy, w, h):
    return [(cx - w / 2, cy - h / 2), (cx + w / 2, cy - h / 2), (cx + w / 2, cy + h / 2), (cx - w / 2, cy + h / 2)]


def taper(cy0, cy1, w0, w1, cx=0.0):
    """A trapezoid from y=cy0 (width w0) to y=cy1 (width w1)."""
    return [(cx - w0 / 2, cy0), (cx + w0 / 2, cy0), (cx + w1 / 2, cy1), (cx - w1 / 2, cy1)]


def rotate2d(points, a_deg):
    a = math.radians(-a_deg)
    c, s = math.cos(a), math.sin(a)
    return [(x * c - y * s, x * s + y * c) for x, y in points]


def cylinder_z(bm, centre, radius, d0, d1, sides=16, mat_index=0):
    """A cylinder along the ring's axis at game-frame (x, y)."""
    outline = [(centre[0] + radius * math.cos(2 * math.pi * k / sides), centre[1] + radius * math.sin(2 * math.pi * k / sides)) for k in range(sides)]
    prism(bm, outline, d0, d1, mat_index)


# ---------------------------------------------------------------- the parts


def build_body(stone, metal, trim):
    bm = bmesh.new()
    # band: inner lip, the channel the glyph track sits in, a raised outer ridge, a stepped rim
    profile = [
        (2.90, 0.30), (2.96, 0.42), (3.04, 0.42), (3.04, 0.26),
        (3.56, 0.26), (3.56, 0.46), (3.63, 0.52), (3.80, 0.52),
        (3.88, 0.44), (3.88, 0.22), (3.97, 0.16), (3.97, -0.32),
        (3.88, -0.42), (3.10, -0.42), (2.96, -0.38), (2.90, -0.30),
    ]
    revolve(bm, list(reversed(profile)), 0.0, 360.0, SEGMENTS, 0)
    # the metal trim ring set into the ridge
    revolve(bm, [(3.66, 0.52), (3.66, 0.56), (3.77, 0.56), (3.77, 0.52)][::-1], 0.0, 360.0, SEGMENTS, 2)
    # ribs round the outer rim, clear of the locks, the crown and the cradle
    busy = LOCK_ANGLES + [0.0, 180.0]
    for k in range(72):
        a = 2.5 + 5.0 * k
        if min(abs((a - b + 180) % 360 - 180) for b in busy) < 9.5:
            continue
        rib = rotate2d(rect(0.0, 4.0, 0.12, 0.08), a)
        prism(bm, rib, -0.26, 0.12, 1)
    # bolt heads on the inner lip, eight pairs
    for k in range(16):
        a = 11.25 + 22.5 * k
        x, _, y = polar(2.995, a, 0.0)
        cylinder_z(bm, (x, y), 0.03, 0.40, 0.45, 8, 2)
    return new_object("GateBody", bm, [stone, metal, trim])


def build_track(stone, trim):
    bm = bmesh.new()
    for k in range(36):
        a0 = 10.0 * k + 0.45
        a1 = 10.0 * (k + 1) - 0.45
        revolve(bm, [(3.07, 0.20), (3.07, 0.35), (3.53, 0.35), (3.53, 0.20)][::-1], a0, a1, 3, 0)
    # a thin metal ring at the track's inner edge: it turns with the track
    revolve(bm, [(3.045, 0.24), (3.045, 0.33), (3.07, 0.33), (3.07, 0.24)][::-1], 0.0, 360.0, SEGMENTS, 1)
    return new_object("GlyphTrack", bm, [stone, trim], bevel=0.008)


def build_cradle(stone, metal):
    bm = bmesh.new()
    half = 1.25
    edge = math.degrees(math.asin(half / 3.99))
    arc = []
    for s in range(17):
        a = 180.0 + edge - 2 * edge * s / 16
        arc.append((math.sin(math.radians(a)) * 3.99, math.cos(math.radians(a)) * 3.99))
    # anticlockwise: bottom left, bottom right, then along the Ring from right to left
    outline = [(-half, PEDESTAL_Y), (half, PEDESTAL_Y)] + sorted(arc, key=lambda p: -p[0])
    prism(bm, outline, -0.62, 0.62, 0)
    prism(bm, rect(0.0, PEDESTAL_Y + 0.08, 3.1, 0.16), -0.75, 0.75, 1)
    for side in (-1, 1):
        prism(bm, rect(side * 1.32, PEDESTAL_Y + 0.33, 0.14, 0.5), -0.66, 0.66, 1)
    return new_object("GateCradle", bm, [stone, metal])


def build_crown(stone, metal, trim):
    bm = bmesh.new()
    prism(bm, taper(3.86, 4.42, 0.86, 0.62), -0.48, 0.58, 0)
    prism(bm, taper(3.92, 4.34, 0.62, 0.46), 0.58, 0.66, 1)
    prism(bm, rect(0.0, 4.13, 0.08, 0.34), 0.66, 0.70, 2)
    return new_object("GateCrown", bm, [stone, metal, trim])


def build_lock_parts(metal, trim, lens_mat):
    # housing: a saddle over the rim and a face plate with the lens socket
    bm = bmesh.new()
    prism(bm, taper(3.80, 4.62, 1.20, 0.86), -0.56, 0.56, 0)
    prism(bm, taper(3.76, 4.58, 1.26, 0.92), 0.56, 0.66, 0)
    prism(bm, taper(4.50, 4.66, 0.70, 0.56), -0.40, 0.74, 1)
    cylinder_z(bm, (0.0, 4.16), 0.23, 0.66, 0.76, 24, 1)
    for side in (-1, 1):
        cylinder_z(bm, (side * 0.46, 3.90), 0.045, 0.66, 0.72, 10, 1)
    housing = new_object("LockHousing", bm, [metal, trim])

    bm = bmesh.new()
    cylinder_z(bm, (0.0, 4.16), 0.17, 0.74, 0.82, 16, 0)
    cylinder_z(bm, (0.0, 4.16), 0.11, 0.82, 0.87, 16, 0)
    lens = new_object("LockLens", bm, [lens_mat], bevel=0.02)

    # the bolt, at rest (open); it slides 0.28 m toward the centre to lock
    bm = bmesh.new()
    prism(bm, taper(3.56, 3.94, 0.26, 0.52), 0.54, 0.66, 0)
    prism(bm, taper(3.62, 3.84, 0.08, 0.18), 0.66, 0.69, 1)
    bolt = new_object("LockBolt", bm, [trim, metal], bevel=0.012)

    # jaws, closed round the lens; origin at the hinge. The game swings them open
    jaws = []
    for side, name in ((-1, "LockJawL"), (1, "LockJawR")):
        bm = bmesh.new()
        hinge = (side * 0.36, 4.50)
        arm = [(side * 0.46, 4.54), (side * 0.26, 4.54), (side * 0.20, 3.84), (side * 0.40, 3.76)]
        if side > 0:
            arm = list(reversed(arm))
        prism(bm, arm, 0.66, 0.84, 0)
        prism(bm, [(x * 0.999, y) for x, y in arm][:2] + [(side * 0.25, 4.10), (side * 0.43, 4.10)] if side < 0
              else [(side * 0.43, 4.10), (side * 0.25, 4.10)] + [(x, y) for x, y in arm][2:], 0.84, 0.87, 1)
        cylinder_z(bm, hinge, 0.07, 0.70, 0.90, 12, 1)
        jaws.append(new_object(name, bm, [metal, trim], origin=(hinge[0], hinge[1], 0.0), bevel=0.01))
    return [housing, lens, bolt] + jaws


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stone = material("GateStone", (0.30, 0.29, 0.27), 0.25, 0.75)
    metal = material("GateMetal", (0.17, 0.17, 0.17), 0.6, 0.45)
    trim = material("GateTrim", (0.55, 0.44, 0.28), 0.8, 0.35)
    lens = material("GateLens", (0.16, 0.12, 0.07), 0.0, 0.2, emission=(0.0, 0.0, 0.0))
    build_body(stone, metal, trim)
    build_track(stone, trim)
    build_cradle(stone, metal)
    build_crown(stone, metal, trim)
    build_lock_parts(metal, trim, lens)
    os.makedirs(os.path.dirname(OUT_BLEND), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_cameras=False,
        export_lights=False,
    )
    print("wrote", OUT_GLB)


main()
