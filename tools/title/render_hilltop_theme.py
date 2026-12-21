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
T = 60 / 132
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
    tail={"bow":.32,"horn":.19,"pipe":.18,"drum":.33,"brush":.42,
          "pick":.14,"snare":.18,"hat":.07,"tom":.22,"clack":.13}[patch]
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
    elif patch == "pick":
        # Short plucked bass with a body note and quick finger transient.
        phase = TAU*f*t
        x = sum(np.sin(phase*h+.24*h)*np.exp(-t*(3.2+.81*h))/h**.82 for h in range(1,8))
        x += .12*np.sin(TAU*92*t)*np.exp(-t/.035)
        x *= smooth(0,.006,t)*(1-smooth(seconds,end,t))
    elif patch in ("drum","tom"):
        low = 46 if patch=="drum" else 68+f*.34
        x = np.sin(TAU*(low*t+67*.023*(1-np.exp(-t/.023))))*np.exp(-t/(.114 if patch=="drum" else .083))
        x += .14*np.sin(TAU*(low*2.35)*t)*np.exp(-t/.064)
        knock = sosfilt(butter(2,(320,1700),btype="bandpass",fs=SR,output="sos"),RNG.normal(size=t.size))
        x=(x+.31*knock*np.exp(-t/.038))*smooth(0,.003,t)*(1-smooth(seconds+.14,end,t))
    elif patch == "snare":
        rag=sosfilt(butter(2,(900,7600),btype="bandpass",fs=SR,output="sos"),RNG.normal(size=t.size))
        skin=.43*np.sin(TAU*194*t)*np.exp(-t/.038)+.14*np.sin(TAU*323*t)*np.exp(-t/.021)
        x=(rag*.63*np.exp(-t/.087)+skin)*smooth(0,.002,t)*(1-smooth(seconds,end,t))
    elif patch in ("hat","clack"):
        freq=(5600,13000) if patch=="hat" else (800,4300)
        air=sosfilt(butter(2,freq,btype="bandpass",fs=SR,output="sos"),RNG.normal(size=t.size))
        x=air*.83*smooth(0,.004,t)*np.exp(-t/(.038 if patch=="hat" else .082))*(1-smooth(seconds,end,t))
        if patch=="clack":
            x+=.17*np.sin(TAU*f*t)*np.exp(-t/.062)*smooth(0,.004,t)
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
        add(bar,-.08+voice*.023,pitch,3.74,"bow",(.063,.054,.050,.043)[voice],(-.57,.49,-.37,.39)[voice])
    add(bar,-.07,base,3.82,"bow",.083,-.04)
    groove = [(0,base,.63,.255),(.76,base+12,.28,.145),(1.46,base+7,.41,.175),
              (2.08,base,.49,.23),(2.76,base+7,.34,.17),(3.46,HARMONY[(bar+1)%12][0]+(1 if bar%3==2 else 0),.33,.16)]
    for step,midi,length,gain in groove:
        add(bar,step,midi,length,"pick",gain,-.065)
    for step,pitch in [(0.49,chord[1]+12),(1.76,chord[2]+12),(2.51,chord[0]+12),(3.26,chord[3])]:
        add(bar,step,pitch,.40,"clack",.105,-.39 if step<2 else .39)
    for step,gain in [(0,.24),(1.77,.145),(2.53,.20)]:
        add(bar,step,38,.29,"drum",gain,-.10)
    add(bar,1.005,48,.17,"snare",.145,-.095)
    add(bar,2.985,48,.16,"snare",.174,.11)
    for i in range(8):
        add(bar,.5*i + (.025 if i%2 else 0),48,.052,"hat",.056 if i%2 else .072,.37 if i%2 else -.29)
    if bar in [3,7,11]:
        for step,pitch in [(3.0,62),(3.265,58),(3.50,55),(3.73,50)]:
            add(bar,step,pitch,.16,"tom",.14,(step-3.4)*.7)
        add(bar,3.07,48,.44,"brush",.062,.39)
    elif bar in [0,4,8]:
        add(bar,0,60,.48,"brush",.07,.31)
    for k,(beat,pitch,length,dynamic) in enumerate(MELODY[bar]):
        voice="pipe" if bar in [2,3,5,6] else "horn"
        add(bar,beat,pitch,length*.94,voice,(.205 if voice=="pipe" else .237)*dynamic,.09 if voice=="horn" else .29)
        if k==0 and bar in [4,8,10,11]:
            add(bar,beat+.026,pitch-12,length*.78,"horn",.068,-.34)
        if k in [1,3] and bar in [1,4,8,9]:
            add(bar,beat+.016,pitch+12,length*.60,"pipe",.061,-.34)
    if bar in [1,3,6,9,11]:
        # A three-note bassoon-ish answer under the sustained horn.
        for step,midi in [(2.57,chord[1]),(3.05,chord[2]),(3.43,chord[1]+12)]:
            add(bar,step,midi,.26,"pipe",.086,-.38)
MIX=np.tanh(MIX*.96)
MIX*=.72/np.max(np.abs(MIX))
wavfile.write(Path(sys.argv[1]), SR,np.round(MIX*32767).astype(np.int16))
