# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
"""Makes every sound of the game from scratch (no recordings, nothing to credit).
Run: python3 assets/make_sounds.py   (needs numpy; writes assets/sfx/*.wav)"""
import os
import wave
import numpy as np

R = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sfx")
rng = np.random.default_rng(5)


def t(d): return np.arange(int(R * d)) / R
def noise(d): return rng.uniform(-1, 1, int(R * d))
def fade(d, k): return np.exp(-t(d) * k)
def swell(d, up): return np.minimum(1, t(d) / up)


def band(x, lo, hi):
    """Keep the pitches between lo and hi, with soft edges."""
    f = np.fft.rfftfreq(len(x), 1 / R)
    g = 1 / (1 + (f / hi) ** 6) * (1 / (1 + (lo / np.maximum(f, 1)) ** 6))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def tone(d, a, b=None, curve=1.0, wobble=0.0, rate=6.0):
    """A sine gliding from a to b Hz."""
    x = t(d)
    f = a if b is None else a * (b / a) ** ((x / d) ** curve)
    f = f * (1 + wobble * np.sin(2 * np.pi * rate * x))
    return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(f, x.shape)) / R)


def sweep(d, a, b, wide=1.6, steps=12):
    """Noise whose colour glides from a to b Hz."""
    n, out, u = noise(d), np.zeros(int(R * d)), t(d) / d * (steps - 1)
    for i in range(steps):
        f = a * (b / a) ** (i / (steps - 1))
        out += band(n, f / wide, f * wide) * np.clip(1 - np.abs(u - i), 0, 1)
    return out / (np.abs(out).max() + 1e-9)


def mix(*parts):
    """(start in seconds, volume, sound) laid over each other."""
    out = np.zeros(max(int(s * R) + len(x) for s, _, x in parts))
    for s, v, x in parts:
        out[int(s * R):int(s * R) + len(x)] += v * x
    return out


def bell(d, f, k=6.0, parts=((1, 1), (2.76, .5), (5.4, .25), (8.9, .12))):
    return sum(v * tone(d, f * m) * fade(d, k * (1 + i * .7)) for i, (m, v) in enumerate(parts))


def room(x, size=.5, wet=.3):
    tail = band(noise(size), 200, 5000) * fade(size, 6 / size)
    n = len(x) + len(tail)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(tail, n), n)
    y *= wet * np.abs(x).max() / (np.abs(y).max() + 1e-9)
    y[:len(x)] += x
    return y


def ring(x, over=.25):
    """Make the end run into the start, for a sound that repeats."""
    n = int(R * over)
    u = np.linspace(0, 1, n)
    y = x[:-n].copy()
    y[:n] = y[:n] * np.sqrt(u) + x[-n:] * np.sqrt(1 - u)
    return y


def drive(x, k): return np.tanh(x * k) / np.tanh(k)
def thump(d, a, b, k): return tone(d, a, b, .5) * fade(d, k)
def crunch(d, k, lo=600, hi=5000):
    x = np.zeros(int(R * d))
    for s in rng.uniform(0, d * .6, 14):
        i = int(s * R)
        g = band(noise(.02), lo, hi) * fade(.02, 200)
        x[i:i + len(g)] += g[:len(x) - i] * rng.uniform(.4, 1)
    return x / (np.abs(x).max() + 1e-9) * fade(d, k)


S = {}
# moving
S["step"] = band(noise(.07), 200, 1400) * fade(.07, 60)
S["jump"] = mix((0, .7, sweep(.18, 500, 1500) * fade(.18, 14)), (0, .4, thump(.12, 170, 260, 22)))
S["land"] = mix((0, .9, thump(.16, 130, 55, 24)), (0, .5, band(noise(.12), 200, 1800) * fade(.12, 35)))
S["dash"] = sweep(.26, 700, 3200) * fade(.26, 11) * swell(.26, .02)
S["blink"] = mix((0, .6, tone(.25, 500, 2400, .6) * fade(.25, 12)), (.02, .5, sweep(.25, 3000, 7000) * fade(.25, 12)))
S["ledge"] = mix((0, .8, band(noise(.08), 500, 3000) * fade(.08, 50)), (0, .5, thump(.1, 200, 120, 30)))
# blows
S["swing"] = sweep(.2, 900, 2600) * np.sin(np.pi * t(.2) / .2) ** 2
S["swing_big"] = mix((0, .9, sweep(.32, 350, 1700) * np.sin(np.pi * t(.32) / .32) ** 2), (.03, .3, tone(.28, 140, 90) * fade(.28, 9)))
S["hit_light"] = mix((0, .9, thump(.12, 260, 110, 32)), (0, .7, band(noise(.07), 700, 5000) * fade(.07, 60)))
S["hit"] = drive(mix((0, 1, thump(.2, 210, 65, 20)), (0, .7, band(noise(.12), 400, 4500) * fade(.12, 38)), (.012, .3, crunch(.1, 20))), 1.6)
S["hit_big"] = drive(room(mix((0, 1.1, thump(.42, 190, 38, 10)), (0, .8, band(noise(.2), 250, 5000) * fade(.2, 22)), (.01, .5, crunch(.18, 12))), .4, .25), 2.2)
S["block"] = mix((0, .7, bell(.22, 820, 20)), (0, .7, thump(.12, 240, 130, 30)), (0, .4, band(noise(.05), 1500, 7000) * fade(.05, 80)))
S["parry"] = room(mix((0, .7, bell(.6, 1560, 7)), (0, .4, bell(.5, 2330, 9)), (0, .5, band(noise(.04), 2500, 9000) * fade(.04, 90))), .5, .25)
S["guard_break"] = drive(mix((0, .9, thump(.35, 240, 50, 12)), (0, .7, crunch(.4, 7, 900, 8000)), (0, .5, bell(.4, 520, 10))), 1.7)
S["bone"] = drive(mix((0, .9, crunch(.2, 10, 500, 3500)), (.02, .8, thump(.16, 170, 70, 24)), (.05, .6, crunch(.14, 16, 900, 6000))), 1.8)
S["sever"] = mix((0, .8, sweep(.2, 5500, 1400) * fade(.2, 14)), (.05, .9, crunch(.25, 10, 300, 2600)), (.05, .8, thump(.3, 160, 45, 13)), (.09, .4, band(noise(.3), 200, 1200) * fade(.3, 12)))
S["slam"] = drive(room(mix((0, 1.2, thump(.5, 140, 32, 9)), (0, .6, band(noise(.25), 120, 2200) * fade(.25, 16))), .5, .3), 2)
S["stumble"] = mix((0, .6, band(noise(.09), 300, 1600) * fade(.09, 35)), (.1, .5, band(noise(.09), 300, 1200) * fade(.09, 35)))
S["lift"] = mix((0, .6, sweep(.25, 300, 900) * fade(.25, 9)), (0, .4, tone(.2, 150, 230) * fade(.2, 12)))
S["hurl"] = mix((0, 1, sweep(.34, 500, 2400) * fade(.34, 9)), (0, .5, thump(.2, 150, 70, 16)))
# shots and magic
S["arrow"] = mix((0, .7, tone(.14, 420, 180, .5) * fade(.14, 26)), (0, .6, sweep(.2, 2500, 5200) * fade(.2, 18)))
S["fireball"] = mix((0, .9, sweep(.45, 300, 1300) * fade(.45, 8) * swell(.45, .02)), (0, .5, thump(.3, 160, 70, 12)))
S["beam"] = drive(mix((0, .8, tone(.4, 900, 260, 1, .05, 40) * fade(.4, 7)), (0, .5, sweep(.4, 3500, 900) * fade(.4, 8))), 1.8)
S["pillar"] = drive(mix((0, 1, sweep(.7, 160, 900) * fade(.7, 4.5) * swell(.7, .03)), (0, .8, thump(.5, 110, 40, 7))), 1.6)
S["trap"] = mix((0, .6, bell(.12, 1300, 35)), (.05, .6, band(noise(.05), 1500, 6000) * fade(.05, 70)))
S["blue"] = mix((0, .7, tone(.75, 620, 95, .7, .04, 14) * swell(.75, .05) * fade(.75, 3)), (0, .5, sweep(.75, 2600, 260) * swell(.75, .2) * fade(.75, 2.5)))
S["red"] = drive(mix((0, 1, thump(.55, 95, 420, 6)), (0, .7, sweep(.5, 260, 2600) * fade(.5, 7)), (0, .5, band(noise(.08), 800, 5000) * fade(.08, 45))), 1.7)
S["fuse"] = mix((0, .5, tone(.8, 110, 440, 1.4, .03, 18) * swell(.8, .5)), (0, .35, tone(.8, 660, 165, 1.4, .03, 13) * swell(.8, .5)), (0, .35, sweep(.8, 400, 4200) * swell(.8, .7)))
S["purple"] = drive(mix((0, .9, tone(.8, 70, 210, 1, .1, 24) * fade(.8, 3)), (0, .6, sweep(.8, 5000, 500) * fade(.8, 4)), (0, .3, tone(.6, 1300, 300) * fade(.6, 6))), 1.8)
S["cut"] = mix((0, .8, sweep(.2, 2400, 7200) * fade(.2, 17)), (0, .3, tone(.18, 2100, 3400) * fade(.18, 24)))
S["cross"] = mix((0, .8, S["cut"]), (.055, .9, S["cut"]), (.05, .5, thump(.25, 190, 60, 14)))
S["boom"] = drive(room(mix((0, 1.2, thump(.7, 130, 30, 6)), (0, .9, band(noise(.6), 60, 2600) * fade(.6, 8)), (.02, .4, crunch(.4, 6, 300, 4000))), .6, .3), 2.2)
S["boom_big"] = drive(room(mix((0, .5, sweep(.1, 6000, 9000) * fade(.1, 20)), (.04, 1.4, thump(1.5, 120, 24, 2.8)), (.04, 1, band(noise(1.3), 40, 2000) * fade(1.3, 3.6)), (.08, .4, tone(1.1, 420, 60, .6) * fade(1.1, 4))), .9, .35), 2.6)
S["clash"] = drive(room(mix((0, .8, bell(.6, 640, 8)), (0, .5, bell(.5, 1810, 10)), (0, 1, thump(.3, 220, 50, 12)), (0, .6, band(noise(.1), 900, 8000) * fade(.1, 35))), .5, .3), 1.6)
S["shell"] = mix((0, .6, tone(.4, 1200, 600, 1, .03, 20) * fade(.4, 9)), (0, .4, bell(.4, 980, 11)))
S["backfire"] = drive(mix((0, 1, S["boom"]), (0, .5, tone(.5, 900, 120, .6, .1, 30) * fade(.5, 6))), 1.4)
# beasts
growl = lambda d, a, b: drive(tone(d, a, b, 1, .12, 31) * (.6 + .4 * np.sign(tone(d, a * 1.01, b * .99))) + .5 * band(noise(d), 150, 900) * (1 + tone(d, 27)), 2)
S["call"] = room(mix((0, .8, growl(.8, 70, 105) * swell(.8, .15) * fade(.8, 2.5)), (0, .5, thump(.6, 80, 34, 6))), .6, .35)
S["bite"] = mix((0, .8, growl(.2, 150, 110) * fade(.2, 10)), (.05, .9, crunch(.1, 22, 700, 4000)))
S["beast_hurt"] = growl(.24, 260, 140) * fade(.24, 11)
S["beast_gone"] = mix((0, .6, growl(.5, 180, 55) * fade(.5, 5)), (.05, .6, sweep(.6, 1800, 250) * fade(.6, 5)))
# upgrades, healing, state
notes = lambda fs, gap, d, k: mix(*[(i * gap, .5, bell(d, f, k)) for i, f in enumerate(fs)])
S["power"] = room(mix((0, .5, sweep(.4, 400, 6000) * swell(.4, .3)), (.12, 1, notes([392, 523, 659, 784, 1047], .06, .8, 5)), (.12, .7, thump(.6, 110, 45, 6))), .8, .35)
S["armor"] = room(mix((0, .4, sweep(.35, 300, 3000) * swell(.35, .3)), (.12, 1, notes([294, 440, 587], .08, .9, 5)), (.12, .7, bell(.5, 210, 9)), (.12, .7, thump(.6, 95, 40, 6))), .8, .35)
S["surge"] = room(mix((0, 1, notes([523, 659, 784, 1047, 1319], .05, .9, 4)), (0, .5, sweep(.7, 500, 5000) * fade(.7, 4))), .9, .4)
S["regrow"] = mix((0, .6, notes([440, 554, 659], .07, .5, 7)), (0, .5, crunch(.35, 5, 300, 2000)))
S["deny"] = drive(mix((0, .6, tone(.07, 190) * fade(.07, 12)), (.09, .6, tone(.1, 150) * fade(.1, 12))), 2)
S["full"] = room(notes([784, 1175], .07, .5, 8), .5, .3)
S["free"] = mix((0, .7, sweep(.2, 700, 3000) * fade(.2, 12)), (0, .6, notes([523, 784], .05, .3, 12)))
# rounds
S["go"] = room(mix((0, 1, bell(1.3, 146, 3)), (0, .8, thump(.6, 90, 40, 6)), (0, .4, band(noise(.1), 300, 3000) * fade(.1, 30))), .9, .35)
S["fall"] = drive(room(mix((0, .7, tone(.6, 900, 110, .6) * fade(.6, 3)), (.42, 1.2, thump(.9, 110, 28, 5)), (.42, .7, band(noise(.7), 80, 2500) * fade(.7, 6))), .8, .35), 1.9)
S["gore"] = drive(room(mix((0, 1.2, thump(.8, 120, 30, 6)), (0, .8, crunch(.5, 5, 250, 3000)), (.02, .7, band(noise(.6), 100, 1600) * fade(.6, 7)), (0, .4, sweep(.25, 5000, 900) * fade(.25, 12))), .7, .3), 2)
S["win"] = room(mix((0, 1, notes([392, 523, 659], .13, .9, 4)), (.42, 1, notes([784, 988, 1175], .0, 1.4, 2.5)), (.42, .6, thump(.7, 98, 49, 5))), 1, .4)
S["lose"] = room(mix((0, 1, notes([392, 349, 311], .2, .9, 4)), (.62, 1, notes([196, 233], .0, 1.4, 2.5)), (.62, .7, thump(.9, 80, 32, 4))), 1, .4)
# menus
S["ui_move"] = bell(.07, 880, 50)
S["ui_ok"] = mix((0, .7, bell(.14, 660, 25)), (.05, .7, bell(.2, 990, 20)))
# the two spaces
S["sky_open"] = drive(room(mix((0, .8, tone(1.6, 420, 38, .5, .02, 7) * fade(1.6, 1.8)), (0, .6, sweep(1.4, 7000, 300) * fade(1.4, 2.4)), (.1, 1, thump(1.4, 70, 26, 2.5))), 1.2, .45), 1.6)
S["shrine_open"] = drive(room(mix((0, 1, bell(1.8, 82, 2)), (0, .6, bell(1.5, 123, 2.6)), (0, .8, growl(1.2, 48, 40) * swell(1.2, .2) * fade(1.2, 1.8)), (0, 1, thump(1, 85, 30, 4))), 1.2, .45), 1.7)
S["sear"] = mix((0, .9, sweep(.14, 6500, 2200) * fade(.14, 24)), (.01, .4, crunch(.08, 25, 600, 4000)))
S["space_close"] = sweep(.6, 300, 5000) * swell(.6, .5) * np.minimum(1, (.6 - t(.6)) / .06)
# sounds that repeat
a = t(12.25)
S["sea"] = ring(band(noise(12.25), 90, 1100) * (.35 + .4 * np.sin(np.pi * a / 6) ** 4) + .18 * band(noise(12.25), 1500, 5000) * np.sin(np.pi * a / 6 - .25) ** 8)
S["sky_hum"] = ring(.6 * tone(4.25, 55, None, 1, .004, .5) + .4 * tone(4.25, 82.5, None, 1, .006, .75) + .25 * tone(4.25, 331, None, 1, .01, .5) + .3 * band(noise(4.25), 300, 1200))
S["shrine_hum"] = ring(.7 * drive(tone(4.25, 41, None, 1, .01, .5) + .6 * tone(4.25, 61.5), 2) + .5 * band(noise(4.25), 80, 500))
S["fire"] = ring(drive(band(noise(2.25), 90, 1800) * (1 + .4 * band(noise(2.25), 2, 14) * 12) + .5 * band(noise(2.25), 40, 160) * 3, 1.5))
S["charge"] = ring(.5 * tone(1.25, 220, None, 1, .05, 16) + .6 * band(noise(1.25), 500, 2500) * (.7 + .3 * tone(1.25, 12)))
S["heal"] = ring(.4 * tone(2.25, 523, None, 1, .006, 4) + .3 * tone(2.25, 784, None, 1, .008, 5) + .2 * band(noise(2.25), 3000, 7000) * (.5 + .5 * tone(2.25, 3)))
# made last, so the noise in all the others stays the same
# chains: links falling over each other
S["chain"] = mix((0, .6, sweep(.3, 900, 3200) * fade(.3, 10)), *[(i * .021 + rng.uniform(0, .008), .5 * .88 ** i, bell(.12, rng.uniform(1700, 3400), 40)) for i in range(11)], (.0, .4, thump(.12, 180, 90, 30)))
S["steal"] = room(mix((0, .6, tone(.6, 1100, 180, .7, .05, 16) * fade(.6, 4)), (0, .5, sweep(.6, 5000, 500) * swell(.6, .3) * fade(.6, 3)), (.3, .8, bell(.5, 392, 7)), (.36, .6, bell(.5, 587, 7))), .6, .35)
# the steel man: palm beam, rockets, jets, the ray
S["pulse"] = drive(mix((0, .8, tone(.32, 1500, 240, .6) * fade(.32, 11)), (0, .5, sweep(.25, 5200, 900) * fade(.25, 14)), (0, .8, thump(.2, 210, 70, 18))), 1.6)
S["rocket"] = mix((0, .5, band(noise(.05), 900, 5000) * fade(.05, 70)), *[(i * .035, .7 * .85 ** i, sweep(.4, 500, 2600) * fade(.4, 8) * swell(.4, .02)) for i in range(4)])
S["jet"] = drive(mix((0, 1, sweep(.6, 260, 1900) * fade(.6, 4.5) * swell(.6, .02)), (0, .7, thump(.35, 120, 45, 9)), (0, .3, tone(.5, 240, 700) * fade(.5, 6))), 1.7)
S["ray_fire"] = drive(room(mix((0, 1, thump(.7, 150, 34, 6)), (0, .7, tone(.7, 1900, 180, .5, .04, 30) * fade(.7, 5)), (0, .6, sweep(.6, 6500, 700) * fade(.6, 5))), .6, .3), 2)
S["ray"] = ring(drive(.7 * tone(1.25, 92, None, 1, .02, 8) + .5 * tone(1.25, 184, None, 1, .03, 12) + .3 * tone(1.25, 736, None, 1, .02, 16) + .5 * band(noise(1.25), 700, 3800), 1.8))

LOOPS = ("sea", "sky_hum", "shrine_hum", "fire", "charge", "heal", "ray")
os.makedirs(OUT, exist_ok=True)
for name, x in S.items():
    x = x - x.mean()
    x = x / np.abs(x).max() * .89
    if name not in LOOPS:  # no click at the end
        n = min(len(x), int(.012 * R))
        x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())
print(len(S), "sounds")
