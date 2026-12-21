#!/usr/bin/env python3
"""Bake Boots & Pants from recorded instruments; see assets/music/BOOTS_PANTS_SOURCES.md."""
from pathlib import Path
import argparse
from functools import lru_cache
import subprocess
from scipy.signal import butter, sosfilt
from title.sampled_title_band import SessionBand

args = argparse.ArgumentParser(description=__doc__)
args.add_argument("sample_directory", type=Path, help="directory with drums.sf2 and bass.sf2")
samples = args.parse_args().sample_directory
import numpy as np

RATE = 44100
BEAT = 60 / 112
BARS = 32
N = round(RATE * BEAT * 4 * BARS)
band = SessionBand(samples, RATE, instruments=("bass", "drums"))
out = np.zeros((N, 2))

def lay(sample, beat, gain=1, pan=0):
    ix = (round(beat*BEAT*RATE) + np.arange(len(sample))) % N
    out[ix] += sample[:,None] * gain * np.sqrt([1-pan,1+pan])


def lowpass(sample, hz):
    return sosfilt(butter(2, hz, fs=RATE, output="sos"), sample)


@lru_cache(maxsize=96)
def kit(patch, midi, velocity):
    x = band.note(patch,midi,1,velocity)
    if patch == "drum":
        # Lift the real kick's low shell resonance, leave the beater audible.
        x = lowpass(x,2500)*.46+lowpass(x,110)*1.45
    elif patch == "snare":
        x = lowpass(x,2950)
    elif patch == "hat":
        x = lowpass(x,4100)
    elif patch == "tom":
        x = lowpass(x,2400)*.68+lowpass(x,155)*.34
    return x/max(.05,float(np.max(np.abs(x))))


@lru_cache(maxsize=80)
def bass_string(midi, beats):
    x = band.note("pick",midi,round(RATE*BEAT*beats),86)
    return lowpass(x,630)*.66+lowpass(x,130)*.52


roots = [33,33,36,31,33,33,36,31]
for bar in range(BARS):
    at = bar*4
    root = roots[bar%len(roots)]
    break_ = 16 <= bar < 19
    lift = 8 <= bar < 16 or 20 <= bar < 30
    kicks = ([0,2] if bar<2 or break_ else [0,1,2,3])
    if bar in (7,15,23,31): kicks = [0,1,2]
    for b in kicks: lay(kit("drum",38+(b%2),115 if b in (0,2) else 104),at+b,1.03 if b in (0,2) else .82)
    for b in ([3] if break_ else [1,3]): lay(kit("snare",48+(bar%2),92 if b==3 else 84),at+b+.012,.38 if b==3 else .30,-.06)
    for step in range(8):
        if break_ and step not in (3,7): continue
        if step%2 or lift:
            lay(kit("hat",48,79 if step in (3,7) else 70), at+step*.5+(step%2)*.022,.085 if step%2 else .045, .28 if step%2 else -.21)
    if not break_:
        notes = [(.19,0,.46),(1.20,0,.52),(2.19,0,.43),(2.73,0,.22),(3.22,0,.66)]
        if bar%4==3: notes[-1]=(3.22,5,.52)
        if bar%4==1: notes.insert(1,(.74,0,.21))
        for b,p,l in notes:
            if bar==31 and b>=3: continue
            lay(bass_string(root+p,l),at+b,.63 if lift else .54)
    if bar in (7,15,19,23,31):
        for i,b in enumerate([2.76,3.01,3.26,3.53,3.76]):
            lay(kit("tom",[62,58,55,50,50][i],91+i*3),at+b,.31+.07*i,-.27+.13*i)
        lay(kit("snare",49,70),at+3.63,.16,.11)
    elif lift and bar%2==1:
        lay(kit("tom",50,87),at+3.72,.23,.15)

out = np.tanh(out*.84)
out *= .63/np.max(np.abs(out))
dst = Path(__file__).resolve().parents[1]/"assets/music/boots_and_pants.ogg"
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","s16le","-ar",str(RATE),"-ac","2","-i","-","-c:a","libvorbis","-q:a","3",str(dst)],input=np.asarray(out*32767,dtype="<i2").tobytes(),check=True)
