"""Learn Larry's teacher RGB from genuine geometry buffers and pose state.
No raw teacher RGB/colour/normal-map/roughness at inference. The UV feature
grid is learned from train views, not prefilled with source texture.
"""
import os
for k in ('OPENBLAS_NUM_THREADS','OMP_NUM_THREADS','MKL_NUM_THREADS'):os.environ.setdefault(k,'2')
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np, argparse, time, json
p=argparse.ArgumentParser();p.add_argument('--mode',choices=['full','bare'],required=True);p.add_argument('--steps',type=int,default=5000);p.add_argument('--grid',type=int,default=128);p.add_argument('--width',type=int,default=96);p.add_argument('--data',default='data');p.add_argument('--train-limit',type=int,default=999);p.add_argument('--frame-limit',type=int,default=999);a=p.parse_args()
w=Path(__file__).parent
rng=np.random.default_rng(94271);full=a.mode=='full'
def norm(v):return v/np.maximum(1e-6,np.linalg.norm(v,axis=-1,keepdims=True))
def srgb(v):
 v=np.clip(v,0,1);return np.where(v<=.0031308,12.92*v,1.055*np.power(v,1/2.4)-.055)
def feature(d):
 pos=np.clip(d['pos'][...,:3],-1.5,1.5);normal=norm(d['normal'][...,:3]);rest=(d['rest'][...,:3]-.5)*4
 uv=np.mod(d['uv'][...,:2],1).astype('f');cls=np.rint(d['id'][...,0]).astype('int32').clip(0,6)
 light=np.broadcast_to(d['light'],pos.shape);view=norm(d['camera']-pos)
 pose=float(d['phase']);act=float(d['action']);phase=np.broadcast_to([np.sin(pose*2*np.pi),np.cos(pose*2*np.pi),act],pos.shape)
 base=[pos,normal,light,view,np.eye(7,dtype='f')[cls][...,1:],(normal*light).sum(-1,keepdims=True),phase]
 # Normal and class always available. No UV or stable point correspondence
 # in the "bare" ablation; raw posed coordinates still distinguish parts.
 for s in [1,2,4]:base.extend([np.sin(pos*s*np.pi),np.cos(pos*s*np.pi)])
 if full:
  base.extend([rest,uv])
  for s in [1,2,4,8]:base.extend([np.sin(rest*s*np.pi),np.cos(rest*s*np.pi),np.sin(uv*s*2*np.pi),np.cos(uv*s*2*np.pi)])
 mask=(cls>0)&(d['rgb'][...,3]>.985)&np.isfinite(d['pos'][...,0])
 return np.concatenate(base,-1).astype('f'),srgb(d['rgb'][...,:3]).astype('f'),cls,uv,mask
files=sorted((w/a.data).glob('frame_*.npz'));tfiles=[];vfiles=[]
for f in files:
 if int(f.stem.split('_')[-1])>=a.frame_limit:continue
 with np.load(f) as d:(vfiles if bool(d['heldout']) else tfiles).append(f)
assert len(tfiles)>=20 and len(vfiles)>=5,(len(tfiles),len(vfiles))
tfiles=tfiles[:a.train_limit]
def collect(fs,training):
 acc=[]
 for f in fs:
  with np.load(f) as d:
   x,y,cls,uv,m=feature(d)
   chosen=[]
   for k in range(1,7):
    ix=np.flatnonzero(m&(cls==k))
    cap=6000 if k==1 else 2000 if k==3 else 1200
    if not training:cap=3000 if k==1 else 1000
    if len(ix):chosen.extend(rng.choice(ix,min(len(ix),cap),replace=False))
   ix=np.asarray(chosen,np.int64)
   acc.append((x.reshape(-1,x.shape[-1])[ix],y.reshape(-1,3)[ix],cls.ravel()[ix],uv.reshape(-1,2)[ix]))
 return tuple(np.concatenate(z) for z in zip(*acc))
X,Y,I,U=collect(tfiles,True);XV,YV,IV,UV=collect(vfiles,False)
print('MODE',a.mode,'frames',len(tfiles),len(vfiles),'pixels',len(X),len(XV),'class train',np.bincount(I),'features',X.shape[1],flush=True)
# UV latent grid uses bilinear interpolation and sparse per-touched-cell
# Adam updates rather than reading original source texture. Classes with no
# mesh UV (lid/lash/brow) get same constant learned slot.
C=8 if full else 0;G=a.grid
E=(rng.normal(0,.012,(7*G*G,C))).astype('f');EM=np.zeros_like(E);EV=np.zeros_like(E);ET=np.zeros(len(E),dtype=np.int32)
def encode(x,cl,uv):
 if not C:return x,None,None
 xy=np.clip(uv,0,1)*(G-1);ij=np.floor(xy).astype(np.int32);f=xy-ij
 inds=[];coeff=[]
 for u,v in [(0,0),(1,0),(0,1),(1,1)]:
  inds.append((cl*G*G+np.minimum(ij[:,1]+v,G-1)*G+np.minimum(ij[:,0]+u,G-1)).astype('int32'))
  coeff.append(((f[:,0] if u else 1-f[:,0])*(f[:,1] if v else 1-f[:,1])).astype('f'))
 inds=np.stack(inds);coeff=np.stack(coeff)
 e=(E[inds]*coeff[...,None]).sum(0)
 return np.concatenate([x,e],axis=-1),inds,coeff
sizes=[X.shape[1]+C,a.width,a.width,3]
W=[(rng.normal(size=(u,v))*np.sqrt(2/u)).astype('f') for u,v in zip(sizes,sizes[1:])]
B=[np.zeros(v,np.float32) for v in sizes[1:]];B[-1].fill(.45)
pars=[v for pair in zip(W,B) for v in pair];M=[np.zeros_like(v) for v in pars];V=[np.zeros_like(v) for v in pars]
def run(x,cl,uv,cache=False):
 inp,inds,coeff=encode(x,cl,uv);z=[inp]
 for k,(weight,bias) in enumerate(zip(W,B)):
  n=z[-1]@weight+bias;z.append(np.maximum(n,0) if k<2 else n)
 return (z,inds,coeff) if cache else np.clip(z[-1],0,1)
def predict(x,cl,uv):
 return np.concatenate([run(x[i:i+8192],cl[i:i+8192],uv[i:i+8192]) for i in range(0,len(x),8192)])
def metric(p,y):
 e=p-y;mse=float(np.mean(e*e));return dict(mae=float(np.mean(np.abs(e))),mse=mse,psnr_db=-10*np.log10(max(mse,1e-12)))
groups={k:np.flatnonzero(I==k) for k in range(1,7)}
t=time.perf_counter();curve=[]
for step in range(1,a.steps+1):
 picks=[]
 for k,g in groups.items():
  if not len(g):continue
  # Most pixels correspond to mixed hero body, but ensure scarf & repair
  # material are taught; tiny lid/lash classes cannot dominate the batch.
  count={1:1024,2:160,3:310,4:40,5:40,6:80}[k]
  picks.extend(rng.choice(g,count,replace=True))
 j=np.array(picks,np.int64);rng.shuffle(j)
 z,inds,co=run(X[j],I[j],U[j],True);e=z[-1]-Y[j];grad=(2/e.size)*e;gg=[]
 for k in range(2,-1,-1):
  gg[0:0]=[z[k].T@grad,grad.sum(0)]
  if k:grad=(grad@W[k].T)*(z[k]>0)
  elif C:eg=(grad@W[k].T)[:,-C:]
 lr=.0018*(.25+.75*(1+np.cos(step/a.steps*np.pi))/2)
 for q,m,v,g in zip(pars,M,V,gg):
  m*=.9;m+=.1*g;v*=.999;v+=.001*g*g
  q-=lr*(m/(1-.9**step))/(np.sqrt(v/(1-.999**step))+1e-8)
 if C:
  uni,inv=np.unique(inds.ravel(),return_inverse=True);eg2=np.zeros((len(uni),C),np.float32)
  np.add.at(eg2,inv,(eg[None,:,:]*co[...,None]).reshape(-1,C))
  ET[uni]+=1;n=ET[uni,None]
  EM[uni]=.9*EM[uni]+.1*eg2;EV[uni]=.999*EV[uni]+.001*eg2*eg2
  E[uni]-=.0024*(lr/.0018)*(EM[uni]/(1-.9**n))/(np.sqrt(EV[uni]/(1-.999**n))+1e-8)
 if step%500==0 or step==a.steps:
  m=metric(predict(XV,IV,UV),YV);curve.append([step,m]);print('STEP',step,m,'seconds',round(time.perf_counter()-t,1),flush=True)
pred=predict(XV,IV,UV)
report=dict(mode=a.mode,train_frames=[f.name for f in tfiles],heldout_frames=[f.name for f in vfiles],train_pixels=len(X),validation_pixels=len(XV),metrics=metric(pred,YV),per_class={str(k):metric(pred[IV==k],YV[IV==k]) for k in range(1,7) if np.any(IV==k)},layers=sizes,grid=list(E.shape),features=['posed_world_position','unperturbed_shading_normal','class_id','light_direction','view_direction','actual_action_phase']+(['rest_local','UV','learned_UV_latent'] if full else []),parameters=sum(z.size for z in pars)+E.size,curve=curve,seconds=time.perf_counter()-t)
(w/f'metrics_{a.mode}.json').write_text(json.dumps(report,indent=2))
np.savez_compressed(w/f'weights_{a.mode}.npz',**{f'W{i}':v for i,v in enumerate(W)},**{f'B{i}':v for i,v in enumerate(B)},E=E,grid=G,mode=a.mode)
out=w/f'pred_{a.mode}';out.mkdir(exist_ok=True)
frame_metrics=[]
for f in vfiles:
 with np.load(f) as d:
  x,y,i,u,m=feature(d);nn=np.zeros_like(y);nn[m]=predict(x[m],i[m],u[m])
  dynamic=bool(d['moving_cloth']) if 'moving_cloth' in d else False
  scarf=m&(i==3)
  frame_metrics.append(dict(file=f.name,action=int(d['action']),phase=float(d['phase']),moving_cloth=dynamic,scarf=metric(nn[scarf],y[scarf]) if scarf.any() else None,**metric(nn[m],y[m])))
  for label,val in (('prediction',nn),('teacher',y)):
   val=np.where(m[...,None],val,np.array([.12,.16,.20]));Image.fromarray(np.uint8(np.clip(val,0,1)*255+.5)).save(out/f'{f.stem}_{label}.png')
  np.savez_compressed(out/f'{f.stem}_pixels.npz',prediction=nn,teacher=y,mask=m,cls=i)
report['per_frame']=frame_metrics;(w/f'metrics_{a.mode}.json').write_text(json.dumps(report,indent=2));print(json.dumps({k:v for k,v in report.items() if k not in ('train_frames','heldout_frames','curve','per_frame')},indent=2))
