"""Original authored material maps for the fictional Dragon King's Vault. No external textures."""
from pathlib import Path
from PIL import Image,ImageFilter
import numpy as np
r=np.random.default_rng(209347);N=1024;out=Path('assets/textures/dungeons');out.mkdir(parents=True,exist_ok=True)
def noise(scale):
 a=np.uint8(r.uniform(0,255,(scale,scale)))
 x=np.asarray(Image.fromarray(a).resize((N,N),Image.Resampling.BICUBIC),dtype=float)/255
 return (x-.5)
m=noise(8)*.68+noise(29)*.33+noise(79)*.11+noise(255)*.07
fine=noise(132)*.13+noise(420)*.04
patina=np.clip(m*2.2+.18,0,.88)
base=np.array([133.,150.,122.]);oxide=np.array([52.,83.,70.])
jade=base*(1-patina[...,None])+oxide*patina[...,None]+(noise(54)*8+fine*24)[...,None]
stone=np.array([164.,165.,151.])+(m*65+noise(31)*10+fine*19)[...,None]
gold=np.array([189.,146.,75.])+(m*41+fine*20)[...,None]
for name,col,height in [('dragon_jade',jade,m*.18+fine*.11),('vault_stone',stone,m*.25+fine*.16),('vault_bronze',gold,m*.12+fine*.10)]:
 Image.fromarray(np.uint8(np.clip(col,0,255))).save(out/(name+'_albedo.png'))
 dy,dx=np.gradient(height);n=np.stack([-dx*16.,dy*16.,np.ones_like(dx)],axis=-1);n/=np.linalg.norm(n,axis=-1,keepdims=True)
 Image.fromarray(np.uint8(np.clip((n*.5+.5)*255,0,255))).save(out/(name+'_normal.png'))
