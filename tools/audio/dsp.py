"""Small sound workshop on numpy: noise, sweeps, filters, metal, room, saturation. Shared by the effects and the music.

Runs with the Python inside Blender, which brings numpy:
  blender-*/5.2/python/bin/python.exe tools/audio/effects.py"""
import os
import subprocess
import wave

import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TAU = 2 * np.pi


def times(seconds):
    return np.arange(int(SR * seconds)) / SR


def noise(seconds, rng):
    return rng.standard_normal(int(SR * seconds)) * .5


def fft_len(n):
    return 1 << int(np.ceil(np.log2(max(n, 2))))


def band(x, low=0.0, high=0.0, order=4):
    """Band pass with Butterworth-like slopes; 0 leaves that side open."""
    n = fft_len(len(x) + 2048)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = np.ones_like(f)
    if low:
        g *= 1 / np.sqrt(1 + (low / np.maximum(f, 1e-3)) ** (2 * order))
    if high:
        g *= 1 / np.sqrt(1 + (f / high) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x, n) * g, n)[:len(x)]


def ring(x, low=0.0, high=0.0, order=4):
    """band() for a loop: the end is filtered into the start, so the seam stays silent."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = np.ones_like(f)
    if low:
        g *= 1 / np.sqrt(1 + (low / np.maximum(f, 1e-3)) ** (2 * order))
    if high:
        g *= 1 / np.sqrt(1 + (f / high) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def peak(x, freq, gain, width=1.0):
    """Lifts or lowers a region: gain in dB, width in octaves."""
    n = fft_len(len(x) + 2048)
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)
    g = 10 ** (gain / 20 * np.exp(-(np.log2(f / freq) / width) ** 2))
    return np.fft.irfft(np.fft.rfft(x, n) * g, n)[:len(x)]


def decay(t, tau, attack=0.0):
    e = np.exp(-t / tau)
    return e * np.clip(t / attack, 0, 1) if attack else e


def sweep(t, start, end, tau):
    """Sine that falls from start to end."""
    return np.sin(TAU * (end * t + (start - end) * tau * (1 - np.exp(-t / tau))))


def metal(t, base, rng, partials=9, tau=.18, spread=.02):
    """Struck steel: inharmonic partials, the high ones die first."""
    ratios = np.array([1, 1.51, 2.32, 2.77, 3.41, 4.17, 5.43, 6.79, 8.21, 9.66])[:partials]
    out = np.zeros_like(t)
    for i, r in enumerate(ratios):
        f = base * r * (1 + rng.uniform(-spread, spread))
        out += np.sin(TAU * f * t + rng.uniform(0, TAU)) * np.exp(-t / (tau / (1 + i * .45))) / (1 + i * .35)
    return out / partials ** .5


def drive(x, amount):
    return np.tanh(x * amount) / np.tanh(amount)


def pad(x, seconds):
    return np.concatenate([x, np.zeros(int(SR * seconds))])


def mix(*parts):
    """Adds layers of different length, each as sound or (sound, gain, delay)."""
    parts = [p if isinstance(p, tuple) else (p, 1.0) for p in parts]
    parts = [(p[0], p[1], int(SR * (p[2] if len(p) > 2 else 0))) for p in parts]
    out = np.zeros(max(len(x) + d for x, _, d in parts))
    for x, g, d in parts:
        out[d:d + len(x)] += x * g
    return out


def convolve(x, ir):
    n = fft_len(len(x) + len(ir))
    return np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)[:len(x) + len(ir) - 1]


_rooms = {}


def room(seconds, dark, seed=1, early=6):
    """Impulse response, stereo: a few hard reflections, then a tail that gets darker."""
    key = (seconds, dark, seed, early)
    if key not in _rooms:
        rng = np.random.default_rng(seed)
        t = times(seconds)
        sides = []
        for _ in range(2):
            tail = rng.standard_normal(len(t)) * np.exp(-t * 6.0 / seconds)
            tail = band(tail, 160, dark) * np.clip(t / .018, 0, 1)
            for _ in range(early):
                at = int(SR * rng.uniform(.008, .075))
                if at < len(tail):
                    tail[at] += rng.uniform(-1, 1) * 5
            sides.append(tail / np.sqrt(np.sum(tail ** 2)))
        _rooms[key] = sides
    return _rooms[key]


def reverb(x, seconds=.8, dark=4200, wet=.25, seed=1):
    """Mono or stereo in, stereo out, with the tail."""
    left, right = (x, x) if x.ndim == 1 else x
    ir = room(seconds, dark, seed)
    out = []
    for side, h in ((left, ir[0]), (right, ir[1])):
        tail = convolve(side, h)
        tail[:len(side)] += 0
        dry = np.concatenate([side, np.zeros(len(tail) - len(side))])
        out.append(dry + tail * wet)
    return np.array(out)


def stereo(x, width=0.0, rng=None):
    """Two sides; width adds a little decorrelated treble."""
    if x.ndim == 2:
        return x
    if width <= 0:
        return np.array([x, x])
    side = np.roll(band(x, 900), int(SR * .0057)) * width
    return np.array([x + side, x - side])


def fade(x, start=.001, end=.02):
    x = np.array(x, dtype=float)
    a, b = max(1, int(SR * start)), max(1, int(SR * end))
    x[..., :a] *= np.linspace(0, 1, a)
    x[..., -b:] *= np.linspace(1, 0, b) ** 1.5
    return x


def trim(x, floor=.0015):
    loud = np.nonzero(np.max(np.abs(np.atleast_2d(x)), axis=0) > floor * np.max(np.abs(x)))[0]
    return x[..., :loud[-1] + 1]


def save(path, x, quality=5, level=None, ceiling=.89):
    """level: loudness of the loudest 50 ms as RMS, so the effects sit at chosen heights."""
    x = np.atleast_2d(x)
    if level is not None:
        n = int(SR * .05)
        power = np.convolve(np.mean(x ** 2, axis=0), np.ones(n) / n, "same")
        x = x * (level / np.sqrt(np.max(power)))
    # Peaks above the ceiling are rounded off, not cut.
    knee = ceiling * .7
    over = np.abs(x) > knee
    x = np.where(over, np.sign(x) * (knee + (ceiling - knee) * np.tanh((np.abs(x) - knee) / (ceiling - knee))), x)
    data = (np.clip(x, -1, 1).T * 32767).astype("<i2")
    wav = path + ".wav"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(wav, "wb") as f:
        f.setnchannels(x.shape[0])
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(data.tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(quality), path + ".ogg"], check=True)
    os.remove(wav)
