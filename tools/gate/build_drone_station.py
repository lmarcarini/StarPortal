"""Builds the Drone's launch station in Blender and exports it for the Gate hall.

Run with Blender 4.2 or later (or the `bpy` Python module):
    blender --background --python tools/gate/build_drone_station.py
    python tools/gate/build_drone_station.py            (with `pip install bpy`)

Writes art/3d/gate/drone_station.glb (what the game loads) and
art/3d/gate/source/drone_station.blend (to open and tweak in Blender; re-export by running this
script again).

Conventions (match src/scenes/stations/drone_station/drone_station_3d.gd):
- Metres. The origin is on the floor under the middle of the pad; glTF +Z (Blender -Y) faces the
  camera, +Y is up. The Ring is behind the station and to its left.
- Materials are placeholders: the game swaps them by name (StationMetal, StationPanel,
  StationDeck, StationRail, StationHazard, StationGlow, StationScreen, StationReadout).
- StationLights (the light bars, the pad's edge lamps and the beacon) and StationScreens are
  separate objects, so the game can recolour them as the Drone leaves and comes back.
- The empty DronePad is where the Drone's middle rests, its skids on the pad.
"""

import math
import os

import bpy  # noqa: I001  (bpy must load before bmesh)
import bmesh

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_GLB = os.path.join(ROOT, "art", "3d", "gate", "drone_station.glb")
OUT_BLEND = os.path.join(ROOT, "art", "3d", "gate", "source", "drone_station.blend")

# the pad's top, high enough to show over the portal console in the portal view
DECK_Y = 1.82
DECK_W = 2.2
DECK_D = 1.5
# the Drone's middle above its skids
SKID = 0.235


def to_blender(x, y, z):
    """Game-frame point (x right, y up, z toward the camera) to Blender coordinates."""
    return (x, -z, y)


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
        bsdf.inputs["Emission Strength"].default_value = 2.0
    return m


# ---------------------------------------------------------------- mesh helpers


class Part:
    """One object under construction: shapes in the game frame, one material slot each."""

    def __init__(self, name, mats):
        self.name = name
        self.mats = mats
        self.bm = bmesh.new()

    def loft(self, sections, mat):
        """Closed solid through sections, each a list of game-frame points in the same order."""
        slot = self.mats.index(mat)
        rings = [[self.bm.verts.new(to_blender(*p)) for p in s] for s in sections]
        n = len(rings[0])
        faces = [self.bm.faces.new(rings[0]), self.bm.faces.new(rings[-1])]
        for low, high in zip(rings, rings[1:]):
            for k in range(n):
                faces.append(self.bm.faces.new((low[k], low[(k + 1) % n], high[(k + 1) % n], high[k])))
        for f in faces:
            f.material_index = slot

    def box(self, centre, size, mat):
        self.slab(centre, (size[0], size[2]), (size[0], size[2]), size[1], mat)

    def slab(self, centre, low, high, height, mat, cut=0.0):
        """A block tapering from (width, depth) low to high, its plan corners cut by cut."""
        x, y, z = centre
        self.loft(
            [
                [(x + px, y - height / 2, z + pz) for px, pz in plan(*low, cut)],
                [(x + px, y + height / 2, z + pz) for px, pz in plan(*high, cut)],
            ],
            mat,
        )

    def tube(self, a, b, radius, mat, sides=10):
        """A round bar from a to b."""
        ax = [b[i] - a[i] for i in range(3)]
        length = math.sqrt(sum(v * v for v in ax))
        ax = [v / length for v in ax]
        ref = (0.0, 1.0, 0.0) if abs(ax[1]) < 0.9 else (1.0, 0.0, 0.0)
        u = cross(ax, ref)
        size = math.sqrt(sum(v * v for v in u))
        u = [v / size for v in u]
        w = cross(ax, u)
        ring = []
        for k in range(sides):
            t = 2 * math.pi * k / sides
            ring.append([radius * (math.cos(t) * u[i] + math.sin(t) * w[i]) for i in range(3)])
        self.loft([[tuple(end[i] + r[i] for i in range(3)) for r in ring] for end in (a, b)], mat)

    def finish(self, bevel=0.012):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for m in self.mats:
            mesh.materials.append(m)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        if bevel > 0:
            mod = obj.modifiers.new("Bevel", "BEVEL")
            mod.width = bevel
            mod.segments = 2
            mod.limit_method = "ANGLE"
            mod.angle_limit = math.radians(35)
            mod.harden_normals = True
        for poly in mesh.polygons:
            poly.use_smooth = True
        box_uv(mesh)
        return obj


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def plan(w, d, cut):
    """A w x d rectangle seen from above, anticlockwise, its corners cut by cut."""
    x, z = w / 2, d / 2
    if cut <= 0:
        return [(-x, -z), (x, -z), (x, z), (-x, z)]
    return [
        (-x + cut, -z), (x - cut, -z), (x, -z + cut), (x, z - cut),
        (x - cut, z), (-x + cut, z), (-x, z - cut), (-x, -z + cut),
    ]


def box_uv(mesh):
    """One UV unit per metre, projected along each face's main axis."""
    layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        n = [abs(v) for v in poly.normal]
        drop = n.index(max(n))
        a, b = [i for i in range(3) if i != drop]
        for loop in poly.loop_indices:
            co = mesh.vertices[mesh.loops[loop].vertex_index].co
            layer.data[loop].uv = (co[a], co[b])


# ---------------------------------------------------------------- the parts


def build_base(m):
    """The plinth and the tapering pedestal, with service panels, vents and conduits."""
    p = Part("StationBase", [m["metal"], m["panel"], m["rail"], m["hazard"]])
    p.slab((0, 0.07, 0), (2.3, 1.6), (2.3, 1.6), 0.14, m["metal"], 0.18)
    p.slab((0, 0.165, 0), (2.02, 1.34), (1.94, 1.26), 0.05, m["hazard"], 0.15)
    p.slab((0, 0.80, 0), (1.50, 1.06), (1.10, 0.86), 1.24, m["metal"], 0.12)
    # the collar under the deck
    p.slab((0, DECK_Y - 0.35, 0), (1.10, 0.86), (1.86, 1.20), 0.14, m["panel"], 0.14)
    # front service doors, leaning with the pedestal
    for side in (-1, 1):
        x = side * 0.27
        p.loft(
            [
                [(x - 0.23, 0.30, 0.525), (x + 0.23, 0.30, 0.525), (x + 0.23, 0.30, 0.44), (x - 0.23, 0.30, 0.44)],
                [(x - 0.20, 1.26, 0.455), (x + 0.20, 1.26, 0.455), (x + 0.20, 1.26, 0.36), (x - 0.20, 1.26, 0.36)],
            ],
            m["panel"],
        )
        p.tube((x - side * 0.15, 0.62, 0.52), (x - side * 0.15, 0.80, 0.505), 0.012, m["rail"], 8)
        for k in range(4):
            y = 0.38 + 0.05 * k
            p.box((x, y, 0.522 - 0.0045 * k), (0.28, 0.018, 0.02), m["rail"])
        # power conduits up the sides
        for z in (-0.12, 0.05, 0.22):
            p.tube((side * 0.80, 0.14, z), (side * 0.80, 0.65, z), 0.035, m["rail"])
            p.tube((side * 0.80, 0.65, z), (side * 0.62, DECK_Y - 0.36, z), 0.035, m["rail"])
        # struts from the plinth's corners to the deck
        for z in (-0.56, 0.56):
            p.tube((side * 0.92, 0.12, z), (side * 0.92, DECK_Y - 0.26, z), 0.045, m["metal"], 12)
            p.tube((side * 0.92, 0.75, z), (side * 0.92, DECK_Y - 0.26, z), 0.030, m["rail"], 12)
            p.slab((side * 0.92, 0.18, z), (0.20, 0.20), (0.14, 0.14), 0.10, m["rail"])
    return p.finish()


def build_deck(m):
    """The launch pad: a steel tray with a tread top, a hazard rim and rails for the skids."""
    p = Part("StationDeck", [m["metal"], m["deck"], m["hazard"], m["rail"], m["panel"]])
    p.slab((0, DECK_Y - 0.18, 0), (DECK_W - 0.16, DECK_D - 0.16), (DECK_W, DECK_D), 0.20, m["metal"], 0.26)
    p.slab((0, DECK_Y - 0.055, 0), (DECK_W - 0.02, DECK_D - 0.02), (DECK_W - 0.02, DECK_D - 0.02), 0.05, m["hazard"], 0.25)
    p.slab((0, DECK_Y - 0.02, 0), (DECK_W - 0.18, DECK_D - 0.18), (DECK_W - 0.18, DECK_D - 0.18), 0.03, m["deck"], 0.20)
    # the skid rails, with clamps that hold the Drone down
    for z in (-0.18, 0.18):
        p.box((0, DECK_Y, z), (0.84, 0.02, 0.09), m["panel"])
        for side in (-1, 1):
            p.slab((side * 0.46, DECK_Y + 0.045, z), (0.10, 0.14), (0.06, 0.10), 0.09, m["rail"])
    return p.finish(0.008)


def build_gantry(m):
    """Two posts behind the pad with the light bars, a cross beam, and the charging arm."""
    p = Part("StationGantry", [m["metal"], m["rail"], m["panel"], m["hazard"]])
    back = -0.80
    for side in (-1, 1):
        x = side * 0.98
        p.slab((x, 1.42, back), (0.20, 0.20), (0.16, 0.16), 2.56, m["metal"], 0.03)
        p.box((x, 0.25, back), (0.28, 0.22, 0.28), m["metal"])
        p.box((x, 2.72, back), (0.22, 0.06, 0.22), m["hazard"])
        # the bracket that ties the post to the deck
        p.box((x, DECK_Y - 0.16, back + 0.10), (0.14, 0.12, 0.16), m["rail"])
    # low beams: the Drone lifts off toward the Ring over them
    p.box((0, DECK_Y - 0.32, back), (1.90, 0.10, 0.10), m["metal"])
    p.tube((-0.98, 0.70, back), (0.98, 0.70, back), 0.04, m["rail"])
    # the charging arm, folded out of the flight path on the right
    p.slab((1.30, 0.90, -0.35), (0.30, 0.34), (0.24, 0.28), 1.52, m["panel"], 0.04)
    p.box((1.30, 0.10, -0.35), (0.40, 0.12, 0.44), m["metal"])
    p.tube((1.30, 1.66, -0.35), (1.30, 2.22, -0.35), 0.055, m["rail"], 14)
    p.tube((1.30, 2.22, -0.35), (0.92, 2.40, -0.16), 0.040, m["rail"], 12)
    p.slab((1.30, 2.22, -0.35), (0.16, 0.16), (0.16, 0.16), 0.14, m["metal"], 0.03)
    p.slab((0.90, 2.38, -0.15), (0.12, 0.12), (0.16, 0.16), 0.14, m["hazard"], 0.03)
    # the charging cable hangs from the arm back to its post
    points = []
    for k in range(9):
        t = k / 8.0
        sag = -0.42 * 4 * t * (1 - t)
        points.append((0.92 + 0.40 * t, 2.30 - 0.55 * t + sag, -0.15 - 0.10 * t))
    for a, b in zip(points, points[1:]):
        p.tube(a, b, 0.018, m["panel"], 8)
    return p.finish(0.008)


def build_console(m):
    """The technician's desk on the station's right: a pedestal with a sloped control top."""
    p = Part("StationConsole", [m["metal"], m["panel"], m["rail"], m["hazard"]])
    x = 1.72
    p.slab((x, 0.05, 0.10), (0.70, 0.56), (0.70, 0.56), 0.10, m["metal"], 0.08)
    p.slab((x, 0.50, 0.06), (0.52, 0.38), (0.44, 0.30), 0.80, m["panel"], 0.05)
    p.loft(
        [
            [(x - 0.36, 0.90, 0.36), (x + 0.36, 0.90, 0.36), (x + 0.36, 0.90, -0.14), (x - 0.36, 0.90, -0.14)],
            [(x - 0.36, 0.98, 0.36), (x + 0.36, 0.98, 0.36), (x + 0.36, 1.18, -0.14), (x - 0.36, 1.18, -0.14)],
        ],
        m["metal"],
    )
    # the monitor's back plate and its stalk
    p.box((x, 1.30, -0.12), (0.08, 0.30, 0.06), m["rail"])
    p.box((x, 1.56, -0.13), (0.74, 0.46, 0.07), m["metal"])
    # keys on the sloped top
    for row in range(2):
        for k in range(6):
            z = 0.24 - 0.12 * row
            y = 0.98 + (0.36 - z) * 0.4 + 0.012
            p.box((x - 0.25 + 0.10 * k, y, z), (0.06, 0.03, 0.06), m["rail"])
    return p.finish(0.008)


def build_lights(m):
    """Everything that glows with the Drone's state: bars, pad edge lamps and the beacon."""
    p = Part("StationLights", [m["glow"]])
    for side in (-1, 1):
        p.box((side * 0.98, 2.18, -0.69), (0.07, 0.86, 0.05), m["glow"])
        p.box((side * 0.62, DECK_Y - 0.18, 0.735), (0.42, 0.035, 0.03), m["glow"])
        for z in (-0.42, 0.42):
            p.slab((side * 0.92, DECK_Y + 0.008, z), (0.10, 0.10), (0.06, 0.06), 0.035, m["glow"], 0.02)
        for x in (0.42, 0.78):
            p.slab((side * x, DECK_Y + 0.008, 0.58), (0.08, 0.08), (0.05, 0.05), 0.03, m["glow"], 0.016)
    p.slab((1.30, 2.33, -0.35), (0.10, 0.10), (0.06, 0.06), 0.09, m["glow"], 0.02)
    return p.finish(0.006)


def build_screens(m):
    """The technician's monitor: dark glass with a list, a gauge and a chart on it."""
    p = Part("StationScreens", [m["screen"], m["readout"]])
    p.box((1.72, 1.56, -0.088), (0.64, 0.36, 0.02), m["screen"])
    front = -0.075
    for k, width in enumerate((0.20, 0.14, 0.17, 0.10, 0.15)):
        p.box((1.45 + width / 2, 1.69 - 0.055 * k, front), (width, 0.014, 0.006), m["readout"])
    for k, height in enumerate((0.05, 0.09, 0.07, 0.13, 0.17, 0.12, 0.20)):
        p.box((1.75 + 0.042 * k, 1.42 + height / 2, front), (0.024, height, 0.006), m["readout"])
    p.box((1.72, 1.405, front), (0.56, 0.008, 0.006), m["readout"])
    return p.finish(0.0)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = {
        "metal": material("StationMetal", (0.17, 0.17, 0.17), 0.5, 0.5),
        "panel": material("StationPanel", (0.23, 0.25, 0.20), 0.3, 0.6),
        "deck": material("StationDeck", (0.30, 0.29, 0.27), 0.5, 0.5),
        "rail": material("StationRail", (0.40, 0.38, 0.35), 0.6, 0.4),
        "hazard": material("StationHazard", (0.60, 0.42, 0.06), 0.1, 0.5),
        "glow": material("StationGlow", (0.10, 0.30, 0.50), 0.0, 0.3, emission=(0.35, 0.7, 1.0)),
        "screen": material("StationScreen", (0.03, 0.08, 0.05), 0.0, 0.3, emission=(0.01, 0.04, 0.02)),
        "readout": material("StationReadout", (0.10, 0.30, 0.15), 0.0, 0.3, emission=(0.2, 0.6, 0.3)),
    }
    build_base(m)
    build_deck(m)
    build_gantry(m)
    build_console(m)
    build_lights(m)
    build_screens(m)
    pad = bpy.data.objects.new("DronePad", None)
    pad.location = to_blender(0.0, DECK_Y + SKID, 0.0)
    bpy.context.collection.objects.link(pad)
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
