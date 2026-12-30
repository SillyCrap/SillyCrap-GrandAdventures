#!/usr/bin/env python3
"""Construct a seamless waterfall crash from genuine CC0 falling-water
recordings. All source inputs are lossless originals, not preview audio.
No music, no synthesized noise, no giant-cliff source claim.
Dependencies: ffmpeg/libvorbis, numpy, scipy.
"""
import argparse,hashlib,json,pathlib,re,subprocess
import numpy as np
from scipy.signal import butter,sosfiltfilt,welch
from scipy.ndimage import maximum_filter1d, gaussian_filter1d
SR=48000
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def load(p):return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(p),'-ac','1','-ar',str(SR),'-f','f32le','-']),dtype='<f4').astype(float)
def rms(x):return float(np.sqrt(np.mean(x*x)))
def db(a):return float(20*np.log10(max(a,1e-12)))
def filt(x,lo,hi):return sosfiltfilt(butter(3,[lo,hi],btype='bandpass',output='sos',fs=SR),x)
def norm(x):return x/max(rms(x),1e-9)
def seg(x,a,b):return x[round(a*SR):round(b*SR)]
def wrap(x,dur,overlap):
 # last overlap fades back into the source head; next sample at reset is
 # the contiguous original recording sample. No duplicated endpoints.
 l=round(dur*SR);n=round(overlap*SR)
 assert len(x)>=l+n
 a=np.linspace(0,np.pi/2,n,endpoint=False)
 return np.r_[x[n:l],x[l:l+n]*np.cos(a)+x[:n]*np.sin(a)]
def source_meta(src,html):
 h=html.read_text();assert 'CC0 (public domain)' in h
 data=next(a for a in (json.loads(m) for m in re.findall(r'<script type="application/ld\+json">(.*?)</script>',h,re.S)) if a.get('@type')=='AudioObject')
 fmt='audio/flac' if src.suffix=='.flac' else 'audio/wav'
 byline=re.search(r'<strong>Author</strong>: (.*?)<br>',h);author=re.sub('<[^>]+>','',byline.group(1)) if byline else data['author']['name']
 meta=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_entries','stream=codec_name,sample_rate,channels,bits_per_raw_sample,bits_per_sample,duration','-of','json',str(src)]))['streams'][0]
 return {'title':data['name'].split(' — ')[0],'description':data['description'],'author':author,'page':data['url'],'download':next(e['contentUrl'] for e in data['encoding'] if e['encodingFormat']==fmt),'license':'CC0-1.0','license_page':data['license'],'sha256':sha(src),'source_format':meta}
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--sources',required=True,type=pathlib.Path);ap.add_argument('--out',required=True,type=pathlib.Path);a=ap.parse_args();s=a.sources;out=a.out;out.mkdir(exist_ok=True,parents=True)
 refs={'s0871.wav':'small-dam-s0871.html','s3430.flac':'underwater-s3430.html'}
 prov={k:source_meta(s/k,s/v) for k,v in refs.items()}
 # A natural surface roar remains dominant (small river mill dam, no generic
 # stream). Quiet lower-frequency waterfall hydrophone texture supports it,
 # filtered and used at below one third of source RMS to suggest a larger plunge.
 surface=norm(wrap(filt(seg(load(s/'s0871.wav'),16,51),65,14500),32,3))
 lower=norm(wrap(filt(seg(load(s/'s3430.flac'),14,49),55,320),32,3))
 x=surface+.29*lower
 # Smooth circular detector controls occasional high peaks without a seam in gain.
 n=len(x)
 env=maximum_filter1d(abs(x),size=145,mode='wrap')
 threshold=2.35*rms(x)
 gain=np.minimum(1.,(threshold/np.maximum(env,1e-12))**.88)
 x=x*gaussian_filter1d(gain,22,mode='wrap')
 x*=min(10**(-19.5/20)/rms(x),10**(-8.1/20)/max(abs(x)))
 p=out/'waterfall_crash_loop.ogg'
 subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',str(p)],input=x.astype('<f4').tobytes(),check=True)
 y=load(p);assert len(y)==n and np.all(np.isfinite(y)) and np.max(abs(y))<.9
 # Quantify continuity relative to adjacent in-clip samples, not merely peak.
 diff=np.abs(np.diff(y)); seam=abs(y[0]-y[-1]); assert seam < np.quantile(diff,.995)
 f,psd=welch(y,fs=SR,nperseg=8192)
 bands={f'{lo}-{hi}Hz':round(10*np.log10(np.sum(psd[(f>=lo)&(f<hi)])/np.sum(psd)),2) for lo,hi in [(30,120),(120,300),(300,1000),(1000,3000),(3000,10000)]}
 m={'origin':'Authentic public-domain falling-water source recordings from BigSoundBank. Dominant small river mill dam above-water recording plus quieter real waterfall hydrophone recording in the low band. Constructed ambience for the larger fantasy waterfall; not presented as an original giant cliff-waterfall recording. No third-party music, preview audio, or generic stream source.','sources':prov,'output':{'file':p.name,'sha256':sha(p),'duration_sec':len(y)/SR,'sample_rate':SR,'channels':1,'rms_dbfs':round(db(rms(y)),2),'peak_dbfs':round(db(max(abs(y))),2),'seam_jump_relative_rms_db':round(db(seam/rms(y)),2),'seam_delta_percentile':round(100*float(np.mean(diff<seam)),2),'spectrum_band_energy_db_relative_total':bands,'processing':'32s excerpts with 3s equal-power end-to-head overlap. Mild outdoor low rumble and upper hiss filtering; surface source 100% RMS, hydrophone added at 29% RMS. Transparent smooth wrap-aware transient reduction and capped gain. Godot runtime loop enabled.'}}
 (out/'waterfall_crash_sources.json').write_text(json.dumps(m,indent=2)+'\n')
 print(json.dumps(m['output'],indent=2))
if __name__=='__main__':main()
