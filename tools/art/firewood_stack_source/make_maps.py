from pathlib import Path
from PIL import Image, ImageFilter
import numpy as np
import argparse
parser=argparse.ArgumentParser(description="Prepare firewood maps from the pinned CC0 originals.")
parser.add_argument("sources", type=Path, help="Directory containing extracted bark/ and end/ archives")
parser.add_argument("out", type=Path, help="Working directory for generated output")
args=parser.parse_args()
src=args.sources
out=args.out/'maps';out.mkdir(parents=True,exist_ok=True)
for kind,prefix,n in [('bark','Bark014',1024),('end','TreeEnd004',1024)]:
 for style in ('Color','NormalGL','Roughness'):
  f=src/kind/f'{prefix}_4K-JPG_{style}.jpg'
  im=Image.open(f); im=im.resize((n,n),Image.Resampling.LANCZOS)
  im.save(out/f'{kind}_{style}.jpg',quality=91,subsampling=0)
# Recover the genuine wide and medium rings from TreeEnd004 in the exact
# photograph's registered coordinates. Remove only speckle smaller than
# the growth bands. Add a modest registered radial groove overlay so end grain
# stays readable on a normally lit game prop rather than only in the raw scan.
for kind in ['end']:
 c=Image.open(out/'end_Color.jpg').convert('RGB')
 gray=np.asarray(c.convert('L'),dtype=np.float32)
 smooth=np.asarray(c.convert('L').filter(ImageFilter.GaussianBlur(1.25)),dtype=np.float32)
 broad=np.asarray(c.convert('L').filter(ImageFilter.GaussianBlur(10.0)),dtype=np.float32)
 v,u=np.mgrid[:1024,:1024]/1024.
 x=u-2085/4096; y=v-2037/4096
 a=np.arctan2(y,x); r=np.sqrt((x*1.02)**2+(y*.98)**2)
 contour=r+.008*np.sin(a*2+r*9)+.003*np.sin(a*5)*np.minimum(r/.18,1.)
 ridge=(.5+.5*np.cos(contour*2*np.pi*45.+np.sin(contour*36)*1.2))**6
 detail=np.clip((smooth-broad)*1.20,-13,13)-ridge*24
 base=np.asarray(c.filter(ImageFilter.GaussianBlur(.8)),dtype=np.float32)
 base=base*np.array([.94,.89,.81])+detail[:,:,None]
 Image.fromarray(np.uint8(np.clip(base,0,255))).save(out/'end_Color.jpg',quality=92,subsampling=0)
# Contrast follows torn longitudinal channels, with color variation breaking
# at physically bowed knots rather than evenly repeating fine stripes.
N=1024; rng=np.random.default_rng(70231)
v,u=np.mgrid[:N,:N]/N
knot=((u-.48)**2/.029+(v-.42)**2/.065)
knot2=((u-.89)**2/.014+(v-.84)**2/.031)
f=(u+.025*np.sin(v*7.3+u*9)+.011*np.sin(v*19.+u*14.5)
 +.144*np.exp(-knot)*(u-.48)+.305*np.exp(-knot2)*(u-.89))
h=(.15*np.sin(f*54.+np.sin(v*5.)*.8)+.095*np.sin(f*145.+1.8*np.sin(v*7.2+u*7))
   +.063*np.sin(f*312.+np.sin(v*17.)*1.5)+.035*np.sin(f*598.+3*u))
h += .08*np.sin(f*21.+1.12*np.sin(v*5.))+rng.normal(0,.008,h.shape)
strip=(.5+.5*np.sin(13.*v+u*3.0))**2
grain=np.clip(.48+h*1.23+.08*np.sin(f*12.+v*2.1)+.08*strip,0,1)
low=np.array([77.,45.,24.]);high=np.array([175.,136.,84.])
col=low+grain[:,:,None]*(high-low)
col-=np.exp(-knot*7.)[:,:,None]*np.array([33.,25.,17.])
col+= (np.sin(2*np.pi*v*2.5+u*5)*np.sin(u*8.0))[:,:,None]*np.array([10.,8.,5.])
Image.fromarray(np.uint8(np.clip(col,0,255))).save(out/'split_Color.jpg',quality=92,subsampling=0)
nx=-np.gradient(h,axis=1)*3.8; ny=np.gradient(h,axis=0)*3.8
normal=np.stack([nx,ny,np.ones_like(h)],axis=-1)
normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
Image.fromarray(np.uint8((normal*.5+.5)*255)).save(out/'split_NormalGL.jpg',quality=94,subsampling=0)
Image.fromarray(np.uint8(np.clip(.74+h*.46,.56,.95)*255)).save(out/'split_Roughness.jpg',quality=89)
