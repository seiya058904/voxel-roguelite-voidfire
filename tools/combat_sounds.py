"""Shape short combat cues from the original dry Sound session. Python 3, NumPy.
Pass a local copy of the unprocessed 18 s WAV. The game needs only the baked WAVs.
"""
import argparse
from pathlib import Path
import wave
import numpy as np

RATE = 48000
OUT = Path(__file__).resolve().parents[1] / 'game' / 'audio'

def build(path):
    with wave.open(str(path), 'rb') as src:
        assert (src.getframerate(), src.getsampwidth(), src.getnchannels()) == (RATE, 2, 2)
        samples = np.frombuffer(src.readframes(src.getnframes()), dtype='<i2')
        source = samples.astype(np.float64).reshape(-1, 2).mean(axis=1) / 32768
    rng = np.random.default_rng(4187)
    def cue(name, length, start, playback, low, high, decay, grit=0.0, bend=0.0):
        n = int(RATE*length)
        t = np.arange(n) / RATE
        hit = np.interp((start+t*playback)*RATE, np.arange(len(source)), source)
        hit /= max(np.max(abs(hit)), 0.01)
        phase = 2*np.pi*(high*t + (low-high)*(1-np.exp(-decay*t))/decay)
        snap = np.sin(phase+bend*np.sin(phase*1.53)*np.exp(-8*t))
        envelope = np.exp(-3.7*t/length)
        attack = np.minimum(t*900, 1)
        snap = (snap + grit*rng.normal(size=n))*envelope
        mix = (hit*np.exp(-1.6*t/length)+snap*0.56)*attack
        mix *= np.minimum(1, (length-t)/min(0.09,length*0.4))**2
        mix -= np.mean(mix)
        voice = np.tanh(mix*1.24)
        voice *= np.minimum(1, t*2000)*np.minimum(1,(n-1-np.arange(n))/90)
        voice = (voice*26000/max(0.001, np.max(abs(voice)))).astype('<i2')
        with wave.open(str(OUT / (name+'.wav')), 'wb') as out:
            out.setparams((1,2,RATE,0,'NONE',''))
            out.writeframes(voice.tobytes())
    cue('scatter',.38,0.0,1.37,246,56,48,.19)
    cue('laser',.158,1.53,.86,830,392,31,.009,.16)
    cue('arc',.241,2.14,1.8,610,75,23,.23,3.6)
    cue('frost',.462,3.009,1.5,1820,987,11,.12,.52)
    cue('gravity',.585,7.79,.89,186,35,6,.01,.87)
    cue('mortar',.55,8.16,1.02,158,47,34,.034)
    cue('blade',.31,5.61,-2.4,182,710,12,.11,.6)
    cue('arrival',1.78,10.5,.78,152,42,2,.066,1.65)
    cue('phase',1.09,12.76,1.34,109,523,4,.09,.32)
    cue('edict',.47,13.08,1.38,328,64,12,.13,.87)
    cue('call',.81,15.0,.65,416,196,13,.012,.16)
    cue('warn',.139,15.015,1.54,690,1090,37,0.0,.07)

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('dry_wav', type=Path)
    build(parser.parse_args().dry_wav)