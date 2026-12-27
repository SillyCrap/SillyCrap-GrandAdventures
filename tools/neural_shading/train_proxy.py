"""Train compact, deterministic geometry-conditioned neural shader (NumPy only).
No colour, texture, conventional shading or shadow pass enters the network.
Inputs available from the rasterized triangle and global light/camera state.
"""
import numpy as np, time, json, argparse
from pathlib import Path
from PIL import Image,ImageDraw
parser=argparse.ArgumentParser()
parser.add_argument('--data',default='data_v2'); parser.add_argument('--width',type=int,default=32)
parser.add_argument('--steps',type=int,default=3500)
a=parser.parse_args(); rng=np.random.default_rng(1256)
def norm(x):
    return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-5)
def srgb(x):
    x=np.clip(x,0,1);return np.where(x<=.0031308,x*12.92,1.055*x**(1/2.4)-.055)
def features(d):
    pos=d['pos'][...,:3]; normal=norm(d['normal'][...,:3]); uv=d['uv'][...,:2]
    ids=np.rint(d['id'][...,0]).astype(int).clip(0,4)
    light=np.broadcast_to(d['light'][None,None,:],pos.shape)
    view=norm(d['camera'][None,None,:]-pos)
    ident=np.eye(5,dtype=np.float32)[ids][...,1:]
    parts=[pos/4,normal,uv,light,view,ident,(normal*light).sum(-1,keepdims=True),d['visibility'][...,None]]
    # Coordinates, not sampled images. Position distinguishes static occluders
    # and UV lets the network memorise appearance on the actual source mesh.
    for freq in (1,2,4):
        parts.extend((np.sin(pos*freq*np.pi),np.cos(pos*freq*np.pi)))
    for freq in (1,2,4,8,16):
        parts.extend((np.sin(uv*freq*2*np.pi),np.cos(uv*freq*2*np.pi)))
    x=np.concatenate(parts,axis=-1).astype(np.float32)
    y=srgb(d['rgb'][...,:3]).astype(np.float32)
    mask=(ids>0)&(d['rgb'][...,3]>.98)
    return x,y,ids,mask
train=[]; val=[]
for file in sorted(Path(a.data).glob('frame_*.npz')):
    with np.load(file) as d:
        x,y,ids,mask=features(d)
        item=(file.stem,x,y,ids,mask)
        (val if bool(d['heldout']) else train).append(item)
assert len(train)>=20 and len(val)>=6
X=np.concatenate([x[m] for _,x,y,i,m in train]); Y=np.concatenate([y[m] for _,x,y,i,m in train]); I=np.concatenate([i[m] for _,x,y,i,m in train])
Xv=np.concatenate([x[m] for _,x,y,i,m in val]); Yv=np.concatenate([y[m] for _,x,y,i,m in val]); Iv=np.concatenate([i[m] for _,x,y,i,m in val])
print('Training',len(X),len(Xv),X.shape[1],np.bincount(I), flush=True)
# Regress fitted colour plus a cheap directional Lambert term as a true
# geometry-only non-neural baseline; training samples only.
base=np.zeros((5,2,3),np.float32)
for k in range(1,5):
    rows=I==k
    b=np.stack([np.ones(rows.sum()),np.maximum(X[rows,18],0)],axis=1)
    base[k]=np.linalg.lstsq(b,Y[rows],rcond=None)[0]
# Dot product at input index 18: pos3 normal3 uv2 light3 view3 ids4 = 18.
def baseline(x,i):
    return np.clip(base[i,0]+np.maximum(x[...,18:19],0)*base[i,1],0,1)
# A learned latent atlas: eight feature values per material/UV cell.
# These are not original diffuse/normal/roughness texels. Gradients come
# exclusively from matching the offline lit reference images.
GRID=64; C=8
E=(rng.normal(size=(5,GRID,GRID,C))*.02).astype(np.float32)
EM=np.zeros_like(E); EV=np.zeros_like(E)
def latent(x,ids):
    uv=np.clip(x[...,6:8],0,1)*(GRID-1); lo=np.floor(uv).astype(int); f=uv-lo
    h=np.zeros((len(x),C),np.float32); ix=[]; coeff=[]
    for dx,dy in ((0,0),(1,0),(0,1),(1,1)):
        jj=(ids,np.minimum(lo[:,1]+dy,GRID-1),np.minimum(lo[:,0]+dx,GRID-1))
        c=((f[:,0] if dx else 1-f[:,0])*(f[:,1] if dy else 1-f[:,1])).astype(np.float32)
        h+=E[jj]*c[:,None];ix.append(jj);coeff.append(c)
    return np.concatenate([x,h],axis=1),ix,coeff
sizes=[X.shape[1]+C,a.width,a.width,3]
W=[(rng.normal(size=(l,r))*np.sqrt(2/l)).astype(np.float32) for l,r in zip(sizes,sizes[1:])]
B=[np.zeros(r,np.float32) for r in sizes[1:]]
B[-1][:]=.5
params=[v for pair in zip(W,B) for v in pair]; M=[np.zeros_like(v) for v in params]; V=[np.zeros_like(v) for v in params]
def run(x,ids,cache=False):
    inp,ix,coeff=latent(x,ids); z=[inp]
    for i,(w,b) in enumerate(zip(W,B)):
        h=z[-1]@w+b
        z.append(np.maximum(h,0) if i<len(W)-1 else h)
    return (z,ix,coeff) if cache else np.clip(z[-1],0,1)
groups=[np.flatnonzero(I==i) for i in range(1,5)]
best=1e6; best_params=None; losses=[]
t=time.perf_counter()
for step in range(1,a.steps+1):
    # Balanced materials, avoid the snow plane dominating the learned model.
    j=np.concatenate([rng.choice(g,384,replace=True) for g in groups]); rng.shuffle(j)
    z,ix,coeff=run(X[j],I[j],True); residual=z[-1]-Y[j]
    grad=2*residual/residual.size
    gd=[]
    for i in reversed(range(len(W))):
        gd[0:0]=[z[i].T@grad,grad.sum(axis=0)]
        if i: grad=(grad@W[i].T)*(z[i]>0)
        else: eg=(grad@W[i].T)[:,-C:]
    lr=.0015*(.25+.75*(1+np.cos(np.pi*step/a.steps))/2)
    for p,m,v,g in zip(params,M,V,gd):
        m*=.9; m+=.1*g; v*=.999; v+=.001*g*g
        p-=lr*(m/(1-.9**step))/(np.sqrt(v/(1-.999**step))+1e-8)
    # Sparse per-texel Adam updates; all four bilinear taps are trained.
    egfull=np.zeros_like(E)
    for jj,c in zip(ix,coeff):np.add.at(egfull,jj,eg*c[:,None])
    EM*=.9; EM+=.1*egfull; EV*=.999; EV+=.001*egfull*egfull
    E-=lr*(EM/(1-.9**step))/(np.sqrt(EV/(1-.999**step))+1e-8)
    if step%250==0 or step==a.steps:
        loss=float(np.mean((run(Xv,Iv)-Yv)**2)); losses.append([step,loss]); print(step,loss,flush=True)
        # Heldout used only to report progress. No checkpoint selection.
print('seconds',time.perf_counter()-t,flush=True)
def metrics(pred,target): 
    err=pred-target
    mse=float(np.mean(err*err))
    return {'mae':float(np.mean(np.abs(err))),'psnr_db':float(-10*np.log10(mse)),'mse':mse}
pred=run(Xv,Iv); simple=baseline(Xv,Iv); report={'train_frames':len(train),'heldout_frames':len(val),'train_pixels':len(X),'heldout_pixels':len(Xv),'layers':sizes,'parameters':sum(v.size for v in params)+E.size,'latent_size':list(E.shape),'macs_per_pixel':sum(w.size for w in W),'geometry_only_lambert':metrics(simple,Yv),'neural':metrics(pred,Yv),'per_object':{},'curves':losses}
for k in range(1,5): 
    m=Iv==k; report['per_object'][str(k)]={'neural':metrics(pred[m],Yv[m]),'baseline':metrics(simple[m],Yv[m])}
# CPU timing only, not a GPU or gameplay benchmark.
for _ in range(3): run(Xv[:65536],Iv[:65536])
timings=[]
for _ in range(8):
    t0=time.perf_counter();run(Xv[:65536],Iv[:65536]);timings.append((time.perf_counter()-t0)*1e3)
report['cpu_65536_pixels_ms_median']=float(np.median(timings))
print(json.dumps(report,indent=2),flush=True)
np.savez_compressed(f'weights_proxy{a.width}.npz',**{f'W{i}':w for i,w in enumerate(W)},**{f'B{i}':b for i,b in enumerate(B)},E=E)
Path(f'metrics_proxy{a.width}.json').write_text(json.dumps(report,indent=2))
# Artifacts: same-camera / heldout only. No pixel synthesis outside geometry.
for name,x,y,i,m in val:
    raw=baseline(x,i); nn=run(x.reshape(-1,x.shape[-1]),i.reshape(-1)).reshape(y.shape); 
    # Background is display-only neutral blue grey, applied equally.
    bg=np.array([.12,.18,.25]); images=[]
    for v in [raw,nn,y]:
        v=np.where(m[...,None],v,bg)
        im=Image.fromarray((np.clip(v,0,1)*255+.5).astype('uint8')).resize((512,320),Image.Resampling.BICUBIC)
        images.append(im)
    canvas=Image.new('RGB',(1536,360),(21,26,35)); draw=ImageDraw.Draw(canvas)
    for k,(im,label) in enumerate(zip(images,['Cheap geometry + flat lighting','Learned texture + lighting','Offline original material / lighting'])):
        canvas.paste(im,(k*512,40));draw.text((k*512+10,12),label,fill='white')
    canvas.save(f'comparison_proxy{a.width}_{name}.png')
