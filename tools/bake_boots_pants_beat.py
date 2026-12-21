#!/usr/bin/env python3
"""Bake the original Boots & Pants loop. Python + NumPy + ffmpeg; no samples."""
from pathlib import Path
import subprocess
import numpy as np

RATE = 44100
BEAT = 60 / 112
BARS = 32
N = round(RATE * BEAT * 4 * BARS)
rng = np.random.default_rng(271)
out = np.zeros((N, 2))

def time(sec):
    return np.arange(round(RATE * sec)) / RATE

def lay(sample, beat, gain=1, pan=0):
    ix = (round(beat*BEAT*RATE) + np.arange(len(sample))) % N
    out[ix] += sample[:,None] * gain * np.sqrt([1-pan,1+pan])

def kick():
    t = time(.43)
    ramp = np.minimum(1, t * 680)
    sub = np.sin(2*np.pi*(45*t+2.7*(1-np.exp(-t*27)))) * np.exp(-8.5*t)
    knock = np.sin(2*np.pi*(90*t+1.16*(1-np.exp(-t*84)))) * np.exp(-26*t)
    # Sub on speakers, an audible chest hit even on a small phone.
    return ramp * (.92*sub + .40*knock) * np.minimum(1, 40*(.43-t))

def snap():
    t = time(.17)
    n = rng.uniform(-1,1,len(t))
    n = np.diff(n, prepend=n[0])*.48
    claps = sum(np.exp(-21e1*np.abs(t-offset)) for offset in [.009,.021,.035])
    return .33*(n*claps+.73*n*np.exp(-25*t))+.15*np.sin(2*np.pi*182*t)*np.exp(-50*t)

def hat(open_=False):
    t = time(.15 if open_ else .055)
    n = rng.uniform(-1,1,len(t))
    return .22*np.diff(n, prepend=n[0])*np.exp(-(24 if open_ else 105)*t)

def tom(f):
    t = time(.20)
    return .36*np.sin(2*np.pi*(f*t+1.1*(1-np.exp(-32*t))))*np.exp(-25*t)

def note(midi, beats, bass=False):
    f = 440*2**((midi-69)/12)
    t = time(beats * BEAT)
    end = t[-1]+1/RATE
    env = np.minimum(1,150*t)*np.minimum(1,36*(end-t))*np.exp(-(3 if bass else 12)*t)
    detune = .017 * np.sin(t*37)
    if bass:
        s = np.sin(2*np.pi*f*t)+.36*np.sin(4*np.pi*f*t)+.29*np.sin(6*np.pi*f*t)
        return np.tanh(1.30*s)*env*.41
    return (.68*np.sin(2*np.pi*f*t+detune)+.22*np.sin(4*np.pi*f*t)+.1*np.sin(8*np.pi*f*t))*env*.28

roots = [33,33,36,31,33,33,36,31]
for bar in range(BARS):
    at = bar*4
    root = roots[bar%len(roots)]
    break_ = 16 <= bar < 19
    lift = 8 <= bar < 16 or 20 <= bar < 30
    kicks = ([0,2] if bar<2 or break_ else [0,1,2,3])
    if bar in (7,15,23,31): kicks = [0,1,2]
    for b in kicks: lay(kick(),at+b,.96 if b in (0,2) else .80)
    for b in ([3] if break_ else [1,3]): lay(snap(),at+b,.72,-.04)
    for step in range(8):
        if break_ and step not in (3,7): continue
        if step%2 or lift:
            lay(hat(step in (3,7) and not break_), at+step*.5+(step%2)*.016,.41 if step%2 else .19, .34 if step%2 else -.27)
    if not break_:
        for b,p,l in [(.21,0,.44),(.73,0,.24),(1.23,0,.58),(2.20,0,.43),(2.73,0,.24),(3.24,7,.69)]:
            if bar==31 and b>=3: continue
            lay(note(root+p,l,True),at+b,.78)
    if lift or bar in (3,5,6,19,31):
        pattern = ([(.50,12),(1.75,19),(2.50,15),(3.50,22)] if bar%2==0 else [(.75,12),(2.25,19),(2.75,22)])
        for b,p in pattern:
            for n in [0,7]:
                s = note(root+12+p+n,.56)
                lay(s,at+b,.32 if n==0 else .14,-.38 if n==0 else .32)
                lay(s,at+b+.75,.12, .54 if n==0 else -.43)
    if bar in (7,15,19,23,31):
        for i,b in enumerate([2.75,3.0,3.25,3.50,3.75]):
            lay(tom(190-21*i),at+b,.42, -.44+.22*i)
            if i%2==0: lay(snap(),at+b,.39,.25)

out = np.tanh(out*1.17)
out *= .63/np.max(np.abs(out))
dst = Path(__file__).resolve().parents[1]/"assets/music/boots_and_pants.ogg"
subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-f","s16le","-ar",str(RATE),"-ac","2","-i","-","-c:a","libvorbis","-q:a","3",str(dst)],input=np.asarray(out*32767,dtype="<i2").tobytes(),check=True)
