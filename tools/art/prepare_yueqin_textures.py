"""Texture crop from The Met public-domain digitisation, object 89.4.53.
No inscription/strings are baked into wood. Original photo is preserved; the
cropped grain is not a calibrated material scan. Authored roughness/normal.
"""
import sys, pathlib, hashlib, numpy as np
from PIL import Image, ImageOps, ImageFilter
root=pathlib.Path(sys.argv[1]); source=root/'met-3.jpg'; assert hashlib.sha256(source.read_bytes()).hexdigest()=='f1937771237266cc7f1c6346c4047481ddd18890f6c9648743122cf3b5a22a2b', 'Use exact Met public-domain front photograph'; im=Image.open(source).convert('RGB'); crop=im.crop((1730,2240,2120,3050)); mirror=Image.new('RGB',(780,810)); mirror.paste(crop,(0,0));mirror.paste(ImageOps.mirror(crop),(390,0));mirror=mirror.resize((1024,1024),Image.Resampling.LANCZOS)
a=np.asarray(mirror,dtype=float)/255; y=np.mean(a,axis=2); blur=np.array(Image.fromarray((y*255).astype('uint8')).filter(ImageFilter.GaussianBlur(22)),float)/255
# Remove low-frequency studio-light variation but preserve the real grain.
a=np.clip(a*(.86+.14*np.median(blur)/np.maximum(blur,.1))[:,:,None],0,1)
variants={'wutong':a,'rosewood':np.clip(a*np.array([.71,.55,.52]),0,1),'ebonized':np.clip(a*np.array([.44,.33,.29]),0,1)}
for name, rgb in variants.items():Image.fromarray((rgb*255).astype('uint8'),'RGB').save(root/(name+'.jpg'),quality=96,subsampling=0)
# Fine photographic grain-derived normal, a subtle artist interpretation, not a depth scan.
hi=y-np.asarray(Image.fromarray((y*255).astype('uint8')).filter(ImageFilter.GaussianBlur(2)),float)/255;gy,gx=np.gradient(hi);n=np.stack([-gx*3,-gy*3,np.ones(gx.shape)],axis=-1);n/=np.linalg.norm(n,axis=-1)[:,:,None];Image.fromarray(np.clip((n*.5+.5)*255,0,255).astype('uint8'),'RGB').save(root/'wood_normal.png')
