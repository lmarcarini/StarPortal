"""Writes the pieces, their shapes, the skeleton and the movements as one .glb file.

Every bone rests without a turn (only moved), so a movement's turns are about the game's own axes.
"""

import json
import struct

import numpy as np

SCALE = 0.1  # decimetres to metres


class Glb:
    def __init__(self):
        self.blob = bytearray()
        self.doc = {
            "asset": {"version": "2.0", "generator": "tools/people/build_people.py"},
            "scene": 0,
            "scenes": [{"nodes": []}],
            "nodes": [],
            "meshes": [],
            "accessors": [],
            "bufferViews": [],
            "skins": [],
            "animations": [],
        }

    def _accessor(self, array: np.ndarray, kind: str, component: int, bounds=False) -> int:
        while len(self.blob) % 4:
            self.blob.append(0)
        raw = array.tobytes()
        self.doc["bufferViews"].append(
            {"buffer": 0, "byteOffset": len(self.blob), "byteLength": len(raw)}
        )
        self.blob += raw
        entry = {
            "bufferView": len(self.doc["bufferViews"]) - 1,
            "componentType": component,
            "count": len(array),
            "type": kind,
        }
        if bounds:
            flat = array.reshape(len(array), -1)
            entry["min"] = [float(v) for v in flat.min(axis=0)]
            entry["max"] = [float(v) for v in flat.max(axis=0)]
        self.doc["accessors"].append(entry)
        return len(self.doc["accessors"]) - 1

    def _floats(self, array, kind, bounds=False) -> int:
        return self._accessor(np.asarray(array, np.float32), kind, 5126, bounds)

    def _bytes(self, array: np.ndarray) -> int:
        """Shares from 0 to 1, a byte each."""
        flat = np.round(np.clip(array, 0, 1) * 255).astype(np.uint8)
        index = self._accessor(flat, "VEC4", 5121)
        self.doc["accessors"][index]["normalized"] = True
        return index

    def skeleton(self, bones: list, joints: np.ndarray) -> None:
        """`bones` are (name, parent, ...) with parents first; `joints` where each one turns."""
        index = {bone[0]: i for i, bone in enumerate(bones)}
        for i, bone in enumerate(bones):
            parent = bone[1]
            origin = joints[index[parent]] if parent else np.zeros(3)
            # The game would rename a bone called like a piece.
            node = {"name": "skull" if bone[0] == "head" else bone[0], "translation": [float(v) for v in (joints[i] - origin) * SCALE]}
            self.doc["nodes"].append(node)
            if parent:
                self.doc["nodes"][index[parent]].setdefault("children", []).append(i)
        inverse = np.tile(np.eye(4), (len(bones), 1, 1))
        inverse[:, 3, :3] = -joints * SCALE
        matrices = self._floats(inverse.reshape(-1, 16), "MAT4")
        self.doc["skins"].append(
            {"joints": list(range(len(bones))), "inverseBindMatrices": matrices, "skeleton": 0}
        )
        self.doc["scenes"][0]["nodes"].append(0)

    def mesh(self, name: str, piece: dict) -> None:
        """`piece`: points, normals, uvs, shade, bones, weights, triangles, shapes."""
        attributes = {
            "POSITION": self._floats(piece["points"] * SCALE, "VEC3", True),
            "NORMAL": self._floats(piece["normals"], "VEC3"),
            "TEXCOORD_0": self._floats(piece["uvs"], "VEC2"),
            "COLOR_0": self._bytes(piece["shade"]),
            "JOINTS_0": self._accessor(piece["bones"].astype(np.uint8), "VEC4", 5121),
            "WEIGHTS_0": self._floats(piece["weights"], "VEC4"),
        }
        flat = piece["triangles"].reshape(-1).astype(np.uint32)
        primitive = {"attributes": attributes, "indices": self._accessor(flat, "SCALAR", 5125)}
        entry = {"name": name, "primitives": [primitive]}
        if piece["shapes"]:
            primitive["targets"] = [
                self._target(points, normals)
                for points, normals in piece["shapes"].values()
            ]
            entry["extras"] = {"targetNames": list(piece["shapes"])}
        self.doc["meshes"].append(entry)
        self.doc["nodes"].append({"name": name, "mesh": len(self.doc["meshes"]) - 1, "skin": 0})
        self.doc["scenes"][0]["nodes"].append(len(self.doc["nodes"]) - 1)

    def _target(self, points: np.ndarray, normals) -> dict:
        """A shape; without `normals` the piece keeps its own."""
        target = {"POSITION": self._floats(points * SCALE, "VEC3", True)}
        if normals is not None:
            target["NORMAL"] = self._floats(normals, "VEC3")
        return target

    def animation(self, name: str, times: np.ndarray, turns: dict, moves: dict) -> None:
        """`turns`: node index to quaternions (x, y, z, w); `moves`: node index to positions."""
        clock = self._floats(times.reshape(-1, 1), "SCALAR", True)
        samplers, channels = [], []
        for path, tracks, kind in (("rotation", turns, "VEC4"), ("translation", moves, "VEC3")):
            for node, values in tracks.items():
                samplers.append({"input": clock, "output": self._floats(values, kind)})
                channels.append(
                    {"sampler": len(samplers) - 1, "target": {"node": node, "path": path}}
                )
        self.doc["animations"].append({"name": name, "samplers": samplers, "channels": channels})

    def write(self, path: str) -> None:
        while len(self.blob) % 4:
            self.blob.append(0)
        self.doc["buffers"] = [{"byteLength": len(self.blob)}]
        text = json.dumps(self.doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        total = 12 + 8 + len(text) + 8 + len(self.blob)
        with open(path, "wb") as out:
            out.write(struct.pack("<4sII", b"glTF", 2, total))
            out.write(struct.pack("<I4s", len(text), b"JSON") + text)
            out.write(struct.pack("<I4s", len(self.blob), b"BIN\0") + self.blob)
