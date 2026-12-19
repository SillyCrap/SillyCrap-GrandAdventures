#!/usr/bin/env python3
"""Render the original Golden Ring Slug cue with FluidSynth and GM samples.
Usage: python3 ring_showdown.py OUTPUT.wav [SOUNDFONT.sf2]
"""
import ctypes as c
import sys, wave
from collections import defaultdict
import numpy as np

RATE, DURATION = 44100, 16.2
COUNTDOWN, TRANSFORM_HIT, FLEX = 10.0, 11.75, 13.4
events = defaultdict(list)
def note(t, ch, n, v, d):
    events[round(t*RATE)].append((1,ch,n,v))
    events[round((t+d)*RATE)].append((0,ch,n,0))
def drums(t,n,v,d=.10): note(t,9,n,v,d)
def chord(t,ch,keys,v,d):
    for i,n in enumerate(keys):
        note(t+.011*i,ch,n,max(1,v-3*i),d)

# Six bars of quick guitar-and-drum build. A single ascending accent lands on
# each whole second; the beats underneath are felt rather than counted aloud.
roots=[42,38,45,40,47,37]                  # F# / D / A / E / B / C#
lead=[
  [(0,73,.31),(1,76,.16),(1.5,78,.40),(3,76,.30)],
  [(0,81,.55),(1.5,78,.18),(2,76,.33),(3,74,.31)],
  [(0,73,.27),(.75,76,.22),(1.5,81,.38),(2.75,83,.27),(3.5,85,.17)],
  [(0,83,.52),(1.5,80,.26),(2.5,76,.24),(3.25,80,.23)],
  [(0,78,.56),(1.5,81,.21),(2.25,86,.42),(3.5,83,.15)],
  [(0,85,.25),(.75,83,.16),(1.33,85,.28),(2.2,89,.25),(3.1,92,.33)],
]
for b,root in enumerate(roots):
    t=b*1.60
    for j,offset in enumerate([0,.4,.8,1.04,1.2]):
        v=(76,63,70,57,73)[j]+b*2
        d=(.28,.18,.15,.09,.24)[j]
        chord(t+offset,0,[root,root+7,root+12],v,d)
        chord(t+offset+.023,1,[root+12,root+19],v-6,d*.88)
    for j in range(8):
        note(t+j*.2,2,root-12+(7 if j in (3,7) else 0),82+(j%2==0)*8,.15)
        drums(t+j*.20,42 if j!=7 else 46,57+12*(j%2==0)+b)
    for x in [0,.6,.8,1.0]: drums(t+x,36,84+(x==0)*17)
    for x in [.4,1.2]: drums(t+x,38,96+b)
    if b in [0,2,4]: drums(t,49,80,.86)
    for o,n,d in lead[b]:
        note(t+o*.4,3,n,95+b*2,d)
        if b>=2: note(t+o*.4+.022,4,n-12,53+b*3,d*.89)
    if b>=4:
        for o,n in [(1.37,47),(1.46,45),(1.53,38)]: drums(t+o,n,70+b*2)
for tick,n in enumerate([78,80,81,83,85,86,88,90,92,95]):
    note(float(tick),6,n,49+tick*3,.075)

# Guitar stops for a short inhale. Strings and snare lift the falling ring.
chord(9.60,4,[61,65,71,76],69,2.12)
for j,n in enumerate([73,76,80,83,85,88,90,92,95,97,100,104]):
    note(10.03+j*.135,5,n,55+j*5,.22)
    drums(10.14+j*.139,38,28+j*5,.078)
for t,n in [(10.40,50),(10.92,47),(11.40,45),(11.61,43)]:
    drums(t,n,79,.13)

# White flash lands on F# major. Three punctuation hits resolve into the
# proud flex and a natural tail, rather than a loop into the cave ambience.
for t,root,mel,triad,length in [
 (TRANSFORM_HIT,42,90,[66,70,73],.61),
 (12.43,38,88,[62,66,69],.29),
 (12.79,40,92,[64,68,71],.35),
 (FLEX,42,97,[66,70,73],.85),
 (14.34,42,94,[66,70,73],.20),
 (14.62,42,90,[66,70,73],.83)
]:
    for ch,ns,vel in [(0,[root,root+7,root+12],98),(1,[root+12,root+19],89),
                      (4,triad,78),(7,[triad[0]+12,triad[1]+12,triad[2]+12],80)]:
        chord(t,ch,ns,vel,length)
    note(t,2,root-12,99,length)
    note(t,3,mel,108,length)
    note(t,5,mel+12,70,.23)
    if t<14.6: drums(t,36,112)
    if t in (TRANSFORM_HIT,FLEX): drums(t,49,108,1.00)
    if t in (12.43,12.79,14.62): drums(t,38,104,.10)
drums(14.62,57,99,1.17)

lib=c.CDLL("libfluidsynth.so.3")
def bind(name,args,ret=c.c_int):
    f=getattr(lib,name);f.argtypes=args;f.restype=ret;return f
P,I,S,D=c.c_void_p,c.c_int,c.c_char_p,c.c_double
settings=bind("new_fluid_settings",[],P)()
bind("fluid_settings_setnum",[P,S,D])(settings,b"synth.sample-rate",RATE)
bind("fluid_settings_setnum",[P,S,D])(settings,b"synth.gain",.26)
synth=bind("new_fluid_synth",[P],P)(settings)
sf=bind("fluid_synth_sfload",[P,S,I])(synth,(sys.argv[2] if len(sys.argv)>2 else "/usr/share/sounds/sf2/default-GM.sf2").encode(),1)
assert sf>=0
program=bind("fluid_synth_program_change",[P,I,I])
cc=bind("fluid_synth_cc",[P,I,I,I])
for ch,patch,pan,volume,reverb in [(0,30,24,88,31),(1,29,103,82,33),(2,34,64,104,5),
                                     (3,29,60,118,28),(4,48,52,82,43),(5,9,77,69,46),
                                     (6,14,85,66,33),(7,61,74,90,31),(9,0,64,101,19)]:
    if ch!=9: program(synth,ch,patch)
    cc(synth,ch,10,pan);cc(synth,ch,7,volume);cc(synth,ch,91,reverb)
out=np.zeros((round(RATE*DURATION),2),dtype=np.float32)
write=bind("fluid_synth_write_float",[P,I,P,I,I,P,I,I])
on=bind("fluid_synth_noteon",[P,I,I,I]);off=bind("fluid_synth_noteoff",[P,I,I])
k=0
for frame in sorted(set(events)|{len(out)}):
    end=min(frame,len(out))
    if end>k:
        p=c.c_void_p(out.ctypes.data+8*k)
        write(synth,end-k,p,0,2,p,1,2)
    k=end
    if k>=len(out): break
    for op,ch,n,v in sorted(events[frame]):
        if op: on(synth,ch,n,v)
        else: off(synth,ch,n)
# Finish the decay cleanly and leave headroom against the cave ambience.
tail=int(.28*RATE)
out[-tail:]*=np.linspace(1,0,tail)[:,None]
out*=10**(-2.1/20)/max(1e-8,float(np.max(np.abs(out))))
with wave.open(sys.argv[1],"wb") as w:
    w.setnchannels(2);w.setsampwidth(2);w.setframerate(RATE)
    w.writeframes((out*32767).astype("<i2").tobytes())
print("Cue",DURATION,"s. Ring at",COUNTDOWN,"white hit at",TRANSFORM_HIT,"flex at",FLEX)
