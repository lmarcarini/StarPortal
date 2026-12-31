"""Mesh tools: cutting regions out of the base mesh, thinning them, and tying any points to the
base mesh so that they follow its shapes, its joints and both sexes."""

import bpy  # noqa: F401  (bpy must load before mathutils)
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def triangles(faces: list) -> np.ndarray:
    out = []
    for face in faces:
        for k in range(1, len(face) - 1):
            out.append((face[0], face[k], face[k + 1]))
    return np.array(out, dtype=int).reshape(-1, 3)


def normals(points: np.ndarray, tris: np.ndarray) -> np.ndarray:
    a, b, c = (points[tris[:, k]] for k in range(3))
    flat = np.cross(b - a, c - a)
    out = np.zeros_like(points)
    for k in range(3):
        np.add.at(out, tris[:, k], flat)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)


def compact(points: np.ndarray, tris: np.ndarray) -> tuple:
    used, flat = np.unique(tris, return_inverse=True)
    return points[used], flat.reshape(-1, 3), used


def clip(points: np.ndarray, tris: np.ndarray, field: np.ndarray) -> tuple:
    """The part of the mesh where `field` (one value for each point) is over 0, with a clean edge."""
    points, edges, out = list(points), {}, []

    def cross(a: int, b: int) -> int:
        key = (min(a, b), max(a, b))
        if key not in edges:
            t = field[a] / (field[a] - field[b])
            edges[key] = len(points)
            points.append(points[a] + (points[b] - points[a]) * t)
        return edges[key]

    for tri in tris:
        shape = []
        for k in range(3):
            a, b = int(tri[k]), int(tri[(k + 1) % 3])
            if field[a] > 0:
                shape.append(a)
            if (field[a] > 0) != (field[b] > 0):
                shape.append(cross(a, b))
        out += [(shape[0], shape[k], shape[k + 1]) for k in range(1, len(shape) - 1)]
    left, small, _used = compact(np.array(points), np.array(out, dtype=int))
    return left, small


def split(points: np.ndarray, tris: np.ndarray) -> tuple:
    """The same surface with every triangle cut in four; `points` may have more columns than three."""
    middles, count, new, out = {}, len(points), [], []

    def middle(a: int, b: int) -> int:
        key = (min(a, b), max(a, b))
        if key not in middles:
            middles[key] = count + len(new)
            new.append((points[a] + points[b]) / 2)
        return middles[key]

    for a, b, c in tris:
        ab, bc, ca = middle(a, b), middle(b, c), middle(c, a)
        out += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
    return np.concatenate([points, new]), np.array(out)


def thin(points: np.ndarray, tris: np.ndarray, count: int) -> tuple:
    """The mesh thinned to about `count` triangles, the same on both sides of the body."""
    if len(tris) <= count:
        return points, tris
    mesh = bpy.data.meshes.new("thin")
    mesh.from_pydata([tuple(p) for p in points], [], [tuple(int(i) for i in t) for t in tris])
    thing = bpy.data.objects.new("thin", mesh)
    bpy.context.scene.collection.objects.link(thing)
    less = thing.modifiers.new("less", "DECIMATE")
    less.ratio = count / len(tris)
    less.use_collapse_triangulate = True
    done = thing.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    done.calc_loop_triangles()
    out = np.array([v.co[:] for v in done.vertices])
    left = np.array([t.vertices[:] for t in done.loop_triangles], dtype=int)
    bpy.data.objects.remove(thing)
    return out, left


def thin_painted(
    points: np.ndarray, tris: np.ndarray, uv: np.ndarray, tone: np.ndarray, count: int, keep: np.ndarray = None
) -> tuple:
    """`thin` for a mesh with a uv for each corner and up to four values for each point, both kept.
    Points with a high `keep` (0 to 1) go last."""
    mesh = bpy.data.meshes.new("thin")
    mesh.from_pydata([tuple(p) for p in points], [], [tuple(int(i) for i in t) for t in tris])
    values = np.zeros((len(points), 4), np.float32)
    values[:, : tone.shape[1]] = tone
    mesh.color_attributes.new("tone", "FLOAT_COLOR", "POINT").data.foreach_set("color", values.ravel())
    mesh.uv_layers.new(name="uv").data.foreach_set("uv", uv.astype(np.float32).ravel())
    thing = bpy.data.objects.new("thin", mesh)
    bpy.context.scene.collection.objects.link(thing)
    less = thing.modifiers.new("less", "DECIMATE")
    less.ratio = count / len(tris)
    less.use_collapse_triangulate = True
    if keep is not None:
        group = thing.vertex_groups.new(name="less")
        for step in range(1, 9):
            group.add(np.flatnonzero(np.round((1 - keep) * 8) == step).tolist(), step / 8, "REPLACE")
        less.vertex_group, less.vertex_group_factor = "less", 8.0
    done = thing.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    out = np.array([v.co[:] for v in done.vertices])
    left = np.array([p.vertices[:] for p in done.polygons], dtype=int)
    kept, paint = np.empty(len(out) * 4, np.float32), np.empty(len(left) * 6, np.float32)
    done.color_attributes["tone"].data.foreach_get("color", kept)
    done.uv_layers["uv"].data.foreach_get("uv", paint)
    bpy.data.objects.remove(thing)
    return out, left, paint.reshape(-1, 3, 2), kept.reshape(-1, 4)[:, : tone.shape[1]]


def tree(points: np.ndarray, tris: np.ndarray) -> BVHTree:
    return BVHTree.FromPolygons([tuple(p) for p in points], [tuple(int(i) for i in t) for t in tris])


class Tie:
    """Points tied to the nearest triangles of a host surface in the base mesh."""

    def __init__(self, base: np.ndarray, host: np.ndarray, points: np.ndarray):
        near = tree(base, host)
        self.corners = np.zeros((len(points), 3), dtype=int)
        self.share = np.zeros((len(points), 3))
        for i, point in enumerate(points):
            at, _normal, index, _far = near.find_nearest(Vector(point))
            a, b, c = base[host[index]]
            self.corners[i] = host[index]
            self.share[i] = _barycentric(np.array(at), a, b, c)
        self.away = points - self.follow(base)

    def follow(self, values: np.ndarray) -> np.ndarray:
        """`values` (one row for each base vertex) carried to the tied points."""
        return (values[self.corners] * self.share[..., None]).sum(axis=1)


def _barycentric(p, a, b, c) -> np.ndarray:
    u, v, w = b - a, c - a, p - a
    uu, uv, vv, wu, wv = u @ u, u @ v, v @ v, w @ u, w @ v
    under = uu * vv - uv * uv
    if abs(under) < 1e-14:
        return np.array([1.0, 0.0, 0.0])
    s, t = (vv * wu - uv * wv) / under, (uu * wv - uv * wu) / under
    return np.clip(np.array([1 - s - t, s, t]), 0.0, 1.0)


def split_seams(points: np.ndarray, tris: np.ndarray, corner_uv: np.ndarray) -> tuple:
    """Splits vertices whose triangles need different uvs. Returns the old index of each new
    vertex, the new triangles and the uv of each new vertex."""
    keys, source, uvs = {}, [], []
    out = np.zeros_like(tris)
    for t in range(len(tris)):
        for k in range(3):
            uv = corner_uv[t, k]
            key = (int(tris[t, k]), round(float(uv[0]), 5), round(float(uv[1]), 5))
            if key not in keys:
                keys[key] = len(source)
                source.append(key[0])
                uvs.append(uv)
            out[t, k] = keys[key]
    return np.array(source, dtype=int), out, np.array(uvs)


def openness(points: np.ndarray, facing: np.ndarray, around: BVHTree, reach: float) -> np.ndarray:
    """How open the air is over each point (1: nothing near, 0: shut in)."""
    rng = np.random.default_rng(7)
    rays = rng.normal(size=(40, 3))
    rays /= np.linalg.norm(rays, axis=1, keepdims=True)
    out = np.ones(len(points))
    for i, point in enumerate(points):
        ways = np.where((rays @ facing[i])[:, None] < 0, -rays, rays) + facing[i] * 0.35
        start = Vector(point + facing[i] * 0.06)
        shut = 0.0
        for way in ways:
            hit = around.ray_cast(start, Vector(way).normalized(), reach)
            if hit[0] is not None:
                shut += 1.0 - hit[3] / reach
        out[i] = 1.0 - shut / len(ways)
    return out
