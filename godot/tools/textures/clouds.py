#!/usr/bin/env python3
"""Computes world/grain/clouds.png: a block of cloud, SIDE dots each way, cut into
slices that lie side by side in one picture. Repeats seamlessly in all directions.

    python3 godot/tools/textures/clouds.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

SIDE = 64
ROW = 8  # slices in a row of the picture


def puffs(count, seed):
    """Round heads of cloud: 1 in the middle of a ball, 0 between them."""
    rng = np.random.default_rng(seed)
    at = (np.stack(np.meshgrid(*[np.arange(count)] * 3, indexing="ij"), -1).reshape(-1, 3)
          + rng.random((count ** 3, 3))) / count
    grid = (np.arange(SIDE) + 0.5) / SIDE
    near = np.full((SIDE,) * 3, 9.0)
    for p in at:
        x, y, z = [np.square((grid - c + 0.5) % 1.0 - 0.5) for c in p]
        np.minimum(near, x[:, None, None] + y[None, :, None] + z[None, None, :], out=near)
    return np.clip(1.0 - np.sqrt(near) * count, 0.0, 1.0)


def main():
    block = puffs(4, 3) * 0.55 + puffs(8, 5) * 0.28 + puffs(15, 8) * 0.17
    low, high = np.percentile(block, [1, 99])
    block = np.clip((block - low) / (high - low), 0.0, 1.0)
    sheet = np.zeros((SIDE * SIDE // ROW, SIDE * ROW), np.uint8)
    for k in range(SIDE):
        y, x = k // ROW * SIDE, k % ROW * SIDE
        sheet[y:y + SIDE, x:x + SIDE] = np.rint(block[k] * 255)
    out = Path(__file__).resolve().parents[2] / "world" / "grain" / "clouds.png"
    Image.fromarray(sheet).save(out, optimize=True)
    print(out, out.stat().st_size)


if __name__ == "__main__":
    main()
