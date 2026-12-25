"""Draws the six explosions of the game as comic flipbooks: ink outlines, hard shades, no photo.
Fire and smoke that last come from burn_sim.py and burn_book.py.

    python tools/effects/explosions.py [names ...] [--sheet file.png]

Each book is one picture with 4 x 4 frames. Colours are multiplied with alpha, so ink covers what is
behind it while glow only adds light. Needs numpy, and ffmpeg to write the PNG.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parents[2] / "assets" / "effects"
GRID = 4
FRAMES = GRID * GRID
SIZE = 384          # pixels of a frame in the finished book
OVER = 2            # drawn larger and scaled down for smooth ink
N = SIZE * OVER
INK = np.array([0.055, 0.040, 0.038])

# From white hot to cold smoke.
FIRE = np.array([
    [1.00, 0.97, 0.80], [1.00, 0.86, 0.42], [1.00, 0.66, 0.17], [0.95, 0.42, 0.07],
    [0.72, 0.22, 0.05], [0.40, 0.12, 0.05], [0.22, 0.15, 0.14], [0.29, 0.26, 0.26], [0.37, 0.34, 0.34]])
ASH = np.array([
    [1.00, 0.96, 0.78], [1.00, 0.84, 0.44], [0.98, 0.62, 0.20], [0.80, 0.38, 0.12],
    [0.50, 0.27, 0.15], [0.36, 0.31, 0.27], [0.46, 0.42, 0.38], [0.56, 0.52, 0.47], [0.64, 0.60, 0.55]])
DIRT = np.array([
    [1.00, 0.95, 0.74], [1.00, 0.80, 0.38], [0.94, 0.54, 0.18], [0.68, 0.36, 0.15],
    [0.42, 0.27, 0.17], [0.33, 0.25, 0.18], [0.42, 0.34, 0.26], [0.50, 0.42, 0.33], [0.57, 0.49, 0.40]])
COLD = np.array([
    [0.94, 1.00, 1.00], [0.66, 0.97, 1.00], [0.32, 0.87, 0.98], [0.13, 0.67, 0.88],
    [0.08, 0.46, 0.70], [0.07, 0.30, 0.52], [0.14, 0.34, 0.54], [0.42, 0.62, 0.80], [0.66, 0.80, 0.94]])


def step(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def ease(t, power=3.0):
    return 1.0 - (1.0 - np.clip(t, 0.0, 1.0)) ** power


class Page:
    """One frame. The origin is the seat of the explosion, y points up, 1 is half the frame."""

    def __init__(self, seat=0.0):
        self.rgb = np.zeros((N, N, 3), np.float32)
        self.a = np.zeros((N, N), np.float32)
        self.seat = seat

    def box(self, x, y, r):
        cx, cy = (x + 1.0) * 0.5 * N, (1.0 - y - self.seat) * 0.5 * N
        pr = r * 0.5 * N + 3
        x0, x1 = int(max(cx - pr, 0)), int(min(cx + pr + 1, N))
        y0, y1 = int(max(cy - pr, 0)), int(min(cy + pr + 1, N))
        if x1 <= x0 or y1 <= y0:
            return None
        gx = (np.arange(x0, x1, dtype=np.float32) + 0.5) / N * 2.0 - 1.0 - x
        gy = 1.0 - self.seat - (np.arange(y0, y1, dtype=np.float32) + 0.5) / N * 2.0 - y
        return (slice(y0, y1), slice(x0, x1)), gx[None, :], gy[:, None]

    def lay(self, where, colour, cover):
        cover = cover.astype(np.float32)
        self.rgb[where] = self.rgb[where] * (1.0 - cover[..., None]) + colour * cover[..., None]
        self.a[where] = self.a[where] * (1.0 - cover) + cover

    def glow(self, x, y, r, colour, power=1.0, veil=0.0, squash=1.0):
        found = self.box(x, y, r)
        if found is None:
            return
        where, gx, gy = found
        d = np.sqrt(gx * gx + (gy / squash) ** 2) / r
        g = np.clip(1.0 - d, 0.0, 1.0) ** 2 * power
        self.rgb[where] += (g[..., None] * np.asarray(colour)).astype(np.float32)
        self.a[where] = np.maximum(self.a[where], np.clip(g * veil, 0.0, 1.0))

    def polygon(self, pts, colour, ink=0.007, line=INK):
        pts = np.asarray(pts, np.float32)
        mid = pts.mean(0)
        r = float(np.abs(pts - mid).max()) + ink * 2.0
        found = self.box(mid[0], mid[1], r)
        if found is None:
            return
        where, gx, gy = found
        gx = np.broadcast_to(gx, (gy.shape[0], gx.shape[1]))
        gy = np.broadcast_to(gy, gx.shape)
        p = pts - mid
        d = np.full(gx.shape, 1e9, np.float32)
        sign = np.ones(gx.shape, np.float32)
        for i in range(len(p)):
            a, b = p[i], p[i - 1]
            e = b - a
            wx, wy = gx - a[0], gy - a[1]
            t = np.clip((wx * e[0] + wy * e[1]) / max(float(e @ e), 1e-9), 0.0, 1.0)
            d = np.minimum(d, (wx - e[0] * t) ** 2 + (wy - e[1] * t) ** 2)
            c1, c2, c3 = gy >= a[1], gy < b[1], e[0] * wy > e[1] * wx
            sign = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -sign, sign)
        d = np.sqrt(d) * sign
        px = 2.0 / N
        if ink > 0.0:
            self.lay(where, line, step(ink + px, ink - px, d))
        self.lay(where, np.asarray(colour), step(px, -px, d))

    def disc(self, x, y, r, tones, light, wave, ink, turn=0.0, lobes=6):
        """A ball of smoke: scalloped edge, ink line, three hard tones towards the light."""
        if r <= 0.004:
            return
        found = self.box(x, y, r * 1.18 + ink)
        if found is None:
            return
        where, gx, gy = found
        ang = np.arctan2(gy, gx) + turn
        edge = r * (1.0 + wave * (np.abs(np.sin(ang * lobes * 0.5)) - 0.6) + wave * 0.5 * np.sin(ang * 2.0 + turn * 3.0))
        d = np.sqrt(gx * gx + gy * gy)
        px = 2.0 / N
        if ink > 0.0:
            self.lay(where, INK, step(edge + ink + px, edge + ink - px, d))
        self.lay(where, tones[2], step(edge + px, edge - px, d))
        for tone, shift, reach in ((tones[1], 0.26, 0.86), (tones[0], 0.46, 0.56)):
            dd = np.sqrt((gx - light[0] * r * shift) ** 2 + (gy - light[1] * r * shift) ** 2)
            self.lay(where, tone, step(edge * reach + px, edge * reach - px, dd) * step(edge + px, edge - px, d))

    def spike(self, angle, start, length, width, tones, ink=0.006, bend=0.0, squash=1.0):
        if length <= 0.01 or width <= 0.001:
            return
        way = np.array([np.cos(angle), np.sin(angle) * squash])
        side = np.array([-np.sin(angle), np.cos(angle)])
        foot = way * start
        tip = way * (start + length) + side * bend * length
        mid = way * (start + length * 0.30) + side * bend * length * 0.2
        for tone, w, l in zip(tones, (1.0, 0.52), (1.0, 0.74)):
            end = foot + (tip - foot) * l
            self.polygon([foot - side * width * w * 0.7, mid - side * width * w, end, mid + side * width * w, foot + side * width * w * 0.7], tone, ink if w == 1.0 else 0.0)

    def rock(self, x, y, size, turn, tone, corners=5, seed=0):
        if size <= 0.004:
            return
        rng = np.random.default_rng(seed)
        a = np.sort(rng.uniform(0, 1, corners) * 0.6 + np.arange(corners)) / corners * 2 * np.pi + turn
        r = size * rng.uniform(0.75, 1.15, corners)
        pts = np.stack([x + np.cos(a) * r, y + np.sin(a) * r], 1)
        self.polygon(pts, np.asarray(tone) * 0.55, 0.006)
        top = pts * 0.62 + np.array([x - size * 0.10, y + size * 0.24]) * 0.38
        self.polygon(top, np.asarray(tone), 0.0)

    def ring(self, rx, ry, y, width, tone, front, ink=0.006, seed=0, broken=0.0):
        """A shock wave seen from the side, thick in front and thin at the back."""
        if rx <= 0.02 or width <= 0.001:
            return
        found = self.box(0.0, y, rx + 0.06)
        if found is None:
            return
        where, gx, gy = found
        ang = np.arctan2(gy / ry, gx / rx)
        rng = np.random.default_rng(seed)
        ph = rng.uniform(0, 6.28, 4)
        wob = 0.5 + 0.5 * np.sin(ang * 3 + ph[0]) * np.sin(ang * 5 + ph[1])
        w = width * (0.45 + 0.75 * wob) * (1.0 if front else 0.55) * step(-0.02, 0.18, wob - broken)
        d = np.abs(np.sqrt((gx / rx) ** 2 + (gy / ry) ** 2) - 1.0)
        # How steep the ellipse is here: keeps the band about as wide on every side.
        scale = 1.0 / np.sqrt((np.cos(ang) / rx) ** 2 + (np.sin(ang) / ry) ** 2)
        d = d * scale
        half = (gy <= 0.0) if front else (gy > 0.0)
        px = 2.0 / N
        shape = half * (w > 0.002)
        if ink > 0.0:
            self.lay(where, INK, step(w + ink + px, w + ink - px, d) * shape)
        self.lay(where, np.asarray(tone) * 0.78, step(w + px, w - px, d) * shape)
        self.lay(where, np.asarray(tone), step(w * 0.55 + px, w * 0.55 - px, d) * shape)

    def halo(self, r, width, colour, power, squash=1.0, y=0.0):
        found = self.box(0.0, y, r + width * 3)
        if found is None or r <= 0.01:
            return
        where, gx, gy = found
        d = np.abs(np.sqrt(gx * gx + (gy / squash) ** 2) - r) / width
        g = (np.exp(-d * d * 2.0) + 0.35 * np.exp(-d * 0.8)) * power
        self.rgb[where] += (g[..., None] * np.asarray(colour)).astype(np.float32)
        self.a[where] = np.maximum(self.a[where], np.clip(g * 0.35, 0.0, 1.0))

    def bolt(self, pts, width, core, rim, power=1.0):
        """Lightning: a hard bright line that gets thinner, in a coloured glow."""
        pts = np.asarray(pts, np.float32)
        mid = (pts.max(0) + pts.min(0)) * 0.5
        found = self.box(mid[0], mid[1], float((pts.max(0) - pts.min(0)).max()) * 0.5 + width * 7)
        if found is None:
            return
        where, gx, gy = found
        gx, gy = np.broadcast_arrays(gx, gy)
        best = np.full(gx.shape, 1e9, np.float32)
        last = len(pts) - 1
        for i in range(last):
            a, b = pts[i] - mid, pts[i + 1] - mid
            e = b - a
            t = np.clip(((gx - a[0]) * e[0] + (gy - a[1]) * e[1]) / max(float(e @ e), 1e-9), 0.0, 1.0)
            w = width * (1.0 - 0.86 * (i + t) / last)
            best = np.minimum(best, np.sqrt((gx - a[0] - e[0] * t) ** 2 + (gy - a[1] - e[1] * t) ** 2) / w)
        g = np.exp(-best * 0.55) * 0.55 * power
        self.rgb[where] += (g[..., None] * np.asarray(rim)).astype(np.float32)
        self.a[where] = np.maximum(self.a[where], g * 0.3)
        self.lay(where, np.asarray(rim), step(1.7, 1.3, best) * min(power, 1.0))
        self.lay(where, np.asarray(core), step(1.0, 0.7, best) * min(power, 1.0))

    def done(self):
        rgb = self.rgb.reshape(SIZE, OVER, SIZE, OVER, 3).mean((1, 3))
        a = self.a.reshape(SIZE, OVER, SIZE, OVER).mean((1, 3))
        # Nothing may touch the edge of its frame.
        g = np.abs((np.arange(SIZE) + 0.5) / SIZE * 2 - 1)
        fade = step(0.995, 0.93, g)
        fade = fade[None, :] * fade[:, None]
        return np.concatenate([np.clip(rgb, 0, 1) * fade[..., None], np.clip(a, 0, 1)[..., None] * fade[..., None]], 2)


def tones(ramp, heat):
    """Highlight, body and shade for a heat between 1 (white) and 0 (cold smoke)."""
    last = len(ramp) - 1
    at = np.clip((1.0 - heat) * last, 0.0, last)

    def pick(v):
        v = np.clip(v, 0.0, last)
        i = int(v)
        k = v - i
        return ramp[i] * (1 - k) + ramp[min(i + 1, last)] * k

    if at < last - 2.5:
        return pick(at - 1.4), pick(at), pick(at + 1.5)
    # Smoke: the ramp gets lighter again towards its end.
    return pick(at + 0.4), pick(at - 0.6), pick(at - 2.0) * 0.82


class Cloud:
    """Balls of fire that fly apart, cool down from the outside and shrink away."""

    def __init__(self, rng, count, spread, size, ramp, lift=0.0, flat=1.0, column=0.0, cool=1.0, up=False, last=1.0):
        self.ramp = ramp
        self.balls = []
        for i in range(count):
            a = rng.uniform(0.0, np.pi) if up else rng.uniform(0.0, 2 * np.pi)
            far = np.sqrt(rng.uniform(0.02, 1.0))
            place = np.array([np.cos(a), np.sin(a) * flat]) * far * spread
            tall = rng.uniform(0.0, 1.0) if column else 0.0
            place += np.array([rng.uniform(-0.5, 0.5) * spread * 0.7 * (tall > 0), tall * column])
            self.balls.append({
                "at": place, "r": size * rng.uniform(0.70, 1.20) * (1.0 - 0.30 * far),
                "far": far, "tall": tall, "turn": rng.uniform(0, 6.28), "lift": lift * rng.uniform(0.7, 1.3) * (0.5 + tall),
                "late": rng.uniform(-0.07, 0.10), "cool": cool * rng.uniform(0.85, 1.2), "last": last * rng.uniform(0.84, 1.0),
                "bumps": [(rng.uniform(0, 6.28), rng.uniform(0.38, 0.60)) for _ in range(5)]})
        # The outer balls are drawn first, the hot heart lies on top.
        self.balls.sort(key=lambda b: -(b["far"] + b["tall"] * 1.2))

    def draw(self, page, t, heart=(0.0, 0.0), ink=0.0075):
        for b in self.balls:
            life = t + b["late"] * 0.5
            grow = ease(life / 0.30 + 0.16)
            gone = step(b["last"] - 0.42, b["last"], life)
            r = b["r"] * grow * (1.0 - gone)
            if r < 0.012:
                continue
            at = b["at"] * ease(life / 0.42 + 0.12) + np.array([0.0, b["lift"] * max(life, 0.0)])
            heat = 1.02 - life * 1.75 * b["cool"] - b["far"] * 0.20 - b["tall"] * 0.26
            way = np.array(heart) - at
            glow = np.clip(1.0 - life * 1.9, 0.0, 1.0)
            light = way / max(np.hypot(*way), 0.08) * glow + np.array([-0.45, 0.85]) * (1.0 - glow)
            shade = tones(self.ramp, heat)
            turn = b["turn"] + life * 0.5
            line = ink * (0.6 + 0.4 * min(r / 0.12, 1.0))
            for a, k in b["bumps"]:
                a = a + life * 0.35
                page.disc(at[0] + np.cos(a) * r * 0.62, at[1] + np.sin(a) * r * 0.62, r * k * 1.05, shade, light, 0.10, line, turn + a, 5)
            page.disc(at[0], at[1], r * 0.92, shade, light, 0.12, line * 0.55, turn, 7)
            for a, k in b["bumps"][:3]:
                a = a + life * 0.35 + 1.0
                page.disc(at[0] + np.cos(a) * r * 0.36, at[1] + np.sin(a) * r * 0.36, r * k * 0.70, shade, light, 0.10, line * 0.45, turn - a, 5)


def rocks(page, rng_seed, t, count, reach, tone, size=0.034, fall=1.0, up=True, trail=None):
    rng = np.random.default_rng(rng_seed)
    for i in range(count):
        a = rng.uniform(0.12, np.pi - 0.12) if up else rng.uniform(0, 2 * np.pi)
        speed = reach * rng.uniform(0.55, 1.05)
        s = size * rng.uniform(0.5, 1.3) * (1.0 - step(0.55, 0.92, t))
        spin = rng.uniform(-7, 7)
        far = ease(t * 1.5, 2.2) * speed
        p = np.array([np.cos(a) * far, np.sin(a) * far - fall * t * t * (0.9 if up else 0.25)])
        if up and p[1] < -0.03:
            continue
        if trail is not None and t < 0.5:
            back = p / max(np.hypot(*p), 0.01)
            page.spike(np.arctan2(-back[1], -back[0]), 0.0, 0.0, 0.0, trail)
            side = np.array([-back[1], back[0]]) * s * 0.55
            page.polygon([p - side, p - back * s * 5.0 * (1.0 - t), p + side], trail[1], 0.0)
        page.rock(p[0], p[1], s, a + spin * t, tone, 5, rng_seed * 31 + i)


def rays(page, seed, t, count, start, reach, width, shade, grow=0.10, fade=(0.16, 0.42), up=False, squash=1.0, ink=0.006):
    rng = np.random.default_rng(seed)
    out = ease(t / grow + 0.25)
    gone = step(fade[0], fade[1], t)
    if gone >= 1.0:
        return
    for i in range(count):
        a = (i + rng.uniform(0.15, 0.85)) / count * (np.pi if up else 2 * np.pi)
        l = reach * rng.uniform(0.55, 1.0) * out
        page.spike(a, start + gone * l * 0.85, l * (1.0 - gone), width * rng.uniform(0.6, 1.2) * (1.0 - gone * 0.7), shade, ink, squash=squash)


def blast(t):
    """Rocket: fire at the ground, a dark column above, a pale ring and rubble."""
    p = Page(-0.52)
    rng = np.random.default_rng(11)
    back = Cloud(rng, 15, 0.30, 0.215, FIRE, lift=0.30, column=0.62, cool=1.02, up=True, last=1.0)
    front = Cloud(rng, 18, 0.48, 0.185, FIRE, lift=0.10, flat=0.62, cool=0.66, up=True, last=0.90)
    ring_r = 0.86 * ease(t / 0.40 + 0.06)
    ring_w = 0.030 * (1.0 - step(0.28, 0.66, t))
    p.ring(ring_r, ring_r * 0.26, 0.20, ring_w, [0.86, 0.80, 0.74], False, seed=3)
    rays(p, 5, t, 13, 0.10, 0.92, 0.050, ([0.86, 0.32, 0.07], [1.0, 0.74, 0.28]), up=True)
    back.draw(p, t, (0.0, 0.1))
    front.draw(p, t, (0.0, 0.05))
    p.ring(ring_r, ring_r * 0.26, 0.20, ring_w, [0.90, 0.85, 0.79], True, seed=3)
    rocks(p, 21, t, 13, 0.98, [0.46, 0.41, 0.38], trail=([1, 0.6, 0.2], [1.0, 0.70, 0.28]))
    k = 1.0 - step(0.0, 0.30, t)
    p.glow(0.0, 0.10, 0.62, [1.0, 0.78, 0.42], 0.95 * k, 0.5)
    p.glow(0.0, 0.08, 0.32, [1.0, 0.98, 0.86], 1.5 * k, 0.9)
    return p


def shrapnel(t):
    """Small charge: a star of splinters in a wreath of grey smoke."""
    p = Page()
    rng = np.random.default_rng(7)
    wreath = Cloud(rng, 24, 0.50, 0.185, ASH, lift=0.05, cool=1.9, last=0.96)
    for i, b in enumerate(wreath.balls):
        a = i / 24.0 * 2 * np.pi * 7.0 + rng.uniform(-0.1, 0.1)
        b["at"] = np.array([np.cos(a), np.sin(a)]) * (0.42 + 0.14 * b["far"])
    wreath.draw(p, t)
    Cloud(rng, 11, 0.34, 0.170, FIRE, cool=0.95, last=0.74).draw(p, t)
    rays(p, 9, t, 26, 0.04, 0.96, 0.036, ([0.82, 0.40, 0.10], [1.0, 0.84, 0.46]), grow=0.12, fade=(0.18, 0.46))
    rays(p, 10, t, 15, 0.02, 0.58, 0.050, ([0.96, 0.62, 0.20], [1.0, 0.95, 0.72]), grow=0.10, fade=(0.12, 0.38))
    rocks(p, 33, t, 15, 0.92, [0.44, 0.43, 0.44], 0.036, fall=0.4, up=False)
    k = 1.0 - step(0.0, 0.32, t)
    p.glow(0.0, 0.0, 0.50, [1.0, 0.82, 0.48], 0.9 * k, 0.5)
    p.glow(0.0, 0.0, 0.24, [1.0, 0.99, 0.90], 1.7 * k, 1.0)
    return p


def inferno(t):
    """Large fire: rolling flames up to the top, a burning ring, flying brands."""
    p = Page(-0.50)
    rng = np.random.default_rng(23)
    back = Cloud(rng, 18, 0.38, 0.225, FIRE, lift=0.24, column=0.66, cool=0.66, up=True, last=1.0)
    front = Cloud(rng, 23, 0.58, 0.185, FIRE, lift=0.12, flat=0.60, cool=0.50, up=True, last=0.96)
    ring_r = 0.90 * ease(t / 0.44 + 0.06)
    ring_w = 0.034 * (1.0 - step(0.34, 0.72, t))
    p.ring(ring_r, ring_r * 0.24, 0.26, ring_w, [1.0, 0.62, 0.20], False, seed=8)
    brands = np.random.default_rng(4)
    for i in range(6):
        a = [0.35, 0.80, 1.30, 1.95, 2.45, 2.85][i]
        far = ease(t * 1.3, 2.0) * brands.uniform(0.80, 1.02)
        for j in range(9):
            q = max(far - j * 0.055, 0.0)
            tt = t * (q / max(far, 0.01))
            at = np.array([np.cos(a) * q, 0.10 + np.sin(a) * q - 0.55 * tt * tt])
            r = 0.040 * (1.0 - j / 10.0) * (1.0 - step(0.52, 0.86, t))
            p.disc(at[0], at[1], r, tones(FIRE, 0.86 - j * 0.11 - t * 0.35), np.array([0.0, 1.0]), 0.12, 0.005, i + j, 5)
    rays(p, 15, t, 15, 0.12, 0.84, 0.060, ([0.88, 0.30, 0.05], [1.0, 0.72, 0.24]), up=True, fade=(0.22, 0.50))
    back.draw(p, t, (0.0, 0.2))
    front.draw(p, t, (0.0, 0.08))
    p.ring(ring_r, ring_r * 0.24, 0.26, ring_w, [1.0, 0.72, 0.28], True, seed=8)
    k = 1.0 - step(0.02, 0.42, t)
    p.glow(0.0, 0.16, 0.80, [1.0, 0.60, 0.22], 0.80 * k, 0.4)
    p.glow(0.0, 0.10, 0.36, [1.0, 0.95, 0.74], 1.4 * k, 0.8)
    return p


def crack(rng, a, start, end, kinks=6, swing=0.10):
    far = np.linspace(start, end, kinks + 1)
    off = rng.uniform(-swing, swing, kinks + 1)
    off[0] = 0.0
    way, side = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
    return [way * f + side * o for f, o in zip(far, off)]


def plasma(t):
    """Plasma: a glassy cyan ball with waves inside, a flat ring and four cross flares."""
    p = Page()
    rng = np.random.default_rng(3)
    out = ease(t / 0.30 + 0.12)
    gone = step(0.30, 0.74, t)
    r = 0.60 * out
    ring_r = 0.94 * ease(t / 0.42 + 0.05)
    ring_w = 0.030 * (1.0 - step(0.36, 0.78, t))
    cy = np.array([0.35, 0.92, 1.0])
    p.ring(ring_r, ring_r * 0.24, -0.06, ring_w, [0.52, 0.94, 1.0], False, 0.0, seed=6)
    shell = Cloud(rng, 22, 0.46, 0.185, COLD, cool=0.66, last=0.92)
    for b in shell.balls:
        b["at"] *= 1.05
    shell.draw(p, t, ink=0.005)
    for i, k in enumerate((1.0, 0.76, 0.52, 0.30)):
        p.halo(r * k * (1.0 + 0.15 * gone), 0.012 + 0.006 * i, cy, 0.85 * (1.0 - gone) * (1.0 - 0.12 * i))
    rays(p, 12, t, 4, 0.05, 0.0, 0.02, (cy * 0.8, [0.9, 1.0, 1.0]))
    for i in range(8):
        a = np.pi / 4 * i
        l = (0.96 if i % 2 == 0 else 0.86) * ease(t / 0.12 + 0.2) * (1.0 - step(0.16, 0.50, t))
        p.spike(a, 0.04, l, 0.026, (cy * 0.92, [0.93, 1.0, 1.0]), 0.0)
    for i in range(9):
        a = i / 9.0 * 2 * np.pi + rng.uniform(-0.2, 0.2) + int(t * 8) * 0.31
        wide = 0.013 * (1.0 - step(0.40, 0.74, t))
        if wide > 0.002:
            p.bolt(crack(rng, a, r * 0.45, min(r * 1.45, 0.95), 5, 0.07), wide, [0.94, 1.0, 1.0], cy, 1.0)
    p.ring(ring_r, ring_r * 0.24, -0.06, ring_w, [0.60, 0.97, 1.0], True, 0.0, seed=6)
    k = 1.0 - step(0.02, 0.48, t)
    p.glow(0.0, 0.0, 0.85, [0.16, 0.74, 0.95], 0.55 * (1.0 - gone), 0.15)
    p.glow(0.0, 0.0, 0.30, [0.92, 1.0, 1.0], 1.7 * k, 0.9)
    return p


def shock(t):
    """Discharge: a dark blue bubble, lightning from its middle far beyond the edge."""
    p = Page()
    out = ease(t / 0.24 + 0.15)
    gone = step(0.40, 0.90, t)
    r = 0.62 * out * (1.0 + 0.12 * gone)
    found = p.box(0.0, 0.0, r + 0.05)
    where, gx, gy = found
    d = np.sqrt(gx * gx + (gy / 0.92) ** 2) / r
    veil = step(1.0, 0.985, d) * (0.34 + 0.40 * d ** 3) * (1.0 - gone)
    p.lay(where, np.array([0.10, 0.17, 0.34]), veil)
    rim = np.array([0.40, 0.74, 1.0])
    p.halo(r, 0.016, rim, 1.0 * (1.0 - gone), 0.92)
    p.halo(r * 1.16, 0.007, rim, 0.45 * (1.0 - gone), 0.92)
    # The lightning jumps three times and stands still in between.
    jump = min(int(t * 5.0), 3)
    rng = np.random.default_rng(40 + jump)
    wide = 0.022 * (1.0 - step(0.50, 0.86, t))
    if wide > 0.002:
        for i in range(9):
            a = (i + rng.uniform(0.1, 0.9)) / 9.0 * 2 * np.pi
            far = rng.uniform(0.78, 0.98) * ease(t / 0.14 + 0.35)
            path = crack(rng, a, 0.03, far, 8, 0.075)
            p.bolt(path, wide, [0.92, 0.98, 1.0], rim, 1.0)
            for j in (3, 5):
                b = a + rng.choice([-1, 1]) * rng.uniform(0.45, 0.9)
                fork = [path[j]]
                for _ in range(3):
                    b2 = b + rng.uniform(-0.6, 0.6)
                    fork.append(fork[-1] + np.array([np.cos(b2), np.sin(b2)]) * far * 0.09)
                p.bolt(fork, wide * 0.5, [0.86, 0.97, 1.0], rim, 0.9)
    k = 1.0 - step(0.04, 0.56, t)
    p.glow(0.0, 0.0, 0.78, [0.20, 0.50, 0.95], 0.42 * (1.0 - gone), 0.1)
    p.glow(0.0, 0.0, 0.26, [0.92, 0.98, 1.0], 1.8 * k, 0.9)
    return p


def ground(t):
    """Strike into the floor: slabs stand up, dirt shoots out in tall spikes, dust stays."""
    p = Page(-0.60)
    rng = np.random.default_rng(17)
    dust = Cloud(rng, 16, 0.44, 0.185, DIRT, lift=0.18, column=0.56, cool=2.0, up=True, last=1.0)
    dust.draw(p, t, (0.0, 0.05), 0.006)
    fall = step(0.24, 0.62, t)
    spikes = np.random.default_rng(6)
    for shade, count, reach, width in (((([0.34, 0.25, 0.18]), [0.50, 0.38, 0.26]), 15, 1.05, 0.075), ((([0.80, 0.42, 0.14]), [1.0, 0.74, 0.30]), 11, 0.70, 0.055)):
        for i in range(count):
            a = 0.12 + (i + spikes.uniform(0.2, 0.8)) / count * (np.pi - 0.24)
            l = reach * spikes.uniform(0.50, 1.0) * ease(t / 0.16 + 0.12) * (1.0 - fall)
            p.spike(a, 0.04, l * (0.72 + 0.28 * np.sin(a)), width * spikes.uniform(0.6, 1.1) * (1.0 - fall * 0.5), shade)
    slabs = np.random.default_rng(9)
    for x in (-0.66, 0.70, -0.50, 0.47, 0.30, -0.31, -0.12, 0.14):
        x += slabs.uniform(-0.03, 0.03)
        near = 1.0 - abs(x) / 0.85
        h = (0.07 + 0.19 * near * slabs.uniform(0.5, 1.2)) * ease(t / 0.12) * (1.0 - step(0.62, 0.98, t))
        lean = np.sign(x) * (0.05 + 0.13 * abs(x)) * slabs.uniform(0.6, 1.5)
        w = 0.075 * slabs.uniform(0.6, 1.4)
        if h > 0.01:
            p.polygon([[x - w, -0.03], [x + w, -0.03], [x + w * 0.7 + lean, h * 0.86], [x - w * 0.7 + lean, h]], [0.34, 0.28, 0.23], 0.007)
            p.polygon([[x - w * 0.8, -0.01], [x - w * 0.1, -0.01], [x - w * 0.1 + lean, h * 0.86], [x - w * 0.6 + lean, h * 0.94]], [0.52, 0.44, 0.36], 0.0)
    rocks(p, 51, t, 19, 1.05, [0.52, 0.43, 0.34], 0.040, fall=1.1)
    k = 1.0 - step(0.0, 0.26, t)
    p.glow(0.0, 0.06, 0.42, [1.0, 0.70, 0.30], 0.9 * k, 0.5)
    p.glow(0.0, 0.05, 0.20, [1.0, 0.96, 0.80], 1.6 * k, 0.9)
    return p


BOOKS = {"blast": blast, "shrapnel": shrapnel, "plasma": plasma, "inferno": inferno, "shock": shock, "ground": ground}


def write(path, picture):
    h, w = picture.shape[:2]
    data = (np.clip(picture, 0, 1) * 255 + 0.5).astype(np.uint8).tobytes()
    kind = "rgba" if picture.shape[2] == 4 else "rgb24"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", kind, "-s", f"{w}x{h}", "-i", "-", str(path)], input=data, check=True)


def book(name):
    picture = np.zeros((SIZE * GRID, SIZE * GRID, 4), np.float32)
    for i in range(FRAMES):
        y, x = divmod(i, GRID)
        where = (slice(y * SIZE, (y + 1) * SIZE), slice(x * SIZE, (x + 1) * SIZE))
        if i < FRAMES - 1:
            # The last frame is empty: the book ends in nothing.
            picture[where] = BOOKS[name](i / (FRAMES - 1.0)).done()
    return picture


if __name__ == "__main__":
    args = sys.argv[1:]
    sheet = None
    if "--sheet" in args:
        at = args.index("--sheet")
        sheet = args[at + 1]
        del args[at:at + 2]
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    for name in args or list(BOOKS):
        done = book(name)
        write(OUT / f"{name}.png", done)
        if sheet:
            n = done.shape[0] // GRID
            cells = [done[(i // GRID) * n:(i // GRID + 1) * n, (i % GRID) * n:(i % GRID + 1) * n][::n // 192, ::n // 192] for i in (0, 1, 2, 4, 6, 8, 11, 13)]
            rows.append(np.concatenate([c[..., :3] + 0.42 * (1 - c[..., 3:]) for c in cells], 1))
    if sheet:
        write(sheet, np.concatenate(rows, 0))
