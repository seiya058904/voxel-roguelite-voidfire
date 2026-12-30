"""Original synthesized Voidfire cues. Mono 48 kHz, signed PCM16, no samples."""
from __future__ import annotations

import argparse
import sys
import wave
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from d_fx_sounds import DEST, RATE, compose


def mechanisms():
    # Twin has a separate sound for every trigger of the two alternating pistons.
    yield compose('twin', .145, [(0, 136, .134, .98, 1.28), (.004, 364, .069, .44, 1.6),
                                 (.038, 1093, .043, .41, -.09)],
                  [(0, 900, 3700, .067, .62), (.036, 2700, 6700, .044, .32)])
    yield compose('bow', .46, [(0, 442, .31, .56, .49), (.004, 884, .38, .27, .24),
                               (.003, 1321, .115, .3, .35), (.031, 221, .453, .79, .68)],
                  [(0, 2500, 8400, .064, .32), (.028, 425, 1630, .19, .28)])
    yield compose('bank', .273, [(0, 253, .14, .85, 1.66), (.017, 783, .21, .5, -.13),
                                 (.02, 1941, .189, .36, -.18)],
                  [(0, 1980, 4400, .031, .64), (.026, 1000, 2100, .156, .23)])
    yield compose('ping', .213, [(0, 784, .201, .56, .021), (.002, 1970, .16, .29, .015),
                                 (.004, 2783, .123, .17, -.006)], [(0, 1300, 7900, .024, .31)])
    # Contact, piston, damped plate and gravel have deliberately staggered onsets.
    yield compose('ram', .49, [(0, 146, .168, .71, 1.12), (.039, 64, .45, 1.05, 1.83),
                               (.042, 103, .375, .82, .77), (.051, 487, .46, .32, .062),
                               (.077, 811, .31, .14, .034)],
                  [(0, 1205, 6200, .087, .64), (.037, 151, 1150, .263, .92), (.083, 2300, 5190, .149, .25)])
    yield compose('fuse', .525, [(0, 266, .11, .86, 1.69), (.006, 534, .183, .51, .19),
                                 (.315, 655, .075, .27, .32), (.41, 983, .068, .2, .46)],
                  [(0, 458, 2250, .12, .56), (.033, 4320, 9730, .62, .3),
                   (.15, 2500, 6170, .057, .25), (.32, 2600, 7450, .047, .34),
                   (.411, 2734, 8200, .045, .27)])
    yield compose('cluster', .37, [(0, 97, .22, .91, 2.41), (.009, 205, .26, .57, .6),
                                   (.087, 460, .225, .37, -.54)],
                  [(0, 373, 2270, .17, .67), (.069, 1491, 3999, .181, .38)])
    yield compose('spall', .17, [(0, 1330, .114, .42, .38), (.012, 1981, .151, .27, .21)],
                  [(0, 2466, 9340, .096, .68), (.036, 1390, 5700, .103, .43)])
    links = [(.05+k*.037, 610+k*33, .088, .36-k*.018, -.087) for k in range(8)]
    yield compose('hook', .44, [(0, 184, .199, .96, 1.07), (.018, 468, .243, .47, .46)] + links,
                  [(0, 940, 4500, .092, .6)] + [(d, 2450, 7500, .051, a*.84) for d, _, _, a, _ in links])
    yield compose('shear', .148, [(0, 263, .113, 1.07, 1.38), (.014, 812, .123, .42, .58)],
                  [(0, 487, 3250, .125, .62), (.029, 1842, 5814, .11, .31)])
    yield compose('cut', .314, [(0, 1154, .19, .38, .16), (.017, 1959, .297, .22, .085),
                                (.008, 344, .158, .59, .746)], [(0, 921, 7771, .175, .48)])


def elements():
    yield compose('dragon', .467, [(0, 87, .44, .72, 1.68), (.028, 148, .482, .31, -.24)],
                  [(0, 151, 1640, .451, .59), (.052, 147, 1183, .49, .41),
                   (.119, 2470, 5577, .242, .148), (.184, 330, 2830, .307, .23)])
    yield compose('steam', .336, [(.005, 472, .187, .41, .71)],
                  [(0, 1409, 7540, .36, .56), (.042, 2430, 8900, .242, .34)])
    yield compose('prism', .291, [(0, 623, .228, .47, -.37), (.01, 784, .253, .51, -.22),
                                  (.018, 932, .192, .33, -.17), (.028, 1245, .21, .27, -.06)],
                  [(0, 2108, 5730, .11, .31)])
    yield compose('thunder', .249, [(0, 207, .238, .51, -.82), (.028, 478, .223, .31, -.61),
                                    (.04, 627, .139, .39, -.24), (.08, 932, .12, .49, -.16)],
                  [(0, 2670, 7572, .175, .23)])
    yield compose('bolt', .527, [(0, 83, .43, .84, 3.57), (.025, 129, .473, .48, 1.36)],
                  [(0, 2286, 7834, .071, .85), (.018, 876, 4352, .186, .63),
                   (.027, 190, 1277, .392, .57), (.123, 118, 696, .41, .31)])
    yield compose('spire', .501, [(.029*i, 884+i*216, .247, .54-i*.052, .16) for i in range(6)],
                  [(.043*i, 1387, 8490, .148, .41) for i in range(5)])
    yield compose('gong', .94, [(0, 111, .71, .91, .15), (.005, 221, .86, .49, .06),
                                (.008, 338, .877, .469, .21), (.011, 459, .781, .34, .12),
                                (.018, 684, .691, .243, .71), (.027, 937, .83, .173, -.25)],
                  [(0, 404, 3070, .115, .43)])
    yield compose('dew', .478, [(0, 327, .163, .76, -.71), (.032, 478, .193, .57, -.83),
                                (.081, 168, .254, .417, -.89), (.133, 246, .201, .51, -.8),
                                (.214, 625, .176, .34, -.747)],
                  [(.041, 257, 2300, .322, .218), (.079, 1482, 4200, .183, .231)])
    yield compose('solar', .719, [(0, 110, .43, .87, 1.32), (.032, 327, .473, .52, -.63),
                                  (.094, 440, .479, .361, -.39), (.29, 654, .418, .242, -.38)],
                  [(.064, 703, 2837, .328, .264), (.239, 1189, 4640, .33, .173)])
    yield compose('sunset', .362, [(0, 83, .313, .89, 2.16), (.012, 167, .345, .62, 1.3),
                                   (.024, 329, .284, .422, 1.13)], [(0, 277, 4042, .174, .412)])
    yield compose('aegis', .399, [(0, 245, .234, .71, -.48), (.013, 494, .367, .37, -.28),
                                  (.032, 739, .321, .53, -.63), (.062, 988, .292, .257, -.24)],
                  [(0, 1633, 5774, .132, .272)])
    yield compose('parry', .37, [(0, 787, .158, .52, .22), (.006, 1479, .19, .31, .09),
                                 (.023, 1175, .31, .48, -.18), (.061, 1568, .301, .37, -.09)],
                  [(0, 2547, 8365, .074, .49)])


def render(bank, verify: bool) -> None:
    seen = set()
    for cue, expected in bank:
        # d_fx_sounds composes rank layers. New primary cues have their own names.
        path = DEST / cue.name.removeprefix('d_')
        if path in seen:
            raise ValueError(path)
        seen.add(path)
        if verify:
            with wave.open(str(path)) as src:
                assert (src.getframerate(), src.getnchannels(), src.getsampwidth()) == (RATE, 1, 2)
                pcm = np.frombuffer(src.readframes(src.getnframes()), '<i2')
                assert pcm.shape == expected.shape and np.max(np.abs(pcm.astype(int)-expected)) <= 1, path.name
        else:
            with wave.open(str(path), 'wb') as out:
                out.setparams((1, 2, RATE, 0, 'NONE', ''))
                out.writeframes(expected.tobytes())
        assert expected[0] == expected[-1] == 0
        assert np.abs(expected.astype(int)).max() <= 20500
        print('checked' if verify else 'synthesized', path.name, len(expected))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--verify', action='store_true')
    args = parser.parse_args()
    render(mechanisms(), args.verify)
    render(elements(), args.verify)
