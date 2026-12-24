"""The three pieces of the game, written as patterns and rendered with numpy: menu, combat (two layers that
play in step, the second one joins when it gets hot) and boss. Everything in D minor.

  blender-*/5.2/python/bin/python.exe tools/audio/music.py [menu combat boss]"""
import sys
from concurrent.futures import ThreadPoolExecutor

from dsp import *

OUT = os.path.join(ROOT, "assets", "audio", "music")
NAMES = {"C": 0, "C#": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}


def hz(note):
    """'D2' -> 73.4"""
    return 440.0 * 2 ** ((NAMES[note[:-1]] + 12 * (int(note[-1]) + 1) - 69) / 12)


def smooth(x):
    """The nearest whole number made of 2, 3 and 5 only."""
    return min((2 ** a * 3 ** b * 5 ** c for a in range(14) for b in range(9) for c in range(6)), key=lambda n: abs(n - x))


class Song:
    """A loop. What rings on past the end comes back in at the start, so nobody hears the seam."""

    def __init__(self, bpm, bars, seed):
        # A length the Fourier transform likes; the tempo gives way by a hair.
        self.n = smooth(SR * 240.0 / bpm * bars / 1024) * 1024
        self.bars = bars
        self.beat = self.n / SR / (4 * bars)
        self.step = self.beat / 4
        self.rng = np.random.default_rng(seed)
        self.tracks = {}
        self.kicks = []
        self.cache = {}

    def at(self, bar, step=0.0):
        return (bar * 16 + step) * self.step

    def add(self, track, x, when, gain=1.0, pan=0.0):
        if track not in self.tracks:
            self.tracks[track] = np.zeros((2, self.n))
        out = self.tracks[track]
        x = np.atleast_2d(x)
        gains = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]) * np.sqrt(2) * gain
        pos = int(round(when * SR)) % self.n
        for side in range(2):
            y = x[min(side, x.shape[0] - 1)] * gains[side]
            first = min(len(y), self.n - pos)
            out[side, pos:pos + first] += y[:first]
            rest = y[first:]
            while len(rest):
                k = min(len(rest), self.n)
                out[side, :k] += rest[:k]
                rest = rest[k:]

    def once(self, key, build):
        if key not in self.cache:
            self.cache[key] = build()
        return self.cache[key]

    def wrap(self, x, work):
        """Runs an effect over the loop with enough lead-in that it is seamless."""
        lead = min(self.n, int(SR * 4))
        y = work(np.concatenate([x[:, -lead:], x], axis=1))
        return y[:, lead:lead + self.n]

    def pump(self, depth, release=.16):
        """Ducking under the kick."""
        g = np.ones(self.n + SR)
        shape = 1 - depth * np.exp(-times(release * 4) / release)
        for when in self.kicks:
            pos = int(when * SR) % self.n
            g[pos:pos + len(shape)] = np.minimum(g[pos:pos + len(shape)], shape)
        g[:SR] = np.minimum(g[:SR], g[self.n:])
        return g[:self.n]


# -- instruments --------------------------------------------------------------------------------
def kick(hard=1.0):
    t = times(.42)
    x = sweep(t, 190, 47, .020) * decay(t, .13) * 1.5
    rng = np.random.default_rng(1)
    return fade(drive(x + band(noise(.42, rng), 1800, 8000) * decay(t, .005) * 1.3 * hard, 2.2), .0005, .05) * .9


def snare(rng, big=False):
    t = times(.5)
    body = (np.sin(TAU * 188 * t) + .6 * np.sin(TAU * 332 * t)) * decay(t, .055)
    rattle = band(noise(.5, rng), 1100, 9500) * decay(t, .10 if big else .07) * 1.9
    x = drive(body + rattle + band(noise(.5, rng), 3000) * decay(t, .004) * 1.6 + sweep(t, 260, 120, .01) * decay(t, .03), 2.0)
    return reverb(fade(x), .95 if big else .5, 5200, .34 if big else .18, 41) * .62


def hat(rng, open_=False):
    length = .32 if open_ else .07
    t = times(length)
    x = sum(np.sign(np.sin(TAU * f * t)) for f in (3140, 4210, 5380, 6470, 7930, 8840)) / 6 + noise(length, rng)
    return fade(band(x, 7200, 15000) * decay(t, .10 if open_ else .017), .0005, .02) * .42


def tom(freq, rng):
    t = times(1.1)
    x = sweep(t, freq * 2.1, freq, .035) * decay(t, .26) * 1.5 + band(noise(1.1, rng), 90, 1400) * decay(t, .035) * 1.3
    return reverb(fade(drive(x, 1.8)), 1.7, 2400, .34, 42) * .75


def clang(freq, rng, tau=.35):
    t = times(1.6)
    return reverb(fade(metal(t, freq, rng, 10, tau) + band(noise(1.6, rng), 900, 6000) * decay(t, .006)), 2.2, 3800, .4, 43) * .34


def crash(rng):
    t = times(2.6)
    x = band(noise(2.6, rng), 2600, 14000) * decay(t, .62, .002) + sum(np.sin(TAU * f * t + f) for f in rng.uniform(2800, 9000, 24)) / 24 * decay(t, .5)
    return reverb(stereo(fade(x), .5), 1.6, 7000, .2, 44) * .42


def riser(seconds, rng):
    t = times(seconds)
    k = t / seconds
    out = np.zeros_like(t)
    for low, high, a, b in ((300, 900, 0, .5), (800, 2500, .25, .8), (2200, 8000, .5, 1.0)):
        out += band(noise(seconds, rng), low, high) * np.clip((k - a) / (b - a), 0, 1) ** 1.6
    tone = np.sin(TAU * np.cumsum(110 * 2 ** (k * 2)) / SR) * k ** 2 * .25
    return fade(stereo(out * k + tone, .5), .02, .01) * .6


def impact(rng):
    t = times(3.2)
    x = sweep(t, 110, 26, .09) * decay(t, .55) * 2 + band(noise(3.2, rng), 40, 1200) * decay(t, .20) * 1.8
    return reverb(fade(drive(x, 2.0)), 2.6, 2000, .42, 45) * .8


def saws(freq, seconds, cut, detune=(0,), partials=60, seed=0):
    """Sum of harmonics with a moving cutoff: a filtered saw without any aliasing. `cut` in Hz over time."""
    t = times(seconds)
    cut = np.broadcast_to(cut, t.shape)
    rng = np.random.default_rng(seed + int(freq * 10))
    out = np.zeros(len(t), np.float32)
    for cents in detune:
        f = freq * 2 ** (cents / 1200)
        # Each harmonic is the last one turned once more, which is far cheaper than a sine of its own.
        turn = np.exp(1j * TAU * f * t).astype(np.complex64)
        spin = np.ones(len(t), np.complex64)
        slope = ((f / cut) ** 6).astype(np.float32)
        for k in range(1, partials + 1):
            if f * k > 15000 or f * k > np.max(cut) * 3.5:
                break
            spin *= turn
            a = rng.uniform(0, TAU) if len(detune) > 1 else 0
            wave_ = spin.imag * np.float32(np.cos(a) / k) + spin.real * np.float32(np.sin(a) / k)
            out += wave_ / np.sqrt(1 + slope * np.float32(k ** 6))
    return out.astype(float) / len(detune) ** .5


def bass(freq, seconds, bite=1.0):
    t = times(seconds)
    x = saws(freq, seconds, 160 + 1900 * bite * np.exp(-t / .085), (-6, 6), 40) + np.sin(TAU * freq * t) * 1.1
    return fade(drive(x * decay(t, seconds * 1.6), 2.0), .002, .025) * .55


def guitar(freq, seconds, mute, seed):
    """Power chord through a hot amplifier and a cabinet. Two takes with different seeds make the wall."""
    rng = np.random.default_rng(seed)
    t = times(seconds)
    drift = rng.uniform(-5, 5)
    x = np.zeros_like(t)
    for ratio, gain in ((1, 1), (1.4983, .8), (2, .55)):
        f = freq * ratio * 2 ** ((drift + rng.uniform(-3, 3)) / 1200)
        for k in range(1, 34):
            if f * k > 7500:
                break
            tau = (.075 if mute else 1.5) / (1 + k * (.10 if mute else .035))
            x += np.sin(TAU * f * k * t + rng.uniform(0, .6)) / k ** .92 * gain * np.exp(-t / tau)
    x += band(noise(seconds, rng), 1500, 5000) * decay(t, .006) * 1.2
    x = np.tanh(band(x, 95) * 7) * .7 + np.tanh(x * 2.2) * .3
    x *= np.exp(-t / .16) if mute else decay(t, 3.0)
    x = peak(peak(band(x, 88, 4700, 3), 420, -4, .8), 2300, 4, .7)
    return fade(x, .001, .02 if mute else .035) * .42


def pad_chord(notes, seconds, bright=1100):
    t = times(seconds + 1.6)
    env = np.clip(t / 1.1, 0, 1) * np.clip((seconds + 1.6 - t) / 1.6, 0, 1)
    cut = bright * (.65 + .35 * np.sin(np.pi * np.clip(t / seconds, 0, 1)))
    sides = [sum(saws(hz(n), seconds + 1.6, cut, d, 24, s) for n in notes) for s, d in ((1, (-9, 3, 11)), (2, (-12, -2, 8)))]
    return np.array(sides) * env * .11


def choir(notes, seconds):
    """Voices on 'ah': rich saws through the vowel's formants."""
    t = times(seconds + .8)
    env = np.clip(t / .28, 0, 1) * np.clip((seconds + .8 - t) / .8, 0, 1)
    sides = []
    for s in (3, 4):
        x = np.zeros_like(t)
        for n in notes:
            f = hz(n) * (1 + .0045 * np.sin(TAU * (4.7 + s * .2) * t + s))
            ph = TAU * np.cumsum(f) / SR
            for k in range(1, 22):
                x += np.sin(ph * k * (1 + .0006 * s) + k * s) / k ** .8
        sides.append(band(x, 560, 820, 2) + .55 * band(x, 1000, 1350, 2) + .22 * band(x, 2500, 3100, 2) + .3 * band(x, 0, 380, 2))
    return reverb(np.array(sides) * env, 2.4, 4200, .4, 46) * .10


def lead(freq, seconds, slide=None):
    t = times(seconds + .12)
    vib = 1 + .006 * np.sin(TAU * 5.4 * t) * np.clip((t - .16) / .25, 0, 1)
    f = (freq if slide is None else freq + (slide - freq) * np.exp(-t / .035)) * vib
    ph = TAU * np.cumsum(f) / SR
    x = sum(np.sin(ph * k * d) / k / np.sqrt(1 + (freq * k / 3300) ** 4) for k in range(1, 26) for d in (1, 1.004) if freq * k < 12000)
    env = np.clip(t / .008, 0, 1) * np.where(t < seconds, 1, np.exp(-(t - seconds) / .03)) * (.55 + .45 * np.exp(-t / .3))
    return fade(drive(x * env, 1.6), .001, .02) * .24


def horn(freq, seconds):
    t = times(seconds + .5)
    env = np.clip(t / .14, 0, 1) * np.where(t < seconds, 1, np.exp(-(t - seconds) / .16))
    x = saws(freq, seconds + .5, 320 + 1500 * env ** 2 * np.exp(-t / 1.6), (-5, 0, 6), 24, 7)
    return x * env * .30


def pluck(freq, seconds=.5, bright=2600):
    t = times(seconds)
    return fade(saws(freq, seconds, 240 + bright * np.exp(-t / .045), (-4, 4), 30) * decay(t, .16), .001, .05) * .26


def echo(song, x, beats, feedback=.42, dark=3200):
    """Ping-pong echo in time with the song; goes round the loop."""
    gap = int(round(beats * song.beat * SR))
    out = np.zeros_like(x)
    tap = x.copy()
    for i in range(1, 6):
        tap = np.array([ring(s, 250, dark, 2) for s in np.roll(tap[::-1], gap, axis=1)]) * feedback
        out += tap
    return out


def master(song, level, name, order, air, quality=5):
    total = sum(order)
    total = np.array([ring(s, 34, 0, 3) for s in total])
    # Small speakers live on the upper half.
    total = np.array([s + air[0] * ring(s, 500, 2200, 1) + air[1] * ring(s, 2600, 0, 1) for s in total])
    # A slow and gentle levelling, then a warm ceiling.
    block = SR // 20
    count = song.n // block
    power = np.mean(total[:, :count * block] ** 2, axis=0).reshape(count, block).mean(axis=1)
    power = np.mean([np.roll(power, k) for k in range(-6, 7)], axis=0)
    power = np.sqrt(np.interp(np.arange(song.n), (np.arange(count) + .5) * block, power, period=song.n)) + 1e-4
    ref = np.sqrt(np.mean(power ** 2))
    total = total * (ref / power) ** .22
    total *= level / np.sqrt(np.mean(total ** 2))
    save(os.path.join(OUT, name), total, quality, None, .92)
    return name, song.n / SR


# -- menu ---------------------------------------------------------------------------------------
def menu():
    """Night shift in the hangar: slow, wide, a distant hammer, a melody that takes its time."""
    s = Song(74, 40, 11)
    chords = [("D", ["D3", "A3", "F4"]), ("Bb", ["Bb2", "F3", "D4"]), ("F", ["F3", "C4", "A4"]), ("C", ["C3", "G3", "E4"]),
              ("D", ["D3", "A3", "F4"]), ("G", ["G2", "D3", "Bb3"]), ("Bb", ["Bb2", "F3", "D4"]), ("A", ["A2", "E3", "C#4"])]
    roots = {"D": "D1", "Bb": "Bb0", "F": "F1", "C": "C1", "G": "G1", "A": "A0"}
    for bar in range(0, 40):
        name, notes = chords[(bar // 2) % 8] if bar < 32 else chords[[0, 0, 5, 5, 6, 6, 7, 7][bar - 32]]
        if bar % 2 == 0:
            s.add("pad", s.once(("pad", tuple(notes), bar < 8), lambda: pad_chord(notes, s.beat * 8, 700 if bar < 8 else 1250)), s.at(bar))
            low = hz(roots[name]) * 2
            t = times(s.beat * 8)
            s.add("sub", s.once(("sub", name), lambda: fade(np.sin(TAU * low * t) + .35 * np.sin(TAU * low * 2 * t) + saws(low, s.beat * 8, 210 + 90 * np.sin(TAU * t / (s.beat * 4)), (-5, 5), 14) * .5, .08, .25) * .34), s.at(bar))
        if bar >= 4:
            for step, note in enumerate([0, 1, 2, 1, 0, 2, 1, 2]):
                f = hz(notes[note]) * (2 if step % 3 == 2 else 1)
                gain = (.25 + .5 * min(1, (bar - 4) / 10)) * (1.0 if step % 4 == 0 else .7)
                s.add("arp", s.once(("arp", round(f), bar >= 16), lambda: pluck(f * 2, .6, 2200 if bar >= 16 else 1100)), s.at(bar, step * 2), gain, .5 if step % 2 else -.5)
        if bar >= 8:
            s.add("drums", s.once("t1", lambda: tom(52, s.rng)), s.at(bar), .85)
            if bar % 2:
                s.add("drums", s.once("t2", lambda: tom(64, s.rng)), s.at(bar, 10), .5, -.3)
                s.add("drums", s.once("t3", lambda: tom(78, s.rng)), s.at(bar, 13), .4, .3)
        if bar % 4 == 2:
            s.add("far", s.once(("cl", bar % 8), lambda: clang(207 if bar % 8 == 2 else 311, s.rng, .5)), s.at(bar, 4), .55, .6 if bar % 8 == 2 else -.6)
        if 16 <= bar:
            for step in range(0, 16, 2):
                s.add("hats", s.once(("h", step % 4), lambda: hat(s.rng)), s.at(bar, step), .22 if step % 4 else .36, .25)
            s.add("drums", s.once("sn", lambda: snare(s.rng, True)), s.at(bar, 8), .42)
    tune = [(8, 0, "A4", 6), (8, 6, "F4", 2), (8, 8, "G4", 4), (8, 12, "F4", 4), (9, 0, "D4", 14), (10, 0, "F4", 6), (10, 6, "G4", 2), (10, 8, "F4", 4), (10, 12, "D4", 4), (11, 0, "Bb3", 14),
            (12, 0, "C4", 6), (12, 6, "F4", 2), (12, 8, "A4", 8), (13, 0, "G4", 6), (13, 6, "F4", 8), (14, 0, "E4", 8), (14, 8, "G4", 8), (15, 0, "E4", 12)]
    second = [(b + 8, st, n, d) for b, st, n, d in tune[:10]] + [(20, 0, "A4", 8), (20, 8, "Bb4", 8), (21, 0, "A4", 14), (22, 0, "G4", 8), (22, 8, "E4", 8), (23, 0, "D4", 14)]
    high = [(24, 0, "D5", 12), (24, 12, "C5", 4), (25, 0, "A4", 14), (26, 0, "Bb4", 8), (26, 8, "D5", 8), (27, 0, "G4", 14), (28, 0, "F4", 8), (28, 8, "Bb4", 8), (29, 0, "A4", 14), (30, 0, "A4", 8), (30, 8, "C#5", 8), (31, 0, "E5", 14)]
    for bar, step, note, length in tune + second + high:
        s.add("tune", s.once((note, length), lambda: horn(hz(note), length * s.step)), s.at(bar, step), .85, -.08)
        if bar >= 24:
            s.add("tune", s.once((note, length, "low"), lambda: horn(hz(note) / 2, length * s.step)), s.at(bar, step), .55, .15)
    s.add("far", s.once("rise", lambda: riser(s.beat * 8, s.rng)), s.at(14), .30)
    s.add("drums", s.once("imp", lambda: impact(s.rng)), s.at(16), .8)
    s.add("drums", s.cache["imp"], s.at(24), .7)
    s.add("far", s.cache["rise"], s.at(22), .28)
    T = s.tracks
    wide = s.wrap(T["pad"] + T["tune"] * .9 + T["arp"] * .35, lambda x: reverb(x, 3.2, 3400, .42, 47)[:, :x.shape[1]])
    return master(s, .125, "menu", [wide * .95, T["sub"] * .95, T["arp"] * .6, echo(s, T["arp"], .75, .5) * .55, T["drums"] * .75, T["far"] * .8, T["hats"] * .5], (.9, 2.2))


# -- combat -------------------------------------------------------------------------------------
RIFFS = {
    # Step -> note; capital M in front means muted.
    "a": {0: "MD2", 2: "MD2", 3: "MD2", 4: "F2", 6: "MD2", 8: "MD2", 10: "MD2", 11: "MD2", 12: "G2", 14: "F2"},
    "b": {0: "MD2", 2: "MD2", 3: "MD2", 4: "F2", 6: "MD2", 8: "Ab2", 11: "G2", 14: "F2"},
    "c": {0: "Bb1", 6: "MBb1", 8: "MBb1", 10: "C2", 14: "MC2"},
    "d": {0: "D2", 6: "MD2", 8: "MD2", 10: "F2", 14: "MF2"},
    "e": {0: "G2", 6: "MG2", 8: "MG2", 10: "A2", 14: "MA2"},
}


def play_riff(s, name, bar, track="guitar", low=1.0, gain=1.0):
    steps = sorted(RIFFS[name])
    for i, step in enumerate(steps):
        note = RIFFS[name][step]
        mute = note[0] == "M"
        length = min(((steps[i + 1] if i + 1 < len(steps) else 16) - step), 1.6 if mute else 16) * s.step
        f = hz(note.lstrip("M")) * low
        for side in (-1, 1):
            s.add(track, s.once((f, round(length, 3), mute, side), lambda: guitar(f, length, mute, 10 + side + int(f))), s.at(bar, step), gain, side * .85)


def play_bass(s, name, bar, low=1.0):
    steps = sorted(RIFFS[name])
    for i, step in enumerate(steps):
        note = RIFFS[name][step]
        length = min((steps[i + 1] if i + 1 < len(steps) else 16) - step, 4) * s.step
        f = hz(note.lstrip("M")) / 2 * low
        s.add("bass", s.once(("b", f, round(length, 3)), lambda: bass(f, length)), s.at(bar, step))


def drums(s, bar, kicks, snares=(4, 12), hats=2, gain=1.0, track="drums", fill=False):
    for step in kicks:
        s.add(track, s.once("kick", kick), s.at(bar, step), gain)
        s.kicks.append(s.at(bar, step))
    for step in snares:
        s.add(track, s.once("snare", lambda: snare(s.rng)), s.at(bar, step), gain * .95)
    if hats:
        for step in range(0, 16, hats):
            opened = step % 8 == 6
            s.add("hats", s.once(("hat", opened, step % 3), lambda: hat(s.rng, opened)), s.at(bar, step), (.8 if step % 4 == 0 else .5) * gain, .3)
    if fill:
        for i, (step, f) in enumerate(((8, 150), (9, 150), (10, 120), (11, 120), (12, 95), (13, 95), (14, 72), (15, 72))):
            s.add(track, s.once(("tom", f), lambda: tom(f, s.rng)), s.at(bar, step), .55, .5 - i * .14)


def combat():
    """Driving and dark. The first layer always plays; guitars, full drums and lead sit on the second."""
    s = Song(132, 64, 21)
    prog = [("D2", ["D3", "A3", "D4", "F4"]), ("D2", ["D3", "A3", "D4", "F4"]), ("Bb1", ["Bb2", "F3", "Bb3", "D4"]), ("C2", ["C3", "G3", "C4", "E4"])]
    prog_b = [("Bb1", ["Bb2", "F3", "Bb3", "D4"]), ("C2", ["C3", "G3", "C4", "E4"]), ("D2", ["D3", "A3", "D4", "F4"]), ("G2", ["G2", "D3", "G3", "Bb3"])]
    arp = [0, 2, 3, 2, 1, 3, 2, 3]
    for bar in range(64):
        part = "A" if bar < 16 else "B" if bar < 32 else "C" if bar < 40 else "A2" if bar < 56 else "B2"
        _, notes = (prog_b if part[0] == "B" else prog)[(bar // 2) % 4]
        if bar % 2 == 0:
            s.add("pad", s.once(("pad", tuple(notes)), lambda: pad_chord(notes, s.beat * 8, 950)), s.at(bar), 1.15 if part == "C" else .85)
        # Layer one: pulse of the synths and a lean beat.
        for step in range(16):
            note = hz(notes[arp[step % 8]])
            bright = 700 + 1500 * (.5 - .5 * np.cos(TAU * (bar * 16 + step) / 256))
            level = int(bright // 300)
            s.add("arp", s.once(("arp", round(note), level), lambda: pluck(note, .34, level * 300 + 300)), s.at(bar, step), .8 if step % 4 == 0 else .5, .45 if step % 2 else -.45)
        if part == "C":
            drums(s, bar, (0, 10), (8,), 4, .8, "beat")
            s.add("low", s.once(("sub", notes[0]), lambda: fade(np.sin(TAU * hz(notes[0]) / 2 * times(s.beat * 4)), .01, .1) * .5), s.at(bar))
            if bar % 2:
                s.add("extra", s.once("clang", lambda: clang(233, s.rng)), s.at(bar, 12), .8, .4)
        else:
            drums(s, bar, (0, 4, 8, 12), (4, 12), 2, .85, "beat")
            if part[0] == "A":
                play_bass(s, "b" if bar % 4 == 3 else "a", bar)
            else:
                play_bass(s, {"Bb1": "c", "C2": "c", "D2": "d", "G2": "e"}[prog_b[(bar // 2) % 4][0]], bar)
        # Layer two.
        if part[0] == "A":
            play_riff(s, "b" if bar % 4 == 3 else "a", bar)
        elif part[0] == "B":
            play_riff(s, ["c", "c", "c", "c", "d", "d", "e", "e"][bar % 8], bar)
        elif bar >= 36:
            play_riff(s, "a", bar, gain=.5 + .12 * (bar - 36))
        if part != "C":
            for step in ((2, 7, 10) if bar % 2 else (3, 6, 10, 14)):
                s.add("heavy", s.once("kick", kick), s.at(bar, step), .75)
            for step in (4, 12):
                s.add("heavy", s.once("big", lambda: snare(s.rng, True)), s.at(bar, step), .6)
            for step in range(1, 16, 2):
                s.add("heavy", s.once(("hh", step % 4), lambda: hat(s.rng)), s.at(bar, step), .32, -.3)
        if bar % 8 == 7:
            drums(s, bar, (), (), 0, 1.0, "heavy", True)
        if bar % 8 == 0:
            s.add("heavy", s.once("crash", lambda: crash(s.rng)), s.at(bar), .8)
    for bar in (0, 16, 40, 56):
        s.add("heavy", s.once("impact", lambda: impact(s.rng)), s.at(bar), .7)
    for bar in (14, 38, 54):
        s.add("extra", s.once("rise", lambda: riser(s.beat * 8, s.rng)), s.at(bar), .45)
    tune = [(0, 0, "D5", 6), (0, 6, "C5", 2), (0, 8, "Bb4", 6), (0, 14, "C5", 2), (1, 0, "D5", 10), (1, 12, "F5", 4), (2, 0, "E5", 6), (2, 6, "D5", 2), (2, 8, "C5", 6), (2, 14, "D5", 2), (3, 0, "E5", 8), (3, 8, "G5", 8),
            (4, 0, "F5", 10), (4, 10, "E5", 2), (4, 12, "D5", 4), (5, 0, "A4", 12), (6, 0, "Bb4", 6), (6, 6, "D5", 6), (6, 12, "G5", 4), (7, 0, "F5", 6), (7, 6, "E5", 2), (7, 8, "C#5", 8)]
    for start in (16, 24, 56):
        last = None
        for bar, step, note, length in tune:
            f = hz(note)
            s.add("lead", s.once(("lead", note, length, last), lambda: lead(f, length * s.step * .94, last)), s.at(start + bar, step), 1.0, .05)
            if start != 16:
                s.add("lead", s.once(("lead8", note, length), lambda: lead(f / 2, length * s.step * .94)), s.at(start + bar, step), .6, -.25)
            last = f
    for bar in range(40, 56, 4):
        for step, note in ((0, "D4"), (6, "F4"), (12, "Ab4"), (14, "G4")):
            s.add("lead", s.once(("stab", note), lambda: horn(hz(note), .22) + horn(hz(note) / 2, .22)), s.at(bar + 3, step), .9)
    T = s.tracks
    duck, soft = s.pump(.55), s.pump(.3)
    pads = s.wrap(T["pad"], lambda x: reverb(x, 2.4, 3600, .35, 48)[:, :x.shape[1]]) * duck
    one = [pads * .85, T["arp"] * soft * 1.15, echo(s, T["arp"], .75, .42) * duck * .6, T["bass"] * duck * .85, T["low"] * .9, T["beat"] * .74, T["hats"] * .55, T["extra"] * .7]
    leads = s.wrap(T["lead"], lambda x: reverb(x, 1.6, 4600, .25, 49)[:, :x.shape[1]])
    two = [np.array([peak(g, 260, -2, 1) for g in T["guitar"]]) * soft * .92, T["heavy"] * .72, leads * .85, echo(s, T["lead"], 1.5, .35) * .4]
    # Both layers are heard together, so the second one is set to fit on top of the first.
    a = master(s, .118, "combat", one, (.5, .7))
    master(s, .118, "combat_hot", two, (.3, .8))
    return a


# -- boss ---------------------------------------------------------------------------------------
BOSS = {
    "a": {0: "MD2", 1: "MD2", 2: "MD2", 4: "Eb2", 6: "MD2", 7: "MD2", 8: "MD2", 10: "Ab2", 12: "G2", 14: "Eb2"},
    "b": {0: "MD2", 1: "MD2", 2: "MD2", 4: "Eb2", 6: "MD2", 7: "MD2", 8: "Bb2", 11: "A2", 14: "Ab2"},
    "c": {0: "D2", 4: "MD2", 5: "MD2", 6: "MD2", 8: "Eb2", 12: "MEb2", 13: "MEb2", 14: "MEb2"},
    "d": {0: "Bb1", 4: "MBb1", 5: "MBb1", 6: "MBb1", 8: "A1", 12: "MA1", 13: "MA1", 14: "MA1"},
    "e": {0: "D2", 8: "Ab2"},
}


def boss():
    """Faster and meaner: a riff full of wrong notes, double bass drum, choir and brass above it."""
    s = Song(158, 72, 31)
    RIFFS.update({"x" + k: v for k, v in BOSS.items()})
    voices = [["D3", "A3", "D4", "F4"], ["Eb3", "Bb3", "Eb4", "G4"], ["D3", "A3", "D4", "F4"], ["Bb2", "F3", "Bb3", "D4"], ["C3", "G3", "C4", "Eb4"], ["D3", "A3", "D4", "F4"], ["Ab2", "Eb3", "Ab3", "C4"], ["A2", "E3", "A3", "C#4"]]
    for bar in range(72):
        part = "I" if bar < 8 else "A" if bar < 24 else "B" if bar < 40 else "C" if bar < 48 else "A" if bar < 64 else "B"
        riff = {"I": "xe", "A": "xb" if bar % 4 == 3 else "xa", "B": "xc" if bar % 4 < 2 else "xd", "C": "xe"}[part]
        play_riff(s, riff, bar, gain=1.0 if part != "I" else .85)
        play_bass(s, riff, bar)
        if part in "IC":
            drums(s, bar, (0, 3, 8, 11), (4, 12) if part == "C" else (), 4, .9, fill=bar % 4 == 3)
            for step, f in ((0, 58), (6, 72), (10, 58), (14, 86)):
                s.add("drums", s.once(("tt", f), lambda: tom(f, s.rng)), s.at(bar, step), .6, .2 if f > 60 else -.2)
        elif part == "A":
            drums(s, bar, (0, 1, 2, 6, 7, 8, 10, 14), (4, 12), 2, fill=bar % 8 == 7)
        else:
            drums(s, bar, range(0, 16, 2) if bar % 2 == 0 else (0, 2, 3, 4, 6, 7, 8, 10, 11, 12, 14, 15), (4, 12), 4, fill=bar % 8 == 7)
        if part in "BC" and bar % 2 == 0:
            chord = voices[(bar // 2) % 8]
            s.add("choir", s.once(("ch", tuple(chord)), lambda: choir(chord, s.beat * 7.6)), s.at(bar), 1.0 if part == "B" else 1.25)
        if part == "I" and bar % 2 == 0:
            s.add("choir", s.once(("ci", bar), lambda: choir(["D3", "D4"] if bar % 4 == 0 else ["Eb3", "Ab3"], s.beat * 7.6)), s.at(bar), .8)
        if part == "A" and bar % 4 in (1, 3):
            for step, note in (((10, "D4"), (12, "Eb4"), (14, "D4")) if bar % 4 == 1 else ((8, "Ab4"), (11, "G4"), (14, "Eb4"))):
                s.add("brass", s.once(("br", note), lambda: horn(hz(note), .2) + horn(hz(note) / 2, .2) + horn(hz(note) * 1.4983, .2) * .5), s.at(bar, step), 1.1)
        if bar % 8 == 0:
            s.add("crash", s.once("crash", lambda: crash(s.rng)), s.at(bar), .8, .2)
        if bar % 4 == 2 and part == "A":
            s.add("crash", s.once("clang", lambda: clang(277, s.rng, .25)), s.at(bar, 6), .7, -.5)
        for step in range(16):
            if part in "AB":
                n = hz(["D4", "D5", "Eb4", "D4", "A4", "D4", "Ab4", "D5"][step % 8])
                s.add("arp", s.once(("arp", round(n)), lambda: pluck(n, .22, 1500)), s.at(bar, step), .5, .6 if step % 2 else -.6)
    for bar in (0, 8, 24, 40, 48, 64):
        s.add("drums", s.once("impact", lambda: impact(s.rng)), s.at(bar), .75)
    for bar in (6, 22, 46, 62, 70):
        s.add("crash", s.once("rise", lambda: riser(s.beat * 8, s.rng)), s.at(bar), .5)
    tune = [(0, 0, "D5", 6), (0, 6, "Eb5", 2), (0, 8, "D5", 4), (0, 12, "A4", 4), (1, 0, "Bb4", 12), (1, 12, "A4", 4), (2, 0, "Bb4", 6), (2, 6, "D5", 2), (2, 8, "F5", 8), (3, 0, "E5", 8), (3, 8, "C#5", 8),
            (4, 0, "D5", 6), (4, 6, "F5", 2), (4, 8, "Ab5", 8), (5, 0, "G5", 8), (5, 8, "F5", 4), (5, 12, "Eb5", 4), (6, 0, "D5", 12), (6, 12, "Bb4", 4), (7, 0, "A4", 8), (7, 8, "C#5", 8)]
    for start in (32, 64):
        last = None
        for bar, step, note, length in tune:
            f = hz(note)
            s.add("lead", s.once(("lead", note, length, last), lambda: lead(f, length * s.step * .94, last)), s.at(start + bar, step), 1.0, .1)
            last = f
    T = s.tracks
    duck, soft = s.pump(.45, .09), s.pump(.22, .08)
    leads = s.wrap(T["lead"], lambda x: reverb(x, 1.6, 4600, .28, 49)[:, :x.shape[1]])
    brass = s.wrap(T["brass"], lambda x: reverb(x, 1.8, 3800, .35, 50)[:, :x.shape[1]])
    return master(s, .165, "boss", [T["guitar"] * soft * .85, T["bass"] * duck * .85, T["drums"] * .82, T["hats"] * .5, T["crash"] * .7, T["choir"] * duck * 1.15, brass * .95, leads * .8, T["arp"] * soft * .5], (.7, 1.2))


if __name__ == "__main__":
    for piece in sys.argv[1:] or ["menu", "combat", "boss"]:
        print(*globals()[piece](), "s")
