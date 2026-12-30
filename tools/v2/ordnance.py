"""Build second-edition gunshots from our dry in-game takes.

The committed mono clips stay unmodified and are inputs to this process.
Everything after the dry take is generated, including the tuned metal,
the air and the short spatial reflections. Use soundbank.py --verify.
"""
import wave

import numpy as np

from d_fx_sounds import DEST, RATE, compose


def layer(key, synthesis, dry, shift=0, speed=1., bass=42, treble=11500):
    """Line up the cut with the hammer fall and shape the band it owns."""
    path, pcm = synthesis
    assert path.stem == 'd_mk2_'+key
    with wave.open(str(DEST / (key+'.wav'))) as src:
        assert (src.getnchannels(), src.getsampwidth()) == (1, 2)
        source = np.frombuffer(src.readframes(src.getnframes()), '<i2') / 32768.
        sr = src.getframerate()
    t = np.arange(pcm.size) / RATE
    read = (t*speed + shift)*sr
    sample = np.interp(read, np.arange(source.size), source, left=0., right=0.)
    window = np.clip(t/.0018, 0., 1.)*np.clip((t[-1]-t)/.069, 0., 1.)**2
    # Zero-pad before filtering to avoid wrapping the initial transient.
    hz = np.fft.rfftfreq(2*pcm.size, 1/RATE)
    band = np.exp(-(bass/(hz+0.5))**4 - (hz/treble)**4)
    filtered = np.fft.irfft(np.fft.rfft(sample*window, 2*pcm.size)*band)[:pcm.size]
    wet = pcm.astype(float)/20500.
    signal = wet*(1.-.45*dry) + dry*filtered/np.max(abs(filtered))
    out = np.tanh(signal*1.41)
    out -= out.mean()
    out *= np.minimum(t*2100, 1.)*np.clip((t[-1]-t)/.016, 0., 1.)
    return path, np.rint(out*(20500/np.max(abs(out)))).astype('<i2')


def editions(sustain):
    # Rotary breech. Hot kick ahead of the late click in the old take. The
    # casing kisses the deflector 54 ms later, within a normal 120 ms period.
    lock = compose("mk2_round", .141, [
        (0, 157, .105, 1.12, 1.15), (.002, 362, .045, .56, .61),
        (.013, 121, .081, .52, .37), (.054, 917, .060, .28, .06),
        (.055, 1429, .054, .19, .4)],
        [(0, 840, 3973, .033, .61), (.012, 294, 817, .076, .43),
         (.052, 3115, 6917, .037, .29)])
    yield layer('round', lock, .477, shift=.028, treble=9300)

    # One magnetic release with travelling waves on the two rails.
    core = compose("mk2_rail", .664, [
        (.001, 116, .289, .986, 1.86), (.003, 229, .123, .54, 1.06),
        (.004, 972, .172, .37, .941), (.029, 412, .092, .332, 1.612),
        (.083, 667, .301, .41, -.214), (.119, 1002, .334, .23, -.317)],
        [(0, 1024, 6900, .046, .541), (.007, 160, 669, .242, .395),
         (.061, 2802, 5179, .077, .18)])
    coils = sustain(core, [(.048, 292.8, .263, .152, .043, .836, .016),
                           (.087, 439.8, .413, .077, .112, -.43, .005)],
                    [(.121, .354, 1870, 6921, .023)], .169)
    yield layer('rail', coils, .636, shift=.056, speed=1.079, treble=8800)

    # Launcher doors, first ignition and a shorter secondary roar, so the
    # impact can appear in front of the thinning exhaust.
    doors = compose("mk2_salvo", .537, [
        (0, 159, .187, .87, 1.07), (.012, 825, .049, .52, .381),
        (.027, 73.5, .336, .947, .963), (.048, 140, .133, .281, .39)],
        [(0, 1060, 4011, .082, .566), (.026, 118, 638, .281, .586),
         (.042, 603, 4264, .276, .372)])
    jet = sustain(doors, [(.026, 225, .216, .091, .053, -.38, .016)],
                  [(.048, .264, 495, 2116, .108), (.074, .359, 2619, 5281, .041)], .096)
    yield layer('salvo', jet, .49, shift=.017, speed=1.145, bass=74, treble=6780)

    # Primary barrel and four lighter tongues, then the five stops of a fan.
    quills = [(i*.0041, 109+i*26, .106, .794-i*.103, 1.23) for i in range(5)]
    quills += [(.039+i*.0126, hz, .15, .286, .076)
               for i, hz in enumerate((659, 880, 985, 1174, 1319))]
    clutch = compose("mk2_scatter", .352, quills, [
        (0, 786, 4305, .097, .468), (.013, 178, 1037, .207, .493),
        (.065, 4036, 7503, .103, .148)])
    yield layer('scatter', sustain(clutch, [], [(.026, .142, 1604, 4193, .051)], .238),
                .66, shift=.01, bass=71)

    # Tiny ceramic chink into an almost continuous laser tone.
    jewel = compose("mk2_laser", .179, [
        (0, 647, .097, .82, .514), (.001, 1981, .066, .56, .064),
        (.006, 2651, .093, .21, .005), (.014, 328, .096, .412, .35)],
        [(0, 2440, 6186, .027, .211)])
    ray = sustain(jewel, [(.015, 545, .148, .172, .024, .306, .002),
                          (.011, 1089, .139, .082, .063, -.124, .02)])
    yield layer('laser', ray, .459, speed=1.067, treble=6702)

    # Thunder drum. The membrane rings inharmonically while two arcs crackle.
    hide = compose("mk2_arc", .448, [
        (0, 122, .398, .961, .726), (.002, 194, .226, .631, .391),
        (.012, 301, .266, .439, .048), (.026, 417, .178, .251, .018),
        (.045, 610, .147, .283, 1.102), (.086, 494, .117, .174, 1.294)],
        [(0, 391, 1430, .044, .412), (.023, 2749, 7698, .041, .351),
         (.052, 1531, 5673, .057, .31), (.087, 2449, 5325, .084, .187)])
    yield layer('arc', sustain(hide, [(.013, 122, .204, .102, .041, .167, .006)],
                               echo=.204), .596, treble=8140)

    # Biting ice with a descending cluster of six chips.
    chips = [(.037+i*.024, hz, .325-i*.019, .231-i*.011, .013)
             for i, hz in enumerate((2489, 1760, 1479, 1236, 1109, 880))]
    iris = compose("mk2_frost", .506, [(0, 247, .196, .93, .84), (.014, 375, .198, .548, .766)]+chips,
                   [(0, 3874, 11340, .044, .432), (.008, 340, 2117, .124, .356),
                    (.107, 2643, 7480, .183, .218)])
    yield layer('frost', sustain(iris, [(.085, 658, .324, .08, .082, .058, .004)],
                                 [(.045, .346, 2570, 7501, .053)], .21),
                .423, speed=.902, treble=6236)

    # Mechanism cycling in three orbits. The dry take fades into the well.
    dial = compose("mk2_gravity", .738, [
        (0, 197, .285, .988, .335), (.012, 97.8, .267, .77, 1.27),
        (.019, 782, .211, .374, -.568), (.075, 146.8, .339, .634, .326),
        (.159, 880, .35, .346, -.366), (.255, 1173, .479, .245, -.429)],
        [(0, 791, 3400, .058, .319), (.037, 276, 1362, .263, .216)])
    singularity = sustain(dial, [(.028, 73.41, .439, .206, .068, 1.48, .018),
                                 (.141, 219.5, .491, .108, .098, -.36, .012),
                                 (.247, 440.3, .474, .062, .158, -.261, .002)],
                          [(.078, .518, 781, 4319, .034)], .23)
    yield layer('gravity', singularity, .548, speed=1.03, bass=52)

    # Furnace hammer, huge bass bloom and delayed spring vent.
    kiln = compose("mk2_mortar", .613, [
        (0, 84, .482, .875, 1.27), (.004, 158, .274, .819, .41),
        (.011, 335, .127, .436, 1.08), (.047, 63.5, .431, .903, .616),
        (.082, 517, .171, .242, .17), (.138, 1049, .231, .226, .011)],
        [(0, 812, 3638, .061, .581), (.032, 116, 1487, .281, .499),
         (.091, 2638, 6207, .16, .22)])
    yield layer('mortar', sustain(kiln, [], [(.05, .28, 2186, 5528, .114),
                (.082, .369, 103, 524, .052)], .116), .732, shift=.042, treble=6547)

    # The ratcheting catcher clears just ahead of a Doppler-like blade sweep.
    hub = compose("mk2_blade", .425, [
        (0, 197, .14, .875, 1.38), (.007, 467, .123, .362, .832),
        (.018, 985, .149, .414, .428), (.042, 1327, .131, .359, .527),
        (.062, 1766, .166, .312, .246)],
        [(0, 1132, 5476, .077, .49), (.051, 2009, 6132, .128, .35)])
    swing = sustain(hub, [(.041, 781, .289, .105, .084, -.607, .041),
                          (.057, 1647, .231, .071, .07, -.566, .018)],
                    [(.038, .233, 1207, 4980, .092), (.096, .27, 360, 2490, .033)], .12)
    yield layer('blade', swing, .634, speed=1.03)
