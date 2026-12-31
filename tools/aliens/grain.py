"""The fine grain of the other peoples' skin, cloth and metal: pictures that repeat, 512 pixels across.

Red and green are the slope across and down (0.5 is flat), blue is how light the place is, and alpha
how much it shines. alien_ink.gdshaderinc lays them over the figures by their uv.
"""

import os

import numpy as np
from PIL import Image

SIDE = 512


def waves(rng, low: float, high: float, stretch: float = 1.0) -> np.ndarray:
    """Noise whose lumps repeat between `low` and `high` times across, longer downward by `stretch`."""
    across, down = np.fft.fftfreq(SIDE) * SIDE, np.fft.fftfreq(SIDE) * SIDE * stretch
    size = np.hypot(across[None], down[:, None])
    keep = (size >= low) * (size <= high) / np.maximum(size, 1) ** 0.7
    out = np.fft.ifft2(np.fft.fft2(rng.normal(size=(SIDE, SIDE))) * keep).real
    return out / out.std()


def lines(field: np.ndarray, wide: float) -> np.ndarray:
    """1 where `field` crosses 0."""
    return np.clip(1 - abs(field) / wide, 0, 1)


def picture(high: np.ndarray, light: np.ndarray, shine: np.ndarray, steep: float) -> Image.Image:
    across = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * steep
    down = (np.roll(high, -1, 0) - np.roll(high, 1, 0)) * steep
    parts = [0.5 + across, 0.5 + down, light, shine]
    return Image.fromarray((np.clip(np.stack(parts, axis=2), 0, 1) * 255).astype(np.uint8), "RGBA")


def bark(rng) -> Image.Image:
    furrows = lines(waves(rng, 6, 26, 5), 0.5)
    fine = waves(rng, 20, 90, 7)
    checks = lines(waves(rng, 10, 24, 0.5), 0.12) * (waves(rng, 3, 8) > 0.2)
    high = -furrows * 1.4 + fine * 0.35 - checks
    light = 0.5 - 0.22 * furrows + 0.055 * fine - 0.12 * checks + 0.05 * waves(rng, 2, 7)
    return picture(high, light, 0.18 + 0.05 * fine, 0.22)


def hide(rng) -> Image.Image:
    """Wet, pebbled skin."""
    warts = np.clip(waves(rng, 14, 30), 0.4, 2.2) - 0.4
    pores = waves(rng, 50, 110)
    folds = lines(waves(rng, 4, 12), 0.14)
    high = warts * 0.8 + pores * 0.13 - folds * 0.6
    light = 0.5 + 0.05 * warts - 0.11 * folds + 0.03 * waves(rng, 4, 16) + 0.015 * pores
    return picture(high, light, 0.75 + 0.12 * waves(rng, 4, 20), 0.20)


def dry(rng) -> Image.Image:
    """Dry grey skin and bone, finely cracked."""
    cracks = lines(waves(rng, 5, 22), 0.07) * np.clip(waves(rng, 2, 6) + 0.6, 0, 1)
    pits = np.clip(waves(rng, 30, 70) - 1.3, 0, 1)
    high = -cracks * 1.3 - pits + 0.25 * waves(rng, 8, 40)
    light = 0.5 - 0.22 * cracks - 0.10 * pits + 0.05 * waves(rng, 3, 14)
    return picture(high, light, 0.30 + 0.08 * waves(rng, 5, 25), 0.18)


def cloth(rng) -> Image.Image:
    """Coarse homespun, 64 threads across."""
    x, y = np.meshgrid(np.arange(SIDE), np.arange(SIDE))
    over = ((x // 8 + y // 8) % 2).astype(float)
    round_x, round_y = np.sin(np.pi * (x % 8 + 0.5) / 8), np.sin(np.pi * (y % 8 + 0.5) / 8)
    thread = np.where(over > 0, round_x, round_y)
    uneven = np.repeat(rng.normal(size=SIDE // 8), 8)[None] * over + np.repeat(rng.normal(size=SIDE // 8), 8)[:, None] * (1 - over)
    high = thread + 0.15 * waves(rng, 40, 120)
    light = 0.45 + 0.08 * thread + 0.018 * uneven + 0.02 * waves(rng, 5, 20)
    return picture(high, light, 0.05 + 0 * thread, 0.16)


def metal(rng) -> Image.Image:
    """Beaten bronze, darker where hands do not reach."""
    beaten = waves(rng, 8, 18)
    scratches = lines(waves(rng, 3, 60, 0.12), 0.05) * 0.5
    stains = waves(rng, 2, 9)
    high = beaten * 0.8 - scratches * 0.4
    light = 0.5 + 0.02 * beaten - 0.05 * np.clip(stains, 0, 2) + 0.05 * scratches
    return picture(high, light, 0.75 - 0.18 * np.clip(stains, 0, 2), 0.13)


def paint_all(folder: str) -> None:
    os.makedirs(folder, exist_ok=True)
    for index, make in enumerate((bark, hide, dry, cloth, metal)):
        make(np.random.default_rng(20 + index)).save(os.path.join(folder, f"grain_{make.__name__}.png"))


if __name__ == "__main__":
    paint_all(os.path.join(os.path.dirname(__file__), "..", "..", "art", "3d", "aliens"))
