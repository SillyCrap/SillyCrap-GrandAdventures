"""Original UV glaze design; actual grain crops from Cleveland CC0 2017.17 TIFF.
Photo color is not a calibrated scan; roughness and fine relief are authored."""
import sys
from pathlib import Path
from PIL import Image,ImageFilter
import numpy as np
source,out=Path(sys.argv[1]),Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
im=Image.open(source).convert('RGB');scale=im.height/850
N=2048
def tile(box, nx,ny):
 p=im.crop(tuple(round(x*scale) for x in box)).resize((int(np.ceil(N/nx)),int(np.ceil(N/ny))),Image.Resampling.LANCZOS)
 a=np.asarray(p,dtype=np.float32)/255.
 rows=[]
 for j in range(ny):
  line=[]
  for i in range(nx):
   b=a[:,::-1] if i%2 else a
   if j%2:b=b[::-1]
   line.append(b)
  rows.append(np.concatenate(line,axis=1))
 return np.concatenate(rows,axis=0)[:N,:N]
brown=tile((280,617,448,690),4,8)
ash=tile((377,337,438,394),6,6)
clay=tile((284,739,440,766),3,14)
y,x=np.mgrid[0:N,0:N];u=x/(N-1);v=1-y/(N-1)
def sigmoid(t):return np.clip(t,0,1)**2*(3-2*np.clip(t,0,1))
# Uneven ash splash boundary, not replicated photograph; varied rounded drips.
low=.705+.025*np.sin(u*2*np.pi*5+.8)+.013*np.sin(u*2*np.pi*11+.32)
rng=np.random.default_rng(201717)
centres=np.array([.01,.052,.12,.179,.249,.319,.39,.438,.507,.58,.66,.719,.789,.86,.928,.973])
lengths=np.array([.235,.09,.36,.15,.30,.12,.44,.18,.12,.29,.22,.39,.09,.33,.17,.11])
for c,d in zip(centres,lengths):
 w=rng.uniform(.012,.035);dist=np.abs((u-c+.5)%1-.5)
 bell=np.sqrt(np.maximum(0.,1.-(dist/w)**2))
 low-=d*bell
low=np.maximum(low,.26)
low+=.004*np.sin(u*2*np.pi*61+v*20)+.002*np.sin(u*2*np.pi*113+v*39)
top=.795+.024*np.sin(u*2*np.pi*4+.7)+.009*np.cos(u*2*np.pi*15)
mask=sigmoid((v-low)/.014)*sigmoid((top-v)/.018)
rim=sigmoid((v-(.970+.012*np.sin(u*2*np.pi*5)+.007*np.sin(u*2*np.pi*13)))/.014)*(.65+.35*np.sin(u*2*np.pi*4+.1)**2)
mask=np.maximum(mask,rim)
clayline=.125+.015*np.sin(2*np.pi*u*3)+.006*np.cos(2*np.pi*u*9)
bare=sigmoid((clayline-v)/.011)
col=(brown**.88)*(1-mask[...,None])+ash**.90*mask[...,None]
col=col*(1-bare[...,None])+clay**.97*bare[...,None]
# Smoothly match U edge (both are periodic shape; photographic grain mirrored).
col[:,-1,:]=col[:,0,:]
rgb=np.clip(col,0,1)
Image.fromarray(np.uint8(rgb*255),'RGB').save(out/'stoneware_color.jpg',quality=94,subsampling=0)
rough=np.clip(.32+.13*mask+.48*bare+.10*(rgb.mean(2)-.45),.25,.9)
rough[:,-1]=rough[:,0]
Image.fromarray(np.uint8(rough*255),'L').convert('RGB').save(out/'stoneware_roughness.jpg',quality=95)
grain=np.asarray(Image.fromarray(np.uint8(rgb.mean(2)*255)).filter(ImageFilter.GaussianBlur(.6)),dtype=np.float32)/255
gy,gx=np.gradient(grain); norm=np.stack([-gx*1.2,gy*1.2,np.ones_like(gx)],axis=-1);norm/=np.linalg.norm(norm,axis=-1,keepdims=True)
norm[:,-1]=norm[:,0]
Image.fromarray(np.uint8((norm*.5+.5)*255),'RGB').save(out/'stoneware_normal.png')
