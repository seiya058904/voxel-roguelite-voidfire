"""Synthesize short mechanical layers and the solar gong. No external samples.

Uses the same NumPy environment as combat_sounds.py. Pass --verify to compare
the checked-in PCM without writing anything. Only the WAVs ship in the PCK.
"""
from pathlib import Path
import argparse
import wave

import numpy as np

RATE = 48000
DEST = Path(__file__).resolve().parents[1] / 'game' / 'audio'


def compose(name, duration, notes, strikes=()):
    """Notes are (delay, fundamental, tail, level, initial pitch excess).
    Strikes add a damped band of deterministic metallic contact noise.
    """
    t = np.arange(round(RATE * duration)) / RATE
    audio = np.zeros_like(t)
    for delay, hz, tail, level, bend in notes:
        s = np.maximum(0, t - delay)
        phase = 2*np.pi*hz*(s + bend * .018 * (-np.expm1(-s/.018)))
        body = np.sin(phase) + .18*np.sin(phase*2.016)*np.exp(-5*s)
        audio += level * body * np.minimum(s*700, 1) * np.exp(-4.9*s/tail)
    rng = np.random.default_rng(2107)
    for delay, low, high, tail, level in strikes:
        s = np.maximum(0, t - delay)
        f = np.fft.rfftfreq(t.size, 1/RATE)
        b = np.fft.rfft(rng.normal(size=t.size))
        fil = np.exp(-(low/(f + .01))**4 - (f/high)**4)
        noise = np.fft.irfft(b*fil, n=t.size)
        audio += level * noise/noise.std() * np.minimum(1500*s, 1) * np.exp(-5*s/tail)
    audio = np.tanh(audio)
    audio -= np.mean(audio)
    audio *= np.clip((t[-1]-t)*180, 0, 1) * np.clip(t*2000, 0, 1)
    pcm = np.rint(audio * (20500/np.max(abs(audio)))).astype('<i2')
    return DEST / ('d_' + name + '.wav'), pcm


def sounds():
    # Bolt and pump are two contacts separated by a short spring stroke.
    yield compose('ratchet', .107, [(0, 1120, .03, .66, .13), (.041, 475, .06, .63, .06)],
                  [(0, 2500, 7300, .028, .4), (.036, 1270, 5500, .05, .36)])
    yield compose('pump', .24, [(0, 127, .12, 1.16, 1.69), (.085, 720, .14, .59, .14)],
                  [(.032, 1250, 6200, .106, .28), (.091, 910, 3700, .086, .64)])
    yield compose('induction', .345, [(0, 196, .22, .91, 4), (.012, 1174, .31, .34, -.31),
                                       (.022, 1568, .24, .26, -.18)], [(0, 2200, 6700, .04, .32)])
    yield compose('focus', .127, [(0, 587, .116, .82, -.41), (0, 1174, .126, .31, -.24)])
    yield compose('drum', .297, [(0, 144, .25, .9, .61), (.052, 249, .19, .61, .3),
                                 (.056, 368, .16, .26, .22)], [(.048, 1590, 4800, .056, .32)])
    yield compose('ice', .46, [(0, 1568, .23, .67, 0), (.019, 2349, .44, .33, 0),
                               (.047, 3136, .31, .19, 0)], [(0, 3200, 7500, .08, .21)])
    yield compose('void', .57, [(0, 98, .44, .83, 2), (.08, 196, .46, .48, -.62),
                                (.11, 392, .34, .22, -.48)], [(.036, 340, 1500, .32, .09)])
    yield compose('exhaust', .315, [(0, 71, .31, .96, 2.38), (.036, 162, .26, .35, .21)],
                  [(.011, 530, 3650, .18, .49), (.063, 2350, 8250, .14, .19)])
    yield compose('blade', .37, [(0, 989, .22, .59, .81), (.022, 1471, .25, .49, .65),
                                 (.068, 1945, .29, .33, .37)], [(0, 1170, 7340, .19, .21)])
    yield compose('critical', .138, [(0, 1168, .117, .53, .14), (.003, 1949, .12, .31, .18)],
                  [(0, 2100, 6700, .098, .49)])
    yield compose('chime', .31, [(0, 784, .305, .64, .03), (.003, 1576, .14, .45, .03),
                                 (0, 2377, .21, .19, 0)], [(0, 1750, 5900, .046, .36)])
    # A soft fundamental with descending, slightly inharmonic partials.
    yield compose('corona', 1.01, [(0, 98, .66, 1.08, .92), (.044, 196, .97, .61, -.31),
                                   (.081, 293, .77, .38, -.22), (.121, 399, .81, .37, -.14)],
                  [(.006, 410, 2030, .36, .16)])
    yield compose('dawn', 1.59, [(0, 59, .79, 1, 2), (.057, 98, 1.05, .82, .72),
                                 (.118, 392, 1.41, .38, -.08), (.212, 587, 1.33, .29, -.06),
                                 (.298, 784, 1.24, .215, -.057), (.348, 1179, 1.13, .11, 0)],
                  [(.03, 540, 8200, .47, .18), (.31, 1100, 6700, .94, .042)])


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--verify', action='store_true')
    args = parser.parse_args()
    for path, expected in sounds():
        if args.verify:
            with wave.open(str(path)) as src:
                assert (src.getframerate(), src.getnchannels(), src.getsampwidth()) == (RATE, 1, 2)
                pcm = np.frombuffer(src.readframes(src.getnframes()), '<i2')
                # Different FFT implementations can round a half-step differently.
                assert pcm.shape == expected.shape and np.max(np.abs(pcm.astype(int)-expected)) <= 1, path.name
        else:
            with wave.open(str(path), 'wb') as out:
                out.setparams((1, 2, RATE, 0, 'NONE', ''))
                out.writeframes(expected.tobytes())
        print('verified' if args.verify else 'synthesized', path.name, len(expected), 'samples')
