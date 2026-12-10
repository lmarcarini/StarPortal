"""Group `test`: one tiny sound for the Audio service tests (audio/sfx/test/test_beep_1.ogg).
Intent: a 300 ms soft sine blip at 880 Hz; it only has to exist and be short."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import sfxlib as S

if __name__ == "__main__":
    tt = S.t(0.3)
    x = np.sin(2 * np.pi * 880 * tt) * S.env(len(tt), 0.003, 0.28)
    print(S.save_ogg("test", "test_beep", 1, x, peak=0.5))
