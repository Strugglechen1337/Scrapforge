"""All sound effects of the game, made from nothing: every sound has a hard front, a body and a room behind it,
and what is heard often comes in several versions.

  blender-*/5.2/python/bin/python.exe tools/audio/effects.py [name ...]"""
import sys
from concurrent.futures import ThreadPoolExecutor

from dsp import *

OUT = os.path.join(ROOT, "assets", "audio", "sfx")


def shot(rng, crack=(1800, 9000), body=(120, 1300), thump=(170, 48), tail=.12, weight=1.0, hot=2.4, bright=1.0):
    """The family of the guns: muzzle crack, gas, thump."""
    t = times(.5)
    c = band(noise(.5, rng), *crack) * decay(t, .008) * 2.2 * bright
    snap = band(noise(.5, rng), 3500) * decay(t, .0022) * 1.8 * bright
    b = band(noise(.5, rng), *body) * decay(t, tail * .45) * 2.4
    low = sweep(t, thump[0], thump[1], .018) * decay(t, tail * .55) * 1.25 * weight
    return drive(c + snap + b + low, hot)


def action(rng, base, at=.05, amount=.25):
    """The mechanism: something slides back and latches."""
    t = times(.12)
    return (band(metal(t, base, rng, 8, .02), 900) + band(noise(.12, rng), 2500, 8000) * decay(t, .006)) * decay(t, .03), amount, at


def minigun(rng, i):
    x = mix(shot(rng, (2200, 9500), (190, 1700), (200 + 12 * i, 62), .07, .9, 2.6), action(rng, 1450 + 90 * i, .022, .22))
    return reverb(x[:int(SR * .2)], .35, 3800, .16, 3), .26


def rifle(rng, i):
    x = mix(shot(rng, (2000, 10000), (260, 2000), (230, 75), .08, .7, 2.2), action(rng, 1900 + 100 * i, .035, .28))
    return reverb(x[:int(SR * .24)], .45, 4600, .18, 4), .22


def smg(rng, i):
    return reverb(shot(rng, (2600, 11000), (380, 2600), (260, 95), .045, .5, 2.0)[:int(SR * .14)], .25, 4500, .12, 5), .17


def shotgun(rng, i):
    x = mix(shot(rng, (900, 7500), (90, 1500), (150, 44), .2, 1.2, 3.2), action(rng, 780, .19, .30), action(rng, 980, .27, .34))
    return reverb(x, .8, 3600, .26, 6), .34


def sniper(rng, i):
    x = mix(shot(rng, (1500, 12000), (100, 1100), (190, 40), .24, 1.1, 3.4, 1.4), action(rng, 1300, .30, .22), action(rng, 1700, .40, .24))
    return reverb(x, 1.5, 3000, .42, 7), .34


def turret(rng, i):
    x = mix(shot(rng, (1500, 8000), (140, 1500), (165 + 8 * i, 52), .11, 1.0, 2.6), action(rng, 620 + 40 * i, .045, .3))
    return reverb(x[:int(SR * .32)], .45, 3600, .18, 8), .26


def autocannon(rng, i):
    t = times(.6)
    x = mix(shot(rng, (1100, 7000), (70, 1000), (140, 38), .2, 1.4, 3.4), action(rng, 420 + 25 * i, .075, .42),
            (sweep(t, 90, 31, .05) * decay(t, .13), .9))
    return reverb(x, .9, 2800, .28, 9), .38


def tank_gun(rng, i):
    t = times(1.1)
    x = mix(shot(rng, (700, 6000), (45, 700), (120, 30), .32, 1.7, 4.0), (sweep(t, 70, 25, .09) * decay(t, .27), 1.3),
            action(rng, 300, .20, .45), action(rng, 260, .34, .35))
    return reverb(x, 1.6, 2200, .40, 10), .46


def mortar(rng, i):
    t = times(.7)
    tube = (np.sin(TAU * 96 * t) + .5 * np.sin(TAU * 191 * t)) * decay(t, .09)
    x = mix((sweep(t, 150, 46, .03) * decay(t, .13), 1.4), (tube, .55), (band(noise(.7, rng), 180, 1600) * decay(t, .10, .004), 1.1),
            (band(noise(.7, rng), 1200, 5000) * decay(t, .012), .7))
    return reverb(drive(x, 1.9), .9, 2600, .28, 11), .34


def rocket(rng, i):
    t = times(1.0)
    jet = noise(1.0, rng)
    burn = band(jet, 240, 2600) * decay(t, .24, .03) + band(jet, 60, 300) * decay(t, .30, .05) * 1.6
    hiss = band(noise(1.0, rng), 3000, 9000) * decay(t, .13, .015) * .7
    flutter = 1 + .25 * np.sin(TAU * (31 + 9 * i) * t)
    x = mix(shot(rng, (900, 5000), (100, 900), (150, 50), .09, .9, 2.0), ((burn * flutter + hiss), 1.5))
    return reverb(drive(x, 1.7), .9, 3400, .24, 12), .32


def blast(rng, i):
    t = times(1.7)
    n = noise(1.7, rng)
    crack = band(n, 1400, 9000) * decay(t, .014) * 1.8
    body = band(n, 70, 900) * decay(t, .15) * 2.6
    boom = sweep(t, 105 + 9 * i, 29 + 2 * i, .055) * decay(t, .26) * 1.7
    roll = band(noise(1.7, rng), 35, 260) * decay(t, .48, .05) * (1 + .5 * np.sin(TAU * (6 + i) * t)) * 1.9
    bits = np.zeros_like(t)
    for _ in range(26):
        at = int(SR * (.09 + rng.exponential(.24)))
        k = int(SR * .02)
        if at + k < len(bits):
            bits[at:at + k] += band(rng.standard_normal(k), 900, 5200) * np.exp(-np.arange(k) / SR / .0035) * rng.uniform(.05, .34)
    return reverb(mix(drive(crack + body + boom + roll, 2.6), (bits, .7)), 1.4, 2400, .30, 13), .40


def nuke(rng, i):
    t = times(5.5)
    n = noise(5.5, rng)
    flash = band(n, 900, 9000) * decay(t, .05) * 1.6
    boom = sweep(t, 85, 19, .20) * decay(t, .95) * 2.0 + np.sin(TAU * 38 * t) * decay(t, .7) * .5
    wave = band(n, 45, 420) * (decay(t, .8) + .9 * np.exp(-((t - .95) / .33) ** 2)) * 2.4
    roll = band(noise(5.5, rng), 24, 150) * decay(t, 1.7, .4) * (1 + .35 * np.sin(TAU * 3.1 * t + np.sin(TAU * .7 * t))) * 4.2
    wind = band(noise(5.5, rng), 350, 1500) * np.exp(-((t - 1.5) / .8) ** 2) * .5
    return reverb(drive(flash + boom + wave + roll + wind, 2.2), 3.0, 1700, .38, 14), .50


def laser(rng, i):
    t = times(.55)
    f = 150 + (1900 + 120 * i) * np.exp(-t / .028)
    ph = TAU * np.cumsum(f) / SR
    beam = np.sin(ph + 2.2 * np.sin(ph * .5) * decay(t, .08)) * decay(t, .11, .001)
    hum = (np.sign(np.sin(TAU * 98 * t)) * .3 + np.sin(TAU * 49 * t)) * decay(t, .16, .01)
    air = band(noise(.55, rng), 2600, 9000) * decay(t, .05) * .9
    return reverb(stereo(drive(beam + band(hum, 40, 1400) * .9 + air, 1.8), .25), .7, 5200, .22, 15), .24


def plasma(rng, i):
    t = times(.8)
    ph = TAU * np.cumsum(62 + 330 * np.exp(-t / .055)) / SR
    blob = np.sin(ph + 3.2 * np.sin(ph * 1.5 + 5 * t) * decay(t, .14)) * decay(t, .20, .004)
    fizz = band(noise(.8, rng), 1800, 7000) * decay(t, .14, .01) * (.55 + .45 * np.sin(TAU * 57 * t)) * .8
    return reverb(stereo(drive(blob * 1.2 + fizz + sweep(t, 120, 40, .04) * decay(t, .14), 1.7), .3), .9, 4200, .26, 16), .28


def railgun(rng, i):
    t = times(1.5)
    snap = band(noise(1.5, rng), 1200, 13000) * decay(t, .011) * 2.8
    ring = metal(t, 610 + 30 * i, rng, 9, .32) * .5
    arc = band(np.repeat(rng.uniform(-1, 1, len(t) // 7 + 1), 7)[:len(t)], 700, 7000) * decay(t, .09) * .8
    low = sweep(t, 210, 33, .035) * decay(t, .22) * 1.6
    tail = np.sin(TAU * np.cumsum(260 + 1500 * np.exp(-t / .13)) / SR) * decay(t, .22) * .35
    return reverb(stereo(drive(snap + ring + arc + low + tail, 2.4), .3), 1.7, 4200, .36, 17), .40


def drone(rng, i):
    t = times(.22)
    chirp = np.sin(TAU * np.cumsum(420 + (1500 + 160 * i) * np.exp(-t / .016)) / SR) * decay(t, .032)
    return reverb(drive(chirp + band(noise(.22, rng), 1500, 7000) * decay(t, .010) * 1.4 + sweep(t, 230, 90, .01) * decay(t, .03) * .7, 1.7), .3, 5200, .14, 18), .15


def zap(rng, i):
    t = times(.6)
    crack = band(noise(.6, rng), 1500, 14000) * decay(t, .009) * 2.6
    gate = np.zeros_like(t)
    at = 0.0
    while at < .42:
        k = int(SR * at)
        n = int(SR * rng.uniform(.004, .014))
        gate[k:k + n] = rng.uniform(.35, 1)
        at += rng.uniform(.010, .034)
    spit = band(noise(.6, rng), 900, 8500) * band(gate, 0, 900, 2) * decay(t, .17) * 2.0
    buzz = band(np.sign(np.sin(TAU * 100 * t + 2 * np.sin(TAU * 31 * t))), 100, 3200) * decay(t, .10) * .6
    return reverb(stereo(drive(crack + spit + buzz + sweep(t, 160, 50, .02) * decay(t, .07), 1.8), .4), .9, 6000, .26, 19), .25


def frost(rng, i):
    t = times(.5)
    shape = np.sin(np.pi * np.clip(t / .5, 0, 1)) ** .8
    gas = band(noise(.5, rng), 2400, 9500) + band(noise(.5, rng), 500, 1600) * .5
    ice = np.zeros_like(t)
    for _ in range(9):
        a = int(SR * rng.uniform(.03, .36))
        k = min(len(t) - a, int(SR * .09))
        ice[a:a + k] += np.sin(TAU * rng.uniform(3200, 7400) * np.arange(k) / SR) * np.exp(-np.arange(k) / SR / .016) * rng.uniform(.1, .3)
    return stereo(gas * shape + ice, .5), .15


def mine(rng, i):
    t = times(.45)
    clack = metal(t, 330, rng, 8, .05) * 1.3 + band(noise(.45, rng), 700, 5000) * decay(t, .010) + sweep(t, 180, 80, .01) * decay(t, .04)
    beep = sum(np.sin(TAU * 1760 * t) * ((t > a) & (t < a + .045)) for a in (.17, .27)) * .3
    return reverb(drive(clack, 1.6) + band(beep, 600, 6000), .5, 4000, .2, 20), .22


def disc(rng, i):
    t = times(.9)
    wob = 1 + .06 * np.sin(TAU * 27 * t)
    ph = TAU * np.cumsum((1240 - 420 * t) * wob) / SR
    sing = (np.sin(ph) + .7 * np.sin(ph * 1.503) + .45 * np.sin(ph * 2.71)) * decay(t, .26, .02) * (.6 + .4 * np.sin(TAU * 27 * t)) * .42
    air = band(noise(.9, rng), 1700, 6500) * decay(t, .17, .02) * (.6 + .4 * np.sin(TAU * 27 * t)) * .7
    return reverb(stereo(mix(shot(rng, (900, 5000), (150, 1200), (150, 60), .06, .8, 2.0), sing + air), .25), .8, 5200, .22, 21), .25


def saw(rng, i):
    t = times(.3)
    grind = band(np.sign(np.sin(TAU * (210 + 30 * i) * t + 3 * np.sin(TAU * 43 * t))), 700, 6500) * decay(t, .07)
    return reverb(drive(grind + band(noise(.3, rng), 2500, 9000) * decay(t, .06) + metal(t, 1250, rng, 7, .06) * .6, 1.9), .3, 5000, .12, 22), .15


def hit(rng, i):
    t = times(.28)
    clank = metal(t, [540, 690, 430, 810, 610][i], rng, 9, .055) * 1.1
    punch = sweep(t, 230, 72, .014) * decay(t, .035) * 1.2
    chip = band(noise(.28, rng), 1300, 8000) * decay(t, .009) * 2.0
    return reverb(drive(clank + punch + chip, 2.0), .3, 4200, .13, 23), .20


def player_hit(rng, i):
    t = times(.7)
    hull = metal(t, 165 + 22 * i, rng, 10, .16) * 1.5
    punch = sweep(t, 160, 38, .03) * decay(t, .11) * 1.7
    crunch = band(noise(.7, rng), 300, 3800) * decay(t, .045) * 2.0
    return reverb(drive(hull + punch + crunch, 2.6), .7, 2600, .24, 24), .36


def mech_step(rng, i):
    t = times(.6)
    thud = sweep(t, 98 + 5 * i, 33, .024) * decay(t, .10) * 1.8
    plate = metal(t, 205 + 17 * i, rng, 7, .05) * .4
    dirt = band(noise(.6, rng), 200, 2600) * decay(t, .045, .003) * 1.0
    servo = np.sin(TAU * np.cumsum(340 + 210 * t / .16) / SR) * np.exp(-((t - .13) / .05) ** 2) * .10
    return reverb(drive(thud + plate + dirt + servo, 1.9), .5, 1900, .18, 25), .26


def crumble(rng, i):
    t = times(1.9)
    roll = band(noise(1.9, rng), 45, 500) * decay(t, .42, .03) * 2.6
    stones = np.zeros_like(t)
    for _ in range(90):
        a = int(SR * min(1.75, rng.exponential(.36)))
        k = min(len(t) - a, int(SR * rng.uniform(.015, .06)))
        stones[a:a + k] += band(rng.standard_normal(k), rng.uniform(200, 900), rng.uniform(1500, 4800)) * np.exp(-np.arange(k) / SR / rng.uniform(.004, .014)) * rng.uniform(.1, .75)
    return reverb(drive(roll + stones * 1.1 + sweep(t, 90, 34, .05) * decay(t, .2), 1.9), 1.1, 2600, .24, 26), .34


def flame_loop(rng, i):
    n = int(SR * 3.0)
    f = np.fft.rfftfreq(n, 1 / SR)
    # Made in the frequency domain, so it repeats without a seam.
    sides = []
    for _ in range(2):
        spec = rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f))
        shape = 1 / np.sqrt(1 + (70 / np.maximum(f, 1)) ** 6) / np.sqrt(1 + (f / 650) ** 2.4)
        roar = np.fft.irfft(spec * shape, n)
        t = np.arange(n) / SR
        flap = 1 + .30 * np.sin(TAU * 9 * t) * np.sin(TAU * (1 / 3) * t) + .22 * np.sin(TAU * 17 * t + 1)
        sides.append(roar / np.std(roar) * flap)
    return drive(np.array(sides) * .4, 1.4), .26


def dash(rng, i):
    t = times(.75)
    jet = noise(.75, rng)
    push = band(jet, 180, 2400) * decay(t, .16, .012) * 2.0 + band(jet, 2600, 9000) * decay(t, .07, .006) * .9
    low = sweep(t, 150, 44, .06) * decay(t, .15) * 1.3
    return reverb(stereo(drive(push + low, 2.0), .3), .7, 3800, .22, 27), .32


def _tone(f, seconds, tau, kind="bell"):
    t = times(seconds)
    if kind == "bell":
        return (np.sin(TAU * f * t + 1.4 * np.sin(TAU * f * 2 * t) * decay(t, tau * .4)) + .25 * np.sin(TAU * f * 3 * t) * decay(t, tau * .3)) * decay(t, tau, .002)
    return sum(np.sin(TAU * f * k * t) / k for k in (1, 2, 3, 4, 5)) * decay(t, tau, .008)


def pickup(rng, i):
    return reverb(mix(_tone(1174.7, .25, .05), (_tone(1760, .25, .06), .55, .028)), .35, 7000, .16, 28), .13


def level_up(rng, i):
    parts = [(_tone(f, 1.0, .30, "brass"), .55, k * .075) for k, f in enumerate((293.7, 440, 587.3, 880))]
    parts += [(_tone(f, 1.2, .35), .30, .30) for f in (1174.7, 1760)]
    t = times(.4)
    parts.append((sweep(t, 130, 55, .03) * decay(t, .12), 1.0, .225))
    return reverb(stereo(mix(*parts), .2), 1.5, 5200, .34, 29), .28


def evolution(rng, i):
    t = times(1.1)
    rise = band(noise(1.1, rng), 500, 6000) * (t / 1.1) ** 2.4 * .9
    parts = [rise, (sweep(times(1.2), 120, 30, .07) * decay(times(1.2), .35), 1.7, 1.08), (band(noise(.5, rng), 900, 9000) * decay(times(.5), .05), 1.2, 1.08)]
    parts += [(_tone(f, 2.0, .7, "brass"), .42, 1.08) for f in (146.8, 220, 293.7, 440, 587.3)]
    return reverb(stereo(mix(*parts), .3), 2.2, 4600, .38, 30), .36


def upgrade(rng, i):
    t = times(.5)
    latch = metal(t, 290, rng, 9, .07) * 1.1 + sweep(t, 170, 55, .02) * decay(t, .07) * 1.3 + band(noise(.5, rng), 900, 6000) * decay(t, .012) * 1.3
    ratchet = [(band(metal(times(.05), 1500 + 90 * k, rng, 6, .012), 600), .35, k * .034) for k in range(4)]
    return reverb(mix(*ratchet, (drive(latch, 1.9), 1.0, .15), (_tone(587.3, .7, .2), .16, .17)), .7, 4200, .22, 31), .28


def boss_spawn(rng, i):
    t = times(3.4)
    horn = np.zeros_like(t)
    for f, g in ((36.7, 1.0), (55, .8), (73.4, .8), (77.8, .5)):
        lit = np.clip(t / .25, 0, 1) * np.exp(-np.clip(t - 1.5, 0, None) / .5)
        for k in range(1, 26):
            horn += np.sin(TAU * f * k * (1 + .002 * np.sin(TAU * 4.6 * t)) * t + k) * g / k * np.exp(-k * f / (500 + 1500 * lit)) * lit
    hitx = sweep(t, 95, 24, .08) * decay(t, .5) * 2.2 + band(noise(3.4, rng), 60, 900) * decay(t, .16) * 1.8
    return reverb(stereo(drive(horn * .55 + hitx, 2.4), .25), 2.8, 2600, .42, 32), .42


def alarm(rng, i):
    t = times(1.5)
    f = np.where((t % .5) < .25, 587.3, 440)
    x = band(np.sign(np.sin(TAU * np.cumsum(f) / SR)), 300, 2600) * np.clip(np.sin(np.pi * (t % .25) / .25) * 4, 0, 1)
    return reverb(drive(x, 1.4), 1.2, 3000, .3, 33), .22


def victory(rng, i):
    parts = []
    for k, chord in enumerate(((146.8, 220, 293.7), (174.6, 261.6, 349.2), (196, 293.7, 392), (220, 330, 440, 554.4, 880))):
        parts += [(_tone(f, 3.0 if k == 3 else .8, .9 if k == 3 else .25, "brass"), .34, k * .24) for f in chord]
        parts.append((sweep(times(.8), 120, 40, .04) * decay(times(.8), .2), 1.2, k * .24))
    return reverb(stereo(mix(*parts), .25), 2.4, 4600, .36, 34), .36


def game_over(rng, i):
    parts = []
    for k, chord in enumerate(((146.8, 174.6, 220), (138.6, 174.6, 207.7), (110, 138.6, 164.8), (73.4, 110, 146.8, 174.6))):
        parts += [(_tone(f, 3.4 if k == 3 else 1.0, 1.1 if k == 3 else .4, "brass"), .34, k * .42) for f in chord]
    parts.append((sweep(times(2.5), 70, 24, .15) * decay(times(2.5), .7), 1.6, 1.26))
    return reverb(stereo(mix(*parts), .2), 3.0, 2200, .44, 35), .34


def menu_focus(rng, i):
    t = times(.08)
    return reverb(band(metal(t, 1650, rng, 5, .012), 700, 7000) + _tone(880, .08, .012) * .4, .15, 5000, .08, 36), .08


def menu_confirm(rng, i):
    t = times(.25)
    x = mix((metal(t, 420, rng, 8, .035), 1.0), (sweep(t, 210, 80, .012) * decay(t, .04), 1.0), (_tone(587.3, .25, .06), .3), (_tone(880, .25, .07), .3, .05))
    return reverb(x, .4, 4800, .16, 37), .18


# name -> versions
SET = {"minigun": 4, "rifle": 3, "smg": 3, "shotgun": 2, "sniper": 2, "turret": 3, "autocannon": 3, "tank_gun": 2, "mortar": 2,
       "rocket": 3, "blast": 5, "nuke": 1, "laser": 3, "plasma": 2, "railgun": 2, "drone": 3, "zap": 3, "frost": 3, "mine": 1,
       "disc": 2, "saw": 3, "hit": 5, "player_hit": 3, "mech_step": 4, "crumble": 3, "flame_loop": 1, "dash": 2, "pickup": 1,
       "level_up": 1, "evolution": 1, "upgrade": 1, "boss_spawn": 1, "alarm": 1, "victory": 1, "game_over": 1, "menu_focus": 1, "menu_confirm": 1}


def make(job):
    name, i, count = job
    rng = np.random.default_rng([sum(map(ord, name)), i])
    x, level = globals()[name](rng, i)
    x = np.array(stereo(np.asarray(x)))
    if name != "flame_loop":
        x = fade(trim(x), .0004, .06)
    x = np.array([band(side, 26, 0, 2) for side in x]) if name != "flame_loop" else x
    save(os.path.join(OUT, name if count == 1 else f"{name}_{i}"), x, 5, level)
    return name, i, x.shape[1] / SR


if __name__ == "__main__":
    wanted = sys.argv[1:] or list(SET)
    jobs = [(n, i, SET[n]) for n in wanted for i in range(SET[n])]
    with ThreadPoolExecutor(6) as pool:
        done = list(pool.map(make, jobs))
    print(len(done), "effects,", round(sum(d[2] for d in done), 1), "s in all, longest", max(done, key=lambda d: d[2]))
