"""Shared parts of the opening video: salt, the Ring, people, lamps, render setup (Blender)."""
import math, os, re, glob
import bpy
import numpy as np
from scipy.ndimage import gaussian_filter
from mathutils import Matrix, Vector
from scipy.spatial import cKDTree
from skimage import measure

REPO = os.environ.get("REPO") or os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TEX = REPO + "/art/3d/textures/"
RING_Z = 4.12  # the Ring's centre above the mine floor
FIND = np.array([-2.62, 2.1])  # x, z where the picks first meet metal


# ------------------------------------------------------------ scene
def reset(w, h, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    c = s.cycles
    c.device = "CPU"
    c.samples = samples
    c.use_adaptive_sampling = True
    c.adaptive_threshold = 0.06
    c.adaptive_min_samples = 6
    c.use_denoising = True
    c.denoiser = "OPENIMAGEDENOISE"
    c.denoising_prefilter = "NONE"
    c.denoising_quality = "BALANCED"
    c.max_bounces = 2
    c.diffuse_bounces = 1
    c.glossy_bounces = 1
    c.transmission_bounces = 0
    c.caustics_reflective = c.caustics_refractive = False
    c.sample_clamp_indirect = 3.0
    s.render.use_persistent_data = True
    s.render.resolution_x, s.render.resolution_y = w, h
    s.render.resolution_percentage = 100
    s.render.fps = 24
    s.view_settings.view_transform = "Raw"
    s.view_layers[0].use_pass_z = True
    im = s.render.image_settings
    im.media_type = "MULTI_LAYER_IMAGE"
    im.file_format = "OPEN_EXR_MULTILAYER"
    im.color_depth = "16"
    wd = bpy.data.worlds.new("w")
    s.world = wd
    wd.use_nodes = True
    wd.node_tree.nodes["Background"].inputs[0].default_value = (0.012, 0.014, 0.02, 1)
    wd.node_tree.nodes["Background"].inputs[1].default_value = 0.35
    return s


def camera(s, lens=35):
    cam = bpy.data.cameras.new("cam")
    cam.lens = lens
    cam.clip_start = 0.02
    o = bpy.data.objects.new("cam", cam)
    s.collection.objects.link(o)
    s.camera = o
    return o


def aim(o, eye, target, roll=0.0):
    d = Vector(target) - Vector(eye)
    q = d.to_track_quat("-Z", "Y")
    o.matrix_world = Matrix.Translation(eye) @ q.to_matrix().to_4x4() @ Matrix.Rotation(roll, 4, "Z")


LAMPS = []  # (light object) every lamp that glows in the haze


def lamp(pos, power, colour=(1.0, 0.56, 0.22), radius=0.06, haze=1.0):
    l = bpy.data.lights.new("lamp", "POINT")
    l.energy = power
    l.color = colour
    l.shadow_soft_size = radius
    o = bpy.data.objects.new("lamp", l)
    o.location = pos
    o["haze"] = haze
    bpy.context.scene.collection.objects.link(o)
    LAMPS.append(o)
    return o


def spot(pos, target, power, angle, colour, haze=0.0, blend=0.5, radius=0.05):
    l = bpy.data.lights.new("spot", "SPOT")
    l.energy, l.color, l.shadow_soft_size = power, colour, radius
    l.spot_size, l.spot_blend = math.radians(angle), blend
    o = bpy.data.objects.new("spot", l)
    aim(o, pos, target)
    o["haze"] = haze
    bpy.context.scene.collection.objects.link(o)
    LAMPS.append(o)
    return o


# ------------------------------------------------------------ materials
def _img(path, colour):
    i = bpy.data.images.load(path, check_existing=True)
    if not colour:
        i.colorspace_settings.name = "Non-Color"
    return i


class Nodes:
    def __init__(self, name):
        self.m = bpy.data.materials.new(name)
        self.m.use_nodes = True
        self.t = self.m.node_tree
        self.b = self.t.nodes["Principled BSDF"]

    def n(self, kind, **kw):
        x = self.t.nodes.new(kind)
        for k, v in kw.items():
            setattr(x, k, v)
        return x

    def link(self, a, b):
        self.t.links.new(a, b)

    def box(self, path, colour, scale, coord):
        i = self.n("ShaderNodeTexImage", projection="BOX", projection_blend=0.25, image=_img(path, colour))
        mp = self.n("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = (scale,) * 3
        self.link(coord, mp.inputs["Vector"])
        self.link(mp.outputs[0], i.inputs["Vector"])
        return i.outputs["Color"]

    def noise(self, coord, scale, detail=4, rough=0.55, stretch=None):
        x = self.n("ShaderNodeTexNoise")
        x.inputs["Scale"].default_value = scale
        x.inputs["Detail"].default_value = detail
        x.inputs["Roughness"].default_value = rough
        if stretch:
            mp = self.n("ShaderNodeMapping")
            mp.inputs["Scale"].default_value = stretch
            self.link(coord, mp.inputs["Vector"])
            coord = mp.outputs[0]
        self.link(coord, x.inputs["Vector"])
        return x.outputs[0]

    def ramp(self, fac, stops):
        r = self.n("ShaderNodeValToRGB")
        while len(r.color_ramp.elements) < len(stops):
            r.color_ramp.elements.new(0.5)
        for e, (p, c) in zip(r.color_ramp.elements, stops):
            e.position = p
            e.color = (*c, 1) if len(c) == 3 else c
        self.link(fac, r.inputs[0])
        return r.outputs[0]

    def mix(self, fac, a, b, mode="MIX"):
        x = self.n("ShaderNodeMix", data_type="RGBA", blend_type=mode)
        for sock, v in ((x.inputs[0], fac), (x.inputs[6], a), (x.inputs[7], b)):
            if isinstance(v, (float, int)):
                sock.default_value = v
            elif isinstance(v, tuple):
                sock.default_value = (*v, 1)
            else:
                self.link(v, sock)
        return x.outputs[2]


def fbm(p, seed, scale, octaves=5, rough=0.55):
    out, amp, tot = 0.0, 1.0, 0.0
    for o in range(octaves):
        out = out + amp * vnoise(p, seed + o, scale * 2 ** o)
        tot += amp
        amp *= rough
    return out / tot


def salt_colour(v):
    """Banded salt: rust and grey strata, bent, with grime. Colour for each vertex of v (n,3)."""
    a = v[:, 0] + v[:, 1] * 0.7 + 90
    z = v[:, 2] + 1.1 * fbm(np.c_[a, v[:, 2] + 50], 71, 0.16, 3)
    f = 0.75 * fbm(np.c_[z + 60, a * 0.05], 73, 1.5, 4, 0.6) + 0.25 * fbm(np.c_[a, v[:, 2] + 50], 79, 2.0, 4)
    f = (f - f.mean()) / (f.std() + 1e-6)
    st = np.array([-1.7, -0.7, 0.0, 0.6, 1.5])
    cs = np.array([(0.30, 0.205, 0.155), (0.60, 0.50, 0.43), (0.78, 0.71, 0.65), (0.64, 0.47, 0.38), (0.84, 0.80, 0.76)])
    c = np.stack([np.interp(f, st, cs[:, i]) for i in range(3)], -1)
    g = fbm(np.c_[a, v[:, 2] - v[:, 1] * 0.5 + 60], 83, 1.7, 5, 0.65)
    return c * (0.5 + 0.55 * sstep((g - 0.32) / 0.3))[:, None]


def paint(o):
    me = o.data
    v = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", v)
    c = salt_colour(v.reshape(-1, 3))
    at = me.color_attributes.get("col") or me.color_attributes.new("col", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.c_[c, np.ones(len(c))].astype(np.float32).ravel())
    return o


def salt_material(name="Salt", loose=False):
    k = Nodes(name)
    pos = k.n("ShaderNodeTexCoord").outputs["Object"] if loose else k.n("ShaderNodeNewGeometry").outputs["Position"]
    k.link(k.n("ShaderNodeVertexColor", layer_name="col").outputs[0], k.b.inputs["Base Color"])
    k.b.inputs["Roughness"].default_value = 0.45
    nm = k.n("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = 0.9
    k.link(k.box(TEX + "Rock030/Rock030_1K-JPG_NormalGL.jpg", False, 0.8, pos), nm.inputs["Color"])
    k.link(nm.outputs[0], k.b.inputs["Normal"])
    return k.m


def crusted(name, base, metal, rough, crust, tex=None):
    """The Ring's own material under a crust of salt; crust 0..1 is how much is left."""
    k = Nodes(name)
    pos = k.n("ShaderNodeTexCoord").outputs["Object"]
    wear = k.ramp(k.noise(pos, 3.0, 2, 0.65), [(0.3, (0.55, 0.55, 0.55)), (0.7, (1.15, 1.1, 1.05))])
    col = k.mix(1.0, base, wear, "MULTIPLY")
    up = k.n("ShaderNodeSeparateXYZ")
    k.link(k.n("ShaderNodeNewGeometry").outputs["Normal"], up.inputs[0])
    ma = k.n("ShaderNodeMath", operation="MULTIPLY_ADD")
    k.link(up.outputs[2], ma.inputs[0])
    ma.inputs[1].default_value = 0.16
    k.link(k.noise(pos, 5.5, 5, 0.7), ma.inputs[2])
    edge = 0.80 - 0.42 * crust
    mask = k.ramp(ma.outputs[0], [(edge - 0.035, (0, 0, 0)), (edge + 0.035, (1, 1, 1))])
    k.link(k.mix(mask, col, (0.72, 0.65, 0.58)), k.b.inputs["Base Color"])
    for sock, a, b in (("Metallic", metal, 0.0), ("Roughness", rough, 0.7)):
        k.link(k.mix(mask, (a,) * 3, (b,) * 3), k.b.inputs[sock])
    bump = k.n("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.5
    bump.inputs["Distance"].default_value = 0.02
    h = k.mix(0.5, mask, k.noise(pos, 22, 2, 0.6))
    k.link(h, bump.inputs["Height"])
    k.link(bump.outputs[0], k.b.inputs["Normal"])
    return k.m


def plain(name, colour, rough=0.8, metal=0.0, emit=None, power=0.0, tex=None, scale=0.6):
    k = Nodes(name)
    k.b.inputs["Base Color"].default_value = (*colour, 1)
    k.b.inputs["Roughness"].default_value = rough
    k.b.inputs["Metallic"].default_value = metal
    if emit:
        k.b.inputs["Emission Color"].default_value = (*emit, 1)
        k.b.inputs["Emission Strength"].default_value = power
    if tex == "wood":
        pos = k.n("ShaderNodeTexCoord").outputs["Object"]
        g = k.ramp(k.noise(pos, 5, 6, 0.6, stretch=(6, 6, 0.6)), [(0.3, tuple(c * 0.45 for c in colour)), (0.7, colour)])
        k.link(g, k.b.inputs["Base Color"])
    return k.m


# ------------------------------------------------------------ meshes
def mesh_object(name, verts, faces, mats, smooth=True, attr=None, mat_index=None):
    me = bpy.data.meshes.new(name)
    v = np.asarray(verts, np.float32)
    f = np.asarray(faces, np.int32)
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.ravel())
    k = f.shape[1]
    me.loops.add(f.size)
    me.loops.foreach_set("vertex_index", f.ravel())
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.arange(0, f.size, k, dtype=np.int32))
    if mat_index is not None:
        me.polygons.foreach_set("material_index", np.asarray(mat_index, np.int32))
    me.polygons.foreach_set("use_smooth", np.full(len(f), smooth))
    if attr is not None:
        a = me.color_attributes.new("col", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.c_[attr, np.ones(len(v))].astype(np.float32).ravel())
    me.update(calc_edges=True)
    for m in mats if isinstance(mats, (list, tuple)) else [mats]:
        me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def grid_faces(nu, nv):
    i = np.arange(nu * nv).reshape(nv, nu)
    return np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)


def vnoise(p, seed, scale):
    """Smooth value noise of points p (n,2)."""
    rng = np.random.default_rng(seed)
    g = rng.random((64, 64))
    q = p * scale
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    a = lambda dx, dy: g[(i[:, 0] + dx) % 64, (i[:, 1] + dy) % 64]
    return (a(0, 0) * (1 - f[:, 0]) + a(1, 0) * f[:, 0]) * (1 - f[:, 1]) + (a(0, 1) * (1 - f[:, 0]) + a(1, 1) * f[:, 0]) * f[:, 1]


def facets(p, seed, density, tilt, jitter):
    """Pick-chipped relief: shallow scoops that meet in sharp ridges (a lower envelope of bowls,
    so it has no steps). Returns relief (mean about 0)."""
    rng = np.random.default_rng(seed)
    lo, hi = p.min(0) - 1, p.max(0) + 1
    n = int(np.prod(hi - lo) * density)
    sites = lo + rng.random((n, 2)) * (hi - lo)
    sl = rng.normal(0, tilt, (n, 2))
    off = rng.normal(0, jitter, n)
    _, c = cKDTree(sites).query(p, k=16)
    q = 1.3 * tilt * math.sqrt(density)
    h = np.full(len(p), 1e9)
    for j in range(16):
        d = p - sites[c[:, j]]
        h = np.minimum(h, off[c[:, j]] + (d * sl[c[:, j]]).sum(1) + q * (d * d).sum(1))
    return h - h.mean()


def sstep(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


class Wall:
    """The salt face the Ring sits in. depth(p) digs it back: p 0 is untouched, 1 is all clear."""

    def __init__(self, mat, x=(-11, 11), z=(-0.3, 10.8), step=0.045, soft=0.0):
        self.nu, self.nv = int((x[1] - x[0]) / step), int((z[1] - z[0]) / step)
        u, w = np.meshgrid(np.linspace(*x, self.nu), np.linspace(*z, self.nv))
        self.p = np.c_[u.ravel(), w.ravel()]
        big = facets(self.p, 3, 1.1, 0.16, 0.10)
        mid = facets(self.p, 5, 7.0, 0.30, 0.045)
        fine = facets(self.p, 7, 60.0, 0.35, 0.010)
        self.rel = big + mid + fine
        if soft:  # eases sheer edges, in grid steps, so that they do not show as stairs up close
            self.rel = gaussian_filter(self.rel.reshape(self.nv, self.nu), soft).ravel()
        far = np.linalg.norm(self.p - FIND, axis=1)
        self.when = far / 9.0 * 0.58 + 0.20 * vnoise(self.p + 40, 11, 0.8) + 0.05 * vnoise(self.p + 40, 12, 3.0)
        rr = np.linalg.norm(self.p - np.array([0, RING_Z]), axis=1) + 0.7 * vnoise(self.p + 40, 13, 0.9)
        self.edge = 1 - sstep((rr - 5.0) / 1.1)  # how far back the finished niche goes here
        self.obj = mesh_object("wall", np.c_[self.p[:, 0], np.zeros(len(self.p)), self.p[:, 1]],
                               grid_faces(self.nu, self.nv), mat, smooth=True)
        paint(self.obj)

    def dig(self, p, hole=0.0):
        g = sstep((p - self.when) / 0.25)
        y = -0.95 + 2.75 * g * self.edge + self.rel
        if hole > 0:
            far = np.linalg.norm(self.p - FIND, axis=1)
            y += 0.75 * (1 - sstep((far - hole * 0.7) / 0.16)) * (hole > 0)
        v = np.c_[self.p[:, 0], y, self.p[:, 1]].astype(np.float32)
        self.obj.data.vertices.foreach_set("co", v.ravel())
        self.obj.data.update()


def cavern(mat, half=10.5, top=10.6, y0=1.0, y1=-26.0, step=0.13, floor=False, seed=21):
    """Side walls and roof: a rough half pipe running toward the camera, seen from inside."""
    nu, nv = int((2 * top + 2 * half) / step), int(abs(y1 - y0) / step)
    a = np.linspace(0, 1, nu)
    ang = np.pi * a
    sx = np.sign(np.cos(ang)) * np.abs(np.cos(ang)) ** 0.55 * half
    sz = np.abs(np.sin(ang)) ** 0.55 * top - 0.3
    y = np.linspace(y0, y1, nv)
    A, Y = np.meshgrid(np.linspace(0, 2 * top + 2 * half, nu), y)
    p = np.c_[A.ravel(), Y.ravel()]
    big = facets(p, seed, 0.5, 0.16, 0.20)
    mid = facets(p, seed + 1, 4.0, 0.30, 0.06)
    r = big + mid
    X, Z = np.tile(sx, nv), np.tile(sz, nv)
    n = np.c_[X / half, (Z) / top]
    n /= np.linalg.norm(n, axis=1)[:, None] + 1e-6
    v = np.c_[X - n[:, 0] * r, Y.ravel(), Z - n[:, 1] * r]
    return paint(mesh_object("cavern", v, grid_faces(nu, nv), mat, smooth=False))


def floor(mat, x=(-11, 11), y=(-26, 2.2), step=0.07, heap=0.0, seed=31, flat=0.05):
    nu, nv = int((x[1] - x[0]) / step), int((y[1] - y[0]) / step)
    u, w = np.meshgrid(np.linspace(*x, nu), np.linspace(*y, nv))
    p = np.c_[u.ravel(), w.ravel()]
    r = facets(p, seed, 6.0, 0.10, flat)
    f = facets(p, seed + 1, 50.0, 0.2, 0.008)
    h = r + f + 0.12 * vnoise(p, seed, 0.5)
    # spoil heaped at the foot of the face, thicker to the sides
    d = np.exp(-(((p[:, 1] + 1.2) / 1.3) ** 2)) * (0.25 + sstep((np.abs(p[:, 0]) - 3.2) / 2.5))
    h += heap * d * (0.6 + 0.9 * vnoise(p, seed + 5, 0.9))
    return paint(mesh_object("floor", np.c_[p[:, 0], p[:, 1], h], grid_faces(nu, nv), mat, smooth=False))


_rocks = {}


def rock_mesh(mat, k):
    if k in _rocks:
        return _rocks[k]
    import bmesh
    rng = np.random.default_rng(100 + k)
    bm = bmesh.new()
    pts = rng.normal(0, 1, (22, 3))
    pts /= np.linalg.norm(pts, axis=1)[:, None]
    pts *= rng.uniform(0.7, 1.0, (22, 1)) * np.array([0.5, 0.42, 0.34])
    for q in pts:
        bm.verts.new(q)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    me = bpy.data.meshes.new("rock")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    at = me.color_attributes.new('col', 'FLOAT_COLOR', 'POINT')
    g = rng.uniform(0.6, 1.0)
    for d in at.data:
        d.color = (0.70 * g, 0.60 * g, 0.53 * g, 1)
    _rocks[k] = me
    return me


def rocks(mat, places, seed=1):
    """places: (x, y, z, size)."""
    rng = np.random.default_rng(seed)
    mat = bpy.data.materials.get("Loose") or salt_material("Loose", True)
    out = []
    for i, (x, y, z, s) in enumerate(places):
        o = bpy.data.objects.new("rock", rock_mesh(mat, i % 9))
        o.location = (x, y, z)
        o.scale = (s,) * 3
        o.rotation_euler = rng.uniform(0, 6.28, 3)
        bpy.context.scene.collection.objects.link(o)
        out.append(o)
    return out


def beam(a, b, w, mat, d=None):
    """A square timber from a to b."""
    a, b = Vector(a), Vector(b)
    L = (b - a).length
    h, e = w / 2, (d or w) / 2
    v = [(sx * h, sy * e, sz * L / 2) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    f = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
    o = mesh_object("beam", v, f, mat, smooth=False)
    o.matrix_world = Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    return o


def ladder(a, b, mat, w=0.42):
    a, b = Vector(a), Vector(b)
    s = Vector((w / 2, 0, 0))
    out = [beam(a - s, b - s, 0.06, mat), beam(a + s, b + s, 0.06, mat)]
    n = int((b - a).length / 0.3)
    for i in range(1, n):
        q = a.lerp(b, i / n)
        out.append(beam(q - s, q + s, 0.04, mat))
    return out


def ball(pos, r, mat, seg=20):
    import bmesh
    me = bpy.data.meshes.new("ball")
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=r)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    o = bpy.data.objects.new("ball", me)
    o.location = pos
    bpy.context.scene.collection.objects.link(o)
    return o


# ------------------------------------------------------------ the Ring
def glyph_defs():
    out = {}
    for f in glob.glob(REPO + "/data/gate/glyphs/glyph_*.tres"):
        t = open(f).read()
        i = int(re.search(r"^index = (\d+)", t, re.M).group(1)) if "\nindex" in t else 0
        p = np.array([float(x) for x in re.search(r"points = PackedVector2Array\((.*?)\)", t).group(1).split(",")]).reshape(-1, 2)
        l = np.array([int(x) for x in re.search(r"lines = PackedInt32Array\((.*?)\)", t).group(1).split(",")]).reshape(-1, 2)
        out[i] = (p, l)
    return [out[i] for i in sorted(out)]


def chains(l):
    """Joins a glyph's segments into runs of point indices."""
    left, out = [tuple(x) for x in l], []
    while left:
        run = list(left.pop(0))
        grew = True
        while grew:
            grew = False
            for x in list(left):
                if x[0] == run[-1] or x[1] == run[-1]:
                    run.append(x[1] if x[0] == run[-1] else x[0])
                elif x[0] == run[0] or x[1] == run[0]:
                    run.insert(0, x[1] if x[0] == run[0] else x[0])
                else:
                    continue
                left.remove(x)
                grew = True
        out.append(run)
    return out


def smooth_line(c, n=5):
    """Catmull-Rom through the points of c."""
    if len(c) < 3:
        return c
    e = np.concatenate([[2 * c[0] - c[1]], c, [2 * c[-1] - c[-2]]])
    out = []
    for i in range(1, len(e) - 2):
        for t in np.arange(n) / n:
            out.append(0.5 * (2 * e[i] + (e[i + 1] - e[i - 1]) * t + (2 * e[i - 1] - 5 * e[i] + 4 * e[i + 1] - e[i + 2]) * t * t + (3 * e[i] - e[i - 1] - 3 * e[i + 1] + e[i + 2]) * t ** 3))
    return np.array(out + [c[-1]])


def ring(crust=0.6):
    """The game's Ring standing in the salt, front to -Y. Returns its parent empty."""
    root = bpy.data.objects.new("ring", None)
    bpy.context.scene.collection.objects.link(root)
    with bpy.data.libraries.load(REPO + "/art/3d/gate/source/ring_gate.blend") as (src, dst):
        dst.objects = [n for n in src.objects if n != "GateCradle"]
    mats = {
        "GateStone": crusted("RStone", (0.215, 0.205, 0.195), 0.35, 0.55, crust),
        "GateMetal": crusted("RMetal", (0.085, 0.082, 0.085), 0.7, 0.45, crust),
        "GateTrim": crusted("RTrim", (0.46, 0.30, 0.13), 0.9, 0.32, crust),
        "GateLens": plain("RLens", (0.02, 0.018, 0.02), 0.08),
    }
    for o in dst.objects:
        for sl in o.material_slots:
            sl.material = mats[sl.material.name.split(".")[0]]
        base = o.matrix_basis.copy()
        copies = 8 if o.name.startswith("Lock") else 1
        for i in range(copies):
            q = o if i == 0 else o.copy()
            bpy.context.scene.collection.objects.link(q)
            q.parent = root
            turn = math.radians(22.5 + 45 * i) if copies == 8 else 0.0
            q.matrix_basis = Matrix.Rotation(turn, 4, "Y") @ base
    V, F = [], []
    for i, (p, l) in enumerate(glyph_defs()):
        a = 2 * math.pi * (i + 0.5) / 36
        q = (p - 0.5) * [1, -1] * 0.42
        lines = [smooth_line(q[c]) for c in chains(l)]
        lines += [np.array([q[k] - [0.017, 0], q[k] + [0.017, 0]]) for k in range(len(q)) if k not in l]
        for n, c in enumerate(lines):
            d = np.gradient(c, axis=0)
            d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9
            c = np.concatenate([[c[0] - d[0] * 0.012], c, [c[-1] + d[-1] * 0.012]])
            d = np.concatenate([d[:1], d, d[-1:]])
            nr = np.c_[-d[:, 1], d[:, 0]]
            w = np.ones(len(c))
            w[0] = w[-1] = 0.55
            b, m = len(V), len(c)
            y1 = -0.374 - 0.0006 * n
            for y, hw in ((-0.345, 0.0215), (y1 + 0.006, 0.0165), (y1, 0.0115)):
                for sg in (-1, 1):
                    e = c + nr * (hw * w * sg)[:, None]
                    r = 3.3 + e[:, 1]
                    V += list(np.c_[r * math.sin(a) + e[:, 0] * math.cos(a), np.full(m, y), r * math.cos(a) - e[:, 0] * math.sin(a)])
            row = lambda k, j: b + k * m + j
            for j in range(m - 1):
                for u, v in ((0, 2), (2, 4), (4, 5), (5, 3), (3, 1)):
                    F.append((row(u, j), row(u, j + 1), row(v, j + 1), row(v, j)))
            for j in (0, m - 1):
                F += [(row(0, j), row(2, j), row(3, j), row(1, j)), (row(2, j), row(4, j), row(5, j), row(3, j))]
    g = mesh_object("glyphs", V, F, crusted("RGlyph", (0.50, 0.44, 0.36), 0.7, 0.36, crust * 0.8), smooth=False)
    g.parent = root
    root.location = (0, 0, RING_Z)
    return root


# ------------------------------------------------------------ people
SKIN, COAT, DARK, HELM, PALE = (0.42, 0.24, 0.16), (0.13, 0.115, 0.085), (0.035, 0.033, 0.035), (0.30, 0.20, 0.06), (0.50, 0.45, 0.36)
_person_mat = []


def person_mesh(j, coat=COAT, helmet=True, long_coat=False, step=0.022, trousers=(0.06, 0.055, 0.05), hat=None):
    """A clothed figure from joints j (name -> xyz, metres) by smooth union of tapered capsules."""
    J = {k: np.array(v, float) for k, v in j.items()}
    up = J["neck"] - J["hip"]
    side = J["shR"] - J["shL"]
    side /= np.linalg.norm(side) + 1e-9
    fwd = np.cross(up / np.linalg.norm(up), side)
    P = []
    add = lambda a, b, ra, rb, c, k=0.045: P.append((np.array(a), np.array(b), ra, rb, c, k))
    hL, hR = J["hip"] - side * 0.095, J["hip"] + side * 0.095
    mid = J["hip"] + up * 0.55
    for s in (-1, 1):
        add(J["hip"] + side * s * 0.075, mid + side * s * 0.085, 0.125, 0.125, coat, 0.07)
        add(mid + side * s * 0.085, J["neck"] - up * 0.16 + side * s * 0.10, 0.125, 0.12, coat, 0.07)
    add(J["shL"], J["shR"], 0.075, 0.075, coat, 0.06)
    add(J["neck"] - up * 0.06, J["head"], 0.06, 0.055, SKIN, 0.03)
    for S, h in (("L", hL), ("R", hR)):
        add(h, J["kn" + S], 0.105, 0.072, trousers, 0.04)
        add(J["kn" + S], J["an" + S], 0.076, 0.062, trousers, 0.03)
        toe = J.get("toe" + S, J["an" + S] + fwd * 0.17 * np.array([1, 1, 0]) - [0, 0, 0.05])
        add(J["an" + S] - [0, 0, 0.03], toe, 0.058, 0.045, DARK, 0.02)
        add(J["sh" + S], J["el" + S], 0.068, 0.052, coat, 0.035)
        add(J["el" + S], J["ha" + S], 0.054, 0.040, coat, 0.02)
        add(J["ha" + S], J["ha" + S] + (J["ha" + S] - J["el" + S]) * 0.18, 0.043, 0.036, SKIN, 0.015)
        if long_coat:
            add(h, (h + J["kn" + S]) / 2 + (J["kn" + S] - h) * 0.45, 0.13, 0.15, coat, 0.08)
    hd = J["head"]
    hu = up / np.linalg.norm(up)
    if "look" in J:
        hf = J["look"] / np.linalg.norm(J["look"])
    else:
        hf = fwd
    add(hd + hu * 0.03, hd + hu * 0.09, 0.088, 0.092, SKIN, 0.02)
    add(hd + hf * 0.05 - hu * 0.02, hd + hf * 0.055 + hu * 0.02, 0.055, 0.05, SKIN, 0.02)
    pts = np.array([q for a, b, *_ in P for q in (a, b)])
    lo, hi = pts.min(0) - 0.24, pts.max(0) + 0.24
    ax = [np.arange(l, h, step) for l, h in zip(lo, hi)]
    G = np.stack(np.meshgrid(*ax, indexing="ij"), -1).astype(np.float32)
    dist = np.full(G.shape[:3], 9.0, np.float32)
    colour = np.zeros(G.shape, np.float32)
    best = np.full(G.shape[:3], 9.0, np.float32)
    for a, b, ra, rb, c, k in P:
        ab = b - a
        t = np.clip(((G - a) @ ab.astype(np.float32)) / (ab @ ab + 1e-9), 0, 1)
        d = np.linalg.norm(G - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
        h = np.maximum(k - np.abs(dist - d), 0) / k
        dist = np.minimum(dist, d) - h * h * k * 0.25
        w = d < best
        best[w] = d[w]
        colour[w] = c
    if helmet or hat:
        # a shell over the skull with a brim
        q = G - (hd + hu * 0.075)
        zz, ff = q @ hu, q @ hf
        d = np.linalg.norm(q * 1.0, axis=-1) - 0.128
        d = np.maximum(d, -(zz - 0.02))
        rad = np.sqrt(np.maximum((q ** 2).sum(-1) - zz ** 2, 0))
        brim = np.maximum(rad - (0.155 if helmet else 0.19) - 0.02 * (ff > 0), np.abs(zz - 0.02) - 0.016)
        d = np.minimum(d, brim)
        w = d < best
        colour[w] = hat or HELM
        dist = np.minimum(dist, d)
    v, f, _, _ = measure.marching_cubes(dist, 0.0)
    i = np.clip(np.round(v).astype(int), 0, np.array(dist.shape) - 1)
    # a little cloth unevenness
    vv = lo + v * step
    col = colour[i[:, 0], i[:, 1], i[:, 2]]
    return vv, f[:, ::-1], col, (hd + hu * 0.10 + hf * 0.15, hf)


def person(j, at=(0, 0, 0), yaw=0.0, scale=1.0, light=0.0, **kw):
    if not _person_mat or _person_mat[0].users < 0:
        k = Nodes("Person")
        a = k.n("ShaderNodeVertexColor", layer_name="col")
        pos = k.n("ShaderNodeNewGeometry").outputs["Position"]
        grime = k.ramp(k.noise(pos, 9, 2, 0.7), [(0.3, (0.55, 0.55, 0.55)), (0.7, (1.25, 1.2, 1.15))])
        k.link(k.mix(1.0, a.outputs[0], grime, "MULTIPLY"), k.b.inputs["Base Color"])
        k.b.inputs["Roughness"].default_value = 0.85
        bump = k.n("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.6
        bump.inputs["Distance"].default_value = 0.03
        k.link(k.noise(pos, 11, 2, 0.55), bump.inputs["Height"])
        k.link(bump.outputs[0], k.b.inputs["Normal"])
        _person_mat[:] = [k.m]
    v, f, c, (lp, lf) = person_mesh(j, **kw)
    o = mesh_object("person", v, f, _person_mat[0], attr=c)
    m = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Scale(scale, 4)
    o.matrix_world = m
    parts = [o]
    if light > 0:
        p, d = m @ Vector(lp), (m.to_3x3() @ Vector(lf)).normalized()
        parts.append(spot(p, p + d * 3 - Vector((0, 0, 0.6)), light, 62, (1.0, 0.74, 0.42), haze=0.5, blend=0.8, radius=0.03))
        parts.append(ball(p - d * 0.01, 0.028, glow_mat((1.0, 0.8, 0.5), 40)))
    return parts


def new_scene_caches():
    _rocks.clear()
    _person_mat.clear()
    LAMPS.clear()
    _glow.clear()


_glow = {}


def glow_mat(c, p):
    if (c, p) not in _glow:
        _glow[(c, p)] = plain("glow", (0, 0, 0), emit=c, power=p)
    return _glow[(c, p)]


# joints: x right of the figure, y forward, z up
def stand(armL=(-0.30, 0.02, 0.86), armR=(0.30, 0.02, 0.86), lean=0.0, elL=None, elR=None, look=None, spread=0.1):
    J = dict(hip=(0, 0, 0.95), neck=(0, lean, 1.50), head=(0, lean * 1.2 + 0.02, 1.61),
             shL=(-0.19, lean * 0.92, 1.42), shR=(0.19, lean * 0.92, 1.42),
             knL=(-spread, 0.03, 0.50), knR=(spread, 0.03, 0.50), anL=(-spread * 1.2, -0.02, 0.09), anR=(spread * 1.2, 0.0, 0.09),
             haL=armL, haR=armR)
    for S, h, e in (("L", armL, elL), ("R", armR, elR)):
        s = np.array(J["sh" + S])
        J["el" + S] = e if e is not None else tuple(bend(s, np.array(h), 0.29, 0.29, S))
    if look:
        J["look"] = look
    return J


def bend(s, h, a, b, S):
    """Elbow of a two-bone arm from shoulder s to hand h."""
    d = h - s
    L = min(np.linalg.norm(d), (a + b) * 0.999)
    u = d / np.linalg.norm(d)
    x = (a * a - b * b + L * L) / (2 * L)
    r = math.sqrt(max(a * a - x * x, 0))
    pole = np.array([-0.5 if S == "L" else 0.5, -0.5, -1.0])
    pole -= u * (pole @ u)
    return s + u * x + pole / np.linalg.norm(pole) * r


def swing(t):
    """A miner with a pick; t 0..1 is one stroke: up, hold, down, the hit at 0.62."""
    k = np.interp(t % 1.0, [0, 0.30, 0.42, 0.62, 0.72, 1.0], [0.35, 1.0, 1.0, 0.0, 0.02, 0.35])
    k = sstep(k)
    ang = math.radians(-12 + 138 * k)  # of the arms, above the horizon
    lean = 0.26 - 0.32 * k
    dip = 0.10 * (1 - k)
    J = stand(lean=lean, spread=0.17)
    for n in ("hip", "neck", "head", "shL", "shR"):
        J[n] = (J[n][0], J[n][1] - 0.05 * (1 - k), J[n][2] - dip)
    J["knL"], J["anL"] = (-0.15, 0.26, 0.50 - dip * 0.3), (-0.17, 0.24, 0.09)
    J["knR"], J["anR"] = (0.15, -0.08, 0.48), (0.18, -0.30, 0.09)
    sh = (np.array(J["shL"]) + np.array(J["shR"])) / 2
    reach = 0.50 - 0.06 * k
    c = sh + reach * np.array([0, math.cos(ang), math.sin(ang)])
    tip = ang + math.radians(-8 + 62 * k)  # the handle trails the arms at the top
    d = np.array([0, math.cos(tip), math.sin(tip)])
    J["haR"], J["haL"] = tuple(c + d * 0.16 + [0.03, 0, 0]), tuple(c - d * 0.10 - [0.03, 0, 0])
    for S in "LR":
        J["el" + S] = tuple(bend(np.array(J["sh" + S]), np.array(J["ha" + S]), 0.29, 0.29, S))
    n = np.array([0, -d[2], d[1]])
    tool = (c - d * 0.20, c + d * 0.68, n)
    return J, tool


def pick(tool, m, wood, iron):
    """A miner's pick: round haft from tool[0] to tool[1], a curved head tapering to points."""
    a, b, n = (np.array(x, float) for x in tool)
    L = np.linalg.norm(b - a)
    u = (b - a) / L
    n = n - u * (n @ u)
    n /= np.linalg.norm(n)
    w = np.cross(u, n)

    def tube(pts, rx, ry, ax, ay, mat, seg=10):
        V, k = [], len(pts)
        for i, p in enumerate(pts):
            for j in range(seg):
                g = 2 * math.pi * j / seg
                V.append(p + ax[i] * math.cos(g) * rx[i] + ay[i] * math.sin(g) * ry[i])
        F = [(i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j) for i in range(k - 1) for j in range(seg)]
        o = mesh_object("pick", V, F, mat)
        o.matrix_world = m
        return o

    k = 7
    haft = [a + (b - a) * i / (k - 1) * 1.03 for i in range(k)]
    r = [0.021, 0.019, 0.018, 0.018, 0.019, 0.022, 0.026]
    out = [tube(haft, r, r, [n] * k, [w] * k, wood)]
    s = np.linspace(-1, 1, 13)
    head = [b + n * x * 0.33 - u * (0.115 * x * x) for x in s]
    tan = [n - u * 0.23 * x / 0.33 for x in s]
    side = [np.cross(q / np.linalg.norm(q), w) for q in tan]
    th = [0.031 * (1 - abs(x)) ** 0.7 + 0.003 for x in s]
    wd = [0.024 * (1 - abs(x)) ** 0.5 + 0.004 for x in s]
    out.append(tube(head, th, wd, side, [w] * 13, iron))
    return out


def remove(objs):
    for o in objs:
        if o in LAMPS:
            LAMPS.remove(o)
        d = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if d is not None and d.users == 0:
            if isinstance(d, bpy.types.Mesh):
                bpy.data.meshes.remove(d)
            elif isinstance(d, bpy.types.Light):
                bpy.data.lights.remove(d)


# ------------------------------------------------------------ render one frame
def render(path):
    """Writes path.exr (colour and depth) and path.npz (camera and lamps, for the haze)."""
    s = bpy.context.scene
    bpy.context.view_layer.update()
    s.render.filepath = path + ".exr"
    bpy.ops.render.render(write_still=True)
    cam = s.camera
    L = [(*o.matrix_world.translation, *(np.array(o.data.color) * o.data.energy * o["haze"])) for o in LAMPS if not o.hide_render]
    np.savez(path + ".npz", cam=np.array(cam.matrix_world), lens=cam.data.lens, lamps=np.array(L, np.float32).reshape(-1, 6))
