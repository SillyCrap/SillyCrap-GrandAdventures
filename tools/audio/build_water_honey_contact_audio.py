#!/usr/bin/env python3
"""Reproduce game assets from exact CC0 lossless originals in --sources.
Requirements: ffmpeg/libvorbis, ffprobe, numpy, scipy. Originals are not shipped.
"""
import argparse, pathlib, subprocess, hashlib, json, re
import numpy as np
from scipy.signal import butter,sosfiltfilt,resample_poly
SR=48000
SOURCES={
'mountain.flac':'mountain.html',
'small.flac':'small-stream-4-s1354.html',
'simmer.wav':'petit-bouillon-dans-une-marmite-s0492.html',
'swirl.wav':'water-swirls-and-flow-s0245.html',
'mud.wav':'steps-in-the-mud-s0495.html',
'snow.flac':'steps-in-the-snow-3-s3363.html',
'gravel.flac':'footsteps-on-gravels-4-s3216.html',
'rocks.flac':'fall-of-stone-s1022.html',
'metal.wav':'tin-can-2-s0247.html',
'wood_metal.wav':'wooden-stick-on-bars-s0995.html',
's0362.wav':'great-page-that-turns-1-s0362.html',
's2192.flac':'thermostat-2-s2192.html',
's3428.flac':'water-blop-2-s3428.html'
}
def sha(path): return hashlib.sha256(path.read_bytes()).hexdigest()
def cmd(c): return subprocess.check_output(c)
def load(p):
 return np.frombuffer(cmd(['ffmpeg','-v','error','-i',str(p),'-ac','1','-ar',str(SR),'-c:a','pcm_f32le','-f','f32le','-']),dtype='<f4').astype(float)
def filt(x,lo=65,high=15000):
 return sosfiltfilt(butter(3,[lo,high],btype='bandpass',fs=SR,output='sos'),x)
def rms(x): return np.sqrt(np.mean(x*x))
def db(x): return float(20*np.log10(max(x,1e-12)))
def level(x,target,peak=-5):
 x=x*(10**(target/20)/max(rms(x),1e-9))
 return x*min(1,10**(peak/20)/max(np.max(np.abs(x)),1e-9))
def fade(x,attack=.025,release=.08):
 x=x.copy(); n=min(round(attack*SR),len(x)//2); m=min(round(release*SR),len(x)//2)
 if n: x[:n]*=np.sin(np.linspace(0,np.pi/2,n))**2
 if m: x[-m:]*=np.cos(np.linspace(0,np.pi/2,m))**2
 return x
def at(x,s,t): return x[int(s*SR):int(t*SR)]
def loop(x,duration,overlap=1.8):
 l=round(duration*SR); n=round(overlap*SR)
 assert len(x)>=l+n and l>n
 # start with original at +n. Last n crossfade into source head, so loop
 # closes at the next contiguous original sample without a gain dip.
 a=np.linspace(0,np.pi/2,n,endpoint=False)
 return np.r_[x[n:l],x[l:l+n]*np.cos(a)**2+x[:n]*np.sin(a)**2]
def slow(x,up,down): return resample_poly(x,up,down)
def transient(x,seconds,avoid=(),attack=.015,release=.09):
 n=int(seconds*SR); hop=int(.02*SR)
 e=np.array([rms(x[i:i+n]) for i in range(0,max(1,len(x)-n+1),hop)])
 ix=sorted(range(len(e)),key=lambda i:(-e[i],i))
 for i in ix:
  k=i*hop
  if all(k+n<=a or k>=b for a,b in avoid):
   return fade(x[k:k+n],attack,release),(k,k+n)
 raise ValueError('No independent transient')
def short_source(x,duration,lo,hi,target=-19,peak=-6,avoid=(),attack=.015,release=.07):
 clip,span=transient(filt(x,lo,hi),duration,avoid,attack,release)
 return level(clip,target,peak),span
def save(out,name,x,q=6):
 path=out/(name+'.ogg')
 subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a',str(q),str(path)],input=x.astype('<f4').tobytes(),check=True)
 z=load(path)
 assert len(z)>100 and np.all(np.isfinite(z)) and np.max(np.abs(z))<.95
 return dict(file=path.name,seconds=round(len(z)/SR,3),sample_rate_hz=SR,channels=1,rms_dbfs=round(db(rms(z)),2),peak_dbfs=round(db(np.max(np.abs(z))),2),sha256=sha(path))
def ffmeta(p):
 return json.loads(cmd(['ffprobe','-v','error','-show_entries','stream=codec_name,sample_rate,channels,bits_per_sample,bits_per_raw_sample,duration','-of','json',str(p)]))['streams'][0]
def metadata(p,s):
 html=s.read_text()
 assert 'CC0 (public domain)' in html
 a=next(a for a in (json.loads(k) for k in re.findall(r'<script type="application/ld\+json">(.*?)</script>',html,re.S)) if a.get('@type')=='AudioObject')
 codec=ffmeta(p)
 fmt='audio/flac' if p.suffix=='.flac' else 'audio/wav'
 url=next(e['contentUrl'] for e in a['encoding'] if e['encodingFormat']==fmt)
 byline=re.search(r'<strong>Author</strong>: (.*?)<br>',html)
 return dict(title=a['name'].split(' — ')[0],description=a['description'],author=re.sub('<[^>]+>','',byline.group(1)) if byline else a['author']['name'],page=a['url'],download=url,license='CC0-1.0',license_page=a['license'],sha256=sha(p),metadata=codec)
def main():
 ap=argparse.ArgumentParser(); ap.add_argument('--sources',required=True,type=pathlib.Path); ap.add_argument('--out',required=True,type=pathlib.Path); a=ap.parse_args()
 s=a.sources; out=a.out; out.mkdir(parents=True,exist_ok=True)
 x={name:load(s/name) for name in SOURCES}
 provenance={name:metadata(s/name,s/page) for name,page in SOURCES.items()}
 records=[]
 def publish(name,y,src,notes):
  m=save(out,name,y); m.update(sources=src,processing=notes); records.append(m)
  return m
 y=level(loop(filt(at(x['mountain.flac'],42,110),75,13000),64,3),-24)
 publish('water_mountain_stream',y,['mountain.flac'],'Continuous 64-second real mountain brook; mono fold, gentle rumble/high-end filter, three-second overlap crossfade; loop enabled by runtime.')
 y=level(loop(filt(at(x['small.flac'],18,86),80,14500),64,3),-24)
 publish('water_soft_stream',y,['small.flac'],'Continuous 64-second small mountain stream; mono fold, gentle filters, three-second overlap; near/soft freshwater. No duplicated layers.')
 # Thick liquid bed: gently simmering broth slowed, softened with low-passed actual
 # small creek undercurrent and occasional wet mud gurgles. No claim of real honey.
 sim=level(filt(slow(at(x['simmer.wav'],.8,12.5),3,2),90,2400),-27)
 # deterministic, smoothly joined two overlapping simmer passes of different speeds
 sim2=level(filt(slow(at(x['simmer.wav'],1.3,12.8),2,1),100,1850),-32)
 length=40; t=np.arange(length*SR)
 a1=loop(np.tile(sim,4)[:int((length+2)*SR)],length,2)
 a2=loop(np.tile(sim2,3)[:int((length+2)*SR)],length,2)
 # soften repeats by offsetting/slowly alternating natural layers, periodic mod envelope
 b=level(loop(filt(at(x['small.flac'],45,88),80,1300),40,2),-34)
 bed=a1*(.80+.20*np.sin(2*np.pi*t/(length*SR)))+a2*(.85+.15*np.cos(6*np.pi*t/(length*SR)))+b
 # replace tiled discontinuities at inner joins with short Hann crossfades via
 # a dedicated seamless repeat for each simmer source.
 def repeat(source,shift):
  n=len(source); k=min(int(.5*SR),n//6)
  p=np.cos(np.linspace(0,np.pi/2,k))**2
  q=1-p
  cycle=np.r_[source[k:n-k],source[n-k:]*p+source[:k]*q]
  cyc=np.tile(cycle,int(np.ceil((length*SR+shift+2*SR)/len(cycle)))+1)
  return loop(cyc[shift:shift+(length+2)*SR],length,2)
 bed=repeat(sim,0)*(.80+.20*np.sin(2*np.pi*t/(length*SR)))+repeat(sim2,SR*3)*(.85+.15*np.cos(6*np.pi*t/(length*SR)))+b
 publish('honey_pond_bed',level(bed,-25),['simmer.wav','small.flac'],'Constructed viscous fantasy-honey ASMR bed, not literal honey: slowed simmer at 2 ratios, dark filtered actual small-stream undercurrent, periodic slow modulation; 40s crossfaded loop, with separate wet pops.')
 # Honey pops are isolated wet mud and water swirls, stretched in pitch and softened.
 for j,(src,ratio,dur) in enumerate([('mud.wav',(3,2),.54),('swirl.wav',(4,3),.58)],1):
  z=slow(x[src],*ratio)
  y,span=short_source(z,dur,110,4300,-21,-8,attack=.01,release=.12)
  publish(f'honey_pond_pop_{j:02d}',y,[src],f'Processed wet-liquid Foley (not real honey), stretch {ratio[0]}/{ratio[1]}, {span[0]/SR:.3f}s extraction, rounded low-pass and fades; one-shot.')
 # Wet pop resonance for character swap: hydrophone immersion original, softened.
 y,span=short_source(x['s3428.flac'],min(.48,len(x['s3428.flac'])/SR*.9),90,5500,-19,-8,attack=.006,release=.08)
 publish('ui_character_plop',y,['s3428.flac'],f'Water blop trim {span[0]/SR:.3f}s; mono; gentle fades; one-shot.')
 for src,key,target,hi,dur in [('s0362.wav','ui_page_turn',-22,10000,.95),('s2192.flac','ui_menu_click',-23,8000,.18)]:
  sec=min(dur,len(x[src])/SR*.95)
  y,span=short_source(x[src],sec,110,hi,target,-9,attack=.003,release=min(.06,sec/3))
  publish(key,y,[src],f'Tactile source trim {span[0]/SR:.3f}s; mono; short edge fades, one-shot.')
 for src,base,dur,lo,hi in [('snow.flac','contact_snow',.52,90,11500),('gravel.flac','contact_gravel',.48,100,11000),('rocks.flac','contact_rocks',.48,90,9500)]:
  avoid=[]
  for j in [1,2]:
   y,span=short_source(x[src],dur,lo,hi,-20,-8,avoid)
   avoid.append((span[0]-SR,span[1]+SR))
   publish(f'{base}_{j:02d}',y,[src],f'Independent contact crunch/shuffle trim {span[0]/SR:.3f}s; mono and tapers; one-shot. Snow original is snow footstep, not literal hand scoop.')
 for src,key,dur in [('metal.wav','contact_metal_01',.48),('wood_metal.wav','contact_wood_metal_01',.38)]:
  y,span=short_source(x[src],dur,100,9000,-22,-9)
  publish(key,y,[src],f'Tactile contact trim {span[0]/SR:.3f}s; mono and taper, one-shot; original recording of metal tin or wood striking metal.')
 out.joinpath('water_honey_contact_sources.json').write_text(json.dumps(dict(license='All source pages explicitly identify CC0. Source recordings are not redistributed here; derived clips are mono to support engine 3D panning. No music/speech intentionally added. Native source fidelity is stated per recording; 44.1k sources resampled for uniform runtime format.',sources=provenance,outputs=records),indent=2)+'\n')
 for m in records: print(m['file'],m['seconds'],m['rms_dbfs'],m['peak_dbfs'])
if __name__=='__main__': main()
