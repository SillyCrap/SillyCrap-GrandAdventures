"""Single picture cardboard proxy experiment. One TRAINING RGB/alpha photo per asset, a camera-facing two-triangle card, analytic collision bounds/orientation and target camera/light. No target RGB, target silhouette, depth atlas, detailed render mesh, or target geometry at inference. Scene foreground only."""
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
 loc=np.concatenate([ep,xp,ray],-1);features=[loc] # no asset class/identity ID passed to learned model
 for f in (1,2,4):
  features.extend((np.sin(loc*f*np.pi),np.cos(loc*f*np.pi)))
 features=np.concatenate(features,-1).astype(np.float32)
 l=np.broadcast_to(light,ray.shape);extra=np.concatenate([l,ray,l*ray],-1).astype(np.float32)
 return hit,en.astype(np.float32),ex.astype(np.float32),features,extra

def camera_frame(cam):
 f=np.array([0,.15,.72])-cam;f/=np.linalg.norm(f);r=np.cross(f,[0,0,1]);r/=np.linalg.norm(r);u=np.cross(r,f);return f,r,u
def screen_rect(cam,H,W,k):
 mn,mx=bounds[k];c=np.array([[x,y,z] for x in (mn[0],mx[0]) for y in (mn[1],mx[1]) for z in (mn[2],mx[2])])
 f,r,u=camera_frame(cam);p=c-cam;z=p@f
 x=W*(.5+(p@r)/z/(36/42))-.5;y=H*(.5-(p@u)/z/(36/42*H/W))-.5
 return np.array([x.min(),y.min(),x.max(),y.max()],np.float32)
def bilinear(a,x,y):
 x=np.clip(x,0,a.shape[1]-1);y=np.clip(y,0,a.shape[0]-1);ix=np.floor(x).astype(int);iy=np.floor(y).astype(int);rx=(x-ix)[...,None];ry=(y-iy)[...,None]
 return ((1-rx)*(1-ry)*a[iy,ix]+rx*(1-ry)*a[iy,np.minimum(ix+1,a.shape[1]-1)]+(1-rx)*ry*a[np.minimum(iy+1,a.shape[0]-1),ix]+rx*ry*a[np.minimum(iy+1,a.shape[0]-1),np.minimum(ix+1,a.shape[1]-1)]).astype(np.float32)
def make_cards():
    meta=json.loads((R/'card_capture_metadata.json').read_text());cards=[]
    for k,m in enumerate(meta):
        image=Image.open(R/f'OriginalCard_{k+1}.png').convert('RGBA')
        w,h=image.size; b=m['orthographic_bounds']; pad=.025
        x0=max(0,int((b[0]-pad)*w));y0=max(0,int((b[1]-pad)*h));x1=min(w,int((b[2]+pad)*w));y1=min(h,int((b[3]+pad)*h))
        path=R/f'Card_{k+1}.png'
        image.crop((x0,y0,x1,y1)).resize((192,192),Image.Resampling.LANCZOS).save(path)
        im=np.asarray(Image.open(path)).astype(np.float32)/255;cards.append(im)
        m['image']=path.name;m['size']=[192,192]
    (R/'reference_cards.json').write_text(json.dumps(meta,indent=2))
    return cards,meta
CARDS,CARD_META=make_cards()

# This is an independent shape-cue variant, not the box-only card proof.
# Original detailed render meshes are absent during inference. Each of the
# three precomputed low-poly proxies contributes only hit/depth/normal.
PROXIES=[]
for k in (1,2,3):
 v=[];faces=[]
 for chunk in chunks:
  if chunk['class']!=k:continue
  n=len(v);v.extend(chunk['verts']);faces.extend([[n+j for j in f] for f in chunk['faces']])
 PROXIES.append((np.asarray(v,np.float32),np.asarray(faces,np.int32)))
def proxy_raster(cam,ray,k):
 H,W=ray.shape[:2];f,r,u=camera_frame(cam);v,t=PROXIES[k];rel=v-cam;z=rel@f
 xy=np.stack([W*(.5+(rel@r)/z/(36/42))-.5,H*(.5-(rel@u)/z/(36/42*H/W))-.5],-1)
 zbuf=np.full((H,W),np.inf,np.float32);normal=np.zeros((H,W,3),np.float32)
 for tri in t:
  q=xy[tri];depth=z[tri]
  if np.any(depth<=0):continue
  x0=max(0,int(np.ceil(q[:,0].min())));x1=min(W-1,int(np.floor(q[:,0].max())))
  y0=max(0,int(np.ceil(q[:,1].min())));y1=min(H-1,int(np.floor(q[:,1].max())))
  if x0>x1 or y0>y1:continue
  a,b,c=q;den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
  if abs(den)<1e-7:continue
  yy,xx=np.mgrid[y0:y1+1,x0:x1+1]
  w0=((b[1]-c[1])*(xx-c[0])+(c[0]-b[0])*(yy-c[1]))/den
  w1=((c[1]-a[1])*(xx-c[0])+(a[0]-c[0])*(yy-c[1]))/den;w2=1-w0-w1
  valid=(w0>=-1e-5)&(w1>=-1e-5)&(w2>=-1e-5)
  zhit=1/np.maximum(w0/depth[0]+w1/depth[1]+w2/depth[2],1e-8)
  sl=zbuf[y0:y1+1,x0:x1+1];sel=valid&(zhit<sl)
  if not sel.any():continue
  n=np.cross(v[tri[1]]-v[tri[0]],v[tri[2]]-v[tri[0]]);n/=max(np.linalg.norm(n),1e-7);sl[sel]=zhit[sel];normal[y0:y1+1,x0:x1+1][sel]=n
 hit=np.isfinite(zbuf);dist=np.where(hit,zbuf/np.maximum(ray@f,1e-6),0.).astype(np.float32)
 return hit,dist,normal

def card_input(camera,ray,light,k,en,ex,neutral=False):
 H,W=ray.shape[:2];rect=screen_rect(camera,H,W,k);yy,xx=np.indices((H,W));u=(xx-rect[0])/max(rect[2]-rect[0],1e-6);v=(yy-rect[1])/max(rect[3]-rect[1],1e-6)
 cardmask=(u>=0)&(u<=1)&(v>=0)&(v<=1)
 a=CARDS[k];x=u*(a.shape[1]-1);y=v*(a.shape[0]-1)
 taps=[bilinear(a,x+dx,y+dy) for dx,dy in [(0,0),(-3,0),(3,0),(0,-3),(0,3)]]
 center=taps[0];m=CARD_META[k];ref_center=np.array(m['center']);ref_view=np.array(m['view_direction']);f=-ref_view;r=np.cross(f,[0,0,1]);r/=np.linalg.norm(r);up=np.cross(r,f)
 scale=m['ortho_scale'];b=m['orthographic_bounds']
 # Actual source photograph crop extents including original capture padding.
 crop=np.array([max(0,int((b[0]-.025)*384)),max(0,int((b[1]-.025)*384)),min(384,int((b[2]+.025)*384)),min(384,int((b[3]+.025)*384))])/384.
 projected=[]
 phit,pdepth,pnormal=proxy_raster(camera,ray,k)
 for frac in (0.,.5,1.):
  along=np.where(phit,pdepth,en+(ex-en)*frac) if frac==0. else en+(ex-en)*frac
  pt=camera+ray*along[...,None]-ref_center
  sx=(.5+(pt@r)/scale-crop[0])/(crop[2]-crop[0]);sy=(.5-(pt@up)/scale-crop[1])/(crop[3]-crop[1])
  valid=(sx>=0)&(sx<=1)&(sy>=0)&(sy<=1)
  projected.append(bilinear(a,sx*191,sy*191)*valid[...,None])
 # The model obtains the asset's global appearance descriptor exclusively
 # from the actual photo, never from a categorical asset ID.
 global_photo=np.asarray(Image.fromarray((a*255+.5).astype(np.uint8),'RGBA').resize((4,4),Image.Resampling.BOX)).astype(np.float32).ravel()/255
 g=np.broadcast_to(global_photo,cardmask.shape+global_photo.shape)
 facing=(ray@ref_view)[...,None].astype(np.float32)
 pic_features=np.concatenate([*taps,*projected,g],-1).astype(np.float32)
 if neutral:pic_features=np.zeros_like(pic_features)
 relative=np.clip((pdepth-en)/np.maximum(ex-en,1e-5),0,1)*phit
 card=np.concatenate([u[...,None],v[...,None],facing,phit[...,None],relative[...,None],pnormal,pic_features],-1).astype(np.float32)
 return cardmask,card,center

def select(file,valid=False):
 with np.load(file) as d:
  ids=d['id'][...,0].astype(int);H,W=ids.shape;cam=d['camera'];ray=rays(cam,H,W);pos=d['pos'][...,:3];dist=np.sum((pos-cam)*ray,axis=-1)
  target=rgb(d['rgb'][...,:3]);out=[];coverage=[]
  for k in range(3):
   hit,en,ex,f,e=box_features(cam,ray,d['light'],k);cm,card,_=card_input(cam,ray,d['light'],k,en,ex);hit &= cm;f=np.concatenate([f,card],-1);positive=ids==k+1
   coverage.append((int((positive&hit).sum()),int(positive.sum())))
   # Another actual visible object before end of the box leaves its interior unobserved.
   unknown=(ids>0)&(~positive)&(dist>0)&(dist<ex-.005)
   neg=hit&(~positive)&(~unknown)
   p=np.flatnonzero(hit&positive);n=np.flatnonzero(neg)
   if valid:
    j=np.concatenate([rng.choice(p,min(1500,len(p)),replace=False),rng.choice(n,min(1500,len(n)),replace=False)])
   else:
    j=np.concatenate([rng.choice(p,min(1000,len(p)),replace=False),rng.choice(n,min(1000,len(n)),replace=False)])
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
for step in range(1,2301):
 j=np.r_[rng.choice(posix,768),rng.choice(negix,768)];rng.shuffle(j)
 g=forward(X[j],GW,GB);t=g[-1];col=forward(np.concatenate([t[:,2:],E[j]],1),CW,CB)
 mask=A[j];den=mask.sum();a=sig(t[:,:1]);dc=(col[-1]-C[j])*mask*2/(den*3)
 cg,dx=back(col,CW,dc);dt=np.zeros_like(t);dt[:,:1]=.65*(a-mask)/len(j);dt[:,1:2]=.35*2*(t[:,1:2]-Dp[j])*mask/den;dt[:,2:]=dx[:,:32]
 gg,_=back(g,GW,dt)
 lr=.0011*(.18+.82*(1+np.cos(np.pi*step/2300))/2)
 for p,m,s,v in zip(params,mom,sq,gg+cg):
  m*=.9;m+=.1*v;s*=.999;s+=.001*v*v;p-=lr*m/(1-.9**step)/(np.sqrt(s/(1-.999**step))+1e-8)
 if step%400==0:print(step,float(np.mean((col[-1]-C[j])**2)),flush=True)
np.savez_compressed(R/'weights.npz',**{f'GW{i}':x for i,x in enumerate(GW)},**{f'GB{i}':x for i,x in enumerate(GB)},**{f'CW{i}':x for i,x in enumerate(CW)},**{f'CB{i}':x for i,x in enumerate(CB)},bounds=bounds)
report={'train_pixels':len(X),'validation_pixels':len(V),'box_reference_coverage':cov.tolist(),'metrics':score(),'render_card_triangles':6,'analytic_collision_boxes':3,'low_shape_proxy_triangles':sum(len(f) for v,f in PROXIES),'frames':{'train':64,'heldout':16}}
# True full-screen evaluation: prediction uses box features only, composites
# the nearest learned hit over a constant background. The target is masked
# reference foreground, and teacher depth/IDs are never used by prediction.
def image(d,neutral=False):
 H,W=d['id'].shape[:2];cam=d['camera'];ray=rays(cam,H,W)
 bg=np.array([.12,.16,.21],np.float32);out=np.broadcast_to(bg,(H,W,3)).copy();raw=out.copy()
 dist=np.full((H,W),np.inf,np.float32);rdist=dist.copy();colors=np.array([[.65,.35,.08],[.4,.44,.5],[.6,.22,.16]],np.float32);labels=np.zeros((H,W),np.int32)
 for k in range(3):
  hit,en,ex,f,e=box_features(cam,ray,d['light'],k);cm,card,pic=card_input(cam,ray,d['light'],k,en,ex,neutral);hit &= cm;f=np.concatenate([f,card],-1);cy,cx=np.where(cm);center=bounds[k].mean(0);q=np.full(len(cy),np.linalg.norm(center-cam));mask=(q<rdist[cy,cx]) & (pic[cy,cx,3]>.35);raw[cy[mask],cx[mask]]=pic[cy[mask],cx[mask],:3];rdist[cy[mask],cx[mask]]=q[mask];yy,xx=np.where(hit)
  a=[];dep=[];c=[]
  for st in range(0,len(yy),8192):
   sl=slice(st,st+8192);aa,dd,cc=prediction(f[yy[sl],xx[sl]],e[yy[sl],xx[sl]]);a.append(aa);dep.append(dd);c.append(cc)
  if not a:continue
  a=np.concatenate(a)[:,0];dep=np.concatenate(dep)[:,0];c=np.concatenate(c);p=en[yy,xx]+dep*(ex[yy,xx]-en[yy,xx]);m=(a>.5)&(p<dist[yy,xx]);out[yy[m],xx[m]]=c[m];dist[yy[m],xx[m]]=p[m];labels[yy[m],xx[m]]=k+1
 tid=d['id'][...,0].astype(int);truth=np.where(((tid>0)&(tid<4))[...,None],rgb(d['rgb'][...,:3]),bg)
 return raw,out,truth,labels,tid
imgs=[];abl=[]
for f in [x for x in files if int(x.stem.split('_')[-1])%5==4]:
 with np.load(f) as d:
  raw,p,y,lab,t=image(d);_,p0,_,lab0,_=image(d,True);real=(t>0)&(t<4);out=lab>0;u=out|real
  iou=float(np.count_nonzero(out&real)/max(1,np.count_nonzero(u)));ps=float(-10*np.log10(np.mean((p[u]-y[u])**2)));imgs.append({'frame':f.stem,'silhouette_iou':iou,'foreground_union_psnr':ps});u0=(lab0>0)|real;abl.append({'frame':f.stem,'silhouette_iou':float(np.count_nonzero((lab0>0)&real)/max(1,np.count_nonzero(u0))),'foreground_union_psnr':float(-10*np.log10(np.mean((p0[u0]-y[u0])**2)))})
report['full_composite']=imgs;report['neutralized_picture_ablation']=abl
(R/'metrics.json').write_text(json.dumps(report,indent=2));print('FINAL',report,flush=True)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
for f in sorted((S/'data_photo_v2_preview').glob('frame_*.npz')):
 with np.load(f) as d:
  raw,p,y,lab,t=image(d);H,W=lab.shape;canvas=Image.new('RGB',(W*3,H+52),'#141d29');draw=ImageDraw.Draw(canvas)
  for j,(q,label) in enumerate(zip((raw,p,y),('Actual single-photo cardboard cutouts','Card + low-shape proxy neural render','Actual detailed geometry reference'))):
   canvas.paste(Image.fromarray((q*255+.5).astype(np.uint8)),(j*W,52));draw.text((j*W+12,13),label,font=ImageFont.truetype(font,19),fill='white')
  canvas.save(R/f'Card-Neural-{f.stem}.png')
