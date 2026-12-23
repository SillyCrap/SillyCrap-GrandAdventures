"""Generate original seamless PBR art: fantasy vessel, no source imagery."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
D=Path(sys.argv[1])/'maps';D.mkdir(parents=True,exist_ok=True)
N=1024
y,x=np.mgrid[:N,:N]/N
rng=np.random.default_rng(412821)
def band(k,j,s):return np.sin(2*np.pi*(k*x+j*y)+s)
def vf(freq):
 t=np.zeros_like(x)
 for _ in range(11):
  a,b=rng.integers(-freq,freq+1,size=2);t+=band(a,b,rng.uniform(0,6.283))
 return t/3.5
n=[vf(s) for s in [4,13,42,104,197]]
def save(role,name,a):
 Image.fromarray(np.uint8(np.clip(a,0,255))).save(D/f'{role}_{name}.jpg',quality=94,subsampling=0)
for role in ['copper','brass','wood','ceramic']:
 grain=band(92,1,1.1*band(7,3,.9)+.7*band(16,5,0))
 fleck=rng.normal(0,1,x.shape)
 slope=n[0]*.60+n[1]*.23+n[2]*.16
 if role in ['copper','brass']:
  oxid=np.clip((slope-.15)*1.27,0,1)
  col=(171,86,53) if role=='copper' else (183,132,61)
  aged=(39,81,73) if role=='copper' else (74,69,43)
  a=np.asarray(col)*(1-oxid[...,None])+np.asarray(aged)*oxid[...,None]
  a+=(n[2]*7+n[3]*3+fleck*1.9)[...,None]
  h=.051*n[2]+.017*n[3]+.008*grain+.006*n[4]
  rough=np.clip(.42+oxid*.35+.075*n[1]+.065*n[3],.20,.82)
 elif role=='wood':
  fig=band(38,0,.8*band(3,1,.4)+.34*band(9,3,0))
  a=np.array([77,52,35])+(slope*22+n[2]*6+grain*4+fig*10)[...,None]*[1,.77,.49]
  h=.07*fig+.034*n[2]+.028*grain
  rough=np.clip(.82+n[2]*.073,.66,.95)
 else:
  q=np.clip(y*3-1.25+.2*band(5,0,.7*band(3,2,0))+.12*n[1],0,1)
  a=np.array([85,64,48])*(1-q[...,None])+np.array([72,108,91])*q[...,None]
  a+=(n[1]*12+n[2]*4+n[4]*2)[...,None]
  h=.04*n[2]+.032*n[3]
  rough=np.clip(.78-q*.43+n[2]*.05,.25,.89)
 a=a+np.zeros((*x.shape,3))
 save(role,'Color',a)
 p=np.stack([-np.gradient(h,axis=1)*8,np.gradient(h,axis=0)*8,np.ones_like(h)],axis=-1)
 p/=np.linalg.norm(p,axis=-1,keepdims=True);save(role,'Normal',(p*.5+.5)*255)
 save(role,'Roughness',255*rough)

