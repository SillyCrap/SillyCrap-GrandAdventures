"""Compare heldout full/bare/teacher images including independent dynamic
scarf trajectory and 768² heldout resolution extension. CPU inference only."""
import os
os.environ.setdefault('OPENBLAS_NUM_THREADS','2')
from pathlib import Path
import numpy as np,json
from PIL import Image,ImageDraw,ImageFont
w=Path(__file__).parent
def norm(v):return v/np.maximum(1e-6,np.linalg.norm(v,axis=-1,keepdims=True))
def srgb(v):
 v=np.clip(v,0,1);return np.where(v<=.0031308,12.92*v,1.055*np.power(v,1/2.4)-.055)
def features(d,full):
 pos=np.clip(d['pos'][...,:3],-1.5,1.5);normal=norm(d['normal'][...,:3]);rest=(d['rest'][...,:3]-.5)*4
 uv=np.mod(d['uv'][...,:2],1).astype('f');cls=np.rint(d['id'][...,0]).astype('int32').clip(0,6)
 light=np.broadcast_to(d['light'],pos.shape);view=norm(d['camera']-pos)
 phase=float(d['phase']);phase=np.broadcast_to([np.sin(phase*2*np.pi),np.cos(phase*2*np.pi),float(d['action'])],pos.shape)
 x=[pos,normal,light,view,np.eye(7,dtype='f')[cls][...,1:],(normal*light).sum(-1,keepdims=True),phase]
 for s in [1,2,4]:x.extend([np.sin(pos*s*np.pi),np.cos(pos*s*np.pi)])
 if full:
  x.extend([rest,uv])
  for s in [1,2,4,8]:x.extend([np.sin(rest*s*np.pi),np.cos(rest*s*np.pi),np.sin(uv*s*2*np.pi),np.cos(uv*s*2*np.pi)])
 mask=(cls>0)&(d['rgb'][...,3]>.985)&np.isfinite(d['pos'][...,0])
 return np.concatenate(x,-1).astype('f'),srgb(d['rgb'][...,:3]).astype('f'),cls,uv,mask
def render(d,mode):
 weights=np.load(w/f'weights_{mode}.npz');full=mode=='full';E=weights['E'];G=int(weights['grid']);C=E.shape[-1]
 def run(x,cl,uv):
  if C:
   f=uv*(G-1);lo=np.floor(f).astype('int32');f=f-lo;h=np.zeros((len(x),C),np.float32)
   for u,v in [(0,0),(1,0),(0,1),(1,1)]:
    ix=cl*G*G+np.minimum(lo[:,1]+v,G-1)*G+np.minimum(lo[:,0]+u,G-1);co=((f[:,0] if u else 1-f[:,0])*(f[:,1] if v else 1-f[:,1])).astype('f')
    h+=E[ix]*co[:,None]
   x=np.concatenate([x,h],axis=1)
  for j in range(3):x=x@weights['W'+str(j)]+weights['B'+str(j)];x=np.maximum(x,0) if j<2 else x
  return np.clip(x,0,1)
 X,Y,I,U,M=features(d,full);xx=X[M];ii=I[M];uu=U[M]
 pred=np.zeros_like(Y);pred[M]=np.concatenate([run(xx[i:i+8192],ii[i:i+8192],uu[i:i+8192]) for i in range(0,len(xx),8192)])
 return pred,Y,I,M
def rgb(a,m):
 return Image.fromarray(np.uint8(np.clip(np.where(m[...,None],a,[.12,.16,.20]),0,1)*255+.5))
def score(pred,y):
 e=pred-y;return len(e),float(np.sum(abs(e))),float(np.sum(e*e))
def summarize(v):
 n=sum(i[0] for i in v);mae=sum(i[1] for i in v)/(n*3);mse=sum(i[2] for i in v)/(n*3);return dict(pixels=n,mae=mae,mse=mse,psnr_db=-10*np.log10(max(mse,1e-12)))
results={}
for mode in ['full','bare']:
 sets={k:[] for k in ['all','static','moving_cloth','scarf_all','scarf_moving','coat_body','neck_repair']}
 for f in sorted((w/f'pred_{mode}').glob('frame_*_pixels.npz')):
  # Preliminary pilot may have produced same file names; train manifests
  # ensure every heldout frame is part of the final split.
  with np.load(f) as d:
   pp=d['prediction'];y=d['teacher'];m=d['mask'];cls=d['cls'];flag=int(f.stem.split('_')[1])>=96
   sets['all'].append(score(pp[m],y[m]));sets['moving_cloth' if flag else 'static'].append(score(pp[m],y[m]))
   for cls_id,k in [(1,'coat_body'),(2,'neck_repair'),(3,'scarf_all')]:
    mm=m&(cls==cls_id)
    if mm.any():
     sets[k].append(score(pp[mm],y[mm]))
     if cls_id==3 and flag:sets['scarf_moving'].append(score(pp[mm],y[mm]))
 results[mode]={k:summarize(v) for k,v in sets.items() if v}
(w/'full_image_metrics.json').write_text(json.dumps(results,indent=2));print(json.dumps(results,indent=2))
fontroot='/usr/share/fonts/truetype/dejavu/DejaVuSans'
f1=ImageFont.truetype(fontroot+'-Bold.ttf',24);f2=ImageFont.truetype(fontroot+'.ttf',16)
def panel(rows,name,scale=384):
 canvas=Image.new('RGB',(scale*3,len(rows)*(scale+32)+89),(18,26,35));draw=ImageDraw.Draw(canvas)
 draw.text((12,6),'LARRY • Neural appearance on original moving geometry',font=f1,fill=(241,222,186))
 for j,label in enumerate(['Cycles ray-traced teacher','Full learned appearance','Bare learned geometry']):
  draw.text((j*scale+12,38),label,font=f2,fill=(245,245,245))
 for i,(label,imgs) in enumerate(rows):
  yy=65+i*(scale+32);draw.text((10,yy),label,font=f2,fill=(205,220,230))
  for j,img in enumerate(imgs):canvas.paste(img.resize((scale,scale)),(j*scale,yy+22))
 footer=f"Held-out whole-image: full {results['full']['all']['psnr_db']:.2f} dB  |  bare {results['bare']['all']['psnr_db']:.2f} dB  •  geometry/silhouette supplied, RGB predicted"
 draw.text((10,canvas.height-22),footer,font=f2,fill=(220,230,238))
 canvas.save(w/name,quality=92,optimize=True)
rows=[]
for i,label in [(4,'Unseen idle phase / camera / sun'),(9,'Unseen walk pose / side view'),(96,'Unseen actual 60Hz scarf simulation trajectory'),(103,'Unseen moving scarf / new camera & light')]:
 imgs=[Image.open(w/'pred_full'/f'frame_{i:03d}_teacher.png'),Image.open(w/'pred_full'/f'frame_{i:03d}_prediction.png'),Image.open(w/'pred_bare'/f'frame_{i:03d}_prediction.png')]
 rows.append((label,imgs))
panel(rows,'Larry-Neural-Heldout-Comparison.jpg')
p=w/'highres/frame_096.npz'
if p.exists():
 with np.load(p) as d:
  full,y,i,m=render(d,'full');bare,_,_,_=render(d,'bare');ims=[rgb(y,m),rgb(full,m),rgb(bare,m)]
  # Scarf bbox plus neighbouring wool; same exact pixel crop in all three.
  vv,uu=np.nonzero(m&(i==3));pad=48
  l=max(0,int(uu.min())-pad);r=min(y.shape[1],int(uu.max())+pad);t=max(0,int(vv.min())-pad);b=min(y.shape[0],int(vv.max())+pad)
  side=max(r-l,b-t);cx=(l+r)//2;cy=(t+b)//2;l=max(0,min(y.shape[1]-side,cx-side//2));t=max(0,min(y.shape[0]-side,cy-side//2));crop=(l,t,l+side,t+side)
  canvas=Image.new('RGB',(1152,855),(18,26,35));draw=ImageDraw.Draw(canvas);draw.text((12,7),'LARRY • unseen 768×768 ray-traced pose / real moving scarf',font=f1,fill=(241,222,186))
  for j,label in enumerate(['Teacher','Full model','Bare model']):
   draw.text((j*384+12,38),label,font=f2,fill='white');canvas.paste(ims[j].resize((384,384)),(j*384,61));canvas.paste(ims[j].crop(crop).resize((384,384)),(j*384,455))
  canvas.save(w/'Larry-Neural-Scarf-Wool-Closeup.jpg',quality=92,optimize=True)
  hr={mode:summarize([score(p[m],y[m])]) for mode,p in [('full',full),('bare',bare)]};hr['dimensions']=[768,768];hr['frame']='heldout dynamic trajectory #2, frame 096 high resolution rerender';(w/'highres_metrics.json').write_text(json.dumps(hr,indent=2));print('HIGHRES',hr)
