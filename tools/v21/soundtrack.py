"""Original stereo loops and mono contact sounds. No recorded samples.

Run with Python + NumPy + an FFmpeg build with libvorbis. --verify checks
the runtime files without writing intermediates. The player needs none of
these tools. All scores and room responses wrap at the exact sample count.
"""
from pathlib import Path
import argparse
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from d_fx_sounds import DEST, RATE, compose

SR = 44100
TAU = 2 * np.pi
SITES = "moon forge lotus polar rail rift".split()

# Tempo, sixteenths/bar, key, soloist, bass progression and eight-note
# question/answer. The forge accents 3+3+2, the marsh 6/8 and the rift 7/8.
SCORES = {
    "forge": (123, 16, 38, "brass", [0, 0, 3, 5, 0, 7, -2, -2], [0, 7, 5, 3, 0, -2, 7, 10]),
    "lotus": (94, 12, 43, "pipe", [0, -2, -5, 0, 3, 5, -2, 0], [7, 10, 12, 15, 12, 7, 5, 3]),
    "polar": (106, 16, 40, "glass", [0, -5, -4, -2, 0, -5, 3, -2], [12, 7, 5, 3, 7, 10, 14, 15]),
    "rail": (146, 16, 45, "string", [0, 3, -2, 5, 0, 3, 7, -2], [0, 3, 7, 10, 7, 5, 3, 2]),
    "rift": (124, 14, 37, "sine", [0, 3, -2, -5, 0, 7, 5, -2], [12, 10, 7, 3, 0, 7, 14, 15]),
}


def band(rng, length, lo, hi):
    # Shape a cyclic noise source without a filter transient at the seam.
    hz = np.fft.rfftfreq(length, 1 / SR)
    noise = np.fft.rfft(rng.standard_normal(length))
    x = np.fft.irfft(noise * np.exp(-(lo / (hz + .001))**4 - (hz / hi)**4), n=length)
    return x / x.std()


def voice(name, hz, seconds, rng):
    t = np.arange(round(SR * seconds)) / SR
    p = TAU * hz * t
    y = np.sin(p)
    attack, decay = .002, 5.
    if name == "bass":
        y = np.tanh(1.2 * y + .53 * np.sin(2*p + .97*np.exp(-12*t)) + .25 * np.sin(3*p))
        decay = 2.7
    elif name == "pad":
        y += .52*np.sin(p*1.006) + .69*np.sin(p*.993) + .21*np.sin(p*3.004)
        attack, decay = .24, 1.75
    elif name == "string":
        p += .09*np.sin(31*t) - .8*np.exp(-70*t)
        y = np.sin(p) + .56*np.sin(2.005*p)*np.exp(-4*t) + .31*np.sin(3.01*p)*np.exp(-7*t)
        y += .2*band(rng, len(t), 960, 6200)*np.exp(-100*t)
    elif name == "pipe":
        p += .36*np.sin(30*t)*np.minimum(t*5, 1) + 1.3*np.exp(-52*t)
        y = np.sin(p) + .15*np.sin(2.01*p) + .06*band(rng, len(t), hz*2, hz*5)
        attack, decay = .046, 2.
    elif name == "brass":
        y = np.tanh(1.32*np.sin(p-1.6*np.exp(-41*t)) + .64*np.sin(2.01*p) + .53*np.sin(3*p))
        attack, decay = .018, 3.
    elif name == "glass":
        y += .37*np.sin(2.718*p)*np.exp(-4*t) + .19*np.sin(5.12*p)*np.exp(-6*t)
        decay = 3.
    elif name == "sine":
        y = np.sin(p + (2.2*np.exp(-8*t)+.2)*np.sin(p*1.501))
    elif name == "kick":
        y = np.tanh(1.5*np.sin(p-12*np.exp(-68*t)) + .21*band(rng, len(t), 810, 4200)*np.exp(-125*t))
    elif name == "snare":
        y = .65*np.sin(p-2*np.exp(-72*t)) + .45*band(rng, len(t), 790, 7100)
    elif name == "hat":
        y = band(rng, len(t), 5900, 13200)
    else:
        raise ValueError(name)
    return y * np.minimum(t/attack, 1) * np.exp(-decay*t/seconds) * np.minimum((t[-1]-t)/.04, 1)


class Loop:
    def __init__(self, seconds, seed):
        self.rng = np.random.default_rng(seed)
        self.out = np.zeros((round(seconds*SR), 2))

    def add(self, at, source, gain, pan=0.):
        i = round(at * SR) % len(self.out)
        data = source[:, None] * gain * np.sqrt([1-pan, 1+pan])
        n = min(len(source), len(self.out)-i)
        self.out[i:i+n] += data[:n]
        self.out[:len(source)-n] += data[n:]

    def finish(self, name, rms):
        # Soft-limit before compression. Keep intersample headroom and
        # preserve every room tail on the downbeat of the next pass.
        out = self.out - self.out.mean(axis=0)
        out = np.tanh(out * .28 / np.sqrt(np.mean(out**2)))
        out *= rms / np.sqrt(np.mean(out**2))
        subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2",
                        "-i", "-", "-c:a", "libvorbis", "-q:a", "5", "-y", str(DEST / (name+".ogg"))],
                       input=out.astype("<f4").tobytes(), check=True)


def score(site, rush):
    tempo, meter, key, lead, bass, tune = SCORES[site]
    step = 15. / (tempo + (11 if rush else 0))
    bars = 24 if rush else 32
    take = Loop(step*meter*bars, 2100 + SITES.index(site)*2 + rush)
    rng = take.rng
    kit = {k: voice(k, hz, sec, rng) for k, hz, sec in (
        ("kick", 55, .375), ("snare", 171, .277), ("hat", 6400, .107))}
    if rush:
        tune = tune[3:] + tune[:3]
    for bar in range(bars):
        root = bass[bar % 8]
        start = step*meter*bar
        part = bar // 8

        def note(pos, name, semitone, length, level, pan=0.):
            hz = 440*2**((key+semitone-69)/12)
            take.add(start + pos*step + rng.uniform(-.003, .003), voice(name, hz, step*length, rng),
                     level*rng.uniform(.91, 1.05), pan)

        # Close fifths in a slowly beating pair of strings.
        for off, pan in ((12, -.46), (19, .52)):
            note(0, "pad", root+off, meter*1.42, .081, pan)
        beats = [0, 6, 12] if meter == 16 else ([0, 6, 10] if meter == 14 else [0, 6])
        if site == "rail":
            beats = [0, 4, 8, 12]
        for j, beat in enumerate(beats):
            take.add(start+beat*step, kit["kick"], .47 if j == 0 else .37)
            note(beat+.45, "bass", root + (0 if j != 2 else 12), 5., .33)
            if rush or site in ("rail", "rift"):
                note(beat+2, "bass", root+12, 2.4, .15, -.17)
        for beat in ([4, 12] if meter == 16 and site != "polar" else [meter//2]):
            take.add(start+beat*step, kit["snare"], .33, .07)
            if bar % 4 == 3:
                take.add(start+(beat+1.5)*step, kit["snare"], .15, -.34)
        for i in range(1 if site == "rail" else 0, meter, 2):
            take.add(start + i*step + rng.uniform(-.005, .006), kit["hat"],
                     (.09 if i % 4 == 2 else .045) * (1.22 if rush else 1.), .33)
        # Interlocking answers; leave air at the end of each fourth bar.
        for i, pos in enumerate([0, 3, 6, 10] if meter != 12 else [0, 3, 5, 9]):
            n = (i + 4*(bar % 2) + (2 if part == 2 else 0)) % 8
            phrase = tune[n if part != 1 else 7-n]
            if not (bar % 4 == 3 and i > 1) and (part != 2 or i % 2 == 0):
                note(pos, lead, phrase+24, (6 if i % 2 == 0 else 4) + (3 if lead == "glass" else 0),
                     .186 if lead != "brass" else .171, -.16)
            if part in (1, 2) or rush:
                reply = "string" if lead in ("pipe", "sine", "glass") else "sine"
                note(pos+1.5, reply, root+[12, 19, 24, 19][i], 3.8, .113, .48)
        if bar % 8 == 7:
            for i in range(4):
                take.add(start+(meter-4+i)*step, kit["snare"], .096+.034*i, -.49+.3*i)
    # A ping-pong echo timed to the arrangement. Low frequencies stay
    # central. Cross the early reflection and the longer dotted reply.
    dry = take.out.copy()
    for when, amount in ((.28, .097), (3., .18), (4.5, .106), (7.5, .047)):
        take.out += amount*np.roll(dry[:, ::-1], round(SR*step*when), axis=0)
    take.finish(("rush_" if rush else "night_")+site, .083 if rush else .118)


def ambience(site):
    index = SITES.index(site)
    duration = 23.8 + index*.7
    take = Loop(duration, 3000+index)
    rng = take.rng
    n = len(take.out)
    t = np.arange(n) / SR
    lo, hi = [(220, 1080), (67, 456), (860, 3650), (117, 820), (120, 493), (53, 287)][index]
    for k in range(2):
        breeze = .27 + .16*np.cos(TAU*t*(k+2)/duration) + .08*np.sin(TAU*t*7/duration)
        take.out[:, k] += band(rng, n, lo, hi)*breeze
    if site in ("lotus", "moon"):
        # Tiny ascending droplets and an occasional low hull chime.
        for i in range(32):
            z = t[:7600]
            take.add(rng.uniform(0, duration), np.sin(TAU*rng.uniform(420, 980)*(z+5*z*z))
                     * np.exp(-31*z) * np.minimum(z*310, 1), rng.uniform(.35, 1.2), rng.uniform(-1, 1))
        for i in range(6):
            take.add(i*3.7+.5, voice("glass" if site == "moon" else "pipe",
                     (147, 220, 294)[i % 3], 1.33, rng), .72, -.65+.23*i)
    elif site == "forge":
        for i in range(9):
            at = i*2.71+.38
            take.add(at, voice("glass", 112, 1.04, rng), 1.6, -.48)
            take.add(at+.032, voice("snare", 258, .37, rng), 1.1, -.25)
            take.add(at+.305, band(rng, SR, 2100, 8600)*np.sin(np.pi*t[:SR])**3, .188, .52)
    elif site == "polar":
        for i in range(17):
            take.add(rng.uniform(0, duration), voice("glass", rng.uniform(614, 1390), 2.38, rng),
                     .55, rng.uniform(-1, 1))
        for k in range(2):
            take.add(1+k*14, voice("pipe", 110+k*.32, 4.67, rng), .97, .48-k)
    elif site == "rail":
        # Traction whine and wheel pairs crossing from left to right.
        for i in range(16):
            pos = (i-7.5)/8
            for gap in (0., .088):
                take.add(4+i*.39+gap, voice("snare", 158-i*1.8, .124, rng), 1.7-pos**2, pos)
        z = t[:10*SR]
        engine = np.sin(TAU*(198*z-2.7*z*z))*np.sin(np.pi*z/10)**2
        take.out[2*SR:12*SR] += engine[:, None]*np.column_stack((1-z/10, z/10))
    else:
        for i, hz in enumerate([110, 164.81, 220.53, 109.2, 330.4, 164.42]):
            take.add(i*4.5, voice("pad", hz, 11., rng), .61, np.sin(i*2.3)*.7)
    take.finish("air_"+site, .105)


def contacts():
    # Debris, then five pressure fronts with their own late reflections.
    yield compose("porcelain", .211, [(0, 1230, .18, .75, .07), (.036, 2019, .17, .63, .12)],
                  [(0, 3400, 9150, .124, .45)])
    yield compose("spring", .188, [(0, 578, .14, .66, 1.11), (.042, 908, .14, .58, -.71)],
                  [(.021, 700, 3120, .115, .42)])
    yield compose("shellac", .229, [(0, 221, .128, .98, .27), (.043, 368, .18, .54, .13)],
                  [(0, 410, 2880, .195, .56)])
    yield compose("silk", .194, [(0, 415, .148, .76, -.26)],
                  [(0, 1600, 6360, .189, .54), (.037, 2700, 7400, .086, .42)])
    yield compose("bronze", .321, [(0, 146, .311, .77, .63), (.009, 393, .288, .63, .18),
                  (.028, 781, .231, .49, .04)], [(.011, 530, 4960, .124, .46)])
    yield compose("pop", .394, [(0, 123, .23, .82, 1.43), (.085, 326, .24, .52, .53)],
                  [(0, 530, 5300, .24, .46), (.132, 2610, 8200, .161, .31)])
    yield compose("crater", .654, [(0, 57, .627, 1.1, 2.1), (.076, 114, .393, .67, 1.71)],
                  [(0, 134, 1450, .54, .67), (.214, 710, 4280, .323, .21)])
    yield compose("cracker", .384, [(0, 196, .245, .76, .87)],
                  [(i*.057, 1240+i*97, 7090, .081, .67-i*.071) for i in range(5)])
    yield compose("shards", .456, [(i*.024, 876+i*107, .24, .61-i*.046, .71) for i in range(6)],
                  [(0, 520, 1930, .327, .71)])
    yield compose("coins", .425, [(0, 98, .285, .89, 1.42), (.072, 1319, .3, .47, .01),
                  (.109, 1976, .275, .33, .03)], [(0, 460, 3100, .276, .54)])


def check_score(key):
    samples = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(DEST/(key+".ogg")),
                                       "-f", "f32le", "-"])
    data = np.frombuffer(samples, "<f4").reshape(-1, 2)
    rms = np.mean(data**2)**.5
    edge = np.max(np.abs(data[0]-data[-1]))
    width = np.std(data[:, 0]-data[:, 1])/rms
    print(f"{key:14} {len(data)/SR:.2f}s rms={rms:.4f} seam={edge:.4f} width={width:.4f}")
    assert .07 < rms < .14 and np.max(np.abs(data)) < .9 and width > .08 and edge < .16


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    for site in SITES:
        if not args.verify:
            ambience(site)
        check_score("air_"+site)
        if site in SCORES:
            for rush in (False, True):
                if not args.verify:
                    score(site, rush)
                check_score(("rush_" if rush else "night_")+site)
    for path, pcm in contacts():
        path = path.with_name(path.name.replace("d_", "tone_", 1))
        if not args.verify:
            with wave.open(str(path), "wb") as out:
                out.setparams((1, 2, RATE, 0, "NONE", ""))
                out.writeframes(pcm.tobytes())
        with wave.open(str(path)) as src:
            got = np.frombuffer(src.readframes(src.getnframes()), "<i2")
            assert src.getnchannels() == 1 and src.getframerate() == RATE and np.max(abs(got.astype(int)-pcm)) <= 1
        print(path.stem, len(got), "samples")
