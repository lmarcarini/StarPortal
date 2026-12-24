"""The five mine shots. Each builds its scene once, then poses any frame.

    python shots.py NAME WIDTH HEIGHT SAMPLES OUT_DIR "[frames]"

Nobody is seen whole: heaped salt hides people below the chest, so the Ring stays the subject
(owner, 2026-12-23). The camera paths are repeated in film.py (camera_at); keep them the same.
"""
import math, sys, time
import numpy as np

import bpy
from mathutils import Matrix, Vector
from lib import *

FPS = 24
LAMP_C = (1.0, 0.55, 0.22)
FLOOD = (1.0, 0.78, 0.52)


def lerp(a, b, t):
    return tuple(np.array(a) * (1 - t) + np.array(b) * t)


class Tunnel:
    """1. The end of a tunnel: a salt face by lantern light. Heaped
    spoil and the pit props hide the miners; what shows is their picks at work."""
    n = 132

    def __init__(self):
        salt = salt_material()
        self.wood, self.iron = plain("wood", (0.20, 0.12, 0.06), 0.9, tex="wood"), plain("iron", (0.10, 0.10, 0.11), 0.4, 0.9)
        cavern(salt, half=2.35, top=3.0, y0=0.6, y1=-13, step=0.05, seed=41)
        floor(salt, x=(-2.8, 2.8), y=(-13, 1), step=0.035, seed=43, flat=0.03)
        u, w = np.meshgrid(np.linspace(-3, 3, 200), np.linspace(-0.3, 3.4, 130))
        p = np.c_[u.ravel(), w.ravel()]
        y = facets(p, 51, 1.6, 0.25, 0.12) + facets(p, 52, 12, 0.35, 0.03)
        paint(mesh_object("end", np.c_[p[:, 0], y - 0.15, p[:, 1]], grid_faces(200, 130), salt, smooth=False))
        for yy in (-1.9, -4.6, -7.6):
            for s in (-1, 1):
                beam((s * 1.95, yy, 0), (s * 1.80, yy, 2.45), 0.19, self.wood)
            beam((-2.1, yy, 2.5), (2.1, yy, 2.55), 0.22, self.wood)
        for s in (-0.3, 0.3):
            beam((s - 0.1, -13, 0.07), (s - 0.1, -1.6, 0.07), 0.05, self.iron, 0.07)
        for yy in np.arange(-12, -1.6, 0.6):
            beam((-0.65, yy, 0.03), (0.45, yy, 0.03), 0.12, self.wood, 0.06)
        rng = np.random.default_rng(5)
        rocks(salt, [(rng.uniform(-1.9, 1.9), rng.uniform(-1.5, -0.4) if i < 40 else rng.uniform(-9, -1), 0.06, rng.uniform(0.1, 0.42) if i < 40 else rng.uniform(0.05, 0.2)) for i in range(80)])
        # spoil heaped across the tunnel, higher than a waist
        u, w = np.meshgrid(np.linspace(-2.4, 2.4, 300), np.linspace(-1.3, 1.3, 120))
        p = np.c_[u.ravel(), w.ravel()]
        crest = 1.05 + 0.32 * vnoise(p * [1, 0] + 20, 91, 1.3) + 0.14 * np.abs(p[:, 0])
        z = crest * np.clip(1 - (np.abs(p[:, 1]) / 1.25) ** 1.4, 0, 1) - 0.1 + facets(p, 92, 14.0, 0.3, 0.03) + facets(p, 93, 90.0, 0.3, 0.006)
        paint(mesh_object("spoil", np.c_[p[:, 0], p[:, 1] - 2.75, z], grid_faces(300, 120), salt))
        rocks(salt, [(rng.uniform(-2, 2), -2.75 + rng.uniform(-0.7, 0.3), rng.uniform(0.7, 1.05), rng.uniform(0.08, 0.3)) for _ in range(45)], 9)
        # a tub half full of salt, near the camera
        for z in (0.32, 0.55, 0.78):
            beam((0.62, -4.9, z), (0.62, -3.7, z), 0.06, self.wood, 0.21)
            beam((1.42, -4.9, z), (1.42, -3.7, z), 0.06, self.wood, 0.21)
            beam((0.62, -4.9, z), (1.42, -4.9, z), 0.06, self.wood, 0.21)
        rocks(salt, [(rng.uniform(0.75, 1.3), rng.uniform(-4.7, -3.9), 0.78, rng.uniform(0.2, 0.45)) for _ in range(16)], 3)
        self.lantern((-0.05, -1.95, 2.12), 95)
        self.lantern((0.12, -0.72, 0.17), 105)
        self.lantern((-1.25, -4.35, 0.42), 34)
        lamp((0.5, -10.5, 2.2), 16, (0.45, 0.6, 1.0), 0.5, 0.0)
        self.moving = []
        self.cam = camera(bpy.context.scene, 32)

    def lantern(self, p, power):
        ball(p, 0.05, glow_mat((1.0, 0.62, 0.28), 60))
        for dz in (-0.12, 0.11):
            beam((p[0], p[1], p[2] + dz - 0.02), (p[0], p[1], p[2] + dz + 0.02), 0.13, self.iron)
        l = lamp((p[0], p[1], p[2]), power, LAMP_C, 0.05)
        self.lamps = getattr(self, "lamps", []) + [(l, power)]

    def frame(self, f):
        remove(self.moving)
        self.moving = []
        t = f / FPS
        for at, yaw, ph, per in (((-1.00, -1.05, 0.02), -0.12, 0.12, 1.75), ((1.12, -1.10, 0.02), 0.18, 0.60, 1.95)):
            J, tool = swing(t / per + ph)
            m = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z")
            self.moving += person(J, at, yaw, light=0.0)
            self.moving += pick(tool, m, self.wood, self.iron)
        for i, (l, p) in enumerate(self.lamps):
            l.data.energy = p * (1 + 0.06 * math.sin(t * 9 + i) + 0.04 * math.sin(t * 23.7 + 2 * i))
        k = f / self.n
        aim(self.cam, lerp((-0.15, -8.6, 1.42), (-0.05, -6.3, 1.36), k), (0.05, 0, 1.72))


class Find:
    """2. Close on the face: a last blow, the salt drops away, and there is worked metal behind."""
    n = 6 * FPS
    HIT = 34

    def __init__(self):
        self.salt = salt_material()
        self.wood, self.iron = plain("wood", (0.20, 0.12, 0.06), 0.9, tex="wood"), plain("iron", (0.12, 0.12, 0.13), 0.35, 0.95)
        self.wall = Wall(self.salt, x=(-5.6, 0.4), z=(0.2, 4.4), step=0.004, soft=3.0)
        ring(0.55)
        self.cam = camera(bpy.context.scene, 45)
        self.fire = lamp((-4.3, -2.3, 3.3), 60, LAMP_C, 0.06)
        self.torch = spot((-2.0, -3.4, 2.2), (-2.6, 0, 2.1), 10, 26, (1.0, 0.86, 0.62), haze=0.12, blend=0.7)
        lamp((0.5, -2.5, 1.0), 6, (0.45, 0.6, 1.0), 0.4, 0.0)
        rng = np.random.default_rng(9)
        self.chips = []
        for i in range(70):
            a, r = rng.uniform(0, 6.28), rng.uniform(0, 0.5)
            p = np.array([FIND[0] + r * math.cos(a), -1.05, FIND[1] + r * math.sin(a)])
            s = rng.uniform(0.26, 0.55) if i < 13 else rng.uniform(0.02, 0.12)
            o = rocks(self.salt, [(*p, s)], i)[0]
            v = np.array([rng.uniform(-0.6, 0.6), rng.uniform(-1.5, -0.3), rng.uniform(-0.3, 0.9)])
            self.chips.append((o, p, v, rng.uniform(-4, 4, 3), rng.uniform(0, 0.28) * (r + 0.4), np.array(o.rotation_euler)))
        self.moving = []

    def frame(self, f):
        t = f / FPS
        th = (f - self.HIT) / FPS
        self.wall.dig(0.0, 0.0 if th < 0 else 0.62)
        for o, p, v, w, late, r0 in self.chips:
            q = th - late
            o.hide_render = th < 0
            if q > 0:
                o.location = p + v * q + np.array([0, 0, -4.9 * q * q])
                o.rotation_euler = r0 + w * q
            else:
                o.location = p
                o.rotation_euler = r0
        remove(self.moving)
        self.moving = []
        # the pick's head swings in from the right: two blows
        blow = 14 if f < 24 else self.HIT
        a = (blow - f) / 9.0 if f <= blow else (f - blow) / 26.0
        a = min(max(a, 0), 1)
        hit = np.array([FIND[0] + 0.05, -1.12, FIND[1] + 0.03])
        ang = a ** 1.4 * 1.5
        if f < self.HIT + 26:
            piv = hit + np.array([0.95, -0.9, -0.75])
            R = Matrix.Translation(piv) @ Matrix.Rotation(ang * 0.45, 4, Vector((0.62, 0.5, -0.1)).normalized()) @ Matrix.Translation(-piv)
            u = np.array([-0.80, 0.30, 0.42])
            u /= np.linalg.norm(u)
            n = np.array([-0.30, 0.80, -0.52])
            n = n - u * (n @ u)
            n /= np.linalg.norm(n)
            head = hit - n * 0.33 + u * 0.115
            self.moving = pick((head - u * 0.85, head, n), R, self.wood, self.iron)
        k = sstep(f / self.n)
        shake = 0.012 * math.exp(-abs(th) * 9) * (th >= 0) * math.sin(f * 2.4)
        # a torch comes up to the hole
        g = float(sstep((th - 0.7) / 1.6))
        self.torch.data.energy = 170 * g
        aim(self.torch, lerp((-1.2, -3.0, 2.9), (-2.1, -2.6, 2.6), g), (lerp((-1.7, -0.3, 1.5), (-2.62, -0.3, 2.12), g)))
        self.fire.data.energy = 60 * (1 + 0.06 * math.sin(t * 9) + 0.04 * math.sin(t * 23.7))
        aim(self.cam, lerp((-2.25, -3.35, 2.12), (-2.52, -2.35, 2.16), k), (FIND[0] + 0.08 * (1 - k), -0.4, FIND[1] + shake), shake)


PEOPLE = [  # stage from, to, position, yaw, kind; at most two at work at a time
    (0.00, 0.20, (-1.5, -3.1, 0.05), 0.2, "swing0"), (0.12, 0.40, (-3.9, -2.9, 0.1), -0.2, "swing1"),
    (0.28, 0.52, (0.5, -3.0, 0.05), 0.1, "swing0"), (0.44, 0.68, (2.9, -3.0, 0.05), -0.3, "swing2"),
    (0.60, 0.80, (-4.3, -3.2, 0.1), 0.9, "carry"), (0.74, 0.90, (3.9, -3.1, 0.1), -0.5, "swing1"),
]


def pose(kind, seed=0):
    if kind == "point":
        return stand(armR=(0.24, 0.52, 1.52), armL=(-0.30, 0.05, 0.86), look=(0.1, 1, 0.45)), None
    if kind == "carry":
        return stand(armL=(-0.2, 0.36, 1.02), armR=(0.2, 0.36, 1.02), lean=-0.04), None
    if kind.startswith("swing"):
        return swing({"0": 0.34, "1": 0.60, "2": 0.10}[kind[-1]])
    if kind == "look":
        return stand(look=(0, 1, 0.75), armL=(-0.29, 0.0, 0.85), armR=(0.29, 0.03, 0.85)), None
    return stand(look=(0, 1, 0.5), armR=(0.14, 0.26, 1.10)), None


class Chamber:
    """The face opened into a chamber, with timbers, ladders and work lights."""

    def base(self, crust, heap):
        self.salt = salt_material()
        self.wood, self.iron = plain("wood", (0.24, 0.145, 0.07), 0.9, tex="wood"), plain("iron", (0.10, 0.10, 0.11), 0.4, 0.9)
        self.wall = Wall(self.salt)
        cavern(self.salt)
        floor(self.salt, heap=heap)
        self.ring = ring(crust)

    def bank(self, y, height, half=8.5):
        """A ridge of spoil across the chamber, between the camera and the people."""
        nu, nv = 420, 70
        u, w = np.meshgrid(np.linspace(-half, half, nu), np.linspace(-1.5, 1.5, nv))
        p = np.c_[u.ravel(), w.ravel()]
        crest = height * (0.90 + 0.22 * vnoise(p * [1, 0] + 20, 61, 0.9) + 0.06 * vnoise(p * [1, 0] + 20, 62, 3.0))
        z = crest * np.clip(1 - (np.abs(p[:, 1]) / 1.45) ** 1.5, 0, 1) - 0.12
        z += facets(p, 63, 9.0, 0.35, 0.03) + facets(p, 64, 60.0, 0.3, 0.008)
        paint(mesh_object("bank", np.c_[p[:, 0], p[:, 1] + y, z], grid_faces(nu, nv), self.salt))
        rng = np.random.default_rng(65)
        rocks(self.salt, [(rng.uniform(-half, half), y + rng.uniform(-0.8, 0.25), height * 0.72 * rng.uniform(0.5, 1.0), rng.uniform(0.12, 0.5)) for _ in range(70)], 66)

    def flood(self, p, target, power):
        """A work light on a tripod."""
        out = [beam((p[0] + 0.45 * math.cos(a), p[1] + 0.45 * math.sin(a), 0), (p[0], p[1], p[2] - 0.15), 0.04, self.iron) for a in (0.3, 2.4, 4.5)]
        d = (Vector(target) - Vector(p)).normalized()
        out.append(beam(Vector(p) - d * 0.16, Vector(p) - d * 0.02, 0.34, self.iron))
        out.append(beam(Vector(p) - d * 0.02, Vector(p) + d * 0.005, 0.28, glow_mat((1.0, 0.82, 0.58), 14)))
        out.append(spot(Vector(p) + d * 0.05, target, power, 95, FLOOD, haze=0.16, blend=0.6, radius=0.12))
        return out

    def staging(self, side):
        """Timber staging with a ladder at one side of the Ring."""
        o, x0, x1 = [], side * 4.45, side * 5.75
        for x in (x0, x1):
            for y in (-1.0, -2.3):
                o.append(beam((x, y, 0), (x, y, 6.4), 0.14, self.wood))
        for z in (2.6, 5.2):
            for y in (-1.0, -1.32, -1.64, -1.96, -2.28):
                o.append(beam((x0 - side * 0.25, y, z), (x1 + side * 0.25, y, z), 0.05, self.wood, 0.28))
            o.append(beam((x0, -2.3, z - 0.12), (x1, -2.3, z - 0.12), 0.1, self.wood))
        o.append(beam((x0, -2.36, 0.2), (x1, -2.36, 2.4), 0.09, self.wood))
        o.append(beam((x1, -2.36, 2.8), (x0, -2.36, 5.0), 0.09, self.wood))
        o += ladder((side * 5.1, -3.1, 0), (side * 5.1, -2.4, 3.2), self.wood)
        return o


class Dig(Chamber):
    """3. Weeks in seconds: the face goes back stroke by stroke and the Ring comes out of it."""
    n = 11 * FPS
    HOLD = 5  # frames each picture of the time lapse stays

    def __init__(self):
        self.base(0.62, 0.55)
        self.cam = camera(bpy.context.scene, 28)
        self.bank(-5.0, 1.15)
        rng = np.random.default_rng(2)
        self.spoil = [(o, rng.uniform(0.05, 0.95)) for o in rocks(self.salt, [(rng.uniform(-7, 7), rng.uniform(-3.6, -1.2), 0.1, rng.uniform(0.15, 0.7)) for _ in range(150)], 4)]
        self.sets = [(0.36, 9, self.staging(-1)), (0.52, 9, self.staging(1))]
        self.lights = [(0.0, 0.40, self.lantern((-3.3, -2.4, 1.5), 150)), (0.0, 0.62, self.lantern((-0.4, -2.7, 0.9), 110)),
                       (0.24, 9, self.flood((-5.6, -6.0, 2.3), (-1.0, 0, 3.2), 1150)), (0.62, 9, self.flood((5.8, -5.6, 2.3), (1.0, 0, 4.4), 1250)),
                       (0.44, 9, self.lantern((-5.1, -1.7, 5.75), 120)), (0.60, 9, self.lantern((5.1, -1.7, 3.2), 110))]
        self.moving, self.last = [], None

    def lantern(self, p, power):
        return [ball(p, 0.07, glow_mat((1.0, 0.62, 0.28), 45)), lamp(p, power, LAMP_C, 0.07)]

    def frame(self, f):
        k = f / self.n
        aim(self.cam, lerp((-1.7, -9.0, 1.75), (0.0, -14.6, 1.95), float(sstep(k))), lerp((-1.7, 0, 2.75), (0, 0, 3.95), float(sstep(k))))
        q = int(f / self.HOLD) * self.HOLD / self.n
        if q == self.last:
            return
        self.last = q
        p = min(q * 1.08, 1.0)
        self.wall.dig(0.05 + 0.97 * p, 0.55)
        for o, a in self.spoil:
            o.hide_render = not a < p
        for a, b, group in self.sets + self.lights:
            for o in group:
                o.hide_render = not (a <= p < b)
        rng = np.random.default_rng(int(q * 1000))
        for a, b, group in self.lights:
            group[-1].data.energy = group[-1].data.get("e", 0) or group[-1].data.energy
            group[-1].data["e"] = group[-1].data.energy
        remove(self.moving)
        self.moving = []
        for i, (a, b, at, yaw, kind) in enumerate(PEOPLE):
            if not a <= p < b:
                continue
            at = (at[0] + rng.uniform(-0.3, 0.3), at[1] + rng.uniform(-0.35, 0.35), at[2])
            yaw += rng.uniform(-0.5, 0.5)
            if kind.startswith("swing"):
                kind = "swing%d" % rng.integers(0, 3)
            J, tool = pose(kind)
            self.moving += person(J, at, yaw, light=14.0, step=0.03)
            if tool:
                self.moving += pick(tool, Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z"), self.wood, self.iron)


class Marks(Chamber):
    """4. Along the Ring's face: a raking light crosses the marks, salt still in the grooves."""
    n = 5 * FPS

    def __init__(self):
        self.base(0.40, 0.4)
        self.wall.dig(1.0)
        self.cam = camera(bpy.context.scene, 50)
        self.rake = spot((0, 0, 0), (0, 1, 0), 75, 120, (1.0, 0.72, 0.42), haze=0.03, blend=1.0)
        lamp((3.5, -3.0, 3.0), 12, (0.45, 0.6, 1.0), 0.5, 0.0)
        lamp((-5.2, -2.6, 8.2), 420, LAMP_C, 0.15, 0.2)

    def frame(self, f):
        k = f / self.n
        a = math.radians(-62 + 44 * float(k * 0.75 + sstep(k) * 0.25))
        at = lambda r, y, da=0.0: (r * math.sin(a + da), y, RING_Z + r * math.cos(a + da))
        aim(self.cam, at(3.15, -1.75, -0.16), at(3.32, -0.35, 0.10), -a * 0.55)
        b = -0.34 + 0.75 * k
        aim(self.rake, at(3.95, -1.0, b), at(3.25, -0.35, b * 0.3))


class Reveal(Chamber):
    """5. The Ring whole and clear, one person in front of it. Then the lamps fail, one by one."""
    n = 9 * FPS
    ORDER = [2, 4, 3, 1, 0]  # the lamps, in the order they die
    STILL = 116  # the camera has come to rest

    def __init__(self):
        self.base(0.30, 0.5)
        self.wall.dig(1.05)
        self.cam = camera(bpy.context.scene, 26)
        self.staging(-1)
        self.staging(1)
        rng = np.random.default_rng(2)
        rocks(self.salt, [(s * rng.uniform(3.2, 7.5), rng.uniform(-3.4, -1.0), 0.15, rng.uniform(0.15, 0.7)) for _ in range(75) for s in (-1, 1)], 4)
        self.groups = [self.flood((-5.6, -6.2, 2.3), (-0.6, 0, 3.6), 1300), self.flood((5.8, -5.8, 2.3), (0.8, 0, 4.6), 1300)]
        for p, e in (((-5.1, -1.7, 5.75), 150), ((5.1, -1.7, 5.75), 130), ((4.9, -1.7, 3.1), 90)):
            self.groups.append([ball(p, 0.07, glow_mat((1.0, 0.62, 0.28), 45.0 + p[0])), lamp(p, e, LAMP_C, 0.07)])
        self.power = [g[-1].data.energy for g in self.groups]
        person(stand(look=(0, 1, 0.75), armL=(-0.29, 0.0, 0.85), armR=(0.34, 0.22, 1.30)), (0.35, -4.7, 0.08), 0.05, coat=(0.30, 0.25, 0.17), long_coat=True, helmet=False, hat=(0.20, 0.15, 0.10), step=0.018)
        self.bank(-6.1, 1.02)
        self.hand = lamp((0.66, -4.55, 1.22), 150, LAMP_C, 0.05, 1.0)
        ball((0.66, -4.55, 1.22), 0.045, glow_mat((1.0, 0.62, 0.28), 50))

    def frame(self, f):
        dead = max(f - 1000, 0)  # frames 1000 to 1005: at rest, with that many lamps dead
        for i, (g, e) in enumerate(zip(self.groups, self.power)):
            on = self.ORDER.index(i) >= dead
            g[-1].data.energy = e if on else 0.0001
            g[-2].hide_render = not on
        k = float(sstep(min(f / self.STILL, 1) * 0.5 + 0.5) * 2 - 1)
        aim(self.cam, lerp((1.1, -10.2, 1.1), (0.0, -15.2, 1.6), k), lerp((0.3, 0, 4.4), (0, 0, 3.95), k))


SHOTS = dict(tunnel=Tunnel, find=Find, dig=Dig, marks=Marks, reveal=Reveal)

if __name__ == "__main__":
    name, w, h, spp, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]
    frames = eval(sys.argv[6])
    new_scene_caches()
    reset(w, h, spp)
    t0 = time.time()
    shot = SHOTS[name]()
    print("built", name, round(time.time() - t0, 1), flush=True)
    for f in frames:
        p = "%s/%s_%04d" % (out, name, f)
        if os.path.exists(p + ".npz"):
            continue
        t0 = time.time()
        shot.frame(f)
        a = time.time() - t0
        render(p)
        print("frame", name, f, round(a, 1), round(time.time() - t0, 1), flush=True)
