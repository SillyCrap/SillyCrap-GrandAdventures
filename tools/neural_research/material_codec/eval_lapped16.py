"""Test learned overlapping codes on identical held-out photo areas."""
from pathlib import Path
import numpy as np,json
from PIL import Image,ImageDraw,ImageFont
R=Path(__file__).resolve().parent
# Import the function definitions only, not prior evaluation loop.
exec((R/'overlap_test.py').read_text().split("C=232;canvas=")[0])
models16={k:dict(np.load(R/f'lapped16_weights{k}.npz')) for k in (64,128)}
def dec16(z,k):
 h,w=z.shape[:2];m=models16[k];B=m['basis']
 b=z.reshape(h//16,16,w//16,16,7).transpose(0,2,1,3,4).reshape(-1,1792).astype(np.float32)/255
 n=((b.reshape(-1,256,7)-m['mu'])/m['sigma']).reshape(-1,1792);p=np.clip(np.rint(n@B/m['scale']),-127,127).astype(np.int8).astype(np.float32)*m['scale']
 out=p@B.T+np.maximum(p@m['W0']+m['B0'],0)@m['W1']+m['B1'];out=np.clip(out.reshape(-1,256,7)*m['sigma']+m['mu'],0,1)
 return out.reshape(h//16,w//16,16,16,7).transpose(0,2,1,3,4).reshape(h,w,7)
def lap16(a,k):
 w=np.sin(np.pi*(np.arange(16)+.5)/16)**2;w=w[:,None]*w[None,:]
 N,H=a.shape[:2];p=np.pad(a,((16,16),(16,16),(0,0)),mode='reflect');out=np.zeros(p.shape,np.float32);s=np.zeros(p.shape[:2],np.float32)
 for y in (0,8):
  for x in (0,8):
   z=p[y:y+N+16,x:x+H+16];w2=np.tile(w,(z.shape[0]//16,z.shape[1]//16))
   out[y:y+N+16,x:x+H+16]+=dec16(z,k)*w2[:,:,None];s[y:y+N+16,x:x+H+16]+=w2
 return out[16:16+N,16:16+H]/np.maximum(s[16:16+N,16:16+H,None],1e-6)
C=240;canv=Image.new('RGB',(5*(C+12)+12,3*(C+40)+100),'#141d29');d=ImageDraw.Draw(canv)
t(d,(12,10),'SEAMLESS NEURAL TEXTURE TEST | 4K photo material crops',23)
labels=['1K resize','8×8 64-code','16×16 lapped64','16×16 lapped128','4K reference']
for j,n in enumerate(labels):t(d,(12+j*(C+12),51),n,16)
rng=np.random.default_rng(196);report={}
for i,(name,stem,col) in enumerate(M):
 a=maps(stem,col);cs=[(y,x) for y in range(0,4096,128) for x in range(0,4096,128) if (x//128+3*(y//128))%5==4];errors={n:[] for n in labels[:-1]}
 for ix in rng.choice(len(cs),24,replace=False):
  y,x=cs[ix];crop=a[y:y+128,x:x+128];b=crop/255.
  for key,im in zip(labels,[baseline(crop),decode(crop,64),lap16(crop,64),lap16(crop,128)]):errors[key].append(metric(im,b))
 report[name]={k:dict(zip(['rgb_psnr','normal_psnr','roughness_psnr','mae'],np.mean(v,axis=0).tolist())) for k,v in errors.items()}
 score=sorted([(np.std(a[y:y+128,x:x+128,3:5].astype(float)),y,x) for y,x in cs]);_,y,x=score[int(.85*len(score))];crop=a[y:y+128,x:x+128]
 for j,im in enumerate([baseline(crop),decode(crop,64),lap16(crop,64),lap16(crop,128),crop/255.]):
  pic=Image.fromarray((lit(im)*255+.5).astype('uint8')).resize((C,C),Image.Resampling.NEAREST);canv.paste(pic,(12+j*(C+12),82+i*(C+40)))
 t(d,(12,82+i*(C+40)+C+3),name+' • identical analytical lighting • true held-out photo region',16);del a
canv.save(R/'4K-Seamless-Neural-Comparison.png')
(R/'lapped16_eval_metrics.json').write_text(json.dumps(report,indent=2));print(json.dumps(report,indent=2))
