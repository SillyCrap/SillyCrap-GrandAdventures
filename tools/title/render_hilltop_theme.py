#!/usr/bin/env python3
"""Render Beyond the Ridgeline, the original hilltop theme, to an input WAV.

Run with NumPy, SciPy and FluidSynth:
python3 tools/title/render_hilltop_theme.py theme.wav /path/to/banks
See assets/music/RIDGELINE_SOURCES.md for the sample banks.
The last room tails wrap into the first measure; don't trim or fade the mix.
"""
from pathlib import Path
import sys
import numpy as np
from scipy.io import wavfile
from sampled_title_band import SessionBand

SR = 44100
T = 60 / 160
BARS = 12
N = round(SR*T*4*BARS)
BAND = SessionBand(sys.argv[2], SR)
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
    [(0,62,.46,.97),(.53,65,.35,.79),(1.04,69,.67,.96),(1.78,72,.32,.87),(2.27,69,.45,.88),(2.79,65,.42,.78),(3.47,67,.40,.84)],
    [(0,69,.67,.96),(.78,65,.37,.89),(1.34,62,.51,.82),(2,65,.31,.85),(2.48,69,.38,.93),(3.04,74,.81,.99)],
    [(0,72,.43,.90),(.56,69,.34,.82),(1.03,67,.66,.89),(1.79,65,.36,.75),(2.33,69,.40,.89),(2.88,72,.40,.94),(3.5,77,.42,.98)],
    [(0,76,.44,.89),(.60,72,.33,.82),(1.18,67,.61,.85),(2.24,64,.46,.89),(2.79,67,.38,.78),(3.48,69,.41,.9)],
    [(0,67,.44,.98),(.57,70,.33,.82),(1.03,74,.64,1.),(1.78,77,.46,.96),(2.50,74,.41,.94),(3.01,72,.43,.82),(3.60,70,.33,.79)],
    [(0,69,.55,.93),(.66,72,.32,.89),(1.23,77,.58,.97),(2.09,74,.40,.93),(2.68,72,.38,.83),(3.30,69,.54,.90)],
    [(0,74,.53,.99),(.67,69,.32,.91),(1.15,65,.66,.88),(2,60,.39,.80),(2.49,62,.42,.86),(3.09,65,.74,.91)],
    [(0,64,.47,.87),(.58,67,.36,.91),(1.04,69,.61,.94),(1.82,73,.36,.99),(2.48,76,.51,1.),(3.26,73,.27,.90),(3.66,69,.29,.85)],
    [(0,74,.42,1.),(.53,77,.34,.89),(1.04,81,.65,.99),(1.80,84,.32,.84),(2.30,81,.40,.86),(2.80,77,.39,.88),(3.51,79,.35,.85)],
    [(0,81,.61,.98),(.78,77,.37,.84),(1.31,74,.53,.86),(2.0,72,.37,.81),(2.56,74,.36,.92),(3.18,77,.63,.95)],
    [(0,79,.48,.98),(.58,77,.40,.96),(1.08,74,.63,.89),(1.83,70,.37,.91),(2.36,72,.40,.86),(2.88,74,.40,.96),(3.51,77,.40,.94)],
    [(0,76,.43,.95),(.56,73,.34,.86),(1.09,69,.59,.88),(1.83,67,.35,.79),(2.35,64,.47,.82),(2.96,61,.43,.88),(3.53,57,.36,.72)],
]
def add(bar,beat,pitch,length,patch,level,pan):
    seconds=length*T
    t=round((bar*4+beat)*T*SR)
    velocity = int(np.clip(round((75+level*175)/4)*4, 76, 124))
    sample = BAND.note(patch, pitch, round(seconds*SR), velocity)
    ids=(t+np.arange(sample.size))%N
    gains=np.sqrt(np.array([1-pan,1+pan])*.5)*level
    MIX[ids]+=sample[:,None]*gains
    # Keep guitar pick attacks dry; use only a faint short room around the kit.
    room = [(0.026,.08),(.043,.05),(.069,.04)] if patch in {"drum","tom","snare","crash","ghost"} else [(0.035,.07),(.064,.045),(.11,.03)]
    for time,atten in room:
        MIX[(ids+round(time*SR))%N]+=sample[:,None]*(gains[::-1]*atten)

for bar,(base,chord) in enumerate(HARMONY):
    groove = [(0,base,.37,.30),(.53,base+12,.29,.17),(1.02,base+7,.34,.21),
              (1.53,base+12,.30,.16),(2.03,base,.38,.27),(2.56,base+7,.27,.18),
              (3.03,base+12,.26,.17),(3.58,HARMONY[(bar+1)%12][0]+(1 if bar%3==2 else 0),.28,.22)]
    for step,midi,length,gain in groove:
        add(bar,step,midi,length,"pick",gain,-.065)
    # Short guitar chops, with single-note pickup runs in the answering bars.
    for step,gain in [(0,.097),(.52,.091),(1.56,.086),(2.02,.107),(2.77,.095),(3.06,.101)]:
        add(bar,step,base+12,.19,"electric",gain,-.34)
        add(bar,step+.012,base+19,.16,"electric",gain*.77,.39)
    if bar in (1,3,5,7,9,11):
        tail_pickups=[
            (2.06, chord[1]+12, .23), (2.49, chord[2]+12, .24),
            (2.82, chord[3], .18), (3.27, chord[2]+12, .25),
            (3.71, HARMONY[(bar+1)%BARS][1][0]+12, .25),
        ]
        for step,pitch,length in tail_pickups:
            add(bar,step,pitch,length,"electric",.147,-.27)
    elif bar in (0,4,8):
        for step,pitch,length,_ in MELODY[bar][:3]:
            add(bar,step+.012,pitch-12,length*.74,"electric",.105,-.36)
    # Hard backbeat, stick accents and fills. Small repeatable variations keep
    # the kit out of quantized unison without dragging the 160 BPM pulse.
    kicks=[(0,.35),(.77,.213),(1.52,.195),(2.025,.31),(2.71,.249)]
    if bar in (1,5,8,10): kicks += [(3.47,.207),(3.76,.245)]
    if bar in (3,7,11): kicks += [(3.66,.246)]
    for n,(step,gain) in enumerate(kicks):
        add(bar,step,38+(bar+n)%2,.24,"drum",gain,-.035)
    add(bar,1.014+(bar%3)*.005,48+(bar%2),.14,"snare",(.284,.314,.301)[bar%3],-.06)
    add(bar,3.012-(bar%3)*.006,49-(bar%2),.14,"snare",(.311,.339,.293)[bar%3],.04)
    for beat in ([1.76,2.52] if bar%2 else [2.76]):
        add(bar,beat,48,.14,"ghost",.069,.008)
    for i in range(8):
        if i>5 and bar in (3,7,11):
            continue
        add(bar,.5*i + (.014 if i%2 else -.006 if i else 0),48,.045,
            "hat",([.045,.038,.052,.035,.048,.048,.055,.041][i]),.31)
    if bar in (3,7,11):
        for step,pitch,gain in [(2.79,62,.149),(3.14,58,.217),(3.40,55,.221),(3.67,50,.270)]:
            add(bar,step,pitch,.16,"tom",gain,(step-3.22)*.64)
        add(bar,3.83,49,.14,"snare",.132,.02)
    if bar in (0,4,8,10):
        add(bar,.024,60,.48,"crash",(.123 if bar==8 else .104),.28 if bar%4==0 else -.27)
    for k,(beat,pitch,length,dynamic) in enumerate(MELODY[bar]):
        add(bar,beat,pitch,length*.96,"electric",.198*dynamic,.075)
        if k==0 and bar in [4,8,10,11]:
            add(bar,beat+.026,pitch-12,length*.78,"electric",.052,-.34)
MIX=np.tanh(MIX*.96)
MIX*=.67/np.max(np.abs(MIX))
wavfile.write(Path(sys.argv[1]), SR,np.round(MIX*32767).astype(np.int16))
