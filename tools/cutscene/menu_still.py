"""The main menu's first picture: the Ring half dug out of the salt, with nobody there.

    python menu_still.py WIDTH HEIGHT SAMPLES OUT.png

The mine is the opening video's (shots.py, Dig), stopped partway and seen with the Ring on the
right and dark rock on the left, where the menu's words stand.
"""
import os
import sys

import numpy as np
from PIL import Image

import bpy
from grade import grade
from lib import aim, ball, camera, glow_mat, lamp, new_scene_caches, render, reset, rocks
from shots import Chamber, LAMP_C

DUG = float(os.environ.get("DUG", 0.53))  # how far the face is dug back, 0 to 1


class Buried(Chamber):
    def __init__(self):
        self.base(0.62, 0.55)
        self.wall.dig(DUG)
        self.bank(-5.0, 0.95, 11.0)
        rng = np.random.default_rng(2)
        places = [(rng.uniform(-7, 7), rng.uniform(-3.6, -1.2), 0.1, rng.uniform(0.15, 0.7)) for _ in range(110)]
        rocks(self.salt, places, 4)
        self.lantern((-0.9, -2.5, 0.95), 210)
        self.lantern((3.4, -2.6, 0.9), 150)
        self.flood((8.2, -7.5, 5.2), (0.2, 0, 4.4), 1500)
        aim(camera(bpy.context.scene, 30), (-2.7, -13.6, 2.0), (-2.7, 0, 4.15))

    def lantern(self, at, power):
        ball(at, 0.07, glow_mat((1.0, 0.62, 0.28), 45.0 + at[0]))
        lamp(at, power, LAMP_C, 0.07)


if __name__ == "__main__":
    width, height, samples, out = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
    new_scene_caches()
    reset(width, height, samples)
    Buried()
    raw = os.path.splitext(out)[0] + "_raw"
    render(raw)
    Image.fromarray(grade(raw, 1.3, 0.028)).save(out)
