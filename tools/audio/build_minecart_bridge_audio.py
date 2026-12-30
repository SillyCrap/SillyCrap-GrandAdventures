#!/usr/bin/env python3
"""Reproduce quiet cart/bridge Foley from official CC0 lossless originals.
The cart is a train/wheelbarrow construction, not a literal minecart recording.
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
def norm(x):return x/max(rms(x),1e-9)
def filt(x,lo,hi):return sosfiltfilt(butter(3,[lo,hi],btype='bandpass',fs=SR,output='sos'),x)
def seg(x,a,b):return x[round(a*SR):round(b*SR)]
def taper(x,a=.008,b=.06):
 x=x.copy();i=min(len(x)//3,int(a*SR));j=min(len(x)//3,int(b*SR))
 x[:i]*=np.sin(np.linspace(0,np.pi/2,i))**2
 x[-j:]*=np.cos(np.linspace(0,np.pi/2,j))**2
 return x
def wrap(x,d,overlap):
 l=round(d*SR);n=round(overlap*SR);assert len(x)>=l+n
 a=np.linspace(0,np.pi/2,n,endpoint=False)
 return np.r_[x[n:l],x[l:l+n]*np.cos(a)+x[:n]*np.sin(a)]
def level(x,r,p):
 return x*min(10**(r/20)/max(rms(x),1e-9),10**(p/20)/max(abs(x)))
def source_meta(src,html):
 h=html.read_text();assert 'CC0 (public domain)' in h
 a=next(a for a in (json.loads(m) for m in re.findall(r'<script type="application/ld\+json">(.*?)</script>',h,re.S)) if a.get('@type')=='AudioObject')
 fmt='audio/flac' if src.suffix=='.flac' else 'audio/wav'
 byline=re.search(r'<strong>Author</strong>: (.*?)<br>',h);author=re.sub('<[^>]+>','',byline.group(1)) if byline else a['author']['name']
 meta=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_entries','stream=codec_name,sample_rate,channels,bits_per_sample,bits_per_raw_sample,duration','-of','json',str(src)]))['streams'][0]
 return {'title':a['name'].split(' — ')[0],'description':a['description'],'author':author,'page':a['url'],'download':next(e['contentUrl'] for e in a['encoding'] if e['encodingFormat']==fmt),'license':'CC0-1.0','license_page':a['license'],'sha256':sha(src),'source_format':meta}
def publish(out,key,x,refs,note,loop=False):
 p=out/(key+'.ogg')
 subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',str(p)],input=x.astype('<f4').tobytes(),check=True)
 y=load(p);assert len(y)>0 and np.all(np.isfinite(y)) and max(abs(y))<.9
 d={'file':p.name,'sha256':sha(p),'duration_sec':round(len(y)/SR,4),'sample_rate':SR,'channels':1,'rms_dbfs':round(db(rms(y)),2),'peak_dbfs':round(db(max(abs(y))),2),'sources':refs,'processing':note,'loop':loop}
 if loop:
  seam=abs(y[-1]-y[0]);diff=abs(np.diff(y));assert seam < np.quantile(diff,.995)
  d['loop_seam_delta_percentile']=round(100*float(np.mean(diff<seam)),2)
 return d
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--sources',required=True,type=pathlib.Path);ap.add_argument('--out',required=True,type=pathlib.Path);a=ap.parse_args();s=a.sources;out=a.out;out.mkdir(exist_ok=True,parents=True)
 refs={'s0900.flac':'train-passes-s0900.html','s0092.wav':'metro-paris-2-s0092.html','s2517.flac':'squeaky-wheelbarrow-2-s2517.html','s3420.flac':'rope-1-s3420.html','s3424.flac':'rope-5-s3424.html','s3055.flac':'squeaking-parquet-5-s3055.html'}
 provenance={k:source_meta(s/k,s/v) for k,v in refs.items()};x={k:load(s/k) for k in refs};rec=[]
 rail=norm(wrap(filt(seg(x['s0900.flac'],6.0,8.8),160,5800),2.4,.4))
 wheel=norm(wrap(filt(seg(x['s2517.flac'],3.0,5.8),320,9500),2.4,.4))
 roll=rail+.32*wheel
 env=maximum_filter1d(abs(roll),size=145,mode='wrap')
 gain=np.minimum(1.,(2.9*rms(roll)/np.maximum(env,1e-12))**.55)
 roll=level(roll*gaussian_filter1d(gain,22,mode='wrap'),-26,-9)
 rec.append(publish(out,'minecart_wheel_loop',roll,['s0900.flac','s2517.flac'],'Constructed cart wheel sound from real small train passing slowly and actual squeaky rolling wheelbarrow. Rail 2.4s (6.0–8.8s source) dominates, wheelbarrow 32% RMS (3.0–5.8s source), .4s overlap crossfade; filtered and peak-capped. Not a literal minecart recording.',True))
 # Actual rail slow/stop excerpts fade to a shorter quiet arrival cue. The
 # additional real wheel contact squeak gives a mechanical rather than engine tone.
 brake=norm(taper(filt(seg(x['s0092.wav'],46.55,47.30),140,3900),.03,.23))
 squeak=norm(taper(filt(seg(x['s2517.flac'],5.12,5.87),350,5700),.018,.24))
 rec.append(publish(out,'minecart_brake',level(brake+.26*squeak,-28,-9),['s0092.wav','s2517.flac'],'Actual Paris metro slowdown/stop (46.55–47.30s), with a quiet rolling wheel squeak (5.12–5.87s) and decaying tail. Constructed cart braking proxy, not literal minecart brake.'))
 for i,(source,start,end,wa,wb) in enumerate([('s3420.flac',.223,.813,.38,.97),('s3424.flac',.04,.34,.345,.645)],1):
  rope=norm(taper(filt(seg(x[source],start,end),100,10000),.006,.065))
  timber=norm(taper(filt(seg(x['s3055.flac'],wa,wb),100,9500),.01,.07))
  n=min(len(rope),len(timber))
  mix=rope[:n]+.28*timber[:n]
  env=maximum_filter1d(abs(mix),size=145,mode="nearest")
  gain=np.minimum(1.,(np.max(abs(mix))*.095/np.maximum(env,1e-12))**.72)
  y=level(mix*gaussian_filter1d(gain,18),-28,-10)
  rec.append(publish(out,f'rope_bridge_creak_{i:02d}',y,[source,'s3055.flac'],f'Real creaking rope from treetop adventure course ({start}–{end}s) with 28% RMS genuine oak board strain ({wa}–{wb}s). Single close-contact creak, smooth transient compression keeps quiet friction audible.'))
 (out/'minecart_bridge_sources.json').write_text(json.dumps({'origin':'All source audio is original CC0 lossless recordings. Cart roll/brake are honest assembled rail/wheeled Foley, not field recordings of a minecart. Bridge creaks are genuine rope and oak, not an entire bridge recording. No music/speech intentionally included.','sources':provenance,'outputs':rec},indent=2)+'\n');print(json.dumps(rec,indent=2))
if __name__=='__main__':main()
