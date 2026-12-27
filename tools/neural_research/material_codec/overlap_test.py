"""Held-out spatial patch evaluation, including lapped material reconstruction.
Same learned decoder; four offset patch phases remove block seams. This is a codec,
not a generator: every test tile is encoded from its own true material maps.
"""
from pathlib import Path
import json
import numpy as np
from PIL import Image,ImageDraw,ImageFont
R=Path(__file__).resolve().parent; S=R.parent/'neural-shading/photographic_teacher'
M=[('Snow','snow_02','diff'),('Stone','rock_surface','diff'),('Wood','fine_grained_wood','col')]
def maps(stem,c):return np.concatenate([np.array(Image.open(S/f'{stem}_{c}_4k.jpg').convert('RGB')),np.array(Image.open(S/f'{stem}_nor_gl_4k.jpg').convert('RGB')),np.array(Image.open(S/f'{stem}_rough_4k.jpg').convert('L'))[:,:,None]],axis=2)
models={k:dict(np.load(R/f'weights{k}.npz')) for k in (16,32,64)}
def decode(a,k):
 h,w=a.shape[:2];m=models[k];B=m['basis'];b=a.reshape(h//8,8,w//8,8,7).transpose(0,2,1,3,4).reshape(-1,448).astype(np.float32)/255
 n=((b.reshape(-1,64,7)-m['mu'])/m['sigma']).reshape(-1,448);z=np.clip(np.rint(n@B/m['scale']),-127,127).astype(np.int8).astype(np.float32)*m['scale']
 p=z@B.T+np.maximum(z@m['W0']+m['B0'],0)@m['W1']+m['B1'];p=np.clip(p.reshape(-1,64,7)*m['sigma']+m['mu'],0,1)
 return p.reshape(h//8,w//8,8,8,7).transpose(0,2,1,3,4).reshape(h,w,7)
def overlap(a,k):
 w=np.sin(np.pi*(np.arange(8)+.5)/8)**2;w=(w[:,None]*w[None,:]);N,H=a.shape[:2];p=np.pad(a,((8,8),(8,8),(0,0)),mode='reflect')
 v=np.zeros(p.shape,np.float32);s=np.zeros(p.shape[:2],np.float32)
 for y in (0,4):
  for x in (0,4):
   z=p[y:y+N+8,x:x+H+8];w2=np.tile(w,(z.shape[0]//8,z.shape[1]//8))
   v[y:y+N+8,x:x+H+8]+=decode(z,k)*w2[:,:,None];s[y:y+N+8,x:x+H+8]+=w2
 return v[8:8+N,8:8+H]/np.maximum(s[8:8+N,8:8+H,None],1e-6)
def baseline(a):
 return np.stack([np.array(Image.fromarray(a[:,:,i]).resize((32,32),Image.Resampling.BOX).resize((128,128),Image.Resampling.BICUBIC))/255 for i in range(7)],-1)
def lit(x):
 n=x[:,:,3:6]*2-1;n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-6)
 l=np.array([-.48,-.25,.84]);l/=np.linalg.norm(l);h=np.array([-.25,-.13,.96]);r=x[:,:,6]
 return np.clip((x[:,:,:3]**2.2*(.3+.78*np.maximum(n@l,0)[:,:,None])+.07*np.maximum(n@h,0)[:,:,None]**(4+60*(1-r[:,:,None])))**(1/2.2),0,1)
def metric(a,b):
 d=(a-b)[8:-8,8:-8].reshape(-1,7);q=np.mean(d*d,axis=0);return np.array([-10*np.log10(q[:3].mean()),-10*np.log10(q[3:6].mean()),-10*np.log10(q[6]),np.abs(d).mean()])
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def t(d,p,s,n=17):d.text(p,s,font=ImageFont.truetype(font,n),fill='#e6ecf3')
C=232;canvas=Image.new('RGB',(5*(C+12)+12,3*(C+40)+96),'#141d29');d=ImageDraw.Draw(canvas)
t(d,(12,10),'NEURAL MATERIAL DETAIL | actual held-out 4K photo crops',23)
labels=['1K conventional','32-code neural','64-code neural','64-code lapped','4K source']
for j,n in enumerate(labels):t(d,(12+j*(C+12),51),n,16)
results={}
rng=np.random.default_rng(196)
for i,(name,stem,col) in enumerate(M):
 a=maps(stem,col);cs=[(y,x) for y in range(0,4096,128) for x in range(0,4096,128) if (x//128+3*(y//128))%5==4]
 errors={n:[] for n in labels[:-1]}
 for ix in rng.choice(len(cs),24,replace=False):
  y,x=cs[ix];crop=a[y:y+128,x:x+128];b=crop/255.
  for key,im in zip(labels,[baseline(crop),decode(crop,32),decode(crop,64),overlap(crop,16)]):errors[key].append(metric(im,b))
 results[name]={k:dict(zip(['rgb_psnr','normal_psnr','roughness_psnr','mae'],np.mean(v,axis=0).tolist())) for k,v in errors.items()}
 score=sorted([(np.std(a[y:y+128,x:x+128,3:5].astype(float)),y,x) for y,x in cs]);_,y,x=score[int(.85*len(score))];crop=a[y:y+128,x:x+128]
 for j,im in enumerate([baseline(crop),decode(crop,32),decode(crop,64),overlap(crop,16),crop/255.]):
  out=Image.fromarray((lit(im)*255+.5).astype('uint8')).resize((C,C),Image.Resampling.NEAREST);canvas.paste(out,(12+j*(C+12),82+i*(C+40)))
 t(d,(12,82+i*(C+40)+C+3),name+' • identical lighting • 128×128 true withheld source region',16)
 del a
canvas.save(R/'4K-Neural-Material-Lapped-Comparison.png')
(R/'overlap_metrics.json').write_text(json.dumps(results,indent=2))
print(json.dumps(results,indent=2))
