"""Packs the pages of blast_render.gd into the books of assets/effects, 6 x 6 pages (the small ones 4 x 4) with
alpha multiplied in.

    python tools/effects/blast_book.py <folder> <side> <kind> [--strip out.png pages...]
"""
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from burn_book import OUT, pack, smooth

GRID, CELL = 6, 320
SMALL = ("puff", "lick", "flash")


def page(folder, kind, number, side, cell):
    data = np.fromfile(os.path.join(folder, "%s_%02d.rgbah" % (kind, number)), np.float16).reshape(side, side, 4).astype(np.float32)
    data = np.nan_to_num(data, posinf=60000.0)
    # Everything ends before the edge of the page.
    line = np.abs(np.linspace(-1, 1, side))
    edge = 1 - smooth(0.90, 0.995, line)
    data *= edge[None, :, None] * edge[:, None, None]
    # Bright light turns white only at the very top.
    light = 1.0 - np.exp(-data[..., :3] * 1.05)
    light = light + (light.mean(-1, keepdims=True) - light) * smooth(0.90, 1.0, light.min(-1, keepdims=True)) * 0.5
    data[..., :3] = light
    n = side // cell
    return data.reshape(cell, n, cell, n, 4).mean((1, 3))


def write(path, picture, form):
    raw = (np.clip(picture, 0, 1) * 255 + 0.5).astype(np.uint8)
    h, w = picture.shape[:2]
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", form, "-s", "%dx%d" % (w, h), "-i", "-", path], input=raw.tobytes(), check=True)


if __name__ == "__main__":
    folder, side, kind = sys.argv[1], int(sys.argv[2]), sys.argv[3]
    if "--strip" in sys.argv:
        k = sys.argv.index("--strip")
        floor = np.array([0.17, 0.145, 0.115])
        shots = [page(folder, kind, int(n), side, side) for n in sys.argv[k + 2:]]
        row = np.concatenate([s[..., :3] + floor * (1 - s[..., 3:]) for s in shots], 1)
        write(sys.argv[k + 1], np.power(np.clip(row, 0, 1), 1 / 2.2), "rgb24")
    else:
        # The last page of an explosion stays empty.
        last = GRID * GRID - 1
        if kind in SMALL:
            GRID, CELL = 4, 256
            last = 16
        if kind == "nuke":
            GRID, CELL = 4, 512
            last = 16
        sheet = np.zeros((GRID * CELL, GRID * CELL, 4), np.float32)
        for i in range(last):
            y, x = divmod(i, GRID)
            sheet[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL] = page(folder, kind, i, side, CELL)
        write(os.path.join(OUT, kind + ".png"), pack(sheet), "rgba")
    print(kind)
