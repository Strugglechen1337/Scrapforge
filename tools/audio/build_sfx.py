import math
import os
import random
import struct
import subprocess
import sys
import wave

SAMPLE_RATE = 44100
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "assets", "audio", "sfx")


def write_ogg(name: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    wav_path = os.path.join(OUT_DIR, f"{name}.wav")
    ogg_path = os.path.join(OUT_DIR, f"{name}.ogg")
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.88 / max(peak, 1e-6)
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s * scale))
            frames.extend(struct.pack("<h", int(v * 32767)))
        wf.writeframes(bytes(frames))
    subprocess.run(
        ["ffmpeg", "-y", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "4", "-ar", str(SAMPLE_RATE), ogg_path],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    os.remove(wav_path)


def synth_hit(seed: int, ring_hz: float) -> list[float]:
    """Round punches through sheet metal: hard click, dull thump, short ring."""
    rng = random.Random(seed)
    out, lp = [], 0.0
    for i in range(int(SAMPLE_RATE * 0.17)):
        t = i / SAMPLE_RATE
        lp = lp * 0.55 + rng.uniform(-1.0, 1.0) * 0.45
        click = lp * math.exp(-t * 150.0) * 1.5
        thump = math.sin(2.0 * math.pi * (88.0 + 190.0 * math.exp(-t * 80.0)) * t) * math.exp(-t * 32.0)
        ring = sum(math.sin(2.0 * math.pi * ring_hz * k * t) / k for k in (1.0, 1.48, 2.31)) * math.exp(-t * 42.0) * 0.20
        out.append(math.tanh((click + thump + ring) * 1.6))
    return out


def synth_blast(seed: int, base_hz: float) -> list[float]:
    """Explosion: crack, a deep punch and rubble rolling out."""
    rng = random.Random(seed)
    out, lp, deep = [], 0.0, 0.0
    for i in range(int(SAMPLE_RATE * 0.95)):
        t = i / SAMPLE_RATE
        white = rng.uniform(-1.0, 1.0)
        lp = lp * 0.84 + white * 0.16
        deep = deep * 0.975 + white * 0.025
        crack = white * math.exp(-t * 70.0) * 0.9
        punch = math.sin(2.0 * math.pi * (base_hz + 95.0 * math.exp(-t * 26.0)) * t) * math.exp(-t * 7.5) * 1.3
        body = lp * 2.0 * math.exp(-t * 11.0) + deep * 5.0 * math.exp(-t * 4.4)
        out.append(math.tanh((crack + punch + body) * 1.5) * min(1.0, (0.95 - t) / 0.2))
    return out


def synth_minigun(seed: int, base_hz: float) -> list[float]:
    rng = random.Random(seed)
    dur = 0.15
    n = int(SAMPLE_RATE * dur)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 25.0)
        freq = base_hz * 0.75 + 190.0 * math.exp(-t * 75.0)
        body = math.sin(2.0 * math.pi * freq * t) * 0.85
        sub = math.sin(2.0 * math.pi * (base_hz * 0.52) * t) * 0.85
        noise = rng.uniform(-1.0, 1.0)
        lp = lp * 0.72 + noise * 0.28
        click = math.exp(-t * 160.0) * math.sin(2.0 * math.pi * 1150.0 * t) * 0.35
        s = math.tanh((body + sub + lp * 0.85) * env * 1.6) + click
        out.append(s)
    return out


def synth_rocket() -> list[float]:
    rng = random.Random(201)
    dur = 0.34
    n = int(SAMPLE_RATE * dur)
    out = []
    lp1 = 0.0
    lp2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        punch_env = math.exp(-t * 20.0)
        whoosh_env = min(1.0, t / 0.03) * math.exp(-t * 6.5)
        f = 55.0 + 130.0 * math.exp(-t * 45.0)
        punch = math.sin(2.0 * math.pi * f * t) * punch_env * 0.9
        noise = rng.uniform(-1.0, 1.0)
        lp1 = lp1 * 0.86 + noise * 0.14
        lp2 = lp2 * 0.94 + lp1 * 0.06
        roar = (lp1 * 0.65 + lp2 * 0.75) * whoosh_env * 1.4
        out.append(math.tanh(punch + roar))
    return out


def synth_laser() -> list[float]:
    rng = random.Random(303)
    dur = 0.28
    n = int(SAMPLE_RATE * dur)
    out = []
    phase_main = 0.0
    phase_sub = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.008) * math.exp(-t * 9.5)
        f_main = 72.0 + 240.0 * math.exp(-t * 22.0)
        f_sub = 48.0 + 90.0 * math.exp(-t * 18.0)
        phase_main += 2.0 * math.pi * f_main / SAMPLE_RATE
        phase_sub += 2.0 * math.pi * f_sub / SAMPLE_RATE
        fm = math.sin(phase_main + 1.8 * math.sin(phase_main * 2.5) * math.exp(-t * 14.0))
        sub = math.sin(phase_sub) * 0.75
        ring = math.sin(2.0 * math.pi * 420.0 * t) * math.exp(-t * 26.0) * 0.28
        grit = rng.uniform(-1.0, 1.0) * math.exp(-t * 35.0) * 0.22
        out.append(math.tanh((fm * 0.75 + sub + ring + grit) * env * 1.5))
    return out


def synth_plasma() -> list[float]:
    dur = 0.24
    n = int(SAMPLE_RATE * dur)
    out = []
    p1 = 0.0
    p2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.01) * math.exp(-t * 11.0)
        f1 = 52.0 + 160.0 * math.exp(-t * 28.0)
        f2 = 104.0 + 210.0 * math.exp(-t * 30.0)
        p1 += 2.0 * math.pi * f1 / SAMPLE_RATE
        p2 += 2.0 * math.pi * f2 / SAMPLE_RATE
        core = math.sin(p1 + 2.4 * math.sin(p2) * math.exp(-t * 10.0))
        sub = math.sin(p1 * 0.5) * 0.8
        out.append(math.tanh((core * 0.8 + sub) * env * 1.6))
    return out


def synth_turret() -> list[float]:
    rng = random.Random(404)
    dur = 0.13
    n = int(SAMPLE_RATE * dur)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 28.0)
        f = 78.0 + 150.0 * math.exp(-t * 65.0)
        body = math.sin(2.0 * math.pi * f * t) * 0.9
        clank = math.sin(2.0 * math.pi * 620.0 * t) * math.exp(-t * 55.0) * 0.35
        lp = lp * 0.78 + rng.uniform(-1.0, 1.0) * 0.22
        out.append(math.tanh((body + lp * 0.75 + clank) * env * 1.5))
    return out


def synth_drone() -> list[float]:
    rng = random.Random(505)
    dur = 0.10
    n = int(SAMPLE_RATE * dur)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 34.0)
        f = 95.0 + 125.0 * math.exp(-t * 70.0)
        body = math.sin(2.0 * math.pi * f * t) * 0.85
        lp = lp * 0.70 + rng.uniform(-1.0, 1.0) * 0.30
        out.append(math.tanh((body + lp * 0.55) * env * 1.45))
    return out


def synth_flame_loop() -> list[float]:
    rng = random.Random(606)
    dur = 1.2
    n = int(SAMPLE_RATE * dur)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    out = []
    lp1 = 0.0
    lp2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        x = raw[i]
        lp1 = lp1 * 0.89 + x * 0.11
        lp2 = lp2 * 0.96 + lp1 * 0.04
        rumble = math.sin(2.0 * math.pi * 48.0 * t) * 0.25 + math.sin(2.0 * math.pi * 73.0 * t) * 0.18
        out.append(math.tanh((lp1 * 0.85 + lp2 * 1.15 + rumble) * 1.3))
    # Crossfade last 0.1s with start for seamless looping.
    fade = int(SAMPLE_RATE * 0.1)
    for i in range(fade):
        alpha = i / fade
        out[i] = out[i] * alpha + out[n - fade + i] * (1.0 - alpha)
    return out[: n - fade]


def synth_mech_step(seed: int, base_hz: float) -> list[float]:
    rng = random.Random(seed)
    dur = 0.19
    n = int(SAMPLE_RATE * dur)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        thud_env = math.exp(-t * 18.0)
        f = base_hz + 55.0 * math.exp(-t * 45.0)
        thud = math.sin(2.0 * math.pi * f * t) * thud_env * 0.95
        servo = math.sin(2.0 * math.pi * 195.0 * t) * math.exp(-t * 32.0) * 0.22
        lp = lp * 0.85 + rng.uniform(-1.0, 1.0) * 0.15
        grit = lp * math.exp(-t * 25.0) * 0.65
        out.append(math.tanh((thud + servo + grit) * 1.5))
    return out


def synth_boss_spawn() -> list[float]:
    dur = 0.95
    n = int(SAMPLE_RATE * dur)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.05) * math.exp(-t * 2.6)
        horn1 = math.sin(2.0 * math.pi * 65.4 * t + 0.7 * math.sin(2.0 * math.pi * 130.8 * t))
        horn2 = math.sin(2.0 * math.pi * 98.0 * t) * 0.55
        sub = math.sin(2.0 * math.pi * 38.0 * t) * math.exp(-t * 3.5) * 0.85
        out.append(math.tanh((horn1 * 0.75 + horn2 + sub) * env * 1.6))
    return out


def synth_level_up() -> list[float]:
    dur = 0.45
    n = int(SAMPLE_RATE * dur)
    out = []
    notes = [110.0, 164.81, 220.0, 329.63]
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.02) * math.exp(-t * 5.2)
        s = 0.0
        for idx, hz in enumerate(notes):
            onset = idx * 0.055
            if t >= onset:
                lt = t - onset
                s += math.sin(2.0 * math.pi * hz * lt) * math.exp(-lt * 6.5) * 0.45
        out.append(math.tanh(s * env * 1.5))
    return out


def synth_crumble(seed: int) -> list[float]:
    """A house comes down: one deep crack, then a shower of masonry."""
    rng = random.Random(seed)
    dur = 1.5
    n = int(SAMPLE_RATE * dur)
    out = [0.0] * n
    low = mid = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        noise = rng.uniform(-1.0, 1.0)
        low += (noise - low) * 0.018
        mid += (noise - mid) * 0.11
        rumble = low * 5.5 * min(1.0, t / 0.03) * math.exp(-t * 2.4)
        grit = mid * 0.8 * min(1.0, t / 0.08) * math.exp(-t * 3.4)
        crack = math.sin(2.0 * math.pi * (52.0 + 60.0 * math.exp(-t * 30.0)) * t) * math.exp(-t * 11.0)
        out[i] = rumble + grit + crack
    for _ in range(26):
        at = 0.06 + rng.random() ** 1.4 * 1.05
        hz, amp = rng.uniform(90.0, 420.0), rng.uniform(0.12, 0.5) * math.exp(-at * 1.2)
        start, prev = int(at * SAMPLE_RATE), 0.0
        for k in range(int(0.07 * SAMPLE_RATE)):
            if start + k >= n:
                break
            t = k / SAMPLE_RATE
            prev += (rng.uniform(-1.0, 1.0) - prev) * 0.35
            out[start + k] += (math.sin(2.0 * math.pi * hz * t) * 0.6 + prev) * amp * math.exp(-t * 60.0)
    return [math.tanh(s * 1.3) for s in out]


def synth_autocannon() -> list[float]:
    """Heavy bang with a metal clank when the bolt closes."""
    rng = random.Random(901)
    out, lp = [], 0.0
    for i in range(int(SAMPLE_RATE * 0.26)):
        t = i / SAMPLE_RATE
        lp = lp * 0.8 + rng.uniform(-1.0, 1.0) * 0.2
        bang = math.sin(2.0 * math.pi * (58.0 + 170.0 * math.exp(-t * 55.0)) * t) * math.exp(-t * 17.0)
        crack = lp * 1.5 * math.exp(-t * 30.0)
        k = t - 0.10
        clank = (math.sin(2.0 * math.pi * 710.0 * k) + math.sin(2.0 * math.pi * 1130.0 * k)) * math.exp(-k * 60.0) * 0.16 if k > 0.0 else 0.0
        out.append(math.tanh((bang + crack) * 1.7) + clank)
    return out


def synth_railgun() -> list[float]:
    """Short electric whine, a crack and a falling ring."""
    rng = random.Random(902)
    out, phase, lp = [], 0.0, 0.0
    for i in range(int(SAMPLE_RATE * 0.62)):
        t = i / SAMPLE_RATE
        k = t - 0.07
        hz = 300.0 + 1500.0 * (t / 0.07) ** 2 if k < 0.0 else 120.0 + 1500.0 * math.exp(-k * 16.0)
        phase += 2.0 * math.pi * hz / SAMPLE_RATE
        if k < 0.0:
            out.append(math.sin(phase) * 0.22 * t / 0.07)
            continue
        lp = lp * 0.6 + rng.uniform(-1.0, 1.0) * 0.4
        crack = lp * math.exp(-k * 38.0) * 1.3
        thump = math.sin(2.0 * math.pi * (46.0 + 110.0 * math.exp(-k * 40.0)) * k) * math.exp(-k * 10.0)
        ring = math.sin(phase + 1.2 * math.sin(phase * 0.5)) * math.exp(-k * 8.0) * 0.45
        out.append(math.tanh((crack + thump + ring) * 1.5))
    return out


def synth_mortar() -> list[float]:
    """Hollow thump of a wide tube."""
    rng = random.Random(903)
    out, lp = [], 0.0
    for i in range(int(SAMPLE_RATE * 0.36)):
        t = i / SAMPLE_RATE
        lp = lp * 0.93 + rng.uniform(-1.0, 1.0) * 0.07
        thump = math.sin(2.0 * math.pi * (64.0 + 70.0 * math.exp(-t * 26.0)) * t) * math.exp(-t * 11.0)
        tube = math.sin(2.0 * math.pi * 182.0 * t) * math.exp(-t * 19.0) * 0.45
        out.append(math.tanh((thump + tube + lp * 2.6 * math.exp(-t * 14.0)) * 1.5))
    return out


def synth_nuke() -> list[float]:
    """Crack, a very deep boom and a long rolling rumble."""
    rng = random.Random(904)
    out, lp, deep = [], 0.0, 0.0
    for i in range(int(SAMPLE_RATE * 3.2)):
        t = i / SAMPLE_RATE
        white = rng.uniform(-1.0, 1.0)
        lp = lp * 0.90 + white * 0.10
        deep = deep * 0.985 + white * 0.015
        crack = white * math.exp(-t * 34.0) * 0.8
        boom = math.sin(2.0 * math.pi * (30.0 + 46.0 * math.exp(-t * 7.0)) * t) * math.exp(-t * 2.1) * 1.2
        roll = deep * 6.5 * math.exp(-t * 1.25) * (0.75 + 0.25 * math.sin(2.0 * math.pi * 5.3 * t))
        hiss = lp * 1.3 * math.exp(-t * 2.6)
        out.append(math.tanh((crack + boom + roll + hiss) * 1.4) * min(1.0, (3.2 - t) / 0.5))
    return out


def synth_zap() -> list[float]:
    """Discharge of the coil: a dry crack and a torn mains hum."""
    rng = random.Random(911)
    out, held = [], 0.0
    for i in range(int(SAMPLE_RATE * 0.34)):
        t = i / SAMPLE_RATE
        if i % 9 == 0:
            held = rng.uniform(-1.0, 1.0)
        crack = rng.uniform(-1.0, 1.0) * math.exp(-t * 95.0) * 1.3
        buzz = math.copysign(1.0, math.sin(2.0 * math.pi * (118.0 + 30.0 * math.sin(t * 160.0)) * t))
        gate = 1.0 if math.sin(2.0 * math.pi * 41.0 * t + 2.0 * math.sin(t * 90.0)) > -0.2 else 0.15
        out.append(math.tanh((crack + (held * 0.7 + buzz * 0.35) * gate * math.exp(-t * 13.0)) * 1.4))
    return out


def synth_frost() -> list[float]:
    """One puff of cold gas; many of them overlap into a jet."""
    rng = random.Random(912)
    out, lp, prev = [], 0.0, 0.0
    dur = 0.36
    for i in range(int(SAMPLE_RATE * dur)):
        t = i / SAMPLE_RATE
        white = rng.uniform(-1.0, 1.0)
        lp = lp * 0.55 + white * 0.45
        high = lp - prev
        prev = lp
        shape = math.sin(math.pi * min(1.0, t / dur)) ** 0.7
        out.append((high * 1.2 + lp * 0.25 + math.sin(2.0 * math.pi * 2650.0 * t) * 0.03) * shape)
    return out


def synth_mine() -> list[float]:
    """A mine drops from the rack: metal clack, then the arming beep."""
    rng = random.Random(913)
    out = []
    for i in range(int(SAMPLE_RATE * 0.30)):
        t = i / SAMPLE_RATE
        clack = (rng.uniform(-1.0, 1.0) * 0.6 + math.sin(2.0 * math.pi * 410.0 * t) + 0.5 * math.sin(2.0 * math.pi * 1130.0 * t)) * math.exp(-t * 60.0)
        beep = math.sin(2.0 * math.pi * 1480.0 * t) * 0.35 * (1.0 if 0.15 < t < 0.23 else 0.0)
        out.append(clack + beep)
    return out


def synth_disc() -> list[float]:
    """The launcher kicks and the blade sings away."""
    rng = random.Random(914)
    out, phase = [], 0.0
    for i in range(int(SAMPLE_RATE * 0.46)):
        t = i / SAMPLE_RATE
        phase += (980.0 - 520.0 * t) / SAMPLE_RATE
        kick = math.sin(2.0 * math.pi * (70.0 + 120.0 * math.exp(-t * 45.0)) * t) * math.exp(-t * 24.0) * 1.2
        sing = (math.sin(2.0 * math.pi * phase) + 0.6 * math.sin(2.0 * math.pi * phase * 1.51)) * (0.6 + 0.4 * math.sin(2.0 * math.pi * 33.0 * t)) * math.exp(-t * 7.0) * 0.45
        out.append(math.tanh((kick + sing + rng.uniform(-1.0, 1.0) * math.exp(-t * 80.0) * 0.7) * 1.3))
    return out


NEWER = {"zap": synth_zap, "frost": synth_frost, "mine": synth_mine, "disc": synth_disc}


def main() -> None:
    for name, make in NEWER.items():
        write_ogg(name, make())
    if "newer" in sys.argv:
        return
    write_ogg("minigun_0", synth_minigun(101, 108.0))
    write_ogg("minigun_1", synth_minigun(102, 102.0))
    for i, hz in enumerate((830.0, 960.0, 720.0)):
        write_ogg(f"hit_{i}", synth_hit(110 + i, hz))
    for i, hz in enumerate((44.0, 39.0, 49.0)):
        write_ogg(f"blast_{i}", synth_blast(120 + i, hz))
    write_ogg("rocket", synth_rocket())
    write_ogg("laser", synth_laser())
    write_ogg("plasma", synth_plasma())
    write_ogg("turret", synth_turret())
    write_ogg("drone", synth_drone())
    write_ogg("flame_loop", synth_flame_loop())
    write_ogg("mech_step_0", synth_mech_step(701, 46.0))
    write_ogg("mech_step_1", synth_mech_step(702, 42.0))
    write_ogg("boss_spawn", synth_boss_spawn())
    write_ogg("level_up", synth_level_up())
    write_ogg("crumble_0", synth_crumble(801))
    write_ogg("crumble_1", synth_crumble(802))
    write_ogg("autocannon", synth_autocannon())
    write_ogg("railgun", synth_railgun())
    write_ogg("mortar", synth_mortar())
    write_ogg("nuke", synth_nuke())
    print("Generated 28 SFX OGG files in", OUT_DIR)


if __name__ == "__main__":
    main()
