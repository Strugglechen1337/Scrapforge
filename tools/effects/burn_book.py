"""Turns the simulated fire and smoke of burn_sim.py into looping picture books for the game.

    python tools/effects/burn_book.py <folder of the simulation> [fire smoke jet]

8 x 8 pages (the jet 4 x 8) with premultiplied alpha: flames have hardly any alpha, they only add light.
"""
import os
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "effects")
GRID, CELL, OVERLAP = 8, 192, 10
# The jet has pages of double width, half as many.
WIDE = CELL * 2
# Side of a page, as a share of the width of the simulated box.
WINDOW = {"fire": 1.22, "smoke": 1.45}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ramp(x, stops):
    at = np.array([s[0] for s in stops])
    return np.stack([np.interp(x, at, np.array([s[1][c] for s in stops])) for c in range(3)], -1)


def resize(img, w, h):
    """Bilinear, picture is [y, x, channel]."""
    H, W = img.shape[:2]
    ys = np.clip((np.arange(h) + 0.5) * H / h - 0.5, 0, H - 1)
    xs = np.clip((np.arange(w) + 0.5) * W / w - 0.5, 0, W - 1)
    y0, x0 = np.floor(ys).astype(int), np.floor(xs).astype(int)
    y1, x1 = np.minimum(y0 + 1, H - 1), np.minimum(x0 + 1, W - 1)
    fy, fx = (ys - y0)[:, None, None], (xs - x0)[None, :, None]
    top = img[y0][:, x0] * (1 - fx) + img[y0][:, x1] * fx
    low = img[y1][:, x0] * (1 - fx) + img[y1][:, x1] * fx
    return top * (1 - fy) + low * fy


# The camera of the game looks down: what lies further back stands higher in the picture.
TILT = 0.62


def canvas(nz, ny, nx):
    return nz + int(ny * TILT) + 1


def jet(path):
    """A flamethrower from the side, nozzle on the left."""
    return fire(path, True)


def fire(path, thrown=False):
    data = np.load(path)
    flame, soot = data["flame"].astype(np.float32), data["density"].astype(np.float32)
    nz, ny, nx = flame.shape
    # Young flame burns yellow, old flame dark red. The solver counts from 1 down to 0.
    level = np.clip(flame, 0, 1)
    burn = smooth(0.04, 0.55, level)
    colour = ramp(level, [(0.0, (0.10, 0.004, 0.0)), (0.22, (0.75, 0.055, 0.003)), (0.45, (1.0, 0.19, 0.012)), (0.70, (1.0, 0.42, 0.045)), (1.0, (1.0, 0.68, 0.17))])
    # From the front (small y) to the back.
    step = (3.4 if thrown else 1.9) / nx * 9.0
    # The nozzles of the simulation are not part of the picture.
    if not thrown:
        burn *= smooth(0.025, 0.17, np.linspace(0, 1, nz))[:, None, None]
    tilt = 0.0 if thrown else TILT
    high = nz + int(ny * tilt) + 1
    light = np.zeros((high, nx, 3), np.float32)
    through = np.ones((high, nx), np.float32)
    for y in range(ny):
        part = slice(int(y * tilt), int(y * tilt) + nz)
        light[part] += through[part][..., None] * colour[:, y] * (burn[:, y] * step)[..., None]
        through[part] *= np.exp(-(burn[:, y] * 0.34 + np.clip(soot[:, y], 0, 2) * 0.22) * step)
    keep = 1 - smooth(0.90, 1.0, np.linspace(0, 1, high))[:, None]
    alpha = (1 - through) * keep
    light *= keep[..., None]
    light = 1.0 - np.exp(-light * (0.75 if thrown else 1.7))
    return light, alpha


def smoke(path):
    data = np.load(path)
    thick = np.clip(data["density"].astype(np.float32), 0, 3)
    nz, ny, nx = thick.shape
    step = 2.4 / nx
    # Light from the upper left and the front: how much smoke lies on the way.
    shade = np.zeros_like(thick)
    above = np.zeros((ny, nx), np.float32)
    for z in range(nz - 1, -1, -1):
        above = np.roll(above, (1, 1), (0, 1))
        above[0], above[:, 0] = 0, 0
        shade[z] = above
        above = above * 0.985 + thick[z]
    lit = np.exp(-shade * step * 9.0)
    # The side of every billow that faces the light, softened a little.
    soft = thick.copy()
    for axis in range(3):
        soft = (np.roll(soft, 1, axis) + soft * 2 + np.roll(soft, -1, axis)) * 0.25
    gz, gy, gx = np.gradient(soft)
    length = np.sqrt(gx * gx + gy * gy + gz * gz) + 0.004
    facing = np.clip((gx * 0.50 + gy * 0.45 - gz * 0.74) / length, -1, 1) * 0.5 + 0.5
    height = np.linspace(0, 4.0, nz)[:, None, None]
    grey = 0.007 + 0.085 * (0.25 + 0.75 * lit) * facing ** 1.6
    ember = np.exp(-height * 4.5) * smooth(0.10, 0.45, thick) * 0.11
    high = canvas(nz, ny, nx)
    light = np.zeros((high, nx, 3), np.float32)
    through = np.ones((high, nx), np.float32)
    for y in range(ny):
        part = slice(int(y * TILT), int(y * TILT) + nz)
        seen = 1 - np.exp(-thick[:, y] * step * 26.0)
        tone = np.stack([grey[:, y] * 1.02 + ember[:, y] * 0.60, grey[:, y] * 0.97 + ember[:, y] * 0.13, grey[:, y] * 0.95 + ember[:, y] * 0.015], -1)
        light[part] += (through[part] * seen)[..., None] * tone
        through[part] *= 1 - seen
    rise = np.linspace(0, 1, high)[:, None]
    keep = (1 - smooth(0.45, 0.90, rise)) * smooth(0.0, 0.05, rise)
    return light * keep[..., None], (1 - through) * keep


def pages(kind, folder):
    names = sorted(n for n in os.listdir(folder) if n.startswith(kind) and n.endswith(".npz"))
    shots = []
    for name in names:
        light, alpha = globals()[kind](os.path.join(folder, name))
        shot = np.concatenate([light, alpha[..., None]], -1)[::-1]
        if kind == "jet":
            H, W = shot.shape[:2]
            shot = shot * (1 - smooth(0.90, 1.0, np.linspace(0, 1, W)))[None, :, None]
            shot = shot * (1 - smooth(0.80, 1.0, np.abs(np.linspace(-1, 1, H))))[:, None, None]
            shots.append(resize(shot, WIDE, CELL))
            continue
        # A square window around the fire, from just below its foot.
        H, W = shot.shape[:2]
        side = int(W * WINDOW[kind])
        shot = shot[max(H - side - int(W * TILT * 0.22), 0):H - int(W * TILT * 0.22)]
        H = shot.shape[0]
        square = np.zeros((side, side, 4), np.float32)
        if W > side:
            shot = shot[:, (W - side) // 2:(W - side) // 2 + side]
        left = (side - shot.shape[1]) // 2
        square[side - H:, left:left + shot.shape[1]] = shot
        edge = np.linspace(-1, 1, side)
        limit = min(W / side, 1.0)
        square *= (1 - smooth(0.80 * limit, 0.98 * limit, np.abs(edge)))[None, :, None]
        square *= smooth(-1.0, -0.45 if kind == "fire" else -0.10, edge)[:, None, None]
        shots.append(resize(square, CELL, CELL))
    count = GRID * GRID // (2 if kind == "jet" else 1)
    if len(shots) < count + OVERLAP:
        # A trial run: repeat what there is.
        return [shots[i % len(shots)] for i in range(count)]
    # The end melts into the beginning.
    loop = []
    for i in range(count):
        if i < OVERLAP:
            w = (i + 0.5) / OVERLAP
            loop.append(shots[i] * w + shots[i + count] * (1 - w))
        else:
            loop.append(shots[i])
    return loop


def pack(sheet):
    """The way book.gdshaderinc reads it: colour as seen on a screen, light linear."""
    whole = np.maximum(sheet[..., 3], sheet[..., :3].max(-1))[..., None]
    sheet[..., :3] = np.power(np.clip(sheet[..., :3] / np.maximum(whole, 1e-5), 0, 1), 1 / 2.2) * whole
    return sheet


def save(kind, folder):
    loop = pages(kind, folder)
    sheet = np.zeros((GRID * CELL, GRID * CELL, 4), np.float32)
    for i, shot in enumerate(loop):
        wide = shot.shape[1]
        y, x = divmod(i, GRID * CELL // wide)
        sheet[y * CELL:(y + 1) * CELL, x * wide:(x + 1) * wide] = shot
    raw = (np.clip(pack(sheet), 0, 1) * 255 + 0.5).astype(np.uint8)
    n = GRID * CELL
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", "%dx%d" % (n, n), "-i", "-", os.path.join(OUT, kind + ".png")], input=raw.tobytes(), check=True)


if __name__ == "__main__":
    for kind in sys.argv[2:] or ["fire", "smoke"]:
        save(kind, sys.argv[1])
        print(kind)
