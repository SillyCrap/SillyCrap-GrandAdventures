#!/usr/bin/env python3
"""Original non-musical synthetic environmental portal Foley.
Dependencies: numpy, scipy, ffmpeg with libvorbis; no third-party recordings.
All generated voices are inharmonic noise and short electrical resonances;
there is no melody, rhythm track, or copyrighted source material.
"""
import argparse,hashlib,json,pathlib,subprocess
import numpy as np
from scipy.signal import butter,sosfiltfilt
SR=48000
def rms(x):return float(np.sqrt(np.mean(x*x)))
def db(v):return float(20*np.log10(max(v,1e-12)))
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def norm(x):return x/max(rms(x),1e-9)
def level(x,target,peak):
 return x*min(10**(target/20)/max(rms(x),1e-9),10**(peak/20)/max(np.max(abs(x)),1e-9))
def filt(x,lo,hi):
 return sosfiltfilt(butter(3,[lo,hi],btype='bandpass',fs=SR,output='sos'),x)
def noise(rng,n,lo,hi):
 return norm(filt(rng.standard_normal(n),lo,hi))
def cyclic_noise(rng,n,lo,hi):
 # FFT filter on a complete period: the output wraps seamlessly without
 # duplicate endpoints, silence, fades, or a repeating short sample join.
 z=np.fft.rfft(rng.standard_normal(n))
 f=np.fft.rfftfreq(n,1/SR)
 w=(f/lo)**3/np.sqrt(1+(f/lo)**6)/np.sqrt(1+(f/hi)**6)
 return norm(np.fft.irfft(z*w,n=n))
def end_taper(y,attack=.01,release=.07):
 y=y.copy(); k=min(int(attack*SR),len(y)//4); j=min(int(release*SR),len(y)//3)
 if k:y[:k]*=np.sin(np.linspace(0,np.pi/2,k))**2
 if j:y[-j:]*=np.cos(np.linspace(0,np.pi/2,j))**2
 return y
def portal_bed():
 dur=32.; n=round(dur*SR); t=np.arange(n)/SR;rng=np.random.default_rng(71021)
 # Dark vortex carries low air, electric sizzle and softly moving inharmonic
 # resonances. The cyclic envelopes and phase modulation do not add a beat.
 air=cyclic_noise(rng,n,100,520)
 hiss=cyclic_noise(rng,n,1050,4200)
 throat=cyclic_noise(rng,n,420,1050)
 motion=.76+.14*np.sin(2*np.pi*t/dur)+.10*np.cos(2*np.pi*3*t/dur+.5)
 flicker=.84+.08*np.sin(2*np.pi*7*t/dur+.3)+.05*np.sin(2*np.pi*19*t/dur)
 hum=np.zeros(n)
 for f,weight,phase,index in [(55.0,.29,.6,1),(73.125,.18,1.2,3),(118.28125,.10,2.2,5),(191.3125,.055,1.7,7)]:
  # Complete integer cycle count across the duration avoids phase discontinuity.
  hum+=weight*np.sin(2*np.pi*(round(f*dur)/dur)*t+phase+.12*np.sin(2*np.pi*index*t/dur))
 y=.65*air*motion+.18*hiss*flicker+.13*throat*(1+.2*np.sin(2*np.pi*5*t/dur))+hum
 return level(y,-27,-8)
def snap(seed,duration,shape):
 n=round(duration*SR);t=np.arange(n)/SR;rng=np.random.default_rng(seed)
 y=np.zeros(n)
 # Irregular faint static arcs in a single short event: no pitched instrument.
 for s,dec,amp in shape:
  k=int(s*SR);v=t[:n-k]
  z=noise(rng,len(v),550,6500)*(1-np.exp(-v/.0012))*np.exp(-v/dec)
  y[k:]+=amp*z
 y+=.10*noise(rng,n,140,1000)*(1-np.exp(-t/.004))*np.exp(-t/.09)
 return level(end_taper(y,.002,.06),-27,-11)
def crossing():
 dur=.92;n=round(dur*SR);t=np.arange(n)/SR;rng=np.random.default_rng(71024)
 # Air sucked inward, gentle energy contact at midpoint, dissipating hiss.
 rise=np.clip((t-.015)/.41,0,1)**1.65
 drain=np.exp(-np.maximum(t-.46,0)/.13)
 env=rise*drain
 low=noise(rng,n,120,850); mid=noise(rng,n,650,2500)
 shimmer=noise(rng,n,1300,6300)
 y=(.48*low+.28*mid+.09*shimmer)*env
 p=np.maximum(t-.44,0)
 edge=(t>=.44)*(1-np.exp(-p/.004))*np.exp(-p/.075)
 y+=.15*noise(rng,n,600,5200)*edge
 y+=.09*edge*np.sin(2*np.pi*(240*p-80*p*p))
 return level(end_taper(y,.015,.12),-24,-10)
def publish(out,key,x,notes):
 p=out/(key+'.ogg')
 subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',str(p)],input=x.astype('<f4').tobytes(),check=True)
 y=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(p),'-ac','1','-ar',str(SR),'-f','f32le','-']),dtype='<f4')
 assert len(y)>0 and np.all(np.isfinite(y)) and np.max(np.abs(y))<.9
 return {'file':p.name,'sha256':sha(p),'duration_sec':round(len(y)/SR,4),'sample_rate':SR,'channels':1,'rms_dbfs':round(db(rms(y)),2),'peak_dbfs':round(db(np.max(abs(y))),2),'loop_seam_delta_db_relative_to_rms':round(db(abs(float(y[-1])-float(y[0]))/rms(y)),2) if key.endswith('_bed') else None,'processing':notes}
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--out',required=True,type=pathlib.Path);a=ap.parse_args();out=a.out;out.mkdir(exist_ok=True,parents=True)
 r=[
 publish(out,'portal_dimensional_bed',portal_bed(),'32s cyclic original air/electrical hiss and faint inharmonic resonance; loop runtime enabled. No recording or musical content.'),
 publish(out,'portal_dimensional_crackle_01',snap(71022,.46,[(.015,.026,.49),(.079,.032,.24),(.205,.019,.13)]),'Sparse short electrical static arc, original procedural effect; one-shot.'),
 publish(out,'portal_dimensional_crackle_02',snap(71023,.53,[(.025,.020,.22),(.094,.024,.37),(.182,.035,.26),(.280,.016,.12)]),'Independent short electrical static arc, original procedural effect; one-shot.'),
 publish(out,'portal_dimensional_crossing',crossing(),'Brief inward air sweep/contact/feathered tail. Original nonmusic successful crossing cue; one-shot.')
 ]
 (out/'dimensional_portal_sources.json').write_text(json.dumps({'origin':'All four clips are original procedural nonmusical sound effects authored for this game; no third-party source audio or music used. Reproducible script tools/audio/build_dimensional_portal_audio.py synthesizes every sample with deterministic seeds. Runtime 48kHz mono Ogg Vorbis for native spatial playback.','outputs':r},indent=2)+'\n')
 print(json.dumps(r,indent=2))
if __name__=='__main__': main()
