"""Builds the 3D figures of the other peoples, which the game shows as it does the staff
(src/ui/portrait/body3d/).

    pip install bpy numpy scipy scikit-image
    python tools/aliens/build_aliens.py [ushen oru ossar ...]

Writes art/3d/aliens/<people>.glb with its "_near" and "_far" models. Everything is made here; only
the skeleton's order and the file's writer are the staff's (tools/people/).
"""

import importlib
import sys

import figure as _first  # noqa: F401  (loads bpy)
import poses

PEOPLES = ("ushen", "oru", "ossar", "kindred")


def main() -> None:
    for people in sys.argv[1:] or PEOPLES:
        made = importlib.import_module(people).build()
        for figure in made if isinstance(made, list) else [made]:
            figure.write(poses.CYCLES.get(people, {}))


if __name__ == "__main__":
    main()
