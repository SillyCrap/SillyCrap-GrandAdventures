"""Held-out high-resolution visual proof using frozen trained weights."""
import numpy as np
from PIL import Image,ImageDraw
from pathlib import Path
weights=np.load('weights_proxy64.npz');E=weights['E']
for file in sorted(Path('data_preview').glob('frame*.npz')):
 d=np.load(file); pos=d['pos'][...,:3];n=d['normal'][...,:3];n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-5)
 uv=d['uv'][...,:2];id=d['id'][...,0].astype(int).clip(0,4);light=np.broadcast_to(d['light'],pos.shape)
 view=d['camera']-pos;view/=np.maximum(np.linalg.norm(view,axis=-1,keepdims=True),1e-5)
 parts=[pos/4,n,uv,light,view,np.eye(5)[id][...,1:],(n*light).sum(-1,keepdims=True),d['visibility'][...,None]]
 for f in (1,2,4):parts.extend([np.sin(pos*f*np.pi),np.cos(pos*f*np.pi)])
 for f in (1,2,4,8,16):parts.extend([np.sin(uv*f*2*np.pi),np.cos(uv*f*2*np.pi)])
 x=np.concatenate(parts,-1).astype(np.float32); uv2=np.clip(uv,0,1)*63;lo=np.floor(uv2).astype(int);frac=uv2-lo
 h=np.zeros((*id.shape,8),np.float32)
 for dx,dy in [(0,0),(1,0),(0,1),(1,1)]:
  j=(id,np.minimum(lo[...,1]+dy,63),np.minimum(lo[...,0]+dx,63))
  coeff=(frac[...,0] if dx else 1-frac[...,0])*(frac[...,1] if dy else 1-frac[...,1])
  h+=E[j]*coeff[...,None]
 x=np.concatenate([x,h],-1)
 for j in range(3):
  x=x@weights[f'W{j}']+weights[f'B{j}']
  x=np.maximum(x,0) if j<2 else np.clip(x,0,1)
 rgb=np.clip(d['rgb'][...,:3],0,1); rgb=np.where(rgb<=.0031308,rgb*12.92,1.055*rgb**(1/2.4)-.055)
 # A geometry-only preview deliberately has no material maps, lights only a cheap normal cue
 palette=np.array([[.12,.18,.25],[.59,.42,.25],[.48,.53,.58],[.63,.29,.19],[.73,.78,.83]])
 raw=palette[id]*(.65+.35*np.maximum((n*light).sum(-1,keepdims=True),0))
 mask=d['rgb'][...,3:4]
 canvas=Image.new('RGB',(2304,530),(21,26,35));draw=ImageDraw.Draw(canvas)
 for j,(img,name) in enumerate(zip([raw,x,rgb],['1. Bare geometry + cheap normal cue','2. Neural materials + light / shadows','3. Original high-quality offline reference'])):
  img=img*mask+np.array([.12,.18,.25])*(1-mask)
  im=Image.fromarray((np.clip(img,0,1)*255+.5).astype('uint8'))
  canvas.paste(im,(j*768,50));draw.text((j*768+20,16),name,fill='white')
 canvas.save('Neural_Rendering_'+file.stem+'.png')
 print(file.stem,'OK')
