"""Original nonmusical environmental sound design, derived from authorized game SFX.
Run from project root; output runtime .ogg and optional separate 48kHz PCM24 masters.
No third-party downloads, no music, no speech. Requires numpy scipy ffmpeg.
"""
import argparse, subprocess, pathlib, hashlib, json
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR=48000
rng=np.random.default_rng(281226)
parser=argparse.ArgumentParser()
parser.add_argument("--source",type=pathlib.Path,required=True)
parser.add_argument("--out",type=pathlib.Path,required=True)
parser.add_argument("--masters",type=pathlib.Path,required=True)
args=parser.parse_args()
args.out.mkdir(parents=True,exist_ok=True);args.masters.mkdir(parents=True,exist_ok=True)
SOURCE_HASHES={"wind_loop.ogg":"3b99a3509534d4a857868f23f1e90a7726cb34c5","birds_loop.ogg":"7d95e36e9723678a3810642db6e43350a7fae9d0","drip_1.ogg":"d7bb7ca860fb87dc9a9ab3526bd6b0dc23d8e3e8","drip_2.ogg":"057034c2a1d297fa384d89eb64f2568defe6e632","drip_3.ogg":"a933e8092d472fa25b80c1dc0b1756ece5563808","plop_1.ogg":"581a0c0abf1e98ecdcb6d9a090c128ebf4fb2f6a","plop_2.ogg":"79a9702d7403f8aaa64b33d07f7bd60a46719907","voices/queenbee_1.wav":"c4c4c9789f68128696ebf486877c4026d1067b58","voices/queenbee_2.wav":"08f60fec6ce5e2589fa990e494f76218031fbddd","voices/rat_1.wav":"0a0984ff461359ac16aca68d742d2aa4c9fe1efc","voices/chick_1.wav":"ccf5d41491ee17100f269fa53feebbda3a00f25f","snow_step_1.ogg":"a594fe3af39ce42a816b934de0eff2e673fb727c","snow_step_2.ogg":"1abbde05d04c2a8f367899be7a4e96675e3a9b17"}
def read(name):
    p=args.source/name;b=p.read_bytes()
    assert hashlib.sha1(b"blob "+str(len(b)).encode()+b"\0"+b).hexdigest()==SOURCE_HASHES[name],name
    return np.frombuffer(subprocess.check_output(["ffmpeg","-v","error","-i",str(p),"-f","f32le","-ar",str(SR),"-ac","1","-"]),np.float32).astype(np.float64)
def bp(x,lo,hi):return sosfilt(butter(2,[lo,hi],btype='bandpass',fs=SR,output='sos'),x)
def rms(x):return np.sqrt(np.mean(x*x)+1e-15)
def norm(x,db):return x*(10**(db/20)/rms(x))
def noise(n,lo,hi):return bp(rng.normal(0,1,n),lo,hi)
def env(n,attack=.03,release=.15):
    a=min(round(attack*SR),n//2);r=min(round(release*SR),n//2);w=np.ones(n)
    if a:w[:a]=np.sin(np.linspace(0,np.pi/2,a))**2
    if r:w[-r:]=np.sin(np.linspace(np.pi/2,0,r))**2
    return w
def stretch(x,ratio):
    n=round(len(x)*ratio);return np.interp(np.arange(n)/ratio,np.arange(len(x)),x)
def add(y,x,at,db,ratio=1,lo=90,hi=9800):
    x=norm(bp(stretch(x,ratio),lo,hi),db)*env(round(len(x)*ratio),.025,.1)
    i=round(at*SR);end=min(len(y),i+len(x))
    if end>i:y[i:end]+=x[:end-i]
def bedsample(x,n,lo,hi,db):
    # Overlapping randomized recorded grains, not a short tiled sample.
    y=np.zeros(n);i=0
    while i<n:
        chunk=round(rng.uniform(2.1,4.8)*SR);start=int(rng.integers(0,max(1,len(x)-chunk)))
        a=x[start:start+chunk]
        if len(a)<chunk:a=np.resize(a,chunk)
        a=norm(bp(a,lo,hi),db)*env(len(a),.8,.8)
        end=min(n,i+len(a)); y[i:end]+=a[:end-i];i+=max(1,len(a)-round(.75*SR))
    return y
def turbulent(n,lo,hi,db,pace=.4):
    t=np.arange(n)/SR;w=rng.uniform(.25,1.0,round(n/SR*pace)+3)
    gain=np.interp(t,np.linspace(0,n/SR,len(w)),w)
    return norm(noise(n,lo,hi)*gain,db)
def contact(sec,kind):
    n=int(sec*SR);t=np.arange(n)/SR;y=np.zeros(n)
    if kind=="branch":
        for center in [.22,.48,.9,1.45]:
            i=int(center*SR);l=int(rng.uniform(.045,.13)*SR)
            if i+l<n:y[i:i+l]+=norm(noise(l,430,9500),-18)*np.exp(-np.arange(l)/(SR*.017))*env(l,.003,.03)
        y+=turbulent(n,600,7600,-29,1.8)*env(n,.35,.45)
    elif kind=="rope":
        # Damp, irregular wooden friction resonances (no pitched musical pattern).
        for center,leng in [(0.1,.46),(.83,.62),(1.65,.36)]:
            i=int(center*SR);l=int(leng*SR)
            if i+l<n:
                x=noise(l,110,2900);tt=np.arange(l)/SR
                friction=(.28+.72*np.sin(2*np.pi*(11*tt+3*tt*tt))**6)
                y[i:i+l]+=norm(x*friction,-22)*env(l,.08,.20)
        y+=turbulent(n,225,4500,-34,1.3)
    return y*env(n,.12,.18)
def echo(x,sec=1.7):
    n=int(sec*SR);t=np.arange(n)/SR
    ir=noise(n,120,4400)*np.exp(-t*4.6);ir=ir/(np.linalg.norm(ir)+1e-10)*.31
    ir[0]+=1
    for tm,g in [(0.052,.31),(.113,.24),(.173,.15),(.24,.12)]:
        ir[int(tm*SR)]+=g
    return fftconvolve(x,ir)[:len(x)]
def seam(y):
    # Overlap last 1.0s into first 1.0s, then rotate so seam follows
    # adjacent samples. End samples join the same continuous crossfade.
    n=SR; w=.5-.5*np.cos(np.linspace(0,np.pi,n))
    z=y[n:].copy();z[-n:]=y[-n:]*(1-w)+y[:n]*w
    return np.roll(z,n//2)
def write(name,y,loop):
    if loop:y=seam(y)
    else:y*=env(len(y),.02,.18)
    y=norm(y,-22 if loop else -25)
    peak=10**(-7/20)
    # Soft saturation only on exceptional transients then final cap.
    y=np.tanh(y/peak)*peak
    y=np.clip(y,-peak,peak).astype(np.float32)
    master=args.masters/(name+".wav");ogg=args.out/(name+".ogg")
    for p,fmt,codec,opts in [(master,"wav","pcm_s24le",[]),(ogg,"ogg","libvorbis",["-q:a","5"])]:
        subprocess.run(["ffmpeg","-y","-v","error","-f","f32le","-ar",str(SR),"-ac","1","-i","-","-c:a",codec,*opts,str(p)],input=y.tobytes(),check=True)
    # Decoded runtime sample metrics, not master-only claim.
    d=np.frombuffer(subprocess.check_output(["ffmpeg","-v","error","-i",str(ogg),"-f","f32le","-ac","1","-"]),np.float32)
    return {"name":name,"duration":len(d)/SR,"sample_rate":SR,"channels":1,"rms_dbfs":20*np.log10(rms(d)),"peak_dbfs":20*np.log10(max(np.max(abs(d)),1e-15)),"seam_jump":abs(float(d[-1]-d[0])) if loop else None,"bytes":ogg.stat().st_size,"sha256":hashlib.sha256(ogg.read_bytes()).hexdigest(),"master_sha256":hashlib.sha256(master.read_bytes()).hexdigest()}
wind=read("wind_loop.ogg");birds=read("birds_loop.ogg");bees=[read(f"voices/queenbee_{k}.wav") for k in [1,2]]
drips=[read(f"drip_{k}.ogg") for k in [1,2,3]];plops=[read(f"plop_{k}.ogg") for k in [1,2]]
steps=[read(f"snow_step_{k}.ogg") for k in [1,2]];rat=read("voices/rat_1.wav");chick=read("voices/chick_1.wav")
rows=[]
# 33 seconds before circular crossfade; 32s loops.
n=33*SR
y=bedsample(wind,n,350,4700,-29)+turbulent(n,800,6800,-34)
for at in [3.2,11.3,19.7,27.8]:add(y,contact(2.3,"branch"),at,-34,lo=420,hi=6200)
rows.append(write("hut_bed",y,True));rows.append(write("hut_detail",contact(2.6,"branch"),False))
y=turbulent(n,380,5600,-36)+bedsample(birds,n,1200,6400,-35)
for i,at in enumerate([1.5,4.6,7.2,10.8,13.1,18.4,21.3,25.6,29.5]):
    add(y,bees[i%2],at,-33,float(rng.uniform(.73,1.2)),420,4200)
for i,at in enumerate([3.3,9.4,17.7,26.8]):add(y,plops[i%2],at,-32,float(rng.uniform(1.1,1.65)),125,3100)
rows.append(write("bog_bed",y,True))
y=np.zeros(3*SR)
for i,at in enumerate([.1,1.12,2.13]):add(y,plops[i%2],at,-23,1.3+i*.13,100,2900)
rows.append(write("bog_detail",y,False))
y=turbulent(n,105,1800,-39)
for i,at in enumerate([1.3,5.25,9.2,14.8,23.1,28.25]):
    add(y,drips[i%3],at,-27,float(rng.uniform(.9,1.35)),190,4600)
rows.append(write("cave_bed",echo(y),True));y=np.zeros(3*SR)
for i,at in enumerate([.2,1.38]):add(y,drips[i],at,-21,1+i*.22,160,4300)
rows.append(write("cave_detail",echo(y),False))
y=bedsample(wind,n,210,4400,-32)+turbulent(n,400,2300,-35)
for at in [3.8,10.5,18.9,28.0]:add(y,contact(2.5,"rope"),at,-32,lo=100,hi=3600)
rows.append(write("dock_bed",y,True));rows.append(write("dock_detail",contact(2.7,"rope"),False))
y=bedsample(birds,n,530,5400,-37)+turbulent(n,300,2600,-39)
for i,at in enumerate([3.8,5.0,11.3,14.2,16.5,24.9,27.8]):
    add(y,steps[i%2],at,-34,float(rng.uniform(.8,1.2)),160,3300)
for at,x in [(7.5,rat),(12.7,chick),(21.6,rat),(29.7,chick)]:
    add(y,x,at,-34,1.05,550,3200)
rows.append(write("lantern_bed",y,True))
y=np.zeros(3*SR)
for at,x in [(.15,steps[0]),(.75,steps[1]),(1.8,chick)]:add(y,x,at,-25,1.1,200,3600)
rows.append(write("lantern_detail",y,False))
(args.out/"audio_metrics.json").write_text(json.dumps(rows,indent=2,default=float)+"\n")
print(json.dumps(rows,indent=2,default=float))
