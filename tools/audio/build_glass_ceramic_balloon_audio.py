#!/usr/bin/env python3
"""Trim verified CC0 lossless glass/ceramic source recordings and construct
a nonmusical soft latex-like contact (not a balloon field recording).
Install numpy, scipy and ffmpeg with libvorbis; provide source files/pages
listed in the generated provenance JSON.
"""
import argparse,hashlib,json,pathlib,re,subprocess
import numpy as np
from scipy.signal import butter,sosfiltfilt
SR=48000
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def load(p):return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(p),'-ac','1','-ar',str(SR),'-f','f32le','-']),dtype='<f4').astype(float)
def filt(x,lo,hi):return sosfiltfilt(butter(3,[lo,hi],btype='bandpass',output='sos',fs=SR),x)
def db(a):return float(20*np.log10(max(a,1e-12)))
def level(x,rms_target=-22,peak_target=-8):
 return x*min(10**(rms_target/20)/np.sqrt(np.mean(x*x)),10**(peak_target/20)/np.max(np.abs(x)))
def taper(x,head=.006,tail=.09):
 x=x.copy()
 for a,k in [(True,min(len(x)//3,int(head*SR))),(False,min(len(x)//3,int(tail*SR)))]:
  if k: x[:k] *= np.linspace(0,1,k)**2 if a else 1
  if not a and k:x[-k:]*=np.linspace(1,0,k)**2
 return x
def cut(x,a,b,lo=100,hi=14000,peak=-8,rms=-22):
 return level(taper(filt(x[int(a*SR):int(b*SR)],lo,hi)),rms,peak)
def source_meta(src,html):
 h=html.read_text()
 assert 'CC0 (public domain)' in h
 data=next(a for a in (json.loads(m) for m in re.findall(r'<script type="application/ld\+json">(.*?)</script>',h,re.S)) if a.get('@type')=='AudioObject')
 fmt='audio/flac' if src.suffix=='.flac' else 'audio/wav'
 byline=re.search(r'<strong>Author</strong>: (.*?)<br>',h)
 author=re.sub('<[^>]+>','',byline.group(1)) if byline else data['author']['name']
 meta=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_entries','stream=codec_name,sample_rate,channels,bits_per_raw_sample,bits_per_sample,duration','-of','json',str(src)]))['streams'][0]
 return {'title':data['name'].split(' — ')[0],'description':data['description'],'author':author,'page':data['url'],'download':next(e['contentUrl'] for e in data['encoding'] if e['encodingFormat']==fmt),'license':'CC0-1.0','license_page':data['license'],'sha256':sha(src),'source_format':meta}
def publish(out,key,x,sources,notes):
 p=out/(key+'.ogg')
 subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',str(p)],input=x.astype('<f4').tobytes(),check=True)
 y=load(p); assert len(y)>0 and np.all(np.isfinite(y)) and np.max(np.abs(y))<.9
 return {'file':p.name,'sha256':sha(p),'duration_sec':len(y)/SR,'sample_rate':SR,'channels':1,'rms_dbfs':round(db(np.sqrt(np.mean(y*y))),2),'peak_dbfs':round(db(np.max(abs(y))),2),'sources':sources,'processing':notes}
def balloon(seed,f):
 # Airy, soft non-musical tap from damped membrane modes and die-away
 # filtered contact noise. Source-free generated Foley, no stock sound.
 rng=np.random.default_rng(seed); t=np.arange(int(.28*SR))/SR
 n=filt(rng.standard_normal(len(t)),350,4600)
 air=filt(rng.standard_normal(len(t)),900,2700)
 impact=(1-np.exp(-t/.0015))*np.exp(-t/.010)
 # slightly different nonharmonic modal frequencies, quick damping and few milliseconds
 # of rubber-like pitch settling: no stable note or musical sequence.
 bend=t+.018*(1-np.exp(-t/.015))
 y=.21*n*impact+.035*air*(1-np.exp(-t/.006))*np.exp(-t/.023)
 for freq,weight,decay in [(f,.82,.038),(1.64*f,.29,.028),(2.31*f,.12,.017),(3.18*f,.06,.009)]:
  phase=rng.uniform(-.22,.22)
  y+=weight*np.sin(2*np.pi*freq*bend+phase)*(1-np.exp(-t/.002))*np.exp(-t/decay)
 y=filt(y,180,7800)
 return level(taper(y,.001,.045),-25,-11)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--sources',required=True,type=pathlib.Path);ap.add_argument('--out',required=True,type=pathlib.Path);a=ap.parse_args();s=a.sources;out=a.out;out.mkdir(exist_ok=True,parents=True)
 refs={'s0487.wav':'bottle-clink-s0487.html','s1123.flac':'broken-christmas-ball-3-s1123.html','s1644.flac':'broken-plate-2-s1644.html','s1645.flac':'broken-plate-3-s1645.html'}
 extra=list(s.glob('s1591.*'))
 if extra: refs[extra[0].name]='broken-glass-of-champagne-s1591.html'
 prov={k:source_meta(s/k,s/v) for k,v in refs.items()}; rec=[]
 def clip(name,src,start,end,lo,hi,peak,rms,notes):
  x=cut(load(s/src),start,end,lo,hi,peak,rms)
  rec.append(publish(out,name,x,[src],f'{notes} Trim {start:.3f}–{end:.3f}s; mono, gentle filtering, tapered boundaries and peak cap.'))
 # Isolate two quiet un-clipped bottle clinks rather than harsh maximum peaks.
 clip('contact_glass_01','s0487.wav',2.33,2.94,110,12500,-9,-24,'Actual wine-bottle clink; suitable for small glass bottles with emitter distance attenuation.')
 clip('contact_glass_02','s0487.wav',4.64,5.30,110,12500,-9,-24,'Second distinct wine-bottle clink.')
 clip('contact_glass_break_01','s1123.flac',.045,1.20,110,14000,-8,-23,'Actual thin glass ornament breaking; generic glass break Foley, not a glass bottle recording.')
 if extra:
  src=extra[0].name
  clip('contact_glass_break_02',src,0,1.4,110,14000,-8,-23,'Second distinct real glass break (champagne glass, not bottle).')
 clip('contact_ceramic_break_01','s1644.flac',.025,1.25,90,14000,-8,-23,'Actual ceramic plate shattering on concrete; used for clay/porcelain vessels as material Foley.')
 clip('contact_ceramic_break_02','s1645.flac',.07,1.55,90,14000,-8,-23,'Independent ceramic plate break.')
 for j,(seed,frequency) in enumerate([(11232,330),(11233,368)],1):
  rec.append(publish(out,f'contact_keepy_uppie_{j:02d}',balloon(seed,frequency),[],f'Original procedural nonmusic latex-like hollow air/membrane contact, deterministic seed {seed}, damped inharmonic modes; not a recording of a balloon or a soccer ball.'))
 manifest={'license':'Original compiled runtime Foley derivatives from verified CC0 source recordings and original procedural effects; no source recordings shipped. The balloon taps are original generated sound effects, never represented as real field recordings. Freesound balloon taps required account login and were not downloaded.','sources':prov,'outputs':rec}
 (out/'glass_ceramic_balloon_sources.json').write_text(json.dumps(manifest,indent=2)+'\n')
 print(json.dumps(rec,indent=2))
if __name__=='__main__': main()
