#!/usr/bin/env python3
"""Render Beyond the Ridgeline, the original hilltop theme, to an input WAV.

Run with NumPy + SciPy: python3 tools/title/render_hilltop_theme.py theme.wav
The last room tails wrap into the first measure; don't trim or fade the mix.
"""
from pathlib import Path
import sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
T = 60 / 96
BARS = 12
N = round(SR*T*4*BARS)
TAU = 2*np.pi
RNG = np.random.default_rng(7826531)
MIX = np.zeros((N,2))

# Strings and bass anchors. D minor opens into bright suspended neighbor
# chords; the last dominant resolves to the first title-bar downbeat.
HARMONY = [
    (38,(50,57,64,65)),(34,(50,53,57,62)),
    (41,(53,57,60,67)),(40,(52,55,60,67)),
    (43,(55,58,62,69)),(34,(50,53,57,60)),
    (33,(50,57,62,65)),(33,(49,55,57,64)),
    (38,(50,57,64,65)),(34,(50,53,57,62)),
    (43,(55,58,62,69)),(33,(49,55,57,64)),
]
# (beat, pitch, length, dynamic)
MELODY = [
    [(.20,62,1.14,.81),(1.55,65,.89,.75),(2.56,69,1.28,.90)],
    [(0.,72,1.51,.93),(1.55,69,.67,.79),(2.35,67,.70,.73),(3.03,65,.88,.76)],
    [(.14,64,.72,.69),(.92,65,.72,.75),(1.80,69,1.81,.94)],
    [(.05,67,1.45,.81),(1.60,64,.74,.69),(2.43,62,1.17,.72)],
    [(.10,67,.91,.84),(1.15,70,.67,.83),(1.94,74,1.81,1.)],
    [(.04,72,1.18,.86),(1.42,69,.69,.77),(2.32,65,1.35,.78)],
    [(.09,69,.92,.86),(1.12,65,.95,.77),(2.37,64,.66,.67),(3.20,62,.7,.72)],
    [(.00,61,1.17,.78),(1.30,64,1.03,.78),(2.55,67,.58,.82),(3.21,69,.61,.9)],
    [(.02,74,1.62,1.),(1.70,77,.66,.97),(2.52,76,.70,.95),(3.33,74,.57,.89)],
    [(.06,72,1.10,.88),(1.34,69,.68,.78),(2.13,65,1.72,.78)],
    [(.07,67,1.00,.83),(1.17,70,.81,.85),(2.14,69,.64,.76),(2.92,67,.96,.80)],
    [(.15,64,.91,.80),(1.19,67,1.19,.87),(2.52,61,.88,.74),(3.58,57,.37,.55)],
]
def smooth(a,b,x):
    q=np.clip((x-a)/(b-a),0,1)
    return q*q*(3-2*q)

def synth(patch,f,seconds):
    tail={"bow":.41,"horn":.23,"pipe":.22,"drum":.52,"brush":.72}[patch]
    end=seconds+tail
    t=np.arange(round(end*SR))/SR
    if patch=="bow":
        env=smooth(0,.16,t)*(1-smooth(seconds,end,t))
        amp=(.9+.1*np.sin(TAU*(2.1+(f%8)*.09)*t+f*.03))
        x=np.zeros_like(t)
        for shift,offset in [(0.,.0),(.0023,.39),(-.0019,.83)]:
            phase=TAU*f*(1+shift)*t+offset+.042*np.sin(TAU*5.2*t+offset)
            for j in range(1,8):
                x+=np.sin(j*phase)*np.exp(-j*.19)*(.6/j if j%2==0 else .95/j)/3
        x*=env*amp
    elif patch=="horn":
        env=smooth(0,.075,t)*(1-smooth(seconds,end,t))
        vibrato=.090*np.sin(TAU*4.8*t)*smooth(.11,.42,t)
        phase=TAU*f*t+vibrato
        brightness=smooth(0,.22,t)
        x=np.sin(phase)*.79+np.sin(2*phase-.28)*(.19+brightness*.09)+np.sin(3*phase+.54)*(.16+brightness*.045)+.069*np.sin(4*phase)
        x*=env*(.83+.17*np.sin(np.pi*np.clip(t/seconds,0,1)))
    elif patch=="pipe":
        env=smooth(0,.08,t)*(1-smooth(seconds,end,t))
        phase=TAU*f*t+.105*np.sin(TAU*5.22*t)*smooth(.13,.39,t)
        air=sosfilt(butter(2,(2600,5400),btype="bandpass",fs=SR,output="sos"),RNG.normal(size=t.size))
        x=(.79*np.sin(phase)+.12*np.sin(2*phase)+.049*np.sin(3*phase)+.07*air)*env
    elif patch=="drum":
        start=smooth(0,.006,t)
        sweep=48*t+64*.026*(1-np.exp(-t/.026))
        skin=np.sin(TAU*sweep)*np.exp(-t/.14)+.19*np.sin(TAU*111*t)*np.exp(-t/.066)
        breath=sosfilt(butter(2,615,btype="lowpass",fs=SR,output="sos"),RNG.normal(size=t.size))
        x=(skin+.21*breath*np.exp(-t/.054))*start*(1-smooth(seconds+.18,end,t))
    else:
        air=sosfilt(butter(2,(1800,5600),btype="bandpass",fs=SR,output="sos"),RNG.normal(size=t.size))
        x=air*smooth(0,.075,t)*np.exp(-t/.22)*(1-smooth(seconds,end,t))
    return x

def add(bar,beat,pitch,length,patch,level,pan):
    f=440*2**((pitch-69)/12)
    seconds=length*T
    t=round((bar*4+beat)*T*SR)
    sample=synth(patch,f,seconds)
    ids=(t+np.arange(sample.size))%N
    gains=np.sqrt(np.array([1-pan,1+pan])*.5)*level
    MIX[ids]+=sample[:,None]*gains
    for time,atten in [(0.041,.11),(.074,.090),(.118,.074),(.205,.054),(.294,.035),(.449,.021),(.666,.012)]:
        MIX[(ids+round(time*SR))%N]+=sample[:,None]*(gains[::-1]*atten)

for bar,(base,chord) in enumerate(HARMONY):
    for voice,pitch in enumerate(chord):
        add(bar,-.11+voice*.027,pitch,3.84,"bow",(.11,.10,.091,.083)[voice],(-.57,.49,-.37,.39)[voice])
    add(bar,-.07,base,3.82,"bow",.22,-.04)
    for step in [0,1.5,2.5,3.5]:
        add(bar,step,base+12 if step in [1.5,3.5] else chord[1],.45,"bow",.107 + (.018 if bar>=8 else .0),-.24 if step<2 else .27)
    add(bar,0,38,.54,"drum",.17 if bar<8 else .22,-.21)
    if bar in [2,3,5,7,8,9,10,11]:
        add(bar,2.48,42,.48,"drum",.10,.22)
    if bar in [3,7,11]:
        add(bar,3.1,50,.74,"brush",.11,.37)
        add(bar,3.67,43,.26,"drum",.094,.18)
    for k,(beat,pitch,length,dynamic) in enumerate(MELODY[bar]):
        voice="pipe" if bar in [2,3,5,6] else "horn"
        add(bar,beat,pitch,length,voice,(.28 if voice=="pipe" else .31)*dynamic,.09 if voice=="horn" else .29)
        if k==0 and bar in [4,8,10,11]:
            add(bar,beat+.038,pitch-12,length*.83,"horn",.065,-.34)
        if k in [1,3] and bar in [1,4,8,9]:
            add(bar,beat+.025,pitch+12,length*.72,"pipe",.056,-.34)
MIX=np.tanh(MIX*.96)
MIX*=.71/np.max(np.abs(MIX))
wavfile.write(Path(sys.argv[1]), SR,np.round(MIX*32767).astype(np.int16))
