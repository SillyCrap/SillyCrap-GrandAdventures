"""Real mesh-free primary visibility experiment: ray-box proxy + trained
view-dependent occupancy, depth and radiance. No detailed mesh, normal map,
teacher RGB, teacher geometry/depth/mask or UV supplied during inference.
Only three precomputed world-space bounds, camera and light. Source Blender
reference meshes used to create training targets, and to fit box bounds.
Scene foreground only, on a constant transparent-style background.
"""
from pathlib import Path
import numpy as np, json,time
from PIL import Image,ImageDraw,ImageFont
R=Path(__file__).resolve().parent; S=R.parent/'neural-shading'
rng=np.random.default_rng(5501)
chunks=json.loads((S/'proxy_geometry.json').read_text())
bounds=[]
for k in (1,2,3):
 p=np.concatenate([np.asarray(x['verts']) for x in chunks if x['class']==k])
 bounds.append([p.min(0)-.04,p.max(0)+.04])
bounds=np.asarray(bounds,dtype=np.float32)
(R/'bounds.json').write_text(json.dumps({'bounds':bounds.tolist(),'classes':['Honey jar','Boulder','Lantern post'],'triangles':36,'source':'box extrema of original decimated shadow proxy + .04m padding'},indent=2))
def rays(camera,H,W):
 f=np.array([0,.15,.72])-camera;f/=np.linalg.norm(f)
 r=np.cross(f,[0,0,1]);r/=np.linalg.norm(r);u=np.cross(r,f)
 yy,xx=np.indices((H,W));x=((xx+.5)/W-.5)*36/42;y=(.5-(yy+.5)/H)*36/42*H/W
 d=f+x[...,None]*r+y[...,None]*u;return (d/np.linalg.norm(d,axis=-1,keepdims=True)).astype(np.float32)
def rgb(v):v=np.clip(v,0,1);return np.where(v<=.0031308,12.92*v,1.055*v**(1/2.4)-.055).astype(np.float32)
def box_features(camera,ray,light,k):
 mn,mx=bounds[k];center=(mn+mx)*.5;half=(mx-mn)*.5
 orig=(camera-center)/half;rd=ray/half
 rd=np.where(np.abs(rd)<1e-7,np.copysign(1e-7,rd),rd)
 a=(-1-orig)/rd;b=(1-orig)/rd
 en=np.maximum(np.minimum(a,b).max(-1),0);ex=np.maximum(a,b).min(-1)
 hit=ex>en
 ep=orig+rd*en[...,None];xp=orig+rd*ex[...,None]
 # Exact normalized canonical local ray geometry; no image sampling.
 loc=np.concatenate([ep,xp,ray],-1);features=[loc,np.broadcast_to(np.eye(3,dtype=np.float32)[k],loc.shape[:-1]+(3,))]
 for f in (1,2,4,8,16):
  features.extend((np.sin(loc*f*np.pi),np.cos(loc*f*np.pi)))
 features=np.concatenate(features,-1).astype(np.float32)
 l=np.broadcast_to(light,ray.shape);extra=np.concatenate([l,ray,l*ray],-1).astype(np.float32)
 return hit,en.astype(np.float32),ex.astype(np.float32),features,extra
def select(file,valid=False):
 with np.load(file) as d:
  ids=d['id'][...,0].astype(int);H,W=ids.shape;cam=d['camera'];ray=rays(cam,H,W);pos=d['pos'][...,:3];dist=np.sum((pos-cam)*ray,axis=-1)
  target=rgb(d['rgb'][...,:3]);out=[];coverage=[]
  for k in range(3):
   hit,en,ex,f,e=box_features(cam,ray,d['light'],k);positive=ids==k+1
   coverage.append((int((positive&hit).sum()),int(positive.sum())))
   # Another actual visible object before end of the box leaves its interior unobserved.
   unknown=(ids>0)&(~positive)&(dist>0)&(dist<ex-.005)
   neg=hit&(~positive)&(~unknown)
   p=np.flatnonzero(hit&positive);n=np.flatnonzero(neg)
   if valid:
    j=np.concatenate([p,n])
   else:
    j=np.concatenate([rng.choice(p,min(1500,len(p)),replace=False),rng.choice(n,min(1500,len(n)),replace=False)])
   if len(j)==0:continue
   depth=np.clip((dist-en)/np.maximum(ex-en,1e-5),0,1).astype(np.float32)
   out.append((f.reshape(-1,f.shape[-1])[j],e.reshape(-1,9)[j],positive.ravel()[j].astype(np.float32)[:,None],depth.ravel()[j,None],target.reshape(-1,3)[j]))
  return out,coverage
files=sorted((S/'data_photo_v2').glob('frame_*.npz'))
train=[];val=[];cov=np.zeros((3,2),int)
for f in files:
 i=int(f.stem.split('_')[-1]);x,c=select(f,i%5==4);cov+=c;(val if i%5==4 else train).extend(x)
print('box coverage',cov,flush=True)
X,E,A,Dp,C=map(np.concatenate,zip(*train));V,VE,VA,VD,VC=map(np.concatenate,zip(*val));del train,val
print('data',X.shape,V.shape,'positive',A.mean(),VA.mean(),flush=True)
def init(sizes):
 W=[(rng.normal(size=(a,b))*np.sqrt(2/a)).astype(np.float32) for a,b in zip(sizes,sizes[1:])]
 B=[np.zeros(b,np.float32) for b in sizes[1:]]
 return W,B
GW,GB=init([X.shape[1],128,128,96,34]);CW,CB=init([32+9,96,96,3]);GB[-1][1]=.5;CB[-1][:]=.4
params=[v for W,B in ((GW,GB),(CW,CB)) for pair in zip(W,B) for v in pair];mom=[np.zeros_like(p) for p in params];sq=[np.zeros_like(p) for p in params]
def forward(x,W,B):
 z=[x]
 for j,(w,b) in enumerate(zip(W,B)):
  u=z[-1]@w+b;z.append(np.maximum(u,0) if j<len(W)-1 else u)
 return z
def back(z,W,g):
 out=[]
 for j in reversed(range(len(W))):
  out[0:0]=[z[j].T@g,g.sum(0)];g=g@W[j].T
  if j:g*=z[j]>0
 return out,g
def sig(x):return 1/(1+np.exp(-np.clip(x,-20,20)))
def prediction(x,e):
 g=forward(x,GW,GB)[-1];c=forward(np.concatenate([g[:,2:],e],1),CW,CB)[-1]
 return sig(g[:,:1]),np.clip(g[:,1:2],0,1),np.clip(c,0,1)
posix=np.flatnonzero(A[:,0]>.5);negix=np.flatnonzero(A[:,0]<.5)
def score():
 pa=[];pd=[];pc=[]
 for st in range(0,len(V),8192):
  a,b,c=prediction(V[st:st+8192],VE[st:st+8192]);pa.append(a);pd.append(b);pc.append(c)
 a,b,c=map(np.concatenate,(pa,pd,pc));mask=VA[:,0]>.5
 inter=np.count_nonzero((a>.5)&(VA>.5));union=np.count_nonzero((a>.5)|(VA>.5))
 return {'candidate_iou':inter/max(1,union),'visible_color_psnr':float(-10*np.log10(np.mean((c[mask]-VC[mask])**2))),'visible_depth_mae':float(np.abs(b[mask]-VD[mask]).mean())}
for step in range(1,5501):
 j=np.r_[rng.choice(posix,768),rng.choice(negix,768)];rng.shuffle(j)
 g=forward(X[j],GW,GB);t=g[-1];col=forward(np.concatenate([t[:,2:],E[j]],1),CW,CB)
 mask=A[j];den=mask.sum();a=sig(t[:,:1]);dc=(col[-1]-C[j])*mask*2/(den*3)
 cg,dx=back(col,CW,dc);dt=np.zeros_like(t);dt[:,:1]=.65*(a-mask)/len(j);dt[:,1:2]=.35*2*(t[:,1:2]-Dp[j])*mask/den;dt[:,2:]=dx[:,:32]
 gg,_=back(g,GW,dt)
 lr=.0011*(.18+.82*(1+np.cos(np.pi*step/5500))/2)
 for p,m,s,v in zip(params,mom,sq,gg+cg):
  m*=.9;m+=.1*v;s*=.999;s+=.001*v*v;p-=lr*m/(1-.9**step)/(np.sqrt(s/(1-.999**step))+1e-8)
 if step%500==0:print(step,score(),flush=True)
np.savez_compressed(R/'weights.npz',**{f'GW{i}':x for i,x in enumerate(GW)},**{f'GB{i}':x for i,x in enumerate(GB)},**{f'CW{i}':x for i,x in enumerate(CW)},**{f'CB{i}':x for i,x in enumerate(CB)},bounds=bounds)
report={'train_pixels':len(X),'validation_pixels':len(V),'box_reference_coverage':cov.tolist(),'metrics':score(),'proxy_triangles':36,'frames':{'train':64,'heldout':16}}
# True full-screen evaluation: prediction uses box features only, composites
# the nearest learned hit over a constant background. The target is masked
# reference foreground, and teacher depth/IDs are never used by prediction.
def image(d):
 H,W=d['id'].shape[:2];cam=d['camera'];ray=rays(cam,H,W)
 bg=np.array([.12,.16,.21],np.float32);out=np.broadcast_to(bg,(H,W,3)).copy();raw=out.copy()
 dist=np.full((H,W),np.inf,np.float32);rdist=dist.copy();colors=np.array([[.65,.35,.08],[.4,.44,.5],[.6,.22,.16]],np.float32);labels=np.zeros((H,W),np.int32)
 for k in range(3):
  hit,en,ex,f,e=box_features(cam,ray,d['light'],k);yy,xx=np.where(hit);q=en[yy,xx];mask=q<rdist[yy,xx];raw[yy[mask],xx[mask]]=colors[k];rdist[yy[mask],xx[mask]]=q[mask]
  a=[];dep=[];c=[]
  for st in range(0,len(yy),8192):
   sl=slice(st,st+8192);aa,dd,cc=prediction(f[yy[sl],xx[sl]],e[yy[sl],xx[sl]]);a.append(aa);dep.append(dd);c.append(cc)
  if not a:continue
  a=np.concatenate(a)[:,0];dep=np.concatenate(dep)[:,0];c=np.concatenate(c);p=en[yy,xx]+dep*(ex[yy,xx]-en[yy,xx]);m=(a>.5)&(p<dist[yy,xx]);out[yy[m],xx[m]]=c[m];dist[yy[m],xx[m]]=p[m];labels[yy[m],xx[m]]=k+1
 tid=d['id'][...,0].astype(int);truth=np.where(((tid>0)&(tid<4))[...,None],rgb(d['rgb'][...,:3]),bg)
 return raw,out,truth,labels,tid
imgs=[]
for f in [x for x in files if int(x.stem.split('_')[-1])%5==4]:
 with np.load(f) as d:
  raw,p,y,lab,t=image(d);real=(t>0)&(t<4);out=lab>0;u=out|real
  iou=float(np.count_nonzero(out&real)/max(1,np.count_nonzero(u)));ps=float(-10*np.log10(np.mean((p[u]-y[u])**2)));imgs.append({'frame':f.stem,'silhouette_iou':iou,'foreground_union_psnr':ps})
report['full_composite']=imgs
(R/'metrics.json').write_text(json.dumps(report,indent=2));print('FINAL',report,flush=True)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
for f in sorted((S/'data_photo_v2_preview').glob('frame_*.npz')):
 with np.load(f) as d:
  raw,p,y,lab,t=image(d);H,W=lab.shape;canvas=Image.new('RGB',(W*3,H+52),'#141d29');draw=ImageDraw.Draw(canvas)
  for j,(q,label) in enumerate(zip((raw,p,y),('36-triangle box silhouettes','Learned occupancy, depth & color','Actual detailed geometry reference'))):
   canvas.paste(Image.fromarray((q*255+.5).astype(np.uint8)),(j*W,52));draw.text((j*W+12,13),label,font=ImageFont.truetype(font,19),fill='white')
  canvas.save(R/f'Box-Neural-{f.stem}.png')
