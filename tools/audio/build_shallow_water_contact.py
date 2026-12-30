#!/usr/bin/env python3
"""Reproduce quiet water contacts and a sluice-release cue from genuine
CC0 lossless originals. Runtime assets are mono 48k for spatial playback.
Requires numpy, scipy and FFmpeg with libvorbis.
"""
import argparse,hashlib,json,pathlib,re,subprocess
import numpy as np
from scipy.signal import butter,sosfiltfilt
from scipy.ndimage import maximum_filter1d,gaussian_filter1d
SR=48000
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def load(p):return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(p),'-ac','1','-ar',str(SR),'-f','f32le','-']),dtype='<f4').astype(float)
def rms(x):return float(np.sqrt(np.mean(x*x)))
def db(v):return float(20*np.log10(max(v,1e-12)))
def source_meta(src,html):
 h=html.read_text();assert 'CC0 (public domain)' in h
 a=next(a for a in (json.loads(m) for m in re.findall(r'<script type="application/ld\+json">(.*?)</script>',h,re.S)) if a.get('@type')=='AudioObject')
 fmt='audio/flac' if src.suffix=='.flac' else 'audio/wav'
 byline=re.search(r'<strong>Author</strong>: (.*?)<br>',h);author=re.sub('<[^>]+>','',byline.group(1)) if byline else a['author']['name']
 meta=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_entries','stream=codec_name,sample_rate,channels,bits_per_sample,bits_per_raw_sample,duration','-of','json',str(src)]))['streams'][0]
 return {'title':a['name'].split(' — ')[0],'description':a['description'],'author':author,'page':a['url'],'download':next(e['contentUrl'] for e in a['encoding'] if e['encodingFormat']==fmt),'license':'CC0-1.0','license_page':a['license'],'sha256':sha(src),'source_format':meta}
def clip(x,a,b,low=90,high=12500,peak=-10,target=-26,tail=.08):
 y=sosfiltfilt(butter(3,[low,high],btype='bandpass',output='sos',fs=SR),x[round(a*SR):round(b*SR)])
 i=min(len(y)//4,int(.005*SR));j=min(len(y)//3,round(tail*SR))
 y[:i]*=np.sin(np.linspace(0,np.pi/2,i))**2;y[-j:]*=np.cos(np.linspace(0,np.pi/2,j))**2
 env=maximum_filter1d(abs(y),size=145,mode='nearest')
 gain=np.minimum(1.,(np.max(abs(y))*.10/np.maximum(env,1e-12))**.60)
 y*=gaussian_filter1d(gain,18)
 return y*min(10**(target/20)/max(rms(y),1e-9),10**(peak/20)/max(abs(y)))
def publish(out,key,x,src,note):
 p=out/(key+'.ogg')
 subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',str(p)],input=x.astype('<f4').tobytes(),check=True)
 y=load(p);assert len(y)>0 and np.all(np.isfinite(y)) and max(abs(y))<.9
 return {'file':p.name,'sha256':sha(p),'duration_sec':round(len(y)/SR,4),'sample_rate':SR,'channels':1,'rms_dbfs':round(db(rms(y)),2),'peak_dbfs':round(db(max(abs(y))),2),'sources':[src],'processing':note}
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--sources',required=True,type=pathlib.Path);ap.add_argument('--out',required=True,type=pathlib.Path);a=ap.parse_args();s=a.sources;out=a.out;out.mkdir(exist_ok=True,parents=True)
 refs={'s0690.wav':'shoes-in-the-water-s0690.html','s1529.flac':'splash-small-1-s1529.html','s1530.flac':'splash-small-2-s1530.html','swirl.wav':'water-swirls-and-flow-s0245.html'}
 prov={k:source_meta(s/k,s/v) for k,v in refs.items()};x={k:load(s/k) for k in refs};rec=[]
 for j,(a,b) in enumerate([(7.11,7.53),(9.87,10.30)],1):
  rec.append(publish(out,f'contact_water_step_{j:02d}',clip(x['s0690.wav'],a,b,90,12000,-10,-28,.09),'s0690.wav',f'Independent actual shoes walking in rainwater (after storm), trimmed {a}–{b}s. Mono, soft edges and controlled transient; one-shot shallow water step.'))
 for j,(source,a,b) in enumerate([('s1529.flac',.025,.84),('s1530.flac',.145,.95)],1):
  rec.append(publish(out,f'contact_water_splash_{j:02d}',clip(x[source],a,b,75,14000,-8,-25,.14),source,f'Actual small stone falling into pond, source {a}–{b}s; small-water landing splash proxy. No giant water plunge. Mono, tapered tail and peak cap.'))
 rec.append(publish(out,'dungeon_sluice_release',clip(x['swirl.wav'],1.02,1.79,100,9100,-11,-28,.18),'swirl.wav','Actual water swirls and flow, trim 1.02–1.79s; near release gush with a tapered end for a sluice mechanism. Not an actual large sluice recording.'))
 (out/'shallow_water_sources.json').write_text(json.dumps({'origin':'All source audio verified CC0 original lossless downloads. Real shallow wet steps, real object pond splashes, real water swirling used as the sluice-release Foley. No music or speech.','sources':prov,'outputs':rec},indent=2)+'\n');print(json.dumps(rec,indent=2))
if __name__=='__main__':main()
