"""Builds the director's desk (what the Office opens on) in Blender.

Run with Blender 4.2 or later (or the `bpy` Python module):
    blender --background --python tools/office/build_office_desk.py
    python tools/office/build_office_desk.py           (with `pip install bpy`)

Writes art/3d/office/office_desk.glb (what the game loads), art/3d/office/desk_shade.png (the soft
shade things cast on the desk top, baked once) and art/3d/office/source/office_desk.blend (to open
and tweak; re-export by running this again). `--no-bake` leaves the shade as it is.

Conventions (match src/scenes/stations/office_desk/office_desk_3d.gd):
- One unit is about 6 cm. The origin is the middle of the desk top; +X right, +Y up, +Z toward
  the player.
- Materials are placeholders: the game swaps them by name (Desk*).
- Everything the player can click hangs from an empty with its name: Board, Orders, Ledger, Photo1 to
  Photo3, Files, Documents, Personnel, Log, Phone, Globe, Ring.
- Page* are the sheets the game draws on, one picture over each (UV 0 to 1). RingSeat is where the
  game stands its own Ring.
- Paper1 to Paper3 lie in the tray, one for each unread document; File1 to File3 are the
  candidates' files, the first on top.
"""

import math
import os
import sys

import bpy  # noqa: I001  (bpy must load before bmesh)
import bmesh
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "3d", "office")
OUT_GLB = os.path.join(OUT, "office_desk.glb")
OUT_SHADE = os.path.join(OUT, "desk_shade.png")
OUT_BLEND = os.path.join(OUT, "source", "office_desk.blend")

# half the desk's length (its ends are past the widest screen), its back and front edges
HALF = 42.0
BACK, FRONT = -8.2, 9.0
# the part of the desk top that carries baked shade: x from and to, over the desk's whole depth
SHADE_X = 18.0
WALL_Z = -10.6

# game frame (x right, y up, z to the player) to Blender's
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))

MATS = {}


def place(x, y, z, yaw=0.0, pitch=0.0, roll=0.0):
    """A frame in the game's axes: moved, turned about up, leant toward the player, rolled."""
    return (
        Matrix.Translation((x, y, z))
        @ Matrix.Rotation(math.radians(yaw), 4, "Y")
        @ Matrix.Rotation(math.radians(pitch), 4, "X")
        @ Matrix.Rotation(math.radians(roll), 4, "Z")
    )


def material(name, colour, metallic=0.0, roughness=0.6):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*colour, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return m


def outline(w, d, r, y, steps=6, at=(0.0, 0.0)):
    """A w x d rectangle with corners of radius r at height y, seen from above."""
    points = []
    r = max(min(r, w / 2 - 1e-4, d / 2 - 1e-4), 1e-4)
    for cx, cz, start in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(steps + 1):
            t = math.radians(start + 90 * k / steps)
            points.append(
                (
                    at[0] + cx * (w / 2 - r) + r * math.cos(t),
                    y,
                    at[1] + cz * (d / 2 - r) + r * math.sin(t),
                )
            )
    return points


def circle(r, y, sides):
    return [
        (r * math.cos(2 * math.pi * k / sides), y, r * math.sin(2 * math.pi * k / sides))
        for k in range(sides)
    ]


class Part:
    """One object under construction, in its own frame: x right, y up, z to the player."""

    def __init__(self, name, frame=None):
        self.name = name
        self.frame = frame or Matrix.Identity(4)
        self.slots = []
        self.bm = bmesh.new()

    def slot(self, mat):
        if mat not in self.slots:
            self.slots.append(mat)
        return self.slots.index(mat)

    def skin(self, rings, mat, frame=None, bottom=True, top=True):
        """A surface through rings of points; bottom and top close its ends."""
        slot = self.slot(mat)
        frame = frame or Matrix.Identity(4)
        made = [[self.bm.verts.new(frame @ Vector(p)) for p in ring] for ring in rings]
        n = len(made[0])
        faces = []
        if bottom:
            faces.append(self.bm.faces.new(made[0]))
        if top:
            faces.append(self.bm.faces.new(made[-1]))
        for low, high in zip(made, made[1:]):
            for k in range(n):
                quad = (low[k], low[(k + 1) % n], high[(k + 1) % n], high[k])
                faces.append(self.bm.faces.new(quad))
        for f in faces:
            f.material_index = slot

    def block(self, at, w, h, d, mat, r=0.05, taper=0.0, turn=None):
        """A block standing at (x, y, z), its top smaller by taper, turned by turn."""
        rings = [outline(w, d, r, 0.0), outline(w - taper, d - taper, r, h)]
        self.skin(rings, mat, Matrix.Translation(at) @ (turn or Matrix.Identity(4)))

    def turned(self, at, profile, mat, sides=48, top=True, turn=None):
        """A lathe-turned shape: profile is a list of (radius, height)."""
        frame = Matrix.Translation(at) @ (turn or Matrix.Identity(4))
        self.skin([circle(r, y, sides) for r, y in profile], mat, frame, top=top)

    def tube(self, points, radius, mat, sides=14):
        """A round bar through points; radius is a number or one for each point."""
        rings = []
        normal = None
        for i, p in enumerate(points):
            a = Vector(points[max(i - 1, 0)])
            b = Vector(points[min(i + 1, len(points) - 1)])
            ax = (b - a).normalized()
            if normal is None:
                normal = ax.cross(Vector((1, 0, 0)) if abs(ax.x) < 0.9 else Vector((0, 1, 0)))
            u = (normal - ax * normal.dot(ax)).normalized()
            normal = u
            w = ax.cross(u)
            r = radius[i] if isinstance(radius, (list, tuple)) else radius
            rings.append(
                [
                    tuple(
                        Vector(p)
                        + (
                            u * math.cos(2 * math.pi * k / sides)
                            + w * math.sin(2 * math.pi * k / sides)
                        )
                        * r
                    )
                    for k in range(sides)
                ]
            )
        self.skin(rings, mat)

    def finish(self, bevel=0.02, segments=2, smooth=40):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.transform(TO_BLENDER)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for name in self.slots:
            mesh.materials.append(MATS[name])
        obj = add(self.name, mesh, self.frame)
        if bevel > 0:
            mod = obj.modifiers.new("Bevel", "BEVEL")
            mod.width = bevel
            mod.segments = segments
            mod.limit_method = "ANGLE"
            mod.angle_limit = math.radians(40)
            mod.harden_normals = True
        for poly in mesh.polygons:
            poly.use_smooth = True
        mesh.set_sharp_from_angle(angle=math.radians(smooth))
        box_uv(mesh)
        return obj


def add(name, data, frame):
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.matrix_world = TO_BLENDER @ frame @ TO_BLENDER.inverted()
    return obj


def box_uv(mesh):
    """One UV unit for each unit of length, projected along each face's main axis."""
    layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        n = [abs(v) for v in poly.normal]
        a, b = [i for i in range(3) if i != n.index(max(n))]
        for loop in poly.loop_indices:
            co = mesh.vertices[mesh.loops[loop].vertex_index].co
            layer.data[loop].uv = (co[a], co[b])


def page(name, frame, w, d, lift=0.0, steps=10, mat="page"):
    """A sheet the game draws on: w x d, its near right corner lifted by lift."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    grid = []
    for j in range(steps + 1):
        row = []
        for i in range(steps + 1):
            u, v = i / steps, j / steps
            corner = max(0.0, u + v - 1.15) / 0.85
            up = lift * corner * corner
            row.append((bm.verts.new(((u - 0.5) * w, up, (v - 0.5) * d)), u, v))
        grid.append(row)
    for j in range(steps):
        for i in range(steps):
            corners = [grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]]
            face = bm.faces.new([c[0] for c in corners])
            face.smooth = True
            for loop, corner in zip(face.loops, corners):
                loop[uv].uv = (corner[1], 1.0 - corner[2])
    bm.transform(TO_BLENDER)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(MATS[mat])
    return add(name, mesh, frame)


def group(name, build):
    """Runs build and hangs what it makes from an empty called name."""
    before = set(bpy.data.objects)
    build()
    made = [o for o in bpy.data.objects if o not in before]
    kit = add(name, None, Matrix.Identity(4))
    for obj in made:
        if obj.parent is None:
            obj.parent = kit


# ------------------------------------------------------------------ the room


def desk_top():
    """The top: a sheet of its own with a second UV for the baked shade, over a moulded edge."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    shade = bm.loops.layers.uv.new("Shade")
    xs = [-HALF, -SHADE_X, SHADE_X, HALF]
    for x0, x1 in zip(xs, xs[1:]):
        corners = [(x0, BACK), (x0, FRONT), (x1, FRONT), (x1, BACK)]
        face = bm.faces.new([bm.verts.new((x, 0.0, z)) for x, z in corners])
        for loop, (x, z) in zip(face.loops, corners):
            loop[uv].uv = (x, z)
            u = (x + SHADE_X) / (SHADE_X * 2)
            loop[shade].uv = (min(max(u, 0.001), 0.999), 1.0 - (z - BACK) / (FRONT - BACK))
    bm.transform(TO_BLENDER)
    mesh = bpy.data.meshes.new("DeskTop")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(MATS["top"])
    return add("DeskTop", mesh, Matrix.Identity(4))


def room():
    desk_top()
    p = Part("DeskEdge")
    # the moulding along the back, with a brass gallery rail on small posts
    p.block((0, -0.9, BACK - 0.25), HALF * 2, 1.05, 0.5, "wood", 0.02)
    p.block((0, -1.4, FRONT + 0.2), HALF * 2, 1.36, 0.5, "wood", 0.02)
    p.tube([(-HALF, 0.62, BACK - 0.22), (HALF, 0.62, BACK - 0.22)], 0.075, "brass", 12)
    x = -HALF + 1.0
    while x < HALF:
        p.turned(
            (x, 0.14, BACK - 0.22),
            [(0.16, 0.0), (0.16, 0.05), (0.07, 0.10), (0.06, 0.34), (0.11, 0.40), (0.11, 0.55)],
            "brass",
            16,
        )
        x += 4.0
    p.finish(0.05)
    w = Part("Wall")
    # painted steel panels between ribs, a dado rail low down
    w.block((0, -9.0, WALL_Z - 0.6), 100.0, 26.0, 0.5, "wall", 0.01)
    x = -50.0
    while x <= 50.0:
        w.block((x, -9.0, WALL_Z - 0.12), 0.55, 26.0, 0.26, "rib", 0.04)
        for k in range(9):
            y = 0.8 + 1.15 * k
            tip = Matrix.Rotation(math.radians(90), 4, "X")
            w.turned((x, y, WALL_Z + 0.0), [(0.10, 0.0), (0.09, 0.05), (0.04, 0.08)], "rib", 10, turn=tip)
        x += 5.0
    w.block((0, 0.15, WALL_Z - 0.05), 100.0, 0.35, 0.4, "rib", 0.05)
    w.finish(0.03)


# ------------------------------------------------------------------ what lies on the desk


def board():
    """The cork board on the wall: a wooden frame, three pinned cards."""
    frame = place(1.6, 2.5, WALL_Z + 0.30, 0, 90)
    w, h = 14.4, 4.3
    b = Part("BoardFrame", frame)
    b.block((0, 0, 0), w - 0.3, 0.14, h - 0.3, "cork", 0.02)
    for sx, sz, lw, ld in ((0, -1, w + 0.3, 0.42), (0, 1, w + 0.3, 0.42), (-1, 0, 0.42, h + 0.3), (1, 0, 0.42, h + 0.3)):
        b.block((sx * w / 2, 0, sz * h / 2), lw, 0.36, ld, "wood", 0.03, 0.10)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b.turned((sx * w / 2, 0.36, sz * h / 2), [(0.12, 0.0), (0.11, 0.05), (0.05, 0.08)], "brass", 16)
    b.finish(0.04)
    for k, turn in enumerate((1.4, -1.0, 0.8)):
        at = frame @ place(-4.55 + 4.55 * k, 0.17, 0.02, turn, 0, 0)
        group("Card%d" % (k + 1), lambda: card(k + 1, at))


    # the opening orders hang over the first two places while they last
    group("Orders", lambda: orders(frame @ place(-2.27, 0.17, 0.02, 0.7)))


def card(number, at):
    page("PageCard%d" % number, at @ place(0, 0.03, 0), 4.20, 2.864, 0.16)
    pin("Pin%d" % number, at @ place(1.0, 0.03, -1.32))


def orders(at):
    page("PageOrders", at @ place(0, 0.05, 0), 8.75, 2.864, 0.16)
    for k in (-1, 1):
        pin("PinOrders%d" % (k + 2), at @ place(4.05 * k, 0.05, -1.16))


def pin(name, at):
    pin = Part(name, at)
    pin.turned(
        (0, 0, 0),
        [(0.05, 0.0), (0.05, 0.10), (0.15, 0.12), (0.16, 0.18), (0.10, 0.22), (0.10, 0.36), (0.15, 0.40), (0.14, 0.46), (0.05, 0.49)],
        "pin",
        20,
    )
    pin.finish(0.0)


def lamp():
    """A banker's lamp: a turned brass foot and stem, a green glass shade, a pull chain."""
    x, z = -10.6, -5.5
    p = Part("LampBody", place(x, 0, z))
    p.turned(
        (0, 0, 0),
        [(1.55, 0.0), (1.55, 0.14), (1.42, 0.24), (1.36, 0.30), (0.95, 0.42), (0.55, 0.52), (0.34, 0.68), (0.24, 0.9), (0.20, 1.2), (0.30, 1.34), (0.30, 1.46), (0.17, 1.60), (0.14, 2.2), (0.14, 3.2), (0.22, 3.3), (0.22, 3.42), (0.12, 3.5), (0.12, 4.3)],
        "brass",
        56,
    )
    # the arms that carry the shade, and the caps on its ends
    p.tube([(-2.72, 4.30, 0.25), (-2.72, 4.62, 0.10), (0, 4.62, 0.0), (2.72, 4.62, 0.10), (2.72, 4.30, 0.25)], 0.085, "brass")
    for sx in (-1, 1):
        side = Matrix.Rotation(math.radians(-90 * sx), 4, "Z")
        p.turned((sx * 2.72, 4.28, 0.25), [(0.30, 0.0), (0.26, 0.08), (0.12, 0.16), (0.10, 0.26), (0.04, 0.32)], "brass", 24, turn=side)
    # the lit tube under the shade, and the chain
    chain = []
    for k in range(9):
        chain.append((1.5, 3.95 - 0.20 * k, 0.35))
    p.tube(chain, 0.022, "brass", 8)
    p.turned((1.5, 2.18, 0.35), [(0.03, 0.0), (0.09, 0.05), (0.09, 0.14), (0.03, 0.2)], "brass", 16)
    p.finish(0.0)
    bulb = Part("LampBulb", place(x, 0, z))
    bulb.tube([(-2.2, 4.02, 0.28), (2.2, 4.02, 0.28)], 0.24, "bulb", 20)
    bulb.finish(0.0)
    shade = Part("LampShade", place(x, 4.02, z + 0.25))
    # an arch of glass from the back lip over the top to the front lip, thick enough to be seen
    outer, inner = [], []
    for k in range(25):
        t = math.radians(-8 + 196 * k / 24)
        flare = 1.0 + 0.10 * abs(math.cos(t)) ** 3
        outer.append((1.32 * math.cos(t) * flare, 1.0 * math.sin(t)))
        inner.append((1.24 * math.cos(t) * flare, 0.92 * math.sin(t)))
    line = outer + inner[::-1]
    rings = []
    for sx, shrink in ((-2.62, 0.90), (-2.55, 0.97), (-2.42, 1.0), (2.42, 1.0), (2.55, 0.97), (2.62, 0.90)):
        rings.append([(sx, y * shrink, zz * shrink) for zz, y in line])
    shade.skin(rings, "glass")
    # the glass that closes its ends
    for sx in (-1, 1):
        rings = [[(sx * (2.60 + dx), y * 0.90, zz * 0.90) for zz, y in outer] for dx in (0.0, 0.04)]
        shade.skin(rings, "glass")
    # the white lining shows as a lit edge along the front
    front = [(-2.55 + 0.51 * k, -0.15, 1.40) for k in range(11)]
    shade.tube(front, 0.055, "bulb", 12)
    shade.finish(0.0, smooth=50)


def globe():
    """The star globe: every place known. Its sphere shows a painted sky (UV by longitude)."""
    x, z = -5.7, -5.7
    p = Part("GlobeStand", place(x, 0, z))
    p.turned(
        (0, 0, 0),
        [(1.18, 0.0), (1.18, 0.12), (1.08, 0.20), (0.98, 0.24), (0.60, 0.34), (0.30, 0.46), (0.22, 0.60), (0.30, 0.72), (0.20, 0.84), (0.16, 1.0)],
        "wood",
        48,
    )
    p.turned((0, 1.0, 0), [(0.22, 0.0), (0.22, 0.10), (0.12, 0.16)], "brass", 24)
    centre = Vector((0, 2.75, 0))
    tilt = Matrix.Rotation(math.radians(-23), 4, "Z")
    arc = []
    for k in range(41):
        t = math.radians(-96 + 192 * k / 40)
        arc.append(tuple(centre + tilt @ Vector((1.68 * math.cos(t), 1.68 * math.sin(t), 0))))
    p.tube(arc, 0.085, "brass", 12)
    for k in (-1, 1):
        at = centre + tilt @ Vector((0, 1.54 * k, 0))
        p.turned(tuple(at), [(0.07, -0.16), (0.12, -0.05), (0.12, 0.08), (0.05, 0.2)], "brass", 16, turn=tilt)
    p.finish(0.0)
    bm = bmesh.new()
    bm.loops.layers.uv.new("UVMap")
    bmesh.ops.create_uvsphere(bm, u_segments=64, v_segments=32, radius=1.5, calc_uvs=True)
    for f in bm.faces:
        f.smooth = True
    mesh = bpy.data.meshes.new("GlobeBall")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(MATS["globe"])
    add("GlobeBall", mesh, place(x, 2.75, z) @ tilt)


def phone():
    """The red telephone: the line to the factions."""
    frame = place(1.5, 0, -5.7, -6)
    p = Part("PhoneBody", frame)
    p.block((0, 0, 0), 2.9, 0.12, 2.5, "black", 0.35)
    # the body, wide at the foot and leaning back to the cradle
    rings = []
    for y, w, d, back in (
        (0.10, 2.80, 2.40, 0.0), (0.34, 2.78, 2.38, 0.0), (0.60, 2.56, 2.12, -0.10),
        (0.86, 2.20, 1.72, -0.26), (1.10, 1.86, 1.34, -0.42), (1.30, 1.64, 1.10, -0.50), (1.38, 1.50, 0.98, -0.52),
    ):
        rings.append(outline(w, d, 0.42, y, 8, (0, back)))
    p.skin(rings, "red")
    # the cradle's four horns
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.tube(
                [(sx * 0.62, 1.30, -0.52 + sz * 0.26), (sx * 0.70, 1.56, -0.52 + sz * 0.36), (sx * 0.74, 1.80, -0.52 + sz * 0.42)],
                [0.13, 0.11, 0.07], "red", 14)
    # the dial on its sloping front: a steel plate, ten holes, a middle card
    slope = Matrix.Rotation(math.radians(47), 4, "X")
    face = Vector((0, 0.80, 0.64))
    p.turned(tuple(face), [(0.90, -0.10), (0.90, 0.03), (0.84, 0.08), (0.80, 0.05)], "chrome", 56, turn=slope)
    p.turned(tuple(face), [(0.78, 0.05), (0.78, 0.06)], "bone", 56, turn=slope)
    p.turned(tuple(face), [(0.74, 0.10), (0.74, 0.14), (0.70, 0.16)], "red", 56, turn=slope)
    for k in range(10):
        t = math.radians(-60 - 30 * k)
        at = face + slope @ Vector((0.52 * math.cos(t), 0.150, 0.52 * math.sin(t)))
        p.turned(tuple(at), [(0.135, 0.0), (0.135, 0.02), (0.115, 0.022)], "bone", 20, turn=slope)
        p.turned(tuple(at), [(0.05, 0.02), (0.05, 0.03)], "black", 10, turn=slope)
    p.turned(tuple(face), [(0.27, 0.15), (0.27, 0.19), (0.24, 0.20)], "chrome", 32, turn=slope)
    p.turned(tuple(face), [(0.21, 0.19), (0.21, 0.205)], "bone", 32, turn=slope)
    stop = face + slope @ Vector((0.66, 0.10, 0.40))
    p.tube([tuple(stop), tuple(stop + slope @ Vector((-0.10, 0.12, -0.05)))], 0.035, "chrome", 8)
    # the handset over the cradle
    bar = []
    for k in range(21):
        t = -1 + 2 * k / 20
        bar.append((1.42 * t, 2.12 - 0.20 * t * t, -0.52))
    p.tube(bar, [0.21 + 0.05 * abs(-1 + k / 10) ** 2 for k in range(21)], "red", 20)
    for sx in (-1, 1):
        lean = Matrix.Rotation(math.radians(8 * sx), 4, "Z")
        p.turned((sx * 1.50, 1.42, -0.52), [(0.44, 0.0), (0.50, 0.03), (0.52, 0.16), (0.46, 0.30), (0.33, 0.46), (0.25, 0.60), (0.20, 0.72)], "red", 36, turn=lean)
        p.turned((sx * 1.50, 1.40, -0.52), [(0.38, 0.0), (0.38, 0.03)], "black", 30, turn=lean)
    # the coiled cord, from the handset round to the back
    cord = []
    turns = 26
    for k in range(turns * 10 + 1):
        s = k / (turns * 10)
        a = Vector((-1.62, 1.40, -0.55)).lerp(Vector((-2.05, 0.17, 0.10)), min(s * 2.2, 1.0))
        if s > 1 / 2.2:
            q = (s - 1 / 2.2) / (1 - 1 / 2.2)
            a = Vector((-2.05 - 0.35 * math.sin(q * math.pi), 0.17, 0.10 - 1.15 * q)) + Vector((0.75 * q * q, 0, 0))
        t = 2 * math.pi * turns * s
        cord.append((a.x + 0.10 * math.cos(t), a.y + 0.05 * math.sin(t) + 0.03, a.z + 0.10 * math.sin(t)))
    p.tube(cord, 0.032, "black", 7)
    p.finish(0.0)


def ring_stand():
    """The stand for the model of the Ring: a turned wooden foot with a brass cradle."""
    x, z = 6.9, -5.9
    p = Part("RingStand", place(x, 0, z, -14))
    p.turned((0, 0, 0), [(1.45, 0.0), (1.45, 0.16), (1.34, 0.26), (1.26, 0.30), (1.10, 0.46), (0.98, 0.50)], "wood", 56)
    p.block((0, 0.50, 0), 1.5, 0.12, 0.72, "brass", 0.10)
    for sx in (-1, 1):
        p.tube([(sx * 0.42, 0.60, 0.30), (sx * 0.52, 0.86, 0.32), (sx * 0.56, 1.02, 0.34)], 0.06, "brass", 10)
        p.tube([(sx * 0.42, 0.60, -0.30), (sx * 0.52, 0.86, -0.32), (sx * 0.56, 1.02, -0.34)], 0.06, "brass", 10)
    p.block((0, 0.18, 1.24), 0.95, 0.03, 0.05, "brass", 0.02)
    p.finish(0.02)
    add("RingSeat", None, place(x, 2.14, z, -14))


def label(name, frame, w, d):
    """A paper label in a brass holder, facing up in frame."""
    p = Part(name + "Holder", frame)
    p.block((0, 0, 0), w + 0.26, 0.05, d + 0.26, "brass", 0.06)
    for sx in (-1, 1):
        p.turned((sx * (w / 2 + 0.26), 0, 0), [(0.13, 0.0), (0.12, 0.05), (0.05, 0.07)], "brass", 14)
    p.finish(0.02)
    page("Page" + name, frame @ place(0, 0.056, 0), w, d, 0.0, 1)


def tray():
    """The letter tray: two steel decks, the unread documents on the top one."""
    frame = place(11.6, 0, -5.3, -5)
    p = Part("TrayBody", frame)
    w, d = 4.9, 3.7
    for y in (0.16, 1.26):
        p.block((0, y, 0), w, 0.07, d, "steel", 0.12)
        for sx in (-1, 1):
            p.block((sx * w / 2, y, -0.05), 0.09, 0.70, d - 0.25, "steel", 0.03)
        p.block((0, y, -d / 2), w, 0.70, 0.09, "steel", 0.03)
        # the front: low, with a dip in the middle to take papers out
        for sx in (-1, 1):
            p.block((sx * 1.75, y, d / 2 - 0.05), 1.35, 0.42, 0.09, "steel", 0.03)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.tube([(sx * (w / 2 - 0.02), 0.0, sz * (d / 2 - 0.12)), (sx * (w / 2 - 0.02), 2.02, sz * (d / 2 - 0.12))], 0.10, "brass", 14)
            p.turned((sx * (w / 2 - 0.02), 2.0, sz * (d / 2 - 0.12)), [(0.13, 0.0), (0.16, 0.08), (0.10, 0.18), (0.03, 0.21)], "brass", 16)
    # what is read and filed, below
    for k in range(5):
        p.block((0.04 * math.sin(k * 4), 0.24 + 0.05 * k, 0.05 * math.cos(k * 3)), 4.1, 0.045, 3.1, "paper", 0.01, 0.0, Matrix.Rotation(math.radians(2 * math.sin(k * 5)), 4, "Y"))
    p.finish(0.015)
    label("Documents", frame @ place(0, 0.95, d / 2 + 0.02, 0, 90), 2.9, 0.62)
    for k in range(3):
        at = frame @ place(0.10 * math.sin(k * 4 + 1), 1.34 + 0.12 * k, 0.10 * math.cos(k * 3), 3.5 * math.sin(k * 5 + 2))
        q = Part("PaperStack%d" % (k + 1), at)
        q.block((0, 0, 0), 4.15, 0.10, 3.10, "paper", 0.01)
        q.finish(0.0)
        page("Paper%d" % (k + 1), at @ place(0, 0.104, 0), 4.15, 3.10, 0.10, 8, "letter")


def card_box():
    """The personnel cards: a wooden box, dividers with coloured tabs, a brass label."""
    frame = place(11.9, 0, 0.1, -5)
    p = Part("CardBox", frame)
    w, d, h = 4.4, 3.0, 1.35
    p.block((0, 0, 0), w + 0.16, 0.12, d + 0.16, "wood", 0.05)
    for sz, tall in ((-1, h + 0.35), (1, h)):
        p.block((0, 0.10, sz * (d / 2 - 0.09)), w, tall, 0.18, "wood", 0.03)
    for sx in (-1, 1):
        p.block((sx * (w / 2 - 0.09), 0.10, 0), 0.18, h + 0.05, d - 0.2, "wood", 0.03)
    lean = Matrix.Rotation(math.radians(-9), 4, "X")
    tabs = ["blue", "orange", "green", "violet", "crimson"]
    for k in range(15):
        z = -1.12 + 0.155 * k
        tall = 1.62 + 0.05 * math.sin(k * 7)
        p.block((0.03 * math.sin(k * 5), 0.14, z), 3.85, tall, 0.07, "paper" if k % 3 else "manila", 0.02, 0.0, lean)
        if k % 3 == 0:
            top = Vector((-1.35 + 0.68 * (k // 3), 0.14, z)) + lean @ Vector((0, tall - 0.03, 0))
            p.block(tuple(top), 0.62, 0.34, 0.075, tabs[k // 3], 0.02, 0.0, lean)
    p.finish(0.02)
    label("Personnel", frame @ place(0, 0.80, d / 2 + 0.0, 0, 90), 2.9, 0.62)


def log_book():
    """The station log: a thick bound book, its pages, brass corners and a ribbon."""
    frame = place(10.5, 0, 4.6, 6)
    w, d, h = 4.4, 3.3, 0.62
    p = Part("LogBody", frame)
    for y in (0.0, h - 0.09):
        p.block((0.06, y, 0), w, 0.09, d, "cloth", 0.06)
    # the round spine, with raised bands
    spine = []
    for k in range(13):
        t = math.radians(90 + 180 * k / 12)
        spine.append((0.24 * math.cos(t), h / 2 + (h / 2) * math.sin(t)))
    p.skin([[(x - w / 2 + 0.10, y, z) for x, y in spine] for z in (-d / 2, d / 2)], "cloth")
    for z in (-1.2, -0.4, 0.4, 1.2):
        p.skin([[(x * 1.16 - w / 2 + 0.10, h / 2 + (y - h / 2) * 1.05, z + dz) for x, y in spine] for dz in (-0.05, 0.05)], "brass")
    p.block((0.02, 0.08, 0), w - 0.30, h - 0.16, d - 0.26, "pages", 0.02)
    for sz in (-1, 1):
        cx, cz = w / 2 + 0.06, sz * d / 2
        ring = [(cx + 0.02, cz + sz * 0.02), (cx - 0.62, cz + sz * 0.02), (cx + 0.02, cz - sz * 0.62)]
        p.skin([[(x, y, z) for x, z in ring] for y in (h - 0.02, h + 0.03)], "brass")
    p.tube([(1.2, h - 0.10, 1.55), (1.22, h - 0.14, 1.85), (1.28, 0.16, 1.98), (1.30, 0.03, 2.30)], [0.05, 0.05, 0.05, 0.05], "crimson", 6)
    p.finish(0.025)
    page("PageLog", frame @ place(0.12, h + 0.012, -0.35), 2.9, 1.16, 0.0, 1)


def clipboard():
    """The ledger: a sheet on a clipboard."""
    frame = place(-10.6, 0, 2.7, 6)
    p = Part("ClipBoard", frame)
    p.block((0, 0, 0), 4.5, 0.13, 6.3, "wood", 0.25)
    for k in range(3):
        p.block((0.03 * k, 0.13 + 0.015 * k, 0.25), 4.0, 0.014, 5.55, "paper", 0.01, 0.0, Matrix.Rotation(math.radians(0.8 * (k - 1)), 4, "Y"))
    # the clip: a sprung plate over a rolled hinge
    p.block((0, 0.15, -2.72), 2.1, 0.10, 0.70, "chrome", 0.10, 0.06)
    p.tube([(-0.95, 0.30, -2.86), (0.95, 0.30, -2.86)], 0.12, "chrome", 18)
    p.tube([(-0.55, 0.32, -2.90), (-0.50, 0.52, -3.20), (0.50, 0.52, -3.20), (0.55, 0.32, -2.90)], 0.05, "chrome", 10)
    p.finish(0.02)
    page("PageLedger", frame @ place(0, 0.185, 0.25), 4.0, 5.55, 0.22)


PHOTOS = ((-5.75, 0.02, -1.5, 6), (-1.15, 0.05, -2.1, -4), (-3.5, 0.09, 2.2, -3))


def photo(k):
    x, y, z, yaw = PHOTOS[k]
    at = place(x, y, z, yaw)
    p = Part("PhotoCard%d" % (k + 1), at)
    p.block((0, 0, 0), 4.2, 0.03, 3.75, "white", 0.03)
    p.finish(0.0)
    page("PagePhoto%d" % (k + 1), at @ place(0, 0.034, 0), 4.2, 3.75, 0.12)


def files():
    """The candidates' files on the leather blotter."""
    x, z = 4.6, 1.0
    p = Part("Blotter", place(x, 0, z))
    p.block((0, 0, 0), 7.0, 0.10, 7.0, "leather", 0.15)
    p.block((0, 0.10, 0), 6.0, 0.015, 6.6, "felt", 0.05)
    for sx in (-1, 1):
        p.block((sx * 3.10, 0.10, 0), 0.62, 0.05, 6.9, "leather", 0.06)
        for sz in (-1, 1):
            cx, cz = sx * 3.52, sz * 3.52
            ring = [(cx, cz), (cx - sx * 0.85, cz), (cx, cz - sz * 0.85)]
            p.skin([[(a, y, b) for a, b in ring] for y in (0.02, 0.17)], "brass")
    p.finish(0.02)
    for k, (dx, dz, yaw) in enumerate(((0.0, 0.1, 0.0), (-0.16, -0.05, 4.5), (0.14, 0.0, -4.0))):
        at = place(x + dx, 0.12 + 0.10 * (2 - k), z + dz, yaw)
        group("File%d" % (k + 1), lambda: one_file(k + 1, at))


def one_file(number, at):
    q = Part("Folder%d" % number, at)
    q.block((0, 0, 0), 4.5, 0.025, 6.0, "manila", 0.08)
    q.block((0.02, 0.025, 0.0), 4.3, 0.03, 5.75, "paper", 0.02)
    q.block((0, 0.06, 0), 4.5, 0.025, 6.0, "manila", 0.08)
    q.block((1.35, 0.06, -3.12), 1.45, 0.025, 0.5, "manila", 0.08)
    q.finish(0.0)
    if number > 1:
        return
    page("PageFile", at @ place(0, 0.088, 0), 4.44, 5.94, 0.10)
    clip = Part("FileClip", at @ place(-1.05, 0.10, -2.78))
    wire = [(0.0, 0.03, 0.62), (0.0, 0.03, -0.30), (0.05, 0.03, -0.38), (0.13, 0.03, -0.42), (0.21, 0.03, -0.38), (0.26, 0.03, -0.30), (0.26, 0.03, 0.42), (0.20, 0.03, 0.50), (0.15, 0.03, 0.52), (0.09, 0.03, 0.50), (0.05, 0.03, 0.42), (0.05, 0.03, -0.12)]
    clip.tube(wire, 0.022, "chrome", 8)
    clip.finish(0.0)


# ------------------------------------------------------------------ the baked shade


def bake_shade():
    """Bakes how much of the room's light reaches each spot of the desk top."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 96
    scene.world = bpy.data.worlds.new("World")
    scene.world.light_settings.distance = 5.0
    image = bpy.data.images.new("desk_shade", 1024, 512, alpha=False)
    image.colorspace_settings.name = "Non-Color"
    top = bpy.data.objects["DeskTop"]
    nodes = MATS["top"].node_tree.nodes
    node = nodes.new("ShaderNodeTexImage")
    node.image = image
    nodes.active = node
    # what comes and goes with the game must leave no mark
    for obj in bpy.data.objects:
        if obj.name.startswith(("Photo", "PagePhoto")):
            obj.hide_render = True
    bpy.ops.object.select_all(action="DESELECT")
    top.select_set(True)
    bpy.context.view_layer.objects.active = top
    top.data.uv_layers.active = top.data.uv_layers["Shade"]
    bpy.ops.object.bake(type="AO", margin=8, use_clear=True, uv_layer="Shade")
    image.filepath_raw = OUT_SHADE
    image.file_format = "PNG"
    image.save()
    nodes.remove(node)
    top.data.uv_layers.active = top.data.uv_layers["UVMap"]
    for obj in bpy.data.objects:
        obj.hide_render = False


def make_materials():
    looks = {
        "top": ("DeskTopWood", (0.28, 0.13, 0.06)),
        "wood": ("DeskWood", (0.25, 0.11, 0.05)),
        "brass": ("DeskBrass", (0.75, 0.52, 0.20), 0.9, 0.3),
        "steel": ("DeskSteel", (0.35, 0.40, 0.36), 0.4, 0.5),
        "chrome": ("DeskChrome", (0.6, 0.6, 0.58), 0.9, 0.25),
        "wall": ("DeskWall", (0.10, 0.15, 0.14)),
        "rib": ("DeskRib", (0.07, 0.11, 0.10)),
        "cork": ("DeskCork", (0.55, 0.32, 0.15)),
        "glass": ("DeskGlass", (0.02, 0.35, 0.16), 0.0, 0.1),
        "bulb": ("DeskBulb", (1.0, 0.85, 0.5)),
        "globe": ("DeskGlobe", (0.03, 0.06, 0.16), 0.0, 0.3),
        "red": ("DeskRed", (0.55, 0.02, 0.02), 0.0, 0.2),
        "black": ("DeskBlack", (0.02, 0.02, 0.02), 0.0, 0.4),
        "bone": ("DeskBone", (0.80, 0.75, 0.62), 0.0, 0.4),
        "pin": ("DeskPin", (0.6, 0.04, 0.03), 0.0, 0.25),
        "paper": ("DeskPaper", (0.80, 0.77, 0.66)),
        "pages": ("DeskPages", (0.70, 0.64, 0.50)),
        "white": ("DeskWhite", (0.88, 0.87, 0.82)),
        "manila": ("DeskManila", (0.70, 0.52, 0.27)),
        "leather": ("DeskLeather", (0.22, 0.07, 0.05)),
        "felt": ("DeskFelt", (0.05, 0.13, 0.09)),
        "cloth": ("DeskCloth", (0.03, 0.05, 0.20)),
        "blue": ("DeskBlue", (0.10, 0.30, 0.45)),
        "orange": ("DeskOrange", (0.70, 0.25, 0.05)),
        "green": ("DeskGreen", (0.15, 0.35, 0.12)),
        "violet": ("DeskViolet", (0.28, 0.16, 0.42)),
        "crimson": ("DeskCrimson", (0.50, 0.06, 0.06)),
        "page": ("DeskPage", (0.85, 0.82, 0.72)),
        "letter": ("DeskLetter", (0.85, 0.82, 0.72)),
    }
    for key, look in looks.items():
        MATS[key] = material(*look)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make_materials()
    room()
    lamp()
    group("Board", board)
    group("Ledger", clipboard)
    for k in range(3):
        group("Photo%d" % (k + 1), lambda: photo(k))
    group("Files", files)
    group("Documents", tray)
    group("Personnel", card_box)
    group("Log", log_book)
    group("Phone", phone)
    group("Globe", globe)
    group("Ring", ring_stand)
    os.makedirs(os.path.dirname(OUT_BLEND), exist_ok=True)
    if "--no-bake" not in sys.argv:
        bake_shade()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND, compress=True)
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
    print("wrote", OUT_GLB, os.path.getsize(OUT_GLB) // 1024, "kB")


main()
