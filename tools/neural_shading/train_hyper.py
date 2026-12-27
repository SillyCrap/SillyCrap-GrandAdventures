"""High fidelity teacher, progressive feature ablation. Entire held-out
camera/light frames never enter optimization. All inference is local.
Modes are progressively less runtime data, not fake post-process effects."""
import numpy as np,time,json,argparse
from pathlib import Path
from PIL import Image,ImageDraw
p=argparse.ArgumentParser();p.add_argument('--mode',choices=['full','no_proxy','no_uv','bare'],default='full');p.add_argument('--width',type=int,default=96);p.add_argument('--grid',type=int,default=128);p.add_argument('--steps',type=int,default=6500);p.add_argument('--train_fraction',type=float,default=1.);p.add_argument('--data',default='data_hyper')
a=p.parse_args();rng=np.random.default_rng(1256)
USE_PROXY=a.mode=='full'; USE_UV=a.mode in ['full','no_proxy'];USE_NORMAL=a.mode!='bare'
def norm(x):return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-5)
def srgb(x):
    x=np.clip(x,0,1);return np.where(x<=.0031308,x*12.92,1.055*x**(1/2.4)-.055)
def make(d):
    pos=d['pos'][...,:3];n=norm(d['normal'][...,:3]);uv=d['uv'][...,:2]
    ids=d['id'][...,0].astype(int).clip(0,4);light=np.broadcast_to(d['light'],pos.shape);view=norm(d['camera']-pos);vis=d['visibility']
    # Features are explicit; zeros in ablations are deliberate absence,
    # not inference substitutes accidentally leaking full data.
    if not USE_NORMAL:n=np.zeros_like(n)
    if not USE_UV:uv=np.zeros_like(uv)
    parts=[pos/4,n,uv,light,view,np.eye(5)[ids][...,1:],(n*light).sum(-1,keepdims=True),vis[...,None] if USE_PROXY else np.ones_like(vis)[...,None]]
    for f in (1,2,4):parts.extend([np.sin(pos*f*np.pi),np.cos(pos*f*np.pi)])
    for f in (1,2,4,8,16):parts.extend([np.sin(uv*f*2*np.pi),np.cos(uv*f*2*np.pi)])
    return np.concatenate(parts,-1).astype(np.float32),srgb(d['rgb'][...,:3]).astype(np.float32),ids,(ids>0)&(d['rgb'][...,3]>.98),vis
files=sorted(Path(a.data).glob('frame_*.npz')); assert len(files)>=40
tfiles=[f for f in files if int(f.stem.split('_')[-1])%5!=4];vfiles=[f for f in files if int(f.stem.split('_')[-1])%5==4]
if a.train_fraction<1:
    tfiles=[tfiles[i] for i in np.linspace(0,len(tfiles)-1,max(1,int(len(tfiles)*a.train_fraction))).round().astype(int)]
train=[];validation=[]
for f in tfiles:
 with np.load(f) as d:
    x,y,i,m,shadow=make(d)
    ix=[]
    for k in range(1,5):
      candidates=np.flatnonzero((i==k)&m)
      if not len(candidates):continue
      chosen=rng.choice(candidates,min(3000,len(candidates)),replace=False)
      ix.extend(chosen)
      # Learn actual cast shadows, without letting mostly lit snow drown
      # out rare shadow pixels.
      shadows=np.flatnonzero((i==k)&m&(shadow<.75))
      if len(shadows):ix.extend(rng.choice(shadows,min(1200,len(shadows)),replace=False))
    ix=np.asarray(ix,dtype=np.int64)
    train.append((x.reshape(-1,x.shape[-1])[ix],y.reshape(-1,3)[ix],i.reshape(-1)[ix],shadow.reshape(-1)[ix]))
for f in vfiles:
 with np.load(f) as d:
    x,y,i,m,shadow=make(d)
    # Fixed random subset for loss reporting only. Full heldout images
    # rendered separately below using the final weights.
    ix=np.flatnonzero(m);ix=rng.choice(ix,min(9000,len(ix)),replace=False)
    validation.append((x.reshape(-1,x.shape[-1])[ix],y.reshape(-1,3)[ix],i.reshape(-1)[ix],shadow.reshape(-1)[ix]))
X,Y,I,S=map(np.concatenate,zip(*train));Xv,Yv,Iv,Sv=map(np.concatenate,zip(*validation));del train,validation
print('MODE',a.mode,'frames',len(tfiles),len(vfiles),'train pixels',len(X),'val',len(Xv), 'shape', X.shape,flush=True)
C=8 if USE_UV else 0; GRID=a.grid
E=(rng.normal(size=(5,GRID,GRID,C))*.015).astype(np.float32)
EM=np.zeros_like(E);EV=np.zeros_like(E)
def input_features(x,i):
 if C==0:return x,[],[]
 uv=np.clip(x[:,6:8],0,1)*(GRID-1);lo=np.floor(uv).astype(int);f=uv-lo
 h=np.zeros((len(x),C),np.float32);ix=[];coeff=[]
 for dx,dy in ((0,0),(1,0),(0,1),(1,1)):
  ii=(i,np.minimum(lo[:,1]+dy,GRID-1),np.minimum(lo[:,0]+dx,GRID-1));c=((f[:,0] if dx else 1-f[:,0])*(f[:,1] if dy else 1-f[:,1])).astype(np.float32)
  h+=E[ii]*c[:,None];ix.append(ii);coeff.append(c)
 return np.concatenate([x,h],axis=1),ix,coeff
sizes=[X.shape[1]+C,a.width,a.width,3]
W=[(rng.normal(size=(l,r))*np.sqrt(2/l)).astype(np.float32) for l,r in zip(sizes,sizes[1:])]
B=[np.zeros(r,np.float32) for r in sizes[1:]];B[-1][:]=.5
params=[v for pair in zip(W,B) for v in pair];M=[np.zeros_like(v) for v in params];V=[np.zeros_like(v) for v in params]
def run(x,i,cache=False):
    inp,ix,coeff=input_features(x,i);z=[inp]
    for j,(w,b) in enumerate(zip(W,B)):
        h=z[-1]@w+b;z.append(np.maximum(h,0) if j<2 else h)
    return (z,ix,coeff) if cache else np.clip(z[-1],0,1)
groups=[np.flatnonzero(I==k) for k in range(1,5)]
shadow_groups=[np.flatnonzero((I==k)&(S<.75)) for k in range(1,5)]
t=time.perf_counter();losses=[]
for step in range(1,a.steps+1):
 j=np.concatenate([np.r_[rng.choice(g,320,replace=True),rng.choice(sh,64,replace=True) if len(sh) else rng.choice(g,64,replace=True)] for g,sh in zip(groups,shadow_groups)])
 rng.shuffle(j);z,ix,coeff=run(X[j],I[j],True);err=z[-1]-Y[j];grad=2*err/err.size;gd=[]
 for k in reversed(range(3)):
  gd[0:0]=[z[k].T@grad,grad.sum(axis=0)]
  if k:grad=(grad@W[k].T)*(z[k]>0)
  elif C:eg=(grad@W[k].T)[:,-C:]
 lr=.0014*(.2+.8*(1+np.cos(np.pi*step/a.steps))/2)
 for q,m,v,g in zip(params,M,V,gd):
  m*=.9;m+=.1*g;v*=.999;v+=.001*g*g;q-=lr*(m/(1-.9**step))/(np.sqrt(v/(1-.999**step))+1e-8)
 if C:
  egfull=np.zeros_like(E)
  for ii,c in zip(ix,coeff):np.add.at(egfull,ii,eg*c[:,None])
  EM*=.9;EM+=.1*egfull;EV*=.999;EV+=.001*egfull*egfull
  E-=lr*(EM/(1-.9**step))/(np.sqrt(EV/(1-.999**step))+1e-8)
 if step%500==0 or step==a.steps:
  mse=float(np.mean((run(Xv,Iv)-Yv)**2));losses.append([step,mse]);print('step',step,'held',mse,flush=True)
def metrics(pred,target):
    err=pred-target;mse=float(np.mean(err*err));return {'mae':float(np.mean(np.abs(err))),'mse':mse,'psnr_db':float(-10*np.log10(mse))}
pred=run(Xv,Iv)
report={'mode':a.mode,'training_frames':len(tfiles),'heldout_frames':len(vfiles),'train_pixels':len(X),'validation_pixels':len(Xv),'features':{'proxy':USE_PROXY,'uv_latent':USE_UV,'normal':USE_NORMAL},'grid':list(E.shape),'layers':sizes,'parameters':sum(v.size for v in params)+E.size,'metrics':metrics(pred,Yv),'shadowed':metrics(pred[Sv<.75],Yv[Sv<.75]),'per_material':{str(k):metrics(pred[Iv==k],Yv[Iv==k]) for k in range(1,5)},'curves':losses,'seconds':time.perf_counter()-t}
prefix=f'{a.mode}_{a.width}_{a.grid}_{a.train_fraction}'
Path('metrics_hyper_'+prefix+'.json').write_text(json.dumps(report,indent=2));np.savez_compressed('weights_hyper_'+prefix+'.npz',**{f'W{i}':w for i,w in enumerate(W)},**{f'B{i}':b for i,b in enumerate(B)},E=E)
print(json.dumps(report,indent=2),flush=True)
# Same heldout camera geometry, no image input. Native 384x240 outputs.
for f in vfiles:
 with np.load(f) as d:
  x,y,i,m,sp=make(d);nn=run(x.reshape(-1,x.shape[-1]),i.reshape(-1)).reshape(y.shape)
  bg=np.array([.12,.18,.25]);out=[]
  for v in (nn,y):
   v=np.where(m[...,None],v,bg);out.append(Image.fromarray((np.clip(v,0,1)*255+.5).astype('uint8')))
  canvas=Image.new('RGB',(768,270),(21,26,35));draw=ImageDraw.Draw(canvas)
  for j,(im,label) in enumerate(zip(out,[a.mode+' neural reconstruction','Ray-traced hyper-realistic teacher'])):canvas.paste(im,(j*384,30));draw.text((j*384+10,8),label,fill='white')
  canvas.save('hyper_'+prefix+'_'+f.stem+'.png')
