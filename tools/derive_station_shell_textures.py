"""Derive the actual plaster and single-plank finishes from source atlas/pack."""
from pathlib import Path
import sys
from PIL import Image
import numpy as np
from scipy.ndimage import gaussian_filter
atlas,p=map(Path,sys.argv[1:]);p.mkdir(exist_ok=True,parents=True)
im=Image.open(atlas).convert('RGB')
# Exact authentic ivory plaster source swatch; mirrored natural color grain.
sw=im.crop((1183,944,1228,985)).resize((256,256),Image.Resampling.BICUBIC)
a=np.asarray(sw,dtype=np.float32)/255
tile=np.concatenate((np.concatenate((a,a[:,::-1]),1),np.concatenate((a[::-1],a[::-1,::-1]),1)),0)
rng=np.random.default_rng(1984);n=rng.normal(0,1,(512,512));fine=gaussian_filter(n,.8);coarse=gaussian_filter(n,6)
fine/=fine.std()+1e-8;coarse/=coarse.std()+1e-8
col=np.clip(tile+(fine*.007+coarse*.007)[...,None],0,1)
Image.fromarray(np.round(col*255).astype('uint8')).save(p/'station_lime_plaster.png',optimize=True)
h=gaussian_filter(tile.mean(2),1.2)-gaussian_filter(tile.mean(2),5)+fine*.012
gy,gx=np.gradient(h);normal=np.dstack((-gx*5.2,gy*5.2,np.ones_like(h)));normal/=np.linalg.norm(normal,axis=2)[...,None]
Image.fromarray(np.round((normal*.5+.5)*255).astype('uint8')).save(p/'station_lime_plaster_n.png',optimize=True)
a=np.asarray(Image.open(p/'timber.png').convert('RGB'),dtype=np.float32)
Image.fromarray(np.clip(a*np.array([.62,.59,.54]),0,255).astype('uint8')).save(p/'station_sapwood_frame.png',optimize=True)
rect=(100,10,337,75)
a=Image.open(p/'planks.png').crop(rect).rotate(90,expand=True).resize((192,512),Image.Resampling.LANCZOS).convert('RGB')
Image.fromarray(np.clip(np.asarray(a)*np.array([.71,.65,.60]),0,255).astype('uint8')).save(p/'station_walnut_planks.png',optimize=True)
a=Image.open(p/'planks_n.png').crop(rect).rotate(90,expand=True).resize((192,512),Image.Resampling.LANCZOS).convert('RGB')
n=np.asarray(a).astype('float32')/255*2-1;nx,ny,nz=n.transpose(2,0,1);rr=np.dstack([-ny,nx,nz]);rr/=np.linalg.norm(rr,axis=2)[...,None]
Image.fromarray(np.round((rr*.5+.5)*255).astype('uint8')).save(p/'station_walnut_planks_n.png',optimize=True)
