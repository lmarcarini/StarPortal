"""Builds the portal console (the control panel in front of the open Ring) in Blender.

Run with Blender 4.2 or later (or the `bpy` Python module):
    blender --background --python tools/gate/build_portal_console.py
    python tools/gate/build_portal_console.py           (with `pip install bpy`)

Writes art/3d/gate/portal_console.glb (what the game loads) and
art/3d/gate/source/portal_console.blend (to open and tweak; re-export by running this again).

Conventions (match src/scenes/stations/portal_console/portal_console_3d.gd):
- Metres, in the camera's own frame: the origin is the player's eye, +X right, +Y up and -Z
  toward the Ring. The console hangs from the camera, so it always sits at the foot of the view.
- Materials are placeholders: the game swaps them by name (Console*).
- CutButton, CutGuard, ShutterLever, LaunchLever, TalkKey, MissionKey, DialNeedle, ToggleWorld and ToggleTeam are
  separate objects whose origins are their pivots. Screen* are the picture tubes, each with one
  picture over it (UV 0 to 1). The Lamp* objects are recoloured by the game.
- CommsKit, ShutterKit, DroneKit and GaugeKit hold the equipment that comes later; CommsCover,
  ShutterCover and DroneCover are the blank plates that close their places until then. GaugeSeat is the middle of
  the plasma jar, GaugeReading its small display.
- The wings run on past the edges of a wide screen, so the console never shows an end.
"""

import math
import os

import bpy  # noqa: I001  (bpy must load before bmesh)
import bmesh
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_GLB = os.path.join(ROOT, "art", "3d", "gate", "portal_console.glb")
OUT_BLEND = os.path.join(ROOT, "art", "3d", "gate", "source", "portal_console.blend")

# the fold between the desk and the upright board, seen from the eye
FOLD_Y = -0.70
FOLD_Z = -2.02
# how far the desk leans toward the player, the board leans back, the red button's box leans
DESK_PITCH = 20
BOARD_PITCH = 68
BOX_PITCH = 42
# half the width of the middle, of an inner section and of a wing, and how far wings turn in
MIDDLE = 0.215
INNER = 0.335
WING = 0.325
WING_YAW = 26
# how far a wing runs on, past its controls
RUN = 1.5
BOARD_H = 0.265
BOARD_OUT = 0.03

# game frame (x right, y up, z to the player) to Blender's
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def place(x, y, z, yaw=0.0, pitch=0.0):
    """A frame in the game's axes: moved, turned about up, then leant toward the player."""
    return (
        Matrix.Translation((x, y, z))
        @ Matrix.Rotation(math.radians(yaw), 4, "Y")
        @ Matrix.Rotation(math.radians(pitch), 4, "X")
    )


def material(name, colour, metallic, roughness):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*colour, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return m


def outline(w, d, r, y, steps=6):
    """A w x d rectangle with corners of radius r at height y, seen from above."""
    points = []
    for cx, cz, start in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(steps + 1):
            t = math.radians(start + 90 * k / steps)
            points.append((cx * (w / 2 - r) + r * math.cos(t), y, cz * (d / 2 - r) + r * math.sin(t)))
    return points


def circle(r, y, sides):
    return [
        (r * math.cos(2 * math.pi * k / sides), y, r * math.sin(2 * math.pi * k / sides))
        for k in range(sides)
    ]


class Part:
    """One object under construction, in its own frame: x right, y out of the panel, z down it."""

    def __init__(self, name, mats, frame):
        self.name = name
        self.mats = mats
        self.frame = frame
        self.slots = []
        self.bm = bmesh.new()

    def slot(self, mat):
        if mat not in self.slots:
            self.slots.append(mat)
        return self.slots.index(mat)

    def skin(self, rings, mat, at=(0, 0, 0), bottom=True, top=True):
        """A surface through rings of points; bottom and top close its ends."""
        slot = self.slot(mat)
        made = [
            [self.bm.verts.new((p[0] + at[0], p[1] + at[1], p[2] + at[2])) for p in ring]
            for ring in rings
        ]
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

    def block(self, at, w, h, d, mat, r=0.006, taper=0.0):
        """A block standing on the panel at (x, y, z), its top smaller by taper."""
        rings = [outline(w, d, r, 0.0), outline(w - taper, d - taper, r, h)]
        self.skin(rings, mat, at)

    def turned(self, at, profile, mat, sides=32, top=True):
        """A lathe-turned shape: profile is a list of (radius, height)."""
        self.skin([circle(r, y, sides) for r, y in profile], mat, at, top=top)

    def bezel(self, at, w, d, band, lift, mat, r=0.03):
        """A frame round an opening of w x d, rising to lift and falling into the opening."""
        rings = [
            outline(w + band * 2, d + band * 2, r + band, 0.0),
            outline(w + band * 2 - 0.006, d + band * 2 - 0.006, r + band, lift),
            outline(w + band, d + band, r + band * 0.5, lift + 0.004),
            outline(w, d, r, 0.002),
        ]
        self.skin(rings, mat, at, bottom=False, top=False)

    def screw(self, x, z, mat, y=0.0):
        self.turned((x, y, z), [(0.0085, 0.0), (0.0085, 0.003), (0.0055, 0.005)], mat, 12)

    def tube(self, points, radius, mat, sides=12):
        """A round cable or bar through points."""
        rings = []
        for i, p in enumerate(points):
            a = Vector(points[max(i - 1, 0)])
            b = Vector(points[min(i + 1, len(points) - 1)])
            ax = (b - a).normalized()
            ref = Vector((1, 0, 0)) if abs(ax.x) < 0.9 else Vector((0, 1, 0))
            u = ax.cross(ref).normalized()
            w = ax.cross(u)
            ring = []
            for k in range(sides):
                t = 2 * math.pi * k / sides
                ring.append(tuple(Vector(p) + (u * math.cos(t) + w * math.sin(t)) * radius))
            rings.append(ring)
        self.skin(rings, mat)

    def finish(self, bevel=0.003):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.transform(TO_BLENDER)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for name in self.slots:
            mesh.materials.append(self.mats[name])
        obj = add(self.name, mesh, self.frame)
        if bevel > 0:
            mod = obj.modifiers.new("Bevel", "BEVEL")
            mod.width = bevel
            mod.segments = 2
            mod.limit_method = "ANGLE"
            mod.angle_limit = math.radians(40)
            mod.harden_normals = True
        for poly in mesh.polygons:
            poly.use_smooth = True
        mesh.set_sharp_from_angle(angle=math.radians(40))
        box_uv(mesh)
        return obj


def add(name, data, frame):
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.matrix_world = TO_BLENDER @ frame @ TO_BLENDER.inverted()
    return obj


def box_uv(mesh):
    """One UV unit per metre, projected along each face's main axis."""
    layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        n = [abs(v) for v in poly.normal]
        a, b = [i for i in range(3) if i != n.index(max(n))]
        for loop in poly.loop_indices:
            co = mesh.vertices[mesh.loops[loop].vertex_index].co
            layer.data[loop].uv = (co[a], co[b])


def tube_screen(name, mats, frame, at, w, d, bulge=0.014, steps=14):
    """A picture tube: a w x d sheet bulging toward the player, one picture over it."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    grid = []
    for j in range(steps + 1):
        row = []
        for i in range(steps + 1):
            u, v = i / steps, j / steps
            lift = bulge * (1 - (2 * u - 1) ** 2) * (1 - (2 * v - 1) ** 2)
            row.append((bm.verts.new((at[0] + (u - 0.5) * w, at[1] + lift, at[2] + (v - 0.5) * d)), u, v))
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
    mesh.materials.append(mats["screen"])
    return add(name, mesh, frame)


# ---------------------------------------------------------------- the console's body


class Section:
    """One stretch of the console: its desk, its board, and the frames things are put in."""

    def __init__(self, name, mats, x, z, yaw, half, run=0.0):
        self.name = name
        self.mats = mats
        self.half = half
        # the length past the controls: to the left below zero, to the right above
        self.run = run
        self.desk = place(x, FOLD_Y, z, yaw, DESK_PITCH)
        self.board = place(x, FOLD_Y, z, yaw, BOARD_PITCH)
        # the board's frame starts at its middle: its z runs from the top edge to the fold
        self.board = self.board @ Matrix.Translation((0, BOARD_OUT, -BOARD_H / 2))

    def body(self):
        left = -self.half + min(self.run, 0.0)
        right = self.half + max(self.run, 0.0)
        middle, length = (left + right) / 2, right - left
        cells = [(0.0, self.half * 2)]
        if self.run:
            cells.append((math.copysign(self.half + abs(self.run) / 2, self.run), abs(self.run)))
        d = Part(self.name + "DeskBody", self.mats, self.desk)
        d.block((middle, -0.06, 0.30), length, 0.06, 0.70, "body", 0.004)
        for x, w in cells:
            d.block((x, 0.0, 0.158), w - 0.07, 0.007, 0.245, "plate", 0.014)
        d.tube([(left, 0.006, 0.014), (right, 0.006, 0.014)], 0.011, "bronze", 14)
        d.finish()
        b = Part(self.name + "BoardBody", self.mats, self.board)
        b.block((middle, -0.13, 0), length, 0.13, BOARD_H, "body", 0.012)
        for x, w in cells:
            b.block((x, 0.0, 0.002), w - 0.07, 0.006, BOARD_H - 0.045, "plate", 0.014)
            for sx in (-1, 1):
                for sz in (-1, 1):
                    b.screw(x + sx * (w / 2 - 0.050), sz * 0.092 + 0.002, "steel", 0.006)
        # the hood over the board: a lip toward the player, bronze on its edge
        top = -BOARD_H / 2 - 0.004
        b.block((middle, -0.12, top), length, 0.165, 0.026, "body", 0.008)
        b.tube([(left, 0.047, top), (right, 0.047, top)], 0.0075, "bronze", 12)
        b.finish()


def cheek_line():
    """The console's outline from the side, a little proud of it: (z, y) from the fold."""
    down = Vector((math.cos(math.radians(DESK_PITCH)), -math.sin(math.radians(DESK_PITCH))))
    desk_out = Vector((math.sin(math.radians(DESK_PITCH)), math.cos(math.radians(DESK_PITCH))))
    up = Vector((-math.cos(math.radians(BOARD_PITCH)), math.sin(math.radians(BOARD_PITCH))))
    out = Vector((math.sin(math.radians(BOARD_PITCH)), math.cos(math.radians(BOARD_PITCH))))
    proud, nose, crown = 0.020, BOARD_OUT + 0.066, BOARD_H + 0.030
    return [
        down * 0.66 + desk_out * proud,
        down * 0.110 + desk_out * proud,
        down * 0.080 + desk_out * (proud + 0.004),
        up * 0.030 + out * (BOARD_OUT + proud + 0.010),
        up * 0.055 + out * (BOARD_OUT + proud),
        up * (BOARD_H - 0.075) + out * (BOARD_OUT + proud),
        up * (BOARD_H - 0.045) + out * (BOARD_OUT + proud + 0.008),
        up * (BOARD_H - 0.018) + out * (nose - 0.004),
        up * (crown - 0.018) + out * nose,
        up * (crown - 0.004) + out * (nose - 0.008),
        up * crown + out * (nose - 0.026),
        up * crown - out * 0.125,
    ]


def cheek(mats, x, z, yaw):
    """The wall that closes a joint: it follows the console's outline, with a bronze edge."""
    p = Part("Cheek", mats, place(x, FOLD_Y, z, yaw))
    line = cheek_line()
    back = line[-1].x
    closed = [tuple(v) for v in line] + [(back, -0.45), (line[0].x, -0.45)]
    p.skin([[(sx * 0.016, y, z2) for z2, y in closed] for sx in (-1, 1)], "body")
    p.tube([(0, v.y, v.x) for v in line], 0.0135, "bronze", 16)
    p.finish(0.0)


# ---------------------------------------------------------------- what stands on it


def lamp(mats, name, frame, at, r=0.011):
    base = Part(name + "Ring", mats, frame)
    base.turned(at, [(r + 0.006, 0.0), (r + 0.006, 0.006), (r + 0.001, 0.008)], "bronze", 20)
    base.finish(0.001)
    x, y, z = at
    p = Part("Lamp" + name, mats, frame)
    p.turned((x, y + 0.005, z), [(r, 0.0), (r, 0.005), (r * 0.8, 0.011), (r * 0.4, 0.014)], "lamp", 18)
    p.finish(0.0)


def toggle(mats, name, frame, at, up):
    p = Part(name + "Base", mats, frame)
    p.turned(at, [(0.019, 0.0), (0.019, 0.006), (0.012, 0.009), (0.011, 0.014)], "steel", 6)
    p.finish(0.001)
    x, y, z = at
    t = Part(name, mats, frame @ Matrix.Translation((x, y + 0.010, z)) @ Matrix.Rotation(math.radians(-28 if up else 28), 4, "X"))
    t.turned((0, 0, 0), [(0.0045, 0.0), (0.0075, 0.042), (0.0085, 0.048), (0.006, 0.054)], "steel", 16)
    t.finish(0.0)


def knob(p, at, r=0.022):
    x, y, z = at
    p.turned(at, [(r + 0.007, 0.0), (r + 0.007, 0.004)], "steel", 28)
    p.turned((x, y + 0.004, z), [(r, 0.0), (r * 0.9, 0.024), (r * 0.72, 0.028)], "black", 14)
    p.block((x, y + 0.031, z - r * 0.4), 0.004, 0.003, r * 0.9, "bone", 0.001)


def keys(p, x, z, columns, rows, mat="bone", step=0.040, size=0.030):
    w, d = columns * step + 0.012, rows * step * 0.92 + 0.012
    p.block((x, 0.006, z), w, 0.004, d, "black", 0.008)
    for i in range(columns):
        for j in range(rows):
            at = (x + (i - (columns - 1) / 2) * step, 0.010, z + (j - (rows - 1) / 2) * step * 0.92)
            p.block(at, size, 0.015, size, mat, 0.005, 0.007)


def comms(s):
    """The left wing: a scope and a speaker on the board; channels and a microphone below."""
    m = s.mats
    b = Part("CommsBoard", m, s.board)
    b.bezel((-0.090, 0.006, 0.002), 0.30, 0.188, 0.018, 0.022, "bronze", 0.03)
    # the speaker: a bronze ring round a punched plate
    at = (0.200, 0.006, 0.002)
    b.turned(at, [(0.082, 0.0), (0.082, 0.012), (0.074, 0.016), (0.070, 0.005), (0.004, 0.004)], "bronze", 40)
    b.turned((0.200, 0.0115, 0.002), [(0.070, 0.0), (0.070, 0.001)], "black", 40)
    for k in range(7):
        z = -0.054 + 0.018 * k
        half = math.sqrt(0.066**2 - z**2)
        b.block((0.200, 0.012, 0.002 + z), half * 2, 0.006, 0.009, "steel", 0.003)
    b.finish(0.002)
    tube_screen("ScreenComms", m, s.board, (-0.090, 0.005, 0.002), 0.312, 0.200)
    d = Part("CommsDesk", m, s.desk)
    knob(d, (-0.180, 0.007, 0.095))
    # the microphone: a base with a red talk key and a goose neck
    d.block((0.165, 0.007, 0.140), 0.21, 0.034, 0.115, "black", 0.022, 0.016)
    d.block((0.118, 0.038, 0.140), 0.080, 0.006, 0.066, "steel", 0.010)
    d.turned((0.225, 0.041, 0.140), [(0.020, 0.0), (0.015, 0.014)], "bronze", 24)
    neck = []
    for k in range(13):
        t = k / 12
        neck.append((0.225 - 0.012 * math.sin(t * 2.4), 0.05 + 0.085 * t, 0.140 + 0.050 * t * t))
    d.tube(neck, 0.0065, "steel", 12)
    end = Vector(neck[-1])
    way = (end - Vector(neck[-2])).normalized()
    d.tube([tuple(end + way * k) for k in (0.0, 0.004, 0.02, 0.055, 0.066)], 0.019, "black", 20)
    d.tube([tuple(end + way * k) for k in (0.014, 0.022)], 0.0205, "bronze", 20)
    d.finish(0.002)
    talk = Part("TalkKey", m, s.desk @ Matrix.Translation((0.118, 0.044, 0.140)))
    talk.block((0, 0, 0), 0.066, 0.016, 0.052, "red", 0.009, 0.008)
    talk.finish(0.002)
    toggle(m, "ToggleWorld", s.desk, (-0.110, 0.007, 0.095), True)
    toggle(m, "ToggleTeam", s.desk, (-0.035, 0.007, 0.095), False)
    lamp(m, "World", s.desk, (-0.110, 0.007, 0.150), 0.008)
    lamp(m, "Team", s.desk, (-0.035, 0.007, 0.150), 0.008)


def mission(s):
    """The inner left: the expedition's wide screen over two banks of keys and the mission key."""
    m = s.mats
    b = Part("MissionBoard", m, s.board)
    b.bezel((0, 0.006, 0.002), 0.52, 0.188, 0.018, 0.022, "bronze", 0.03)
    b.finish(0.002)
    tube_screen("ScreenMission", m, s.board, (0, 0.005, 0.002), 0.532, 0.200)
    d = Part("MissionDesk", m, s.desk)
    keys(d, -0.165, 0.105, 6, 2)
    keys(d, 0.022, 0.105, 2, 2, "red")
    d.block((0.190, 0.007, 0.105), 0.19, 0.016, 0.088, "bronze", 0.012, 0.004)
    d.finish(0.002)
    key = Part("MissionKey", m, s.desk @ Matrix.Translation((0.190, 0.019, 0.105)))
    key.block((0, 0, 0), 0.166, 0.020, 0.064, "amber", 0.010, 0.010)
    key.finish(0.002)


def gate(s):
    """The inner right: the address screen."""
    m = s.mats
    b = Part("GateBoard", m, s.board)
    b.bezel((0, 0.006, 0.002), 0.52, 0.188, 0.018, 0.022, "bronze", 0.03)
    b.finish(0.002)
    tube_screen("ScreenAddress", m, s.board, (0, 0.005, 0.002), 0.532, 0.200)


def shutter(s):
    """Under the address screen: the Shutter's lever in a hazard plate, between its two lamps."""
    m = s.mats
    d = Part("ShutterDesk", m, s.desk)
    d.block((0.0, 0.006, 0.125), 0.40, 0.010, 0.170, "hazard", 0.014)
    d.block((0.0, 0.016, 0.125), 0.355, 0.008, 0.130, "steel", 0.010)
    for x in (-0.050, 0.050):
        d.block((x, 0.024, 0.125), 0.020, 0.002, 0.115, "black", 0.006)
    # the iris in relief, open on the left and closed on the right
    for x in (-0.130, 0.130):
        d.turned((x, 0.024, 0.090), [(0.030, 0.0), (0.030, 0.006), (0.024, 0.008), (0.022, 0.002)], "bronze", 32)
    d.turned((0.130, 0.026, 0.090), [(0.022, 0.0), (0.020, 0.004)], "steel", 12)
    d.finish(0.002)
    lamp(m, "Open", s.desk, (-0.130, 0.024, 0.155), 0.012)
    lamp(m, "Shut", s.desk, (0.130, 0.024, 0.155), 0.012)
    lever = Part("ShutterLever", m, s.desk @ Matrix.Translation((0.0, 0.010, 0.190)) @ Matrix.Rotation(math.radians(16), 4, "X"))
    for x in (-0.050, 0.050):
        lever.tube([(x, 0, 0), (x, 0.080, 0)], 0.0085, "steel", 16)
    lever.tube([(-0.082, 0.088, 0), (0.082, 0.088, 0)], 0.0185, "amber", 22)
    for x in (-0.086, 0.086):
        lever.tube([(x - 0.005, 0.088, 0), (x + 0.005, 0.088, 0)], 0.0215, "bronze", 22)
    lever.finish(0.002)


def launch(s):
    """The right wing: three lamps, the charge dial and the launch lever in its hazard plate."""
    m = s.mats
    b = Part("LaunchBoard", m, s.board)
    # a round dial
    f = Part("DialFace", m, s.board)
    f.turned((0.185, 0.006, 0.002), [(0.084, 0.0), (0.084, 0.014), (0.075, 0.018), (0.071, 0.006)], "bronze", 40)
    f.turned((0.185, 0.0125, 0.002), [(0.071, 0.0), (0.071, 0.0005)], "bone", 40)
    for k in range(9):
        t = math.radians(-210 + 30 * k)
        x, z = 0.185 + 0.058 * math.cos(t), 0.002 + 0.060 * math.sin(t)
        f.turned((x, 0.013, z), [(0.004, 0.0), (0.004, 0.001)], "black", 10)
    f.turned((0.185, 0.013, 0.002), [(0.009, 0.0), (0.008, 0.006)], "black", 16)
    f.finish(0.002)
    b.bezel((-0.110, 0.006, 0.002), 0.30, 0.188, 0.018, 0.022, "bronze", 0.03)
    b.finish(0.002)
    tube_screen("ScreenDrone", m, s.board, (-0.110, 0.005, 0.002), 0.312, 0.200)
    # the needle points straight up at rest; the game turns it
    needle = Part("DialNeedle", m, s.board @ Matrix.Translation((0.185, 0.016, 0.002)))
    needle.tube([(0, 0, 0.014), (0, 0, -0.052)], 0.003, "red", 8)
    needle.finish(0.0)
    for k in range(3):
        lamp(m, "Drone%d" % (k + 1), s.desk, (0.045 + 0.062 * k, 0.007, 0.175), 0.013)
    d = Part("LaunchDesk", m, s.desk)
    d.block((-0.150, 0.006, 0.135), 0.23, 0.010, 0.165, "hazard", 0.014)
    d.block((-0.150, 0.016, 0.135), 0.185, 0.008, 0.125, "steel", 0.010)
    d.block((-0.150, 0.024, 0.135), 0.030, 0.002, 0.105, "black", 0.008)
    keys(d, 0.105, 0.095, 4, 2)
    d.finish(0.002)
    lever = Part("LaunchLever", m, s.desk @ Matrix.Translation((-0.150, 0.012, 0.150)) @ Matrix.Rotation(math.radians(14), 4, "X"))
    lever.tube([(0, 0, 0), (0, 0.115, 0)], 0.0085, "steel", 16)
    lever.tube([(-0.066, 0.125, 0), (0.066, 0.125, 0)], 0.018, "green", 22)
    for x in (-0.070, 0.070):
        lever.tube([(x - 0.005, 0.125, 0), (x + 0.005, 0.125, 0)], 0.021, "bronze", 22)
    lever.finish(0.002)


def cover(s):
    """The blank plates over a stretch whose equipment is not made yet."""
    cover_board(s)
    cover_desk(s)


def cover_board(s):
    b = Part(s.name + "BoardBlank", s.mats, s.board)
    b.block((0, 0.006, 0.002), s.half * 2 - 0.13, 0.008, 0.190, "steel", 0.016)
    blank_plate(s, b, 0.002)


def cover_desk(s):
    d = Part(s.name + "DeskBlank", s.mats, s.desk)
    d.block((0, 0.007, 0.150), s.half * 2 - 0.13, 0.008, 0.190, "steel", 0.016)
    blank_plate(s, d, 0.150)


def blank_plate(s, p, z):
    """Screws at the corners and a handle to lift the plate by."""
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.screw(sx * (s.half - 0.090), z + sz * 0.074, "bronze", 0.014)
    p.tube([(-0.05, 0.012, z), (-0.05, 0.034, z), (0.05, 0.034, z), (0.05, 0.012, z)], 0.005, "bronze", 10)
    p.finish(0.002)


def gather(name, build):
    """Runs build and hangs what it makes from an empty called name."""
    before = set(bpy.data.objects)
    build()
    made = set(bpy.data.objects) - before
    kit = bpy.data.objects.get(name) or add(name, None, Matrix.Identity(4))
    for obj in made - {kit}:
        obj.parent = kit


def cutoff(mats):
    """The middle: a raised box with the red button in a hazard ring, under a clear guard."""
    base = Part("CutBase", mats, place(0, FOLD_Y, FOLD_Z, 0, DESK_PITCH))
    base.block((0, -0.06, 0.24), MIDDLE * 2, 0.06, 0.82, "body", 0.004)
    base.finish()
    frame = place(0, FOLD_Y + 0.085, FOLD_Z + 0.11, 0, BOX_PITCH)
    p = Part("CutBox", mats, frame)
    p.block((0, -0.22, 0.0), 0.372, 0.22, 0.30, "body", 0.030)
    p.block((0, 0.0, 0.0), 0.342, 0.008, 0.27, "hazard", 0.022)
    p.block((0, 0.008, 0.0), 0.290, 0.008, 0.215, "steel", 0.018)
    p.turned((0, 0.016, 0.004), [(0.092, 0.0), (0.092, 0.012), (0.084, 0.018), (0.076, 0.018), (0.074, 0.004)], "bronze", 48)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.screw(sx * 0.132, sz * 0.088, "bronze", 0.016)
        # the hinge's ears
        p.block((sx * 0.112, 0.016, -0.094), 0.018, 0.030, 0.020, "steel", 0.003)
    p.finish()
    cap = [(0.070, 0.0), (0.070, 0.026), (0.067, 0.036), (0.058, 0.044), (0.040, 0.050), (0.018, 0.053)]
    button = Part("CutButton", mats, frame @ Matrix.Translation((0, 0.018, 0.004)))
    button.turned((0, 0, 0), cap, "button", 48)
    button.finish(0.0)
    guard = Part("CutGuard", mats, frame @ Matrix.Translation((0, 0.040, -0.094)))
    # clear walls and lid, hinged at the back edge, in a steel frame
    guard.skin([outline(0.200, 0.190, 0.020, -0.018), outline(0.190, 0.180, 0.020, 0.052)], "glass", (0, 0, 0.098), bottom=False)
    top = outline(0.192, 0.182, 0.020, 0.052)
    ring = [(x, y, z + 0.098) for x, y, z in top]
    guard.tube(ring + ring[:1], 0.0032, "steel", 8)
    low = [(x * 1.04, -0.018, z * 1.04 + 0.098) for x, y, z in top]
    guard.tube(low + low[:1], 0.0036, "steel", 8)
    guard.tube([(-0.112, 0, 0), (0.112, 0, 0)], 0.007, "steel", 14)
    guard.block((0, 0.050, 0.184), 0.07, 0.010, 0.022, "red", 0.004)
    guard.finish(0.0)
    lamp(mats, "Cut", frame, (-0.128, 0.016, 0.0), 0.010)
    lamp(mats, "Cut2", frame, (0.128, 0.016, 0.0), 0.010)


def gauge(mats, x):
    """The plasma jar on the board: its stand with a small display, its cap and its glass."""
    seat = Part("GaugeStand", mats, place(x, FOLD_Y + 0.288, FOLD_Z - 0.09))
    seat.turned((0, 0, 0), [(0.078, 0.0), (0.078, 0.062), (0.066, 0.070), (0.058, 0.080)], "bronze", 36)
    seat.block((0.010, 0.014, 0.070), 0.100, 0.042, 0.026, "black", 0.004)
    seat.turned((0, 0.250, 0), [(0.050, 0.0), (0.054, 0.010), (0.046, 0.026), (0.014, 0.030), (0.012, 0.044)], "bronze", 36)
    seat.finish()
    jar = Part("GaugeJar", mats, place(x, FOLD_Y + 0.366, FOLD_Z - 0.09))
    wall = [(0.044, 0.0), (0.058, 0.020), (0.062, 0.060), (0.062, 0.115), (0.056, 0.150), (0.044, 0.174)]
    jar.skin([circle(r, y, 36) for r, y in wall], "glass", bottom=False, top=False)
    jar.finish(0.0)
    add("GaugeSeat", None, place(x, FOLD_Y + 0.453, FOLD_Z - 0.09))
    add("GaugeReading", None, place(x + 0.010, FOLD_Y + 0.323, FOLD_Z - 0.0065))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {
        "body": material("ConsoleBody", (0.10, 0.13, 0.12), 0.2, 0.6),
        "plate": material("ConsolePlate", (0.05, 0.06, 0.06), 0.4, 0.5),
        "bronze": material("ConsoleBronze", (0.45, 0.28, 0.10), 0.9, 0.35),
        "steel": material("ConsoleSteel", (0.45, 0.45, 0.43), 0.9, 0.35),
        "black": material("ConsoleBlack", (0.02, 0.02, 0.02), 0.0, 0.5),
        "bone": material("ConsoleBone", (0.60, 0.55, 0.42), 0.0, 0.5),
        "red": material("ConsoleRed", (0.45, 0.03, 0.02), 0.0, 0.4),
        "amber": material("ConsoleAmber", (0.80, 0.40, 0.05), 0.0, 0.4),
        "green": material("ConsoleGreen", (0.10, 0.45, 0.15), 0.0, 0.4),
        "button": material("ConsoleButton", (0.60, 0.03, 0.02), 0.0, 0.25),
        "hazard": material("ConsoleHazard", (0.60, 0.42, 0.06), 0.1, 0.5),
        "glass": material("ConsoleGlass", (0.70, 0.80, 0.90), 0.0, 0.05),
        "lamp": material("ConsoleLamp", (0.90, 0.60, 0.20), 0.0, 0.3),
        "screen": material("ConsoleScreen", (0.02, 0.05, 0.03), 0.0, 0.2),
    }
    inner = MIDDLE + INNER
    joint = MIDDLE + INNER * 2
    turn = math.radians(WING_YAW)
    wing_x = joint + WING * math.cos(turn)
    wing_z = FOLD_Z + WING * math.sin(turn)
    sections = {
        "Comms": Section("Comms", mats, -wing_x, wing_z, WING_YAW, WING, -RUN),
        "Mission": Section("Mission", mats, -inner, FOLD_Z, 0, INNER),
        "Shutter": Section("Shutter", mats, inner, FOLD_Z, 0, INNER),
        "Launch": Section("Launch", mats, wing_x, wing_z, -WING_YAW, WING, RUN),
    }
    for section in sections.values():
        section.body()
    mission(sections["Mission"])
    gather("CommsKit", lambda: comms(sections["Comms"]))
    gather("CommsCover", lambda: cover(sections["Comms"]))
    gate(sections["Shutter"])
    gather("ShutterKit", lambda: shutter(sections["Shutter"]))
    gather("ShutterCover", lambda: cover_desk(sections["Shutter"]))
    gather("DroneKit", lambda: launch(sections["Launch"]))
    gather("DroneCover", lambda: cover(sections["Launch"]))
    for side in (-1, 1):
        cheek(mats, side * MIDDLE, FOLD_Z, 0)
        cheek(mats, side * joint, FOLD_Z, -side * WING_YAW / 2)
    cutoff(mats)
    gather("GaugeKit", lambda: gauge(mats, -joint))
    os.makedirs(os.path.dirname(OUT_BLEND), exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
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
    count = sum(len(o.data.loop_triangles) for o in bpy.data.objects if o.data and not o.data.calc_loop_triangles())
    print("wrote", OUT_GLB, count, "triangles before bevels")


main()
