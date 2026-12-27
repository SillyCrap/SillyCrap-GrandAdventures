"""Offline neural materials + neural shading using photogrammetry teacher.
The ray-traced teacher's diffuse AOV is supervision only. At inference,
a view-independent material net reconstructs albedo/latent properties and a
separate lighting net predicts final radiance from geometric/light inputs.
No source colour image, PBR map, lit framebuffer, or cloud inference."""
import numpy as np,time,json,argparse
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
p=argparse.ArgumentParser();p.add_argument('--mode',choices=['full','no_proxy','no_atlas','geometry'],default='full')
p.add_argument('--width',type=int,default=96);p.add_argument('--grid',type=int,default=128);p.add_argument('--steps',type=int,default=6500);p.add_argument('--data',default='data_photo_v2');p.add_argument('--preview',default='data_photo_v2_preview');p.add_argument('--train_fraction',type=float,default=1.0)
a=p.parse_args();rng=np.random.default_rng(2765);USE_PROXY=a.mode=='full';USE_UV=a.mode!='geometry';C=8 if a.mode in ('full','no_proxy') else 0;G=a.grid
SCALES=np.array([1,1,2,3,12],np.float32)
def norm(v):return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-6)
def rgb(v):
 v=np.clip(v,0,1);return np.where(v<=.0031308,12.92*v,1.055*v**(1/2.4)-.055).astype(np.float32)
def make(d):
 pos=d['pos'][...,:3];normal=norm(d['normal'][...,:3]);ids=d['id'][...,0].astype(np.int32).clip(0,4)
 uv=d['uv'][...,:2] if USE_UV else np.zeros_like(d['uv'][...,:2]);tile=(uv*SCALES[ids][...,None])%1 if USE_UV else np.zeros_like(uv)
 ident=np.eye(5,dtype=np.float32)[ids][...,1:];light=np.broadcast_to(d['light'],pos.shape).astype(np.float32);view=norm(d['camera']-pos).astype(np.float32)
 posf=[]
 for f in (1,2,4):posf.extend([np.sin(pos*f*np.pi),np.cos(pos*f*np.pi)])
 ufre=[]
 for f in (1,2,4,8,16):ufre.extend([np.sin(uv*f*2*np.pi),np.cos(uv*f*2*np.pi),np.sin(tile*f*2*np.pi),np.cos(tile*f*2*np.pi)])
 mx=np.concatenate([pos/4,normal,uv,tile,ident,*posf,*ufre],-1).astype(np.float32)
 lx=np.concatenate([pos/4,normal,light,view,ident,(normal*light).sum(-1,keepdims=True),d['visibility'][...,None] if USE_PROXY else np.ones_like(ids,dtype=np.float32)[...,None],*posf],-1).astype(np.float32)
 y=rgb(d['rgb'][...,:3]);target_mat=rgb(d['albedo'][...,:3]);mask=(ids>0)&np.isfinite(pos).all(-1)&(np.linalg.norm(normal,axis=-1)>.75)
 return mx,lx,uv,tile,ids,y,target_mat,mask,d['visibility']
def select(d,n_per_class=2600,validation=False):
 mx,lx,uv,tile,i,y,m,mask,vis=make(d); ix=[]
 if validation:
  v=np.flatnonzero(mask);ix=rng.choice(v,min(10000,len(v)),replace=False)
 else:
  for k in range(1,5):
   g=np.flatnonzero((i==k)&mask)
   if len(g):ix.extend(rng.choice(g,min(n_per_class,len(g)),replace=False))
   sh=np.flatnonzero((i==k)&mask&(vis<.70))
   if len(sh):ix.extend(rng.choice(sh,min(900,len(sh)),replace=False))
 ix=np.asarray(ix,dtype=np.int64);return tuple(v.reshape((-1,*v.shape[2:]))[ix] if v.ndim>=3 else v.reshape(-1)[ix] for v in (mx,lx,uv,tile,i,y,m,vis))
files=sorted(Path(a.data).glob('frame_*.npz'));tf=[f for f in files if int(f.stem.split('_')[-1])%5!=4];vf=[f for f in files if int(f.stem.split('_')[-1])%5==4]
assert len(tf)>=20 and len(vf)>=6
if a.train_fraction<1:tf=[tf[i] for i in np.linspace(0,len(tf)-1,max(1,round(len(tf)*a.train_fraction))).astype(int)]
def load(files,val=False):
 out=[]
 for f in files:
  with np.load(f) as d:out.append(select(d,validation=val))
 return tuple(map(np.concatenate,zip(*out)))
MX,LX,U,T,I,Y,A,S=load(tf);MVal,LVal,UVal,TVal,IVal,YVal,AVal,SVal=load(vf,True)
print('dataset',a.mode,len(tf),len(vf),len(I),len(IVal),MX.shape,LX.shape,flush=True)
# Train two latent grids: global UV and periodic micro-surface grid. Periodic
# sample wraps real snow/rock/wood physical tile coordinates geometrically.
E=(rng.normal(size=(5,G,G,C))*.015).astype(np.float32);F=(rng.normal(size=(5,G,G,C))*.015).astype(np.float32)
def atlas(grid,uv,ids,periodic=False):
 if C==0:return np.zeros((len(ids),0),np.float32),[],[]
 u=np.clip(uv,0,1)*(G-1);lo=np.floor(u).astype(np.int32);f=(u-lo).astype(np.float32)
 z=np.zeros((len(ids),C),np.float32);ii=[];co=[]
 for dx,dy in ((0,0),(1,0),(0,1),(1,1)):
  j=(ids,np.minimum(lo[:,1]+dy,G-1),np.minimum(lo[:,0]+dx,G-1));w=(f[:,0] if dx else 1-f[:,0])*(f[:,1] if dy else 1-f[:,1]);z+=grid[j]*w[:,None];ii.append(j);co.append(w)
 return z,ii,co
def init(sizes,bias):
 W=[(rng.normal(size=(l,r))*np.sqrt(2/l)).astype(np.float32) for l,r in zip(sizes,sizes[1:])];B=[np.zeros(r,np.float32) for r in sizes[1:]];B[-1][:len(bias)]=bias
 return W,B
ms=[MX.shape[1]+2*C,a.width,a.width,8];ls=[LX.shape[1]+8,a.width,a.width,3]
MW,MB=init(ms,[.5,.5,.5]);LW,LB=init(ls,[.5,.5,.5])
params=[v for net in (list(zip(MW,MB)),list(zip(LW,LB))) for pair in net for v in pair]+[E,F]
mom=[np.zeros_like(v) for v in params];sq=[np.zeros_like(v) for v in params]
def eval_net(x,W,B):
 z=[x]
 for j,(w,b) in enumerate(zip(W,B)):
  y=z[-1]@w+b;z.append(np.maximum(y,0) if j<len(W)-1 else y)
 return z
def forward(mx,lx,u,t,ids,cache=False):
 e,ei,ec=atlas(E,u,ids);f,fi,fc=atlas(F,t,ids);zm=eval_net(np.concatenate([mx,e,f],1),MW,MB);zl=eval_net(np.concatenate([lx,zm[-1]],1),LW,LB)
 return (zm,zl,ei,ec,fi,fc) if cache else (np.clip(zl[-1],0,1),np.clip(zm[-1][:,:3],0,1))
def backprop(z,W,grad):
 gd=[]
 for j in reversed(range(len(W))):
  gd[0:0]=[z[j].T@grad,grad.sum(0)]
  grad=grad@W[j].T
  if j:grad*=z[j]>0
 return gd,grad
groups=[np.flatnonzero(I==i) for i in range(1,5)]
shgroups=[np.flatnonzero((I==i)&(S<.7)) for i in range(1,5)]
t0=time.perf_counter();curves=[]
for step in range(1,a.steps+1):
 j=np.concatenate([np.r_[rng.choice(g,256,replace=True),rng.choice(sh,64,replace=True) if len(sh) else rng.choice(g,64,replace=True)] for g,sh in zip(groups,shgroups)]);rng.shuffle(j)
 zm,zl,ei,ec,fi,fc=forward(MX[j],LX[j],U[j],T[j],I[j],True)
 err=zl[-1]-Y[j];dg=2*err/err.size;lg,dlin=backprop(zl,LW,dg)
 dm=dlin[:,-8:].copy();ma=zm[-1][:,:3]-A[j]
 # Explicit, view-independent reflectance supervision; color AOV is a
 # target only. The lighting net is jointly learned, not handcrafted.
 dm[:,:3]+=.45*2*ma/ma.size
 mg,dmat=backprop(zm,MW,dm)
 gE=np.zeros_like(E);gF=np.zeros_like(F)
 if C:
  for ii,c in zip(ei,ec):np.add.at(gE,ii,dmat[:,-2*C:-C]*c[:,None])
  for ii,c in zip(fi,fc):np.add.at(gF,ii,dmat[:,-C:]*c[:,None])
 lr=.0014*(.18+.82*(1+np.cos(np.pi*step/a.steps))/2)
 for q,m,v,g in zip(params,mom,sq,mg+lg+[gE,gF]):
  m*=.9;m+=.1*g;v*=.999;v+=.001*g*g;q-=lr*(m/(1-.9**step))/(np.sqrt(v/(1-.999**step))+1e-8)
 if step%500==0 or step==a.steps:
  pred,mat=forward(MVal,LVal,UVal,TVal,IVal)
  mse=float(np.mean((pred-YVal)**2));mmse=float(np.mean((mat-AVal)**2));curves.append([step,mse,mmse]);print(step,'rgb',mse,'albedo',mmse,flush=True)
def metrics(pr,tar):
    d=pr-tar;mse=float(np.mean(d*d));return {'mae':float(np.mean(np.abs(d))),'mse':mse,'psnr_db':float(-10*np.log10(mse))}
pred,mat=forward(MVal,LVal,UVal,TVal,IVal)
report={'mode':a.mode,'train_frames':len(tf),'heldout_frames':len(vf),'train_pixels':len(I),'validation_pixels':len(IVal),'mat_layers':ms,'light_layers':ls,'latent_shape':list(E.shape),'parameters':sum(q.size for q in params),'input_flags':{'visibility':USE_PROXY,'atlas':bool(C),'uv':USE_UV},'color':metrics(pred,YVal),'albedo':metrics(mat,AVal),'shadows':metrics(pred[SVal<.75],YVal[SVal<.75]),'materials':{str(k):metrics(pred[IVal==k],YVal[IVal==k]) for k in range(1,5)},'curve':curves,'seconds':time.perf_counter()-t0}
name=f'{a.mode}_{a.width}_{a.grid}_{a.train_fraction}'
np.savez_compressed('weights_photo_factorized_'+name+'.npz',**{f'MW{j}':w for j,w in enumerate(MW)},**{f'MB{j}':v for j,v in enumerate(MB)},**{f'LW{j}':w for j,w in enumerate(LW)},**{f'LB{j}':v for j,v in enumerate(LB)},E=E,F=F)
Path('metrics_photo_factorized_'+name+'.json').write_text(json.dumps(report,indent=2));print(json.dumps(report,indent=2),flush=True)
# Render exact held-out views; original sky is explicitly shown equally.
preview=sorted(Path(a.preview).glob('frame_*.npz'))
if not preview:preview=vf[:3]
for file in preview:
 with np.load(file) as d:
  mx,lx,u,t,i,y,m,mask,sh=make(d);H,W=i.shape
  final=np.empty_like(y);base=np.empty_like(y)
  for offset in range(0,H,32):
   sl=slice(offset,min(H,offset+32));s=i[sl].shape
   f,b=forward(mx[sl].reshape(-1,mx.shape[-1]),lx[sl].reshape(-1,lx.shape[-1]),u[sl].reshape(-1,2),t[sl].reshape(-1,2),i[sl].reshape(-1))
   final[sl]=f.reshape(*s,3);base[sl]=b.reshape(*s,3)
  final=np.where(mask[...,None],final,y);base=np.where(mask[...,None],base,y)
  palette=np.array([[.0,.0,.0],[.52,.34,.19],[.38,.39,.4],[.49,.23,.15],[.73,.77,.82]])
  normal=d['normal'][...,:3];flat=palette[i]*(.7+.3*np.maximum((normal*d['light']).sum(-1,keepdims=True),0));flat=np.where(mask[...,None],flat,y)
  # Output actual full aspect, not generative concept illustration.
  out=Image.new('RGB',(W*3,H+40),(20,25,34));dr=ImageDraw.Draw(out)
  for j,(im,label) in enumerate(zip([flat,final,y],['Bare geometry + flat cue','Neural reconstructed materials and lighting','Ray-traced photographic teacher'])):
   out.paste(Image.fromarray((np.clip(im,0,1)*255+.5).astype('uint8')),(j*W,40));dr.text((j*W+10,12),label,fill='white')
  out.save('Photo_Neural_'+name+'_'+file.stem+'.png')
  Image.fromarray((np.clip(base,0,1)*255+.5).astype('uint8')).save('Photo_Learned_Albedo_'+name+'_'+file.stem+'.png')
