"""One body of another people: its skeleton, its pieces, and the three models written from them.

The skeleton has the staff's bones (tools/people/base.py) in other places, so that the game moves
everybody alike. Everything here is in metres; the files' own unit is glb.py's.
"""

import multiprocessing
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "people"))

import bpy  # noqa: E402, F401  (before numpy's friends)
import movement  # noqa: E402
import numpy as np  # noqa: E402
import shapes  # noqa: E402
from base import BONE_INDEX, BONES  # noqa: E402
from glb import SCALE, Glb  # noqa: E402
from scipy.sparse import coo_matrix  # noqa: E402
from scipy.sparse.csgraph import connected_components  # noqa: E402
from scipy.spatial import cKDTree  # noqa: E402
from solid import ease, skin  # noqa: E402

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "art", "3d", "aliens"))
# The levels of detail by the end of the file's name, as for the staff: portraits, the Gate hall and
# the base's cut-away.
LEVELS = ("_near", "", "_far")
# How far around a point something still takes light from it, in metres.
REACH = 0.22
# Corners of a piece whose light is worked out; the others take their neighbours'.
LIT = 4000
FORK = multiprocessing.get_context("fork")
# How coarse a trial is: ALIEN_DRAFT=2 doubles the step of every form and writes portraits only.
DRAFT = float(os.environ.get("ALIEN_DRAFT", 1))
_work = []


def _do(index: int):
    call, args = _work[index]
    return call(*args)


def side_by_side(work: list) -> list:
    """The results of each (function, arguments) of `work`, worked out in processes of their own."""
    _work[:] = work
    with FORK.Pool(os.cpu_count()) as pool:
        return pool.map(_do, range(len(work)), chunksize=1)


class Figure:
    def __init__(self, people: str, joints: dict):
        """`joints`: where each bone of the middle and of the left side turns, or every bone."""
        self.people = people
        places = {}
        for name, at in joints.items():
            if name in BONE_INDEX:
                places[name] = np.array(at, float)
                continue
            places[f"{name}.L"] = np.array(at, float)
            places[f"{name}.R"] = np.array(at, float) * (-1, 1, 1)
        self.joints = np.array([places[bone[0]] for bone in BONES])
        self.pieces = {}
        self.extra = {}
        # The cloth that the pieces lie on, when they are clothes for somebody else's body.
        self.host = None
        # Pieces that need nothing more, by the level of detail and by name, as glb.py takes them.
        self.ready = {}
        self._forms = []

    def at(self, bone: str) -> np.ndarray:
        return self.joints[BONE_INDEX[bone]]

    def add(self, name, mesh, counts, bones, tone=None, uv=None, extra=False) -> None:
        """A piece, whose `name` begins with its material, with `counts` triangles in each of LEVELS.

        `mesh`: points and tris, with u and v when it is a sheet. `bones(points)` gives each point's
        share of every bone, `tone(points, mesh)` its three inks. `extra` pieces are worn by some
        only, and throw no shade on the others; one with a name is worn instead of that piece."""
        points = mesh["points"]
        inks = np.zeros((len(points), 4))
        if tone is not None:
            inks[:, 1:4] = np.clip(np.stack(np.broadcast_arrays(*tone(points, mesh)), axis=1), 0, 1)
        corners = (uv or _wrapped)(points, mesh)
        self.pieces[name] = {
            "points": points, "tris": mesh["tris"], "uv": corners, "tone": inks,
            "counts": counts, "bones": bones,
        }
        if extra:
            self.extra[name] = extra

    def solid(self, name, forms, low, high, step, counts, bones, tone=None, **more) -> None:
        """`add` for a form, or for (form, mirrored) pairs that make one piece, skinned in `write`."""
        self.pieces[name] = {}  # keeps its place
        forms = forms if isinstance(forms, list) else [(forms, False)]
        self._forms.append((name, forms, (low, high, step * DRAFT), counts, bones, tone, more))

    def _skin_forms(self) -> None:
        work = [(skin, (form, *job[2])) for job in self._forms for form, _turned in job[1]]
        done = iter(side_by_side(work))
        for name, forms, _where, counts, bones, tone, more in self._forms:
            meshes = []
            for _form, turned in forms:
                points, tris = next(done)
                mesh = {"points": points, "tris": tris}
                mesh = mesh if self.host is None else _without_crumbs(mesh)
                meshes.append(mirrored(mesh) if turned else mesh)
            self.add(name, joined(*meshes), counts, bones, tone, **more)

    def rigid(self, bone: str):
        """The shares of something that hangs on one bone."""

        def share(points):
            out = np.zeros((len(points), len(BONES)))
            out[:, BONE_INDEX[bone]] = 1
            return out

        return share

    def limbs(self, *names: str, soft: float = 0.06):
        """The shares of something that bends at the joints of `names`: a chain along the body, or
        with the ends ".L" and ".R" left out, the same chain on both sides."""

        def share(points):
            out = np.zeros((len(points), len(BONES)))
            for side, mine in _sides(names, points):
                chain = [n + side if n + side in BONE_INDEX else n for n in names]
                left = np.ones(mine.sum())
                for k in range(len(chain) - 1, 0, -1):
                    here, above = self.at(chain[k]), self.at(chain[k - 1])
                    way = here - above
                    way /= np.linalg.norm(way)
                    past = ease(-soft, soft, (points[mine] - here) @ way)
                    out[mine, BONE_INDEX[chain[k]]] = left * past
                    left = left * (1 - past)
                out[mine, BONE_INDEX[chain[0]]] += left
            return out

        return share

    def skirt(self, top: float, low: float, spine=("hips", "spine", "chest"), hold: float = 0.10):
        """The shares of a robe: its upper part bends with `spine`, and from `top` down to `low` more
        and more of it is pushed by the leg on its side."""
        above = self.limbs(*spine, soft=0.1)

        def share(points):
            out = above(points)
            legs = 1 - ease(low, top, points[:, 1])[:, None]
            left = ease(-hold, hold, points[:, 0])
            push = np.zeros_like(out)
            knee = 1 - ease(self.at("shin.L")[1] - 0.15, self.at("shin.L")[1] + 0.1, points[:, 1])
            for side, much in (("L", left), ("R", 1 - left)):
                push[:, BONE_INDEX[f"leg.{side}"]] = much * (1 - knee * 0.55)
                push[:, BONE_INDEX[f"shin.{side}"]] = much * knee * 0.55
            return out * (1 - legs) + push * legs

        return share

    def write(self, cycles: dict) -> None:
        """Writes the models of every level; `cycles` as movement.CYCLES."""
        os.makedirs(OUT, exist_ok=True)
        self._skin_forms()
        self._light()
        baked = self._moves(cycles)
        levels = [level for i, level in enumerate(LEVELS) if any(p["counts"][i] for p in self.pieces.values())]
        levels = levels if DRAFT == 1 else levels[:1]
        side_by_side([(self._write_level, (level, baked)) for level in levels])

    def _write_level(self, level: str, baked: dict) -> None:
        out = Glb()
        out.skeleton(BONES, self.joints / SCALE)
        sizes = []
        for name, piece in self.pieces.items():
            count = piece["counts"][LEVELS.index(level)]
            if count <= 0:
                continue
            done = self._finished(piece, count)
            sizes.append(f"{name} {len(done['triangles'])}")
            out.mesh(name, done)
        for name, done in self.ready.get(level, {}).items():
            out.mesh(name, done)
        for name, tracks in baked.items():
            out.animation(name, *tracks)
        path = os.path.join(OUT, f"{self.people}{level}.glb")
        out.write(path)
        print(f"{path}: {os.path.getsize(path) // 1024} KB; triangles: {', '.join(sizes)}", flush=True)

    def _moves(self, cycles: dict) -> dict:
        """The movements; the feet and the robe's hem stay over the floor."""
        joints, soles = self.joints / SCALE, {}
        for side in "LR":
            foot, toes = self.at(f"foot.{side}"), self.at(f"toes.{side}")
            soles[f"foot.{side}"] = np.array([(foot[0], 0, foot[2] - 0.05), (foot[0], 0, toes[2])]) / SCALE
            soles[f"toes.{side}"] = np.array([(toes[0], 0, toes[2]), (toes[0], 0, toes[2] + 0.07)]) / SCALE
        movement.CYCLES.update(cycles)
        return {name: movement.bake(name, joints, soles) for name in cycles}

    def _light(self) -> None:
        """How open the air is over every point (red)."""
        worn = {name: piece for name, piece in self.pieces.items() if name not in self.extra}
        some = {name: shapes.thin(piece["points"], piece["tris"], 6000) for name, piece in worn.items()}
        work = [(_open_air, (piece, some, self.extra.get(name))) for name, piece in self.pieces.items()]
        for piece, air in zip(self.pieces.values(), side_by_side(work)):
            piece["tone"][:, 0] = air

    def _pushed(self, points: np.ndarray, source: np.ndarray) -> dict:
        """How the host's shapes move the piece with `points`, whose corners come from `source`."""
        if self.host is None:
            return {}
        tie = self.host.tie(points)
        still = np.zeros((len(source), 3))
        return {name: (tie.follow(moved)[source] / SCALE, still) for name, moved in self.host.pushed.items() if abs(moved).max() > 0.0005}

    def _finished(self, piece: dict, count: int) -> dict:
        points, tris, uv, tone = piece["points"], piece["tris"], piece["uv"], piece["tone"]
        if len(tris) > count:
            keep = _borders(tris, tone, count)
            for lines in (keep, None):
                points, tris, uv, tone = shapes.thin_painted(points, tris, uv, tone, count, lines)
                if len(tris) < count * 1.3:
                    break
        source, split, uvs = shapes.split_seams(points, tris, uv)
        facing = shapes.normals(points, tris)
        bones = piece["bones"](points)
        top = np.argsort(-bones, axis=1)[:, :4]
        weights = np.take_along_axis(bones, top, axis=1)
        return {
            "points": points[source] / SCALE,
            "normals": facing[source],
            "uvs": uvs,
            "shade": np.clip(tone[source], 0, 1),
            "bones": top[source],
            "weights": (weights / weights.sum(axis=1, keepdims=True))[source],
            "triangles": split,
            "shapes": self._pushed(points, source),
        }


def _without_crumbs(mesh: dict) -> dict:
    """`mesh` without its loose bits, left where the host's cloth has a lining."""
    tris, count = mesh["tris"], len(mesh["points"])
    joints = coo_matrix((np.ones(len(tris) * 2), (tris[:, [0, 1]].ravel(), tris[:, [1, 2]].ravel())), (count, count))
    parts, part = connected_components(joints, directed=False)
    sizes = np.bincount(part[tris[:, 0]], minlength=parts)
    points, tris = shapes.compact(mesh["points"], tris[sizes[part[tris[:, 0]]] > 0.08 * len(tris)])[:2]
    return {"points": points, "tris": tris}


def _open_air(piece: dict, worn: dict, instead) -> np.ndarray:
    """How open the air is over a piece, among the pieces `worn` but the one it is worn `instead` of."""
    around = [mesh for name, mesh in worn.items() if name != instead]
    starts = np.cumsum([0] + [len(mesh[0]) for mesh in around])
    around_points = np.concatenate([mesh[0] for mesh in around]) / SCALE
    around_tris = np.concatenate([mesh[1] + start for mesh, start in zip(around, starts)])
    points = piece["points"]
    facing = shapes.normals(points, piece["tris"])
    some = np.arange(len(points))
    if len(some) > LIT:
        some = np.random.default_rng(3).choice(len(points), LIT, replace=False)
    around = shapes.tree(around_points, around_tris)
    air = shapes.openness(points[some] / SCALE, facing[some], around, REACH / SCALE)
    far, near = cKDTree(points[some]).query(points, k=min(6, len(some)))
    same = (facing[some][near] * facing[:, None]).sum(axis=2) > 0.2
    share = (same + 1e-4) / (far + 0.004)
    return (air[near] * share).sum(axis=1) / share.sum(axis=1)


def _borders(tris: np.ndarray, tone: np.ndarray, count: int):
    """1 where the inks change, so that a thinner mesh keeps the lines of the pattern; None if plain.
    A mesh of few triangles cannot keep them all."""
    out = np.zeros(len(tone))
    for k in range(3):
        change = abs(tone[tris[:, k], 1:] - tone[tris[:, k - 1], 1:]).max(axis=1)
        for i in (k, k - 1):
            np.maximum.at(out, tris[:, i], change)
    return np.clip(out * 1.6, 0, 1 if count > 4000 else 0.75) if out.max() > 0.3 else None


def _sides(names: tuple, points: np.ndarray) -> list:
    if all(name in BONE_INDEX for name in names):
        return [("", np.ones(len(points), bool))]
    return [(".L", points[:, 0] >= 0), (".R", points[:, 0] < 0)]


def _wrapped(points: np.ndarray, mesh: dict) -> np.ndarray:
    """The uv of each corner in metres: round the piece's upright middle, or along its sheet."""
    tris = mesh["tris"]
    if "u" in mesh:
        turn, up = mesh["u"], mesh["v"]
        long = np.linalg.norm(np.ptp(points, axis=0)) * 0.8
        round_by = 2 * np.pi * np.ptp(points[:, 0]) / 2 * 0.8
    else:
        middle = (points.max(axis=0) + points.min(axis=0)) / 2
        turn = np.arctan2(points[:, 0] - middle[0], -(points[:, 2] - middle[2])) / (2 * np.pi) % 1.0
        up, long = -points[:, 1], 1.0
        round_by = 2 * np.pi * max(0.05, np.ptp(points[:, 0]) / 2 * 0.8)
    across = turn[tris]
    across = np.where(np.ptp(across, axis=1)[:, None] > 0.5, np.where(across < 0.5, across + 1, across), across)
    return np.stack([across * round_by, up[tris] * long], axis=2)


def joined(*meshes: dict) -> dict:
    """Several meshes as one."""
    keys = set.intersection(*[set(mesh) for mesh in meshes]) - {"tris"}
    out = {key: np.concatenate([mesh[key] for mesh in meshes]) for key in keys}
    starts = np.cumsum([0] + [len(mesh["points"]) for mesh in meshes[:-1]])
    out["tris"] = np.concatenate([mesh["tris"] + start for mesh, start in zip(meshes, starts)])
    return out


def mirrored(mesh: dict) -> dict:
    """The same on the right side."""
    return {**mesh, "points": mesh["points"] * (-1, 1, 1), "tris": mesh["tris"][:, ::-1]}


def pair(mesh: dict) -> dict:
    return joined(mesh, mirrored(mesh))


def landed(mesh: dict, points: np.ndarray, way) -> np.ndarray:
    """Where lines from `points` along `way` meet `mesh`; those that miss stay on the last that did."""
    from mathutils import Vector

    over, out = shapes.tree(mesh["points"], mesh["tris"]), np.array(points, float)
    hits = [over.ray_cast(Vector(point), Vector(way))[0] for point in points]
    good = np.array([hit is not None for hit in hits])
    out[good] = [tuple(hit) for hit in hits if hit is not None]
    for k in range(3):
        out[~good, k] = np.interp(np.flatnonzero(~good), np.flatnonzero(good), out[good, k])
    return out


def eyeballs(at, size: float, iris: float, rings: int = 24) -> dict:
    """Both eyes: half balls that look ahead. The uv is the place on the iris, 1 at its rim, y down
    (as person_iris.gdshaderinc)."""
    at = np.array(at, float)
    points, tris = [np.array((0, 0, 1.0))], []
    sides = rings * 2
    for i in range(1, rings + 1):
        polar = np.pi * 0.62 * i / rings
        for k in range(sides):
            turn = 2 * np.pi * k / sides
            points.append((np.sin(polar) * np.cos(turn), np.sin(polar) * np.sin(turn), np.cos(polar)))
    points = np.array(points)
    for k in range(sides):
        tris.append((0, 1 + k, 1 + (k + 1) % sides))
        for i in range(rings - 1):
            a, b = 1 + i * sides + k, 1 + i * sides + (k + 1) % sides
            tris += [(a, a + sides, b), (b, a + sides, b + sides)]
    tris = np.array(tris)
    out = np.arccos(np.clip(points[:, 2], -1, 1))
    flat = points[:, :2] / np.maximum(np.linalg.norm(points[:, :2], axis=1), 1e-9)[:, None]
    uv = flat * (out / np.arcsin(iris / size))[:, None] * (1, -1)
    left = {"points": points * size + at, "tris": tris}
    both = joined(left, {"points": points * size + at * (-1, 1, 1), "tris": tris})
    return {**both, "corner": np.concatenate([uv, uv])[both["tris"]]}
