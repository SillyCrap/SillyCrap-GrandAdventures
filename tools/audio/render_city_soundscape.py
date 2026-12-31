#!/usr/bin/env python3
"""Deterministic original city cue + market Foley edit from credited game assets.
Usage: python3 render_city_soundscape.py PROJECT_ROOT OUTPUT_ROOT
"""
import sys, subprocess, pathlib
import numpy as np
from scipy.signal import butter, sosfilt
src, out = map(pathlib.Path, sys.argv[1:3])
rng=np.random.default_rng(102318)
SR=32000
def filt(x,lo,hi):
    return sosfilt(butter(2,[lo,hi],fs=SR,btype='bandpass',output='sos'),x)
def read(rel):
    b=subprocess.check_output(['ffmpeg','-v','error','-i',str(src/rel),'-f','f32le','-ac','1','-ar',str(SR),'-'])
    return np.frombuffer(b,dtype='<f4').astype(float)
def add(a,t,x,amp=1):
    n=(int(t*SR)+np.arange(len(x)))%len(a)
    np.add.at(a,n,x*amp)
def encode(a,rel,rms,ceiling=1.0):
    a=a/(np.sqrt(np.mean(a*a))+1e-12)*10**(rms/20)
    a=np.tanh(a/ceiling)*ceiling
    dst=out/rel;dst.parent.mkdir(parents=True,exist_ok=True)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',str(dst)],input=a.astype('<f4').tobytes(),check=True)
def pitch(n): return 440*2**((n-69)/12)
def pluck(n,length=2.6):
    f=pitch(n);t=np.arange(int(SR*length))/SR
    # Modal decay, pluck position harmonic notch and staggered releases.
    y=np.zeros_like(t); pick=rng.uniform(.16,.27)
    for h in range(1,16):
        freq=f*h*(1+.00011*h*h)
        a=np.sin(np.pi*pick*h)/(h**1.3)
        decay=np.exp(-t*(1.55+.22*h**1.30))
        phase=rng.uniform(-.08,.08)
        y+=a*decay*np.sin(2*np.pi*freq*t+phase)
    y=(y+filt(rng.normal(size=len(t)),1800,6500)*.045*np.exp(-t*78))*np.minimum(t/.008,1)
    y*=np.minimum((length-t)/.08,1)
    return y
def flute(n,length):
    t=np.arange(int(SR*length))/SR;f=pitch(n)
    breath=filt(rng.normal(size=len(t)),900,4500)
    phase=2*np.pi*f*t+0.14*np.sin(2*np.pi*5.0*t)*np.clip(t*1.5,0,1)
    env=np.minimum(t/.17,1)*np.clip((length-t)/.23,0,1)
    return env*(np.sin(phase)+.23*np.sin(2*phase)+.08*np.sin(3*phase)+.06*breath)*.66
def bell(n):
    t=np.arange(int(SR*3.2))/SR;f=pitch(n)
    return np.minimum(t/.004,1)*sum(.42/(i+1)*np.sin(2*np.pi*f*h*t)*np.exp(-t*(1.6+i*.8)) for i,h in enumerate((1,2.017,2.78,4.31)))*np.minimum((3.2-t)/.12,1)
beat=.86; bars=16
a=np.zeros(round(SR*beat*4*bars))
# Original quiet 16-bar variation with open fifths, uncluttered pauses.
bass=[50,47,55,45,50,47,52,45,55,50,47,45,50,52,47,45]
melody=[
[62,None,69,64],[None,66,None,69],[67,None,None,64],[None,62,None,None],
[69,None,74,71],[None,69,None,66],[64,None,66,None],[62,None,None,None],
[67,None,64,62],[None,69,None,66],[71,None,69,None],[None,64,None,62],
[66,None,69,None],[None,64,None,67],[62,None,59,None],[None,64,None,None]]
for i,b in enumerate(bass):
    t=i*4*beat
    add(a,t,pluck(b,3.4),.24)
    add(a,t+1.5*beat,pluck(b+7),.16)
    if i%3!=2: add(a,t+3.5*beat,pluck(b+12),.09)
    for j,n in enumerate(melody[i]):
        if n: add(a,t+j*beat+rng.uniform(.003,.034),pluck(n),rng.uniform(.17,.27))
    if i in [1,5,9,13]: add(a,t+2.2*beat,flute([69,71,67,64][i//4],2.65),.105)
    if i in [3,11,15]: add(a,t+.45, bell([81,76,74][[3,11,15].index(i)]),.055)
# Circular reflections so the loop tail wraps into the opening rather than a gap.
dry=a.copy()
for delay,g in [(.037,.10),(.093,.11),(.174,.072),(.283,.05),(.419,.036),(.713,.016)]:
    a+=np.roll(dry,int(delay*SR))*g
encode(a,'assets/music/lantern_city_quiet.ogg',-22)
# Market: genuine credited local foley, not synthesized pseudo-speech. Low-pass
# to make it clearly distant; footsteps in irregular pairs, cups and wood.
m=np.zeros(SR*46)
bed=read('assets/sfx/ambience/lantern_bed.ogg')
# The existing town bed is an original edit of recorded birds, snowfall
# footsteps, rat/chick calls and subtle filtered air. No traffic/music/speech.
# Use a quiet section and crossfade its wrap.
base=np.resize(bed, len(m)+SR)
m+=base[:len(m)]*.48
fade=np.linspace(0,1,SR)
m[:SR]=m[:SR]*fade+base[len(m):]*.48*(1-fade)
clips={}
for key in ['contact_gravel_01','contact_gravel_02','contact_wood_metal_01','contact_glass_01','contact_glass_02']:
    clips[key]=read('assets/sfx/ambient/'+key+'.ogg')
def muted(key,at,gain):
    s=clips[key]
    # trim tiny DC and protect boundaries; separate low-pass to imply distance
    s=filt(s,150,rng.uniform(1800,2600))
    s=s/(np.sqrt(np.mean(s*s))+1e-9)
    add(m,at,s,gain)
t=.4
while t<46:
    for j in range(int(rng.integers(2,6))):
        muted('contact_gravel_0'+str(1+j%2),t+j*.46,rng.uniform(.007,.019))
    t+=rng.uniform(2.6,5.9)
for i in range(13):
    t=rng.uniform(0,46)
    muted(rng.choice(['contact_wood_metal_01','contact_glass_01','contact_glass_02']),t,rng.uniform(.004,.012))
# Nonverbal bustle recording from the existing game bed, without creating
# fake speech, repeated animal yelps or an intelligible conversation.
encode(m,'assets/sfx/ambience/lantern_city_market.ogg',-24,.35)
