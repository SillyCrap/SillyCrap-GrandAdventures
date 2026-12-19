#!/usr/bin/env python3
"""Add an original cave bed, fade and early/late reflections to the Slug score.
Pass the dry 16.2 s WAV from ring_showdown.py. Export cave-scored WAV and
a preview-only room tone WAV for the video (do not bake room tone into Music).
"""
import sys,wave
import numpy as np
from scipy.signal import butter,sosfilt,fftconvolve
FS=44100
LENGTH=17.2
raw, score, preview=sys.argv[1:]
def filter_band(a, hz, btype):
    return sosfilt(butter(2,hz,btype=btype,fs=FS,output="sos"),a,axis=0)
def save(path,x):
    with wave.open(path,"wb") as w:
        w.setnchannels(2);w.setsampwidth(2);w.setframerate(FS)
        w.writeframes((np.clip(x,-1.,1.)*32767.).astype("<i2").tobytes())
with wave.open(raw,"rb") as w:
    assert (w.getframerate(),w.getnchannels(),w.getsampwidth())==(FS,2,2)
    src=np.frombuffer(w.readframes(w.getnframes()),"<i2").reshape(-1,2)/32768.
n=round(FS*LENGTH)
t=np.arange(n)/FS
def easing(a,b):
    r=np.clip((t-a)/(b-a),0.,1.)
    return r*r*(3-2*r)
dry=np.zeros((n,2))
dry[:len(src)]=src
# Start distant then open the top end and bring the band forward over 1.25 s.
e=easing(0,1.25)
dry=(filter_band(dry,1300,"lowpass")*(1-e[:,None]) + dry*e[:,None])*(.045+.955*e[:,None])
# Ring pickup and three small crystal sheds trail the one main hit.
for onset, frequency, gain, pan in [(10.02,1420,.047,.32),(11.73,980,.066,-.16),
                                    (12.03,1810,.044,-.44),(12.18,2260,.036,.51),
                                    (12.39,2670,.027,-.23),(12.56,3100,.020,.56)]:
    x=t-onset; u=np.maximum(0.,x)
    env=np.minimum(1.,u/.006)*np.exp(-u/(.087 if onset<11.8 else .038))*(x>=0)
    crystal=(np.sin(np.pi*2*frequency*u)+.28*np.sin(np.pi*2*frequency*1.416*u))*env*gain
    dry+=crystal[:,None]*np.array([.78-.32*pan,.78+.32*pan])
wet=np.zeros_like(dry)
for delay,gain,cutoff,lr in [
    (.071,.105,3180,-.52),(.139,.082,2650,.62),(.229,.057,2220,-.34),
    (.343,.045,1950,.49),(.487,.029,1650,-.18),
]:
    d=round(delay*FS)
    signal=filter_band(dry,cutoff,"lowpass")
    wet[d:,0]+=gain*(signal[:-d,1]*(.50-.27*lr)+signal[:-d,0]*.33)
    wet[d:,1]+=gain*(signal[:-d,0]*(.50+.27*lr)+signal[:-d,1]*.33)
rng=np.random.default_rng(209)
it=np.arange(round(1.55*FS))/FS
ir=rng.standard_normal((len(it),2))
ir=filter_band(ir,[360,2900],"bandpass")
ir*=((1-np.exp(-it/.10))*np.exp(-it/.37)*(1-np.clip((it-1.25)/.30,0,1)))[:,None]
mono=dry.mean(axis=1)
for ch in (0,1):
    impulse=ir[:,ch]/np.sqrt((ir[:,ch]**2).sum())
    wet[:,ch]+=.072*fftconvolve(mono,impulse,mode="full")[:n]
# More space after the flash/pose sting, without drowning the melody.
mix=(dry+wet*(.82+.42*easing(11.2,14.55)[:,None]))*(1-easing(16.84,17.20)[:,None])
mix*=min(1.,.779/max(np.abs(mix).max(),1e-6))
save(score,mix)
# Narrow streams and uneven drip echoes underneath the sequence; no new music.
bed=filter_band(rng.standard_normal((n,2)),[150,950],"bandpass")*.018
bed+= (np.sin(t*2*np.pi*49)*.0034 + np.sin(t*2*np.pi*67)*.0016)[:,None]
for onset in [0.26,.83,2.42,4.88,7.71,10.42,15.79,16.23]:
    for echo,gain in [(0.,1.),(.121,.43),(.256,.24),(.409,.13)]:
        x=t-onset-echo; p=np.maximum(x,0)
        ring=np.sin(2*np.pi*(1070*p-255*p*p))*.018+np.sin(2*np.pi*263*p)*.012
        bed+=((x>=0)*ring*np.exp(-p/.064)*np.minimum(p/.004,1)*gain)[:,None]*[.67,1.]
bed*= (.95-.47*e+.42*easing(15.35,16.9))[:,None]
preview_mix=mix+bed
preview_mix*=min(1.,.79/max(np.abs(preview_mix).max(),1e-6))
save(preview,preview_mix)
