#!/usr/bin/env python3
"""Create gameplay-ready bamboo variation atlas from exact original Poly Haven
CC0 4K maps; source images remain unchanged. Usage folder with Diffuse.jpg,
nor_gl.jpg, Rough.jpg. All four variants retain photographed grain/normal."""
import pathlib,hashlib,sys,json
from PIL import Image
import numpy as np
p=pathlib.Path(sys.argv[1])
expect={'Diffuse':'2d7892f3ff7456b39355159f659dc28a503466ba463239ec37fda888b2d8de54','nor_gl':'5a2a229c092095c6e656f87db1ef07d2e08dc445a8c2cb1efff378015c9da96a','Rough':'de7986e4e57e6cc9aca83242ca62ce484a259067adf969c73d263ab6d2404927'}
for k,v in expect.items():
 assert hashlib.sha256((p/(k+'.jpg')).read_bytes()).hexdigest()==v
im=Image.open(p/'Diffuse.jpg').convert('RGB');nr=Image.open(p/'nor_gl.jpg').convert('RGB');rr=Image.open(p/'Rough.jpg').convert('L')
C=np.asarray(im.resize((2048,512),Image.Resampling.LANCZOS),np.float32);N=np.asarray(nr.resize((2048,512),Image.Resampling.LANCZOS),np.float32);R=np.asarray(rr.resize((2048,512),Image.Resampling.LANCZOS),np.float32)
# dry split cane, honey-toned weathered cane, darker wet/aged bamboo, rattan wrapping
tones=np.array([[.98,.91,.79],[.84,.72,.51],[.68,.66,.49],[.54,.39,.24]],np.float32)
atlas=np.concatenate([np.clip(C*t,0,255) for t in tones],axis=0).astype(np.uint8)
norm=np.concatenate([N for _ in tones],axis=0).astype(np.uint8)
rough=np.concatenate([np.clip(R*.35+np.array([132,146,120,155])[i],0,255) for i in range(4)],axis=0).astype(np.uint8)
Image.fromarray(atlas).save(p/'bamboo_trap_color.jpg',quality=96,subsampling=0)
Image.fromarray(norm).save(p/'bamboo_trap_normal.png')
Image.fromarray(rough).save(p/'bamboo_trap_rough.jpg',quality=95)
print('2K variants, original 4K source checksums verified')
