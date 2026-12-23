"""Prepare derivative wood color and authored relief/roughness from CC0 chair image."""
import sys
from pathlib import Path
from PIL import Image, ImageFilter
import numpy as np
source,out=Path(sys.argv[1]),Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
crop=Image.open(source).convert("RGB").crop((1050,2550,2160,3500)).resize((1024,2048),Image.Resampling.LANCZOS)
im=np.asarray(crop,dtype=np.float32)/255.0
h,w=im.shape[:2]; yy,xx=np.mgrid[0:h,0:w]; u=xx/(w-1);v=1-yy/(h-1)
# Worn valleys and wet bottom reached by repeated laundry.
band=np.clip(np.minimum((v-.10)/.06,(.83-v)/.06),0,1)*np.clip(np.minimum((u-.07)/.08,(.93-u)/.08),0,1)
wear=band*(.5+.5*np.cos(2*np.pi*((v-.10)/.73*24)))**2
wet=np.exp(-v*8)*(.75+.25*np.sin(14*u+v*5)**2)
im=np.clip((im**.82)*np.array([1.13,1.10,1.04])[None,None,:]*(1+.18*wear[:,:,None])*(1-.34*wet[:,:,None]),0,1)
Image.fromarray(np.uint8(im*255),"RGB").save(out/"washboard_color.jpg",quality=94,subsampling=0)
gray=np.asarray(Image.fromarray(np.uint8(np.mean(im,axis=2)*255)).filter(ImageFilter.GaussianBlur(.75)),dtype=np.float32)/255
gy,gx=np.gradient(gray); n=np.stack([-gx*3,gy*3,np.ones_like(gx)],axis=-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
Image.fromarray(np.uint8((n*.5+.5)*255),"RGB").save(out/"washboard_normal.png")
rough=np.clip(.77-.25*wear-.25*wet+.1*(gray-.4),.23,.9)
Image.fromarray(np.uint8(rough*255),"L").convert("RGB").save(out/"washboard_roughness.jpg",quality=95)
