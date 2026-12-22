"""Builds the hover pallet, which carries artefacts through the base, in Blender and exports it.

Run with Blender 4.2 or later (or the `bpy` Python module):
    blender --background --python tools/artefacts/build_hover_pallet.py
    python tools/artefacts/build_hover_pallet.py     (with `pip install bpy`)

Writes art/3d/artefacts/hover_pallet.glb (what the game loads) and
art/3d/artefacts/source/hover_pallet.blend (to open and tweak in Blender).

Conventions:
- Metres. Origin on the floor under the middle, up +Y, the handle at the back (glTF -Z).
- The load stands on the deck, at DECK_TOP (HoverPallet.DECK in the game).
- The lift pads underneath use the material "PalletGlow", which the game lights while the
  pallet hovers and dims when it rests on its feet.
"""

import math
import os

import bpy  # noqa: I001  (bpy must load before bmesh)
import bmesh

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_GLB = os.path.join(ROOT, "art", "3d", "artefacts", "hover_pallet.glb")
OUT_BLEND = os.path.join(ROOT, "art", "3d", "artefacts", "source", "hover_pallet.blend")

SIZE = 1.70
CUT = 0.26
FOOT = 0.07
DECK_TOP = 0.24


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


def octagon(size, cut):
    """Corners of a square of side `size` with its corners cut by `cut`, counter-clockwise."""
    h, c = size / 2, size / 2 - cut
    return [(c, -h), (h, -c), (h, c), (c, h), (-c, h), (-h, c), (-h, -c), (-c, -h)]


class Builder:
    """Collects the parts of the pallet in one mesh, a material slot for each."""

    def __init__(self):
        self.bm = bmesh.new()

    def loft(self, outlines, slot):
        """Joins `outlines`, (corners, height) from low to high, into one closed solid."""
        rings = [[self.bm.verts.new((x, y, z)) for x, y in pts] for pts, z in outlines]
        faces = [self.bm.faces.new(rings[0][::-1]), self.bm.faces.new(rings[-1])]
        for low, high in zip(rings, rings[1:]):
            for k in range(len(low)):
                j = (k + 1) % len(low)
                faces.append(self.bm.faces.new((low[k], low[j], high[j], high[k])))
        for face in faces:
            face.material_index = slot

    def box(self, at, size, slot, bevel=0.0):
        x, y, z = at
        w, d = size[0] / 2, size[1] / 2

        def ring(inset):
            a, b = w - inset, d - inset
            return [(x - a, y - b), (x + a, y - b), (x + a, y + b), (x - a, y + b)]

        layers = [(ring(0.0), z), (ring(0.0), z + size[2] - bevel)]
        if bevel:
            layers.append((ring(bevel), z + size[2]))
        self.loft(layers, slot)

    def drum(self, at, radius, low, high, slot, sides=24):
        def ring(r):
            return [(at[0] + math.cos(2 * math.pi * k / sides) * r,
                     at[1] + math.sin(2 * math.pi * k / sides) * r) for k in range(sides)]

        self.loft([(ring(radius), low), (ring(radius), high)], slot)


METAL, DECK, TRIM, GLOW, DARK = range(5)


def build_frame(b):
    """The frame: a thick eight-sided slab with a chamfered edge and a dark band round it."""
    low, high = FOOT, DECK_TOP - 0.02
    b.loft([(octagon(SIZE - 0.22, CUT), low), (octagon(SIZE - 0.04, CUT), low + 0.05)], DARK)
    b.loft([(octagon(SIZE, CUT), low + 0.05), (octagon(SIZE, CUT), high - 0.02),
            (octagon(SIZE - 0.05, CUT), high)], METAL)
    b.loft([(octagon(SIZE - 0.20, CUT - 0.04), high), (octagon(SIZE - 0.22, CUT - 0.04), DECK_TOP)],
           DECK)


def build_deck(b):
    """Raised tread bars on the deck, and the ring the load is locked in."""
    for i in range(-4, 5):
        for j in range(-4, 5):
            if abs(i) + abs(j) > 6 or math.hypot(i, j) < 3.0:
                continue
            wide = (i + j) % 2 == 0
            b.box((i * 0.15, j * 0.15, DECK_TOP), (0.085 if wide else 0.022,
                  0.022 if wide else 0.085, 0.006), METAL)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        b.drum((math.cos(a) * 0.40, math.sin(a) * 0.40), 0.035, DECK_TOP, DECK_TOP + 0.035, TRIM)


def build_pads(b):
    """Four lift pads that glow underneath, and four short feet to rest on."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.drum((sx * 0.46, sy * 0.46), 0.20, FOOT - 0.025, FOOT + 0.02, METAL)
            b.drum((sx * 0.46, sy * 0.46), 0.155, FOOT - 0.032, FOOT - 0.024, GLOW)
    for x, y in ((0.0, 0.68), (0.0, -0.68), (0.68, 0.0), (-0.68, 0.0)):
        b.box((x, y, 0.0), (0.16, 0.16, FOOT + 0.01), DARK)


def build_sides(b):
    """A thin light along each long side, and painted corners."""
    half = SIZE / 2
    z = FOOT + 0.082
    for s in (-1, 1):
        b.box((s * half, 0.0, z), (0.012, 0.74, 0.016), GLOW)
        b.box((0.0, s * half, z), (0.74, 0.012, 0.016), GLOW)
        for t in (-1, 1):
            b.box((s * 0.66, t * 0.66, DECK_TOP - 0.02), (0.10, 0.10, 0.012), TRIM)


def build_handle(b):
    """The guide rail at the back: two posts and a bar with a small panel."""
    y = SIZE / 2 - 0.07
    for s in (-1, 1):
        b.box((s * 0.36, y, DECK_TOP - 0.03), (0.045, 0.045, 0.80), METAL)
    b.box((0.0, y, DECK_TOP + 0.75), (0.80, 0.055, 0.05), DARK, 0.012)
    b.box((0.0, y - 0.02, DECK_TOP + 0.58), (0.26, 0.05, 0.15), METAL, 0.01)
    b.box((0.0, y + 0.012, DECK_TOP + 0.62), (0.18, 0.05, 0.07), GLOW)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = [
        material("PalletMetal", (0.17, 0.18, 0.195), 0.85, 0.45),
        material("PalletDeck", (0.055, 0.06, 0.066), 0.7, 0.6),
        material("PalletTrim", (0.62, 0.36, 0.05), 0.3, 0.5),
        material("PalletGlow", (0.05, 0.12, 0.15), 0.0, 0.4, (0.35, 0.80, 1.0), 3.0),
        material("PalletDark", (0.05, 0.053, 0.058), 0.6, 0.6),
    ]
    b = Builder()
    for part in (build_frame, build_deck, build_pads, build_sides, build_handle):
        part(b)
    bmesh.ops.recalc_face_normals(b.bm, faces=b.bm.faces)
    mesh = bpy.data.meshes.new("Pallet")
    b.bm.to_mesh(mesh)
    b.bm.free()
    for m in mats:
        mesh.materials.append(m)
    bpy.context.collection.objects.link(bpy.data.objects.new("Pallet", mesh))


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
