"""Reproducible spatial residual experiment on frozen photo factorized model.
Teacher RGB only enters train residual fitting and heldout evaluation.
No teacher albedo, RGB, or depth-based sampled teacher texture is an input.
"""
import argparse,json,os,time,hashlib
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy.optimize import minimize
p=argparse.ArgumentParser()
p.add_argument('--source',type=Path,required=True)
p.add_argument('--out',type=Path,required=True)
a=p.parse_args();a.out.mkdir(parents=True,exist_ok=True)
weights=a.source/'weights_photo_factorized_full_96_128_1.0.npz'
w=dict(np.load(weights)); G=w['E'].shape[1]; C=w['E'].shape[-1]
SCALES=np.array([1,1,2,3,12],np.float32)
rng=np.random.default_rng(862137)
def norm(v):return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-6)
def rgb(v):
 v=np.clip(v,0,1);return np.where(v<=.0031308,12.92*v,1.055*v**(1/2.4)-.055).astype(np.float32)
def atlas(grid,uv,ids):
 u=np.clip(uv,0,1)*(G-1);lo=np.floor(u).astype(np.int32);f=(u-lo).astype(np.float32)
 z=np.zeros((len(ids),C),np.float32)
 for dx,dy in ((0,0),(1,0),(0,1),(1,1)):
  j=(ids,np.minimum(lo[:,1]+dy,G-1),np.minimum(lo[:,0]+dx,G-1))
  c=(f[:,0] if dx else 1-f[:,0])*(f[:,1] if dy else 1-f[:,1]);z+=grid[j]*c[:,None]
 return z
def net(x,prefix):
 for i in range(3):
  x=x@w[f'{prefix}W{i}']+w[f'{prefix}B{i}']
  if i<2:x=np.maximum(x,0)
 return x
def predict(d):
 pos=d['pos'][...,:3];normal=norm(d['normal'][...,:3]);ids=d['id'][...,0].astype(np.int32).clip(0,4)
 uv=d['uv'][...,:2];tile=(uv*SCALES[ids][...,None])%1
 ident=np.eye(5,dtype=np.float32)[ids][...,1:]
 light=np.broadcast_to(d['light'],pos.shape).astype(np.float32);view=norm(d['camera']-pos).astype(np.float32)
 posf=[];ufre=[]
 for f in (1,2,4):posf.extend([np.sin(pos*f*np.pi),np.cos(pos*f*np.pi)])
 for f in (1,2,4,8,16):ufre.extend([np.sin(uv*f*2*np.pi),np.cos(uv*f*2*np.pi),np.sin(tile*f*2*np.pi),np.cos(tile*f*2*np.pi)])
 mx=np.concatenate([pos/4,normal,uv,tile,ident,*posf,*ufre],-1).astype(np.float32)
 lx=np.concatenate([pos/4,normal,light,view,ident,(normal*light).sum(-1,keepdims=True),d['visibility'][...,None],*posf],-1).astype(np.float32)
 mask=(ids>0)&np.isfinite(pos).all(-1)&(np.linalg.norm(normal,axis=-1)>.75)
 base=np.zeros((*ids.shape,3),np.float32);pred=base.copy()
 iy,ix=np.where(mask)
 for start in range(0,len(iy),8192):
  jj=(iy[start:start+8192],ix[start:start+8192])
  e=atlas(w['E'],uv[jj],ids[jj]);f=atlas(w['F'],tile[jj],ids[jj])
  mat=net(np.concatenate([mx[jj],e,f],1),'M')
  base[jj]=np.clip(mat[:,:3],0,1)
  pred[jj]=np.clip(net(np.concatenate([lx[jj],mat],1),'L'),0,1)
 return pred,base,mask,ids,normal
def shifted(v,dy,dx):
 # edge pad explicitly: never wrap screen borders
 h,w=v.shape[:2]
 return v[np.clip(np.arange(h)+dy,0,h-1)[:,None],np.clip(np.arange(w)+dx,0,w-1)[None,:]]
def candidates(d,pred,base,mask,ids,normal):
 vis=d['visibility'];depth=d['depth'][...,0]
 illum=np.log((pred+.05)/(base+.05))
 # Hard ID, valid geometry, relative depth and normal agreement, soft
 # visibility, predicted material colour and radiance edges; no reference.
 delta=[]; conf=[]; var=[]
 for radius in (1,2):
  accum=np.zeros_like(pred);ali=np.zeros_like(illum);mass=np.zeros(mask.shape,np.float32);second=np.zeros_like(pred)
  offsets=[(dy*radius,dx*radius) for dy in (-1,0,1) for dx in (-1,0,1) if dy or dx]
  for dy,dx in offsets:
   nn=shifted(normal,dy,dx);dd=shifted(depth,dy,dx);vv=shifted(vis,dy,dx);aa=shifted(base,dy,dx);cc=shifted(pred,dy,dx)
   compatible=mask&shifted(mask,dy,dx)&(ids==shifted(ids,dy,dx))
   nd=np.maximum(0,1-(nn*normal).sum(-1))
   dz=np.abs(dd-depth)/np.maximum(depth,.1)
   ad=np.mean(np.abs(aa-base),-1)
   cd=np.mean(np.abs(cc-pred),-1)
   vd=np.abs(vv-vis)
   weight=compatible*(dz<.028)*(nd<.11)*np.exp(-dz/.013-nd/.035-ad/.095-vd/.19-cd/.17)
   weight*=.7071068 if dx and dy else 1.
   mass+=weight;accum+=cc*weight[...,None];ali+=shifted(illum,dy,dx)*weight[...,None];second+=(cc-pred)**2*weight[...,None]
  mean=(pred+accum)/(1+mass[...,None])
  lmean=(illum+ali)/(1+mass[...,None])
  # Albedo-aware: only smooth illumination, then reapply the exact
  # unfiltered predicted material; this preserves learned fine detail.
  lit=np.clip((base+.05)*np.exp(lmean)-.05,0,1)
  delta.extend([mean-pred,lit-pred])
  conf.append(mass/6.828427)
  var.append(np.sqrt(np.maximum(second/(1+mass[...,None]),0)).mean(-1))
 D=np.stack(delta,axis=-1)
 # Learned weights depend on local evidence, all native/predicted:
 # material-specific model, bilateral confidence, geometric/shadow edge,
 # local variation, brightness and proxy visibility.
 ctx=np.stack([np.ones(mask.shape,np.float32),conf[0],conf[1],np.clip(var[0]/.15,0,1),np.clip(var[1]/.15,0,1),vis,pred.mean(-1),base.mean(-1)],axis=-1)
 F=(D[...,None]*ctx[...,None,None,:]).reshape(*mask.shape,3,-1).astype(np.float32)
 # Native boundary metrics independent from teacher RGB.
 edge=np.zeros(mask.shape,bool)
 for dy,dx in ((-1,0),(1,0),(0,-1),(0,1)):
  edge|=(ids!=shifted(ids,dy,dx))|(np.abs(shifted(depth,dy,dx)-depth)/np.maximum(depth,.1)>.028)|((normal*shifted(normal,dy,dx)).sum(-1)<.89)
 return D,F,edge, np.maximum(var[0],var[1])
def load(f):
 with np.load(f) as d:
  pred,base,mask,ids,normal=predict(d)
  D,F,edge,variance=candidates(d,pred,base,mask,ids,normal)
  # Targets loaded after all inference features have already been built.
  y=rgb(d['rgb'][...,:3]);return pred,base,mask,ids,D,F,edge,variance,d['visibility'],y
files=sorted((a.source/'data_photo_v2').glob('frame_*.npz'))
train=[f for f in files if int(f.stem.split('_')[-1])%5!=4]
test=[f for f in files if int(f.stem.split('_')[-1])%5==4]
assert len(train)==64 and len(test)==16
# Holdout preview and frame paths cannot enter this fit.
A=np.zeros((5,3,32,32),np.float64);b=np.zeros((5,3,32),np.float64)
Ac=np.zeros((5,4,4),np.float64);bc=np.zeros((5,4),np.float64);n=np.zeros(5,np.int64)
for z,f in enumerate(train):
 pred,base,mask,ids,D,F,edge,var,vis,y=load(f)
 err=y-pred
 for k in range(1,5):
  j=np.flatnonzero((ids==k)&mask)
  if not len(j):continue
  j=rng.choice(j,min(len(j),9000),replace=False)
  x=F.reshape(-1,3,32)[j].astype(np.float64);r=err.reshape(-1,3)[j].astype(np.float64);dc=D.reshape(-1,3,4)[j].astype(np.float64)
  for c in range(3):
   A[k,c]+=x[:,c].T@x[:,c];b[k,c]+=x[:,c].T@r[:,c]
  xx=dc.reshape(-1,4);rr=r.reshape(-1);Ac[k]+=xx.T@xx;bc[k]+=xx.T@rr;n[k]+=len(j)
 if z%8==7:print('train',z+1,'/64',flush=True)
coeff=np.zeros((5,3,32),np.float32);alphas=np.zeros((5,4),np.float32)
for k in range(1,5):
 for c in range(3):
  # Fixed ridge scale and bounded per-pixel correction. Fit residual
  # only from compatible neighboring predicted samples, not a free bias.
  coeff[k,c]=np.linalg.solve(A[k,c]+np.eye(32)*max(.001,.0015*np.trace(A[k,c])/32),b[k,c])
 # Strict convex blend is a second predeclared conservative baseline.
 q=Ac[k];r=bc[k]
 ans=minimize(lambda x:float(x@q@x-2*r@x),np.zeros(4),jac=lambda x:2*q@x-2*r,bounds=[(0,.85)]*4,constraints=[{'type':'ineq','fun':lambda x:.85-x.sum()}],method='SLSQP',options={'ftol':1e-10})
 alphas[k]=ans.x
print('coeff',coeff.min(),coeff.max(),'blend',alphas.tolist(),flush=True)
np.savez_compressed(a.out/'spatial_residual_weights.npz',coeff=coeff,blend=alphas)
def apply(pred,ids,D,F,mask):
 blend=np.clip(pred+np.einsum('hwck,hwk->hwc',D,alphas[ids]),0,1)
 # No teacher-dependent input; bounded maximum correction and no cross
 # object/depth/normal/shadow bleed.
 corr=np.einsum('hwcf,hwcf->hwc',F,coeff[ids])
 res=np.clip(pred+np.clip(corr,-.075,.075),0,1)
 return [pred,blend,res]
def mse(r):return np.sum(r*r,dtype=np.float64)
def errstats(pr,y,mask): 
 z=pr[mask]-y[mask]; return [float(np.abs(z).sum(dtype=np.float64)),float(mse(z)),int(z.size)]
def combine(vals):
 t=np.sum(vals,axis=0); return {'mae':float(t[0]/t[2]),'mse':float(t[1]/t[2]),'psnr_db':float(-10*np.log10(t[1]/t[2])),'rgb_samples':int(t[2])}
stats={key:[[],[],[]] for key in ['all','shadow','boundary','fine_detail','material_1','material_2','material_3','material_4']}
gradient=[[],[],[]];frames={}
def evaluate(f,highres=False):
 pred,base,mask,ids,D,F,edge,var,vis,y=load(f); ps=apply(pred,ids,D,F,mask)
 # Fine detail metric uses native continuous surface where learned albedo
 # is textured; not heldout teacher to select a spatial mask.
 detail=np.maximum(np.mean(np.abs(base-shifted(base,0,1)),-1),np.mean(np.abs(base-shifted(base,1,0)),-1))
 masks={'all':mask,'shadow':mask&(vis<.75),'boundary':mask&edge,'fine_detail':mask&~edge&(detail>.025),**{f'material_{k}':mask&(ids==k) for k in range(1,5)}}
 if not highres:
  for key,m in masks.items():
   for q,pr in enumerate(ps):stats[key][q].append(errstats(pr,y,m))
  for dy,dx in [(0,1),(1,0)]:
   m=mask&shifted(mask,dy,dx)&(ids==shifted(ids,dy,dx))
   yy=y-shifted(y,dy,dx)
   for q,pr in enumerate(ps):gradient[q].append(errstats(pr-shifted(pr,dy,dx),yy,m))
  frames[f.stem]=[combine([errstats(pr,y,mask)]) for pr in ps]
 else:
  def image(v):return Image.fromarray((np.clip(v,0,1)*255+.5).astype(np.uint8))
  H,W=mask.shape
  panel=Image.new('RGB',(W*3,H+46),(19,25,32));draw=ImageDraw.Draw(panel)
  try: font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',19)
  except: font=ImageFont.load_default()
  for j,(pr,label) in enumerate(zip([ps[0],ps[2],y],['Original factorized neural shading','Learned spatial residual denoiser','Ray-traced photographic reference'])):
   # Same unmodified background for all, as in original study.
   px=np.where(mask[...,None],pr,y)
   panel.paste(image(px),(j*W,46));draw.text((j*W+12,13),label,font=font,fill='white')
  panel.save(a.out/f'Neural_Denoiser_{f.stem}.png')
  # Native-pixel crops, identical coordinates, no image interpolation.
  # Centre on actual object/snow detail rather than empty sky.
  cy,cx=np.median(np.argwhere((ids>0)&(ids<4)),axis=0).astype(int)
  h=170;ww=230;cy=np.clip(cy,h//2,H-h//2);cx=np.clip(cx,ww//2,W-ww//2)
  sl=(slice(cy-h//2,cy+h//2),slice(cx-ww//2,cx+ww//2))
  crop=Image.new('RGB',(ww*2*3,h*2+38),(19,25,32));dr=ImageDraw.Draw(crop)
  for j,(pr,label) in enumerate(zip([ps[0],ps[2],y],['Original','Denoised','Reference'])):
   crop.paste(image(np.where(mask[...,None],pr,y)[sl]).resize((ww*2,h*2),Image.Resampling.NEAREST),(j*ww*2,38));dr.text((j*ww*2+8,9),label,font=font,fill='white')
  crop.save(a.out/f'Neural_Denoiser_Detail_{f.stem}.png')
  return [combine([errstats(pr,y,mask)]) for pr in ps]
for i,f in enumerate(test):
 evaluate(f)
 print('heldout',i+1,'/16',frames[f.stem],flush=True)
report={'source_weights_sha256':hashlib.sha256(weights.read_bytes()).hexdigest(),'source_data':str(a.source/'data_photo_v2'),'train_frames':[f.stem for f in train],'heldout_frames':[f.stem for f in test],'fit_pixels_each_material':n.tolist(),'model':{'coefficient_count':int(coeff[1:].size),'convex_blend_count':int(alphas[1:].size),'max_residual':.075,'neighborhoods':[1,2],'inputs':['original neural color','original neural learned albedo','native object/material id','native depth','native geometric normal','native shadow visibility proxy']},'labels':['original','convex_spatial_only','learned_spatial_residual'],'metrics':{key:[combine(rows) for rows in val] for key,val in stats.items()},'gradient_error':[combine(v) for v in gradient],'per_frame':frames,'highres':{}}
for f in sorted((a.source/'data_photo_v2_preview').glob('frame_*.npz')):
 report['highres'][f.stem]=evaluate(f,True)
(a.out/'metrics.json').write_text(json.dumps(report,indent=2))
print(json.dumps({k:report[k] for k in ['metrics','gradient_error','highres']},indent=2),flush=True)
