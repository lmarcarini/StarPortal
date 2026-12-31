"""The 3D staff's own cloth (art/3d/people/person_*.glb) as something to dress over."""

import json
import os
import struct

import numpy as np
import shapes
from base import BONES
from glb import SCALE
from scipy.ndimage import gaussian_filter, map_coordinates

PEOPLE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "art", "3d", "people"))
KINDS = {5121: np.uint8, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Host:
    """One piece of a person's model, whose bones and shapes what lies on it takes over."""

    def __init__(self, model: str, piece: str, is_welded: bool = True):
        with open(os.path.join(PEOPLE, f"{model}.glb"), "rb") as file:
            raw = file.read()
        long = struct.unpack("<I", raw[12:16])[0]
        self._doc, self._blob = json.loads(raw[20 : 20 + long]), raw[28 + long :]
        mesh = next(mesh for mesh in self._doc["meshes"] if mesh["name"] == piece)
        parts = mesh["primitives"][0]
        has = parts["attributes"]
        self.own = {
            "normals": self._read(has["NORMAL"]).astype(float),
            "uvs": self._read(has["TEXCOORD_0"]).astype(float),
            "shade": self._read(has["COLOR_0"]) / 255.0,
        }
        self.points = self._read(has["POSITION"]).astype(float)
        self.tris = self._read(parts["indices"]).reshape(-1, 3).astype(int)
        self.bones = np.zeros((len(self.points), len(BONES)))
        for k in range(4):
            rows = np.arange(len(self.points))
            np.add.at(self.bones, (rows, self._read(has["JOINTS_0"])[:, k]), self._read(has["WEIGHTS_0"])[:, k])
        names = mesh.get("extras", {}).get("targetNames", [])
        moved = [self._read(target["POSITION"]).astype(float) for target in parts.get("targets", [])]
        self.pushed = dict(zip(names, moved))
        if is_welded:
            self._weld()

    def _read(self, index: int) -> np.ndarray:
        entry = self._doc["accessors"][index]
        start = self._doc["bufferViews"][entry["bufferView"]].get("byteOffset", 0) + entry.get("byteOffset", 0)
        kind, wide = KINDS[entry["componentType"]], WIDE[entry["type"]]
        out = np.frombuffer(self._blob, kind, entry["count"] * wide, start)
        return out if wide == 1 else out.reshape(-1, wide)

    def _weld(self) -> None:
        """Joins the points that only the paint's seams keep apart."""
        _same, first, now = np.unique(np.round(self.points, 5), axis=0, return_index=True, return_inverse=True)
        self.points, self.bones = self.points[first], self.bones[first]
        self.pushed = {name: moved[first] for name, moved in self.pushed.items()}
        self.tris = now.reshape(-1)[self.tris]
        a, b, c = self.tris.T
        self.tris = self.tris[(a != b) & (b != c) & (a != c)]

    def piece(self) -> dict:
        """The piece as glb.py takes it, wherever its points are now."""
        order = np.argsort(-self.bones, axis=1)[:, :4]
        still = np.zeros((len(self.points), 3))
        return {
            **self.own,
            "points": self.points / SCALE,
            "bones": order,
            "weights": np.take_along_axis(self.bones, order, axis=1),
            "triangles": self.tris,
            "shapes": {name: (moved / SCALE, still) for name, moved in self.pushed.items()},
        }

    def joints(self) -> dict:
        """Where each bone turns."""
        out = {}

        def walk(index: int, origin: np.ndarray) -> None:
            node = self._doc["nodes"][index]
            at = origin + node["translation"]
            out["head" if node["name"] == "skull" else node["name"]] = at
            for child in node.get("children") or []:
                walk(child, at)

        walk(0, np.zeros(3))
        return out

    def tie(self, points: np.ndarray) -> shapes.Tie:
        return shapes.Tie(self.points, self.tris, points)

    def forms(self, soft: float, low, high, step: float) -> tuple:
        """How far a place is over the cloth (metres, less than nothing inside), and the
        same with its hollows filled `soft` metres. Worked out between the corners `low` and `high`
        at every `step`."""
        from mathutils import Vector

        low, high = np.array(low, float), np.array(high, float)
        counts = np.ceil((high - low) / step).astype(int) + 1
        grid = np.stack(np.meshgrid(*[np.arange(n) for n in counts], indexing="ij"), axis=-1).reshape(-1, 3)
        over, far = shapes.tree(self.points, self.tris), np.zeros(len(grid))
        facing = shapes.normals(self.points, self.tris)
        for i, place in enumerate(low + grid * step):
            at, _way, index, away = over.find_nearest(Vector(place))
            outward = facing[self.tris[index]].sum(axis=0)
            far[i] = np.copysign(away, (place - np.array(at)) @ outward)
        far = far.reshape(counts)

        def read(table: np.ndarray):
            return lambda p: map_coordinates(table, ((p - low) / step).T, order=1, mode="nearest")

        return read(far), read(gaussian_filter(far, soft / step))
