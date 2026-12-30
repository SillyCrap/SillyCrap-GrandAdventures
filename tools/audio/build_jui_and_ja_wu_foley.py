#!/usr/bin/env python3
"""Create Jui Jui eating, Ja-Wu stick and sign creak game Foley.
Use verified CC0 lossless sources and original short nonmusic effects.
Dependencies: ffmpeg with libvorbis, numpy, scipy.
"""
import argparse,hashlib,json,pathlib,re,subprocess
import numpy as np
from scipy.signal import butter,sosfiltfilt
from scipy.ndimage import maximum_filter1d, gaussian_filter1d
SR=48000
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def load(p):return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(p),'-ac','1','-ar',str(SR),'-f','f32le','-']),dtype='<f4').astype(float)
def rms(x):return float(np.sqrt(np.mean(x*x)))
def db(a):return float(20*np.log10(max(a,1e-12)))
def filt(x,lo,hi):return sosfiltfilt(butter(3,[lo,hi],btype='bandpass',output='sos',fs=SR),x)
def noise(rng,n,lo,hi):
 y=filt(rng.standard_normal(n),lo,hi)
 return y/max(rms(y),1e-9)
def level(x,target=-23,peak=-9):
 return x*min(10**(target/20)/max(rms(x),1e-9),10**(peak/20)/max(np.max(np.abs(x)),1e-9))
def taper(x,head=.004,tail=.025):
 x=x.copy(); k=min(len(x)//3,int(head*SR)); j=min(len(x)//3,int(tail*SR))
 if k:x[:k]*=np.sin(np.linspace(0,np.pi/2,k))**2
 if j:x[-j:]*=np.cos(np.linspace(0,np.pi/2,j))**2
 return x
def source_meta(src,html):
 h=html.read_text();assert 'CC0 (public domain)' in h
 data=next(a for a in (json.loads(m) for m in re.findall(r'<script type="application/ld\+json">(.*?)</script>',h,re.S)) if a.get('@type')=='AudioObject')
 fmt='audio/flac' if src.suffix=='.flac' else 'audio/wav'
 byline=re.search(r'<strong>Author</strong>: (.*?)<br>',h);author=re.sub('<[^>]+>','',byline.group(1)) if byline else data['author']['name']
 meta=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_entries','stream=codec_name,sample_rate,channels,bits_per_raw_sample,bits_per_sample,duration','-of','json',str(src)]))['streams'][0]
 return {'title':data['name'].split(' — ')[0],'description':data['description'],'author':author,'page':data['url'],'download':next(e['contentUrl'] for e in data['encoding'] if e['encodingFormat']==fmt),'license':'CC0-1.0','license_page':data['license'],'sha256':sha(src),'source_format':meta}
def publish(out,key,x,sources,notes):
 p=out/(key+'.ogg')
 subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',str(p)],input=x.astype('<f4').tobytes(),check=True)
 y=load(p);assert len(y)>0 and np.all(np.isfinite(y)) and np.max(abs(y))<.9
 return {'file':p.name,'sha256':sha(p),'duration_sec':round(len(y)/SR,4),'sample_rate':SR,'channels':1,'rms_dbfs':round(db(rms(y)),2),'peak_dbfs':round(db(np.max(abs(y))),2),'sources':sources,'processing':notes}
def plop():
 # Tiny abstract rounded swallowing gesture; no wet close-mic mouth recording,
 # no voice or speech. Quiet short chirpless resonant air envelope.
 t=np.arange(int(.18*SR))/SR;rng=np.random.default_rng(23011)
 e=(1-np.exp(-t/.005))*np.exp(-t/.035)
 y=.30*noise(rng,len(t),160,1200)*e
 y+=.45*e*np.sin(2*np.pi*(260*t-460*t*t))
 y+=.08*noise(rng,len(t),500,2200)*(1-np.exp(-t/.004))*np.exp(-t/.018)
 return level(taper(y,.002,.04),-27,-12)
def hiss():
 t=np.arange(int(.29*SR))/SR;rng=np.random.default_rng(23012)
 e=(1-np.exp(-t/.016))*np.exp(-t/.075)
 y=noise(rng,len(t),850,6200)*e+.20*noise(rng,len(t),260,1000)*e
 return level(taper(y,.006,.045),-27,-11)
def seed_spit():
 t=np.arange(int(.165*SR))/SR;rng=np.random.default_rng(23013)
 # Air puff and light dry seed tap, short and playful rather than gross.
 e=(1-np.exp(-t/.002))*np.exp(-t/.020)
 y=.48*noise(rng,len(t),750,5200)*e+.20*noise(rng,len(t),180,650)*e
 y+=.12*np.sin(2*np.pi*(540*t-860*t*t))*e
 return level(taper(y,.001,.03),-25,-11)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--sources',required=True,type=pathlib.Path);ap.add_argument('--out',required=True,type=pathlib.Path);a=ap.parse_args();s=a.sources;out=a.out;out.mkdir(exist_ok=True,parents=True)
 refs={'s3083.flac':'apple-crunched-5-s3083.html','s1797.flac':'whoosh-5-s1797.html','s1589.flac':'gavel-2-blows-s1589.html','s3055.flac':'squeaking-parquet-5-s3055.html'}
 prov={k:source_meta(s/k,s/v) for k,v in refs.items()}; rec=[]
 def clip(name,src,start,end,lo,hi,peak,target,note,tail=.025):
  x=load(s/src)[int(start*SR):int(end*SR)]
  x=taper(filt(x,lo,hi),.004,tail)
  if name in ("jui_bite","jui_munch"):
   # Smooth lookahead transient compressor lifts real crunch texture while
   # preserving a capped attack instead of adding fake crunchy layers.
   env=maximum_filter1d(abs(x),size=145,mode="nearest")
   threshold=np.max(abs(x))*.075
   gain=np.minimum(1.,(threshold/np.maximum(env,1e-12))**.73)
   x=x*gaussian_filter1d(gain,18)
  x=level(x,target,peak)
  rec.append(publish(out,name,x,[src],f'{note} Trim {start:.3f}–{end:.3f}s; mono, softened bandpass, tapered ends, volume capped.'))
 clip('jui_bite','s3083.flac',.602,.792,100,10200,-9,-22,'Real apple bite/crunch used as crisp berry proxy; not a real Jui Jui fruit recording. Gentle transient compression keeps the crunch audible.')
 clip('jui_munch','s3083.flac',.84,1.01,120,7100,-12,-25,'Independent softer real apple eating crunch, distinct from bite; no exaggerated mouth effect; gentle transient compression.')
 clip('ja_wu_stick_swing','s1797.flac',.113,.393,120,11000,-10,-23,'Real whoosh made with a long wooden stick, timing designed for animated swing.',.045)
 clip('ja_wu_stick_impact','s1589.flac',.005,.225,110,9700,-8,-23,'Real wooden gavel on wooden block, dry little thwack for stick or sign.',.045)
 clip('contact_sign_wood_creak','s3055.flac',.335,.955,105,9500,-10,-24,'Actual oak floorboard creak, a natural strained wood proxy for swinging sign.',.085)
 rec.append(publish(out,'jui_swallow',plop(),[],'Original nonmusic rounded abstract swallow cue, gentle and speech-free, not a field recording.'))
 rec.append(publish(out,'jui_spicy_hiss',hiss(),[],'Original nonmusic short soft steam/hot-fruit hiss; not a vocal or recording.'))
 rec.append(publish(out,'jui_seed_spit',seed_spit(),[],'Original nonmusic short dry air puff/seed discharge cue, no actual mouth-spit recording.'))
 (out/'jui_ja_wu_sign_sources.json').write_text(json.dumps({'origin':'Real CC0 lossless apple, stick, gavel, and oak recordings plus specifically labeled original procedural abstract cues. No music or speech intentionally included. No source masters shipped.','sources':prov,'outputs':rec},indent=2)+'\n');print(json.dumps(rec,indent=2))
if __name__=='__main__':main()
