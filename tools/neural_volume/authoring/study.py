import os
os.environ.setdefault("OPENBLAS_NUM_THREADS","4")
os.environ.setdefault("OMP_NUM_THREADS","4")
import numpy as np
from scipy.ndimage import map_coordinates, zoom, gaussian_filter
from pathlib import Path
from PIL import Image, ImageFont, ImageDraw
import time, json, subprocess
S=Path(__file__).parent
H,W,D=180,120,64
rng=np.random.default_rng(38271)
# Periodic 3D world fields; the same grid persists across time.
noise_grid=rng.random((64,64,64),dtype=np.float32)*2-1
def noise(x,y,z,f,off):
    x,y,z=np.broadcast_arrays(x,y,z)
    coords=np.stack([x*f+off*7.43,y*f+off*13.17,z*f+off*19.23])
    return map_coordinates(noise_grid,coords,order=1,mode='grid-wrap',prefilter=False)
def smoothstep(a,b,x):
    t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def field(h,w,d,t,wind,angle,seed,detail):
    x=np.linspace(-1.22,1.22,w,dtype=np.float32)[None,:,None]
    y=np.linspace(3.65,.025,h,dtype=np.float32)[:,None,None]
    z=np.linspace(-1.18,1.18,d,dtype=np.float32)[None,None,:]
    cx=np.cos(angle)*x+np.sin(angle)*z
    cz=-np.sin(angle)*x+np.cos(angle)*z
    age=y/.48
    # unsteady centerline, expansion, swirling advection. Coordinates advect coherently.
    bend=wind*y*.36+.12*np.sin(1.8*y-.9*t+seed)*smoothstep(0,.7,y)
    cz0=.15*np.sin(y*1.43-t*.71+seed)*smoothstep(.1,1.1,y)
    radius=.055+.19*y+.052*np.sin(y*3.9-t*1.8+seed)*smoothstep(.05,1.5,y)
    qx=(cx-bend)*1.21
    qz=(cz-cz0)
    ny=y-.53*t
    wx=noise(cx-wind*t*.18,ny,cz,1.45,seed)
    wz=noise(cx,ny,cz-wind*t*.13,1.45,seed+2)
    warp=.12+.055*y
    qx=qx+wx*warp*smoothstep(.08,.55,y)
    qz=qz+wz*warp*smoothstep(.08,.55,y)
    radial=(qx*qx+qz*qz)/(radius*radius)
    envelope=np.exp(-radial*1.32)
    n1=noise(cx-wind*t*.13,ny,cz,2.8,seed+4)
    n2=noise(cx-wind*t*.13,ny,cz,5.7,seed+6)
    n3=noise(cx-wind*t*.13,ny,cz,11.5,seed+7) if detail else 0.
    n4=noise(cx-wind*t*.13,ny,cz,22.7,seed+5) if detail else 0.
    ridged=.92+n1*.94+n2*.55+n3*.31+n4*.17
    # uneven billows pulse up the source; density decays near top.
    density=envelope*np.maximum(ridged-.30,0)**1.6
    density*= (1-.80*smoothstep(2.20,3.65,y)) * (1.1+.26*np.sin(y*8.4-t*4.03+seed))
    density*=2.0
    return density.astype(np.float32)
def integrate(rho,light,honey):
    ds=2.36/rho.shape[-1]; dx=2.44/rho.shape[1]
    # extinction Beer-Lambert; directional light optical-depth attenuation.
    shadow=np.exp(-np.cumsum(rho,axis=1)*dx*1.12) if light>0 else np.exp(-np.cumsum(rho[:,::-1,:],axis=1)[:,::-1,:]*dx*1.12)
    ext=rho*ds*1.52
    alpha=1-np.exp(-ext)
    prefix=np.cumsum(ext,axis=2)-ext
    T=np.exp(-prefix)
    w=T*alpha
    opacity=w.sum(axis=2)
    sun=(w*shadow).sum(axis=2)
    z=np.linspace(-1,1,rho.shape[-1],dtype=np.float32)
    depth=(w*z).sum(axis=2)/np.maximum(opacity,.01)
    # output optical quantities separate from art direction.
    return np.stack([opacity,sun,depth],axis=-1)
def resize(arr,h,w):
    return zoom(arr,(h/arr.shape[0],w/arr.shape[1],1),order=1,prefilter=False)
def frame(tr,t):
    wind,light,honey,seed,ainit=tr
    angle=ainit+.14*np.sin(t*.42+seed)
    hi=integrate(field(H,W,D,t,wind,angle,seed,True),light,honey)
    lo=resize(integrate(field(H//4,W//4,D//4,t,wind,angle,seed,False),light,honey),H,W)
    a,l,depth=np.moveaxis(lo,-1,0)
    yy,xx=np.mgrid[0:H,0:W];x=(xx/(W-1)*2-1)*1.22;y=(1-yy/(H-1))*3.625+.025
    # Three cheap local advected field probes: one at coarse projected optical depth,
    # no native full-resolution density/shadow raymarch supplied to network.
    z=depth*1.18
    cx=np.cos(angle)*x+np.sin(angle)*z;cz=-np.sin(angle)*x+np.cos(angle)*z
    n3=noise(cx-wind*t*.13,y-.53*t,cz,11.5,seed+7)
    n4=noise(cx-wind*t*.13,y-.53*t,cz,22.7,seed+5)
    n2=noise(cx-wind*t*.13,y-.53*t,cz,5.7,seed+6)
    gx,gy=np.gradient(a);lx,ly=np.gradient(l)
    sparse=integrate(field(H,W,8,t,wind,angle,seed,True),light,honey)
    sa,sl,sd=np.moveaxis(sparse,-1,0)
    feat=np.stack([a,l,depth,sa,sl,sd,sa-a,sl-l,gx*8,gy*8,lx*8,ly*8,gaussian_filter(a,1.2)-a,
       y/3.65,x/1.22,np.full_like(a,light),np.full_like(a,wind),np.full_like(a,honey),
       n2,n3,n4,a*n3,a*n4],axis=-1).astype(np.float32)
    return feat,hi[...,:2],sparse[...,:2]
TRAIN=[(-.37,1,0.,1.0,.0),(.38,-1,1.,2.,-.18),(.04,1,1.,3.,.20),(-.04,-1,0.,4.,.34),(.24,1,0.,5.,-.32)]
TEST=[(.20,-1,1.,7.,.12),(-.22,1,0.,8.,-.23)]
def train():
    features=[];target=[];coarse=[]
    for i,tr in enumerate(TRAIN):
        tic=time.time()
        for t in np.linspace(.14,5.8,14):
            f,y,b=frame(tr,float(t))
            # balanced plume and edge sample, held-out trajectories never enter fit.
            mask=np.flatnonzero((f[...,0].ravel()>.02)|(y[...,0].ravel()>.02))
            idx=np.concatenate([rng.choice(mask,2000,replace=True),rng.integers(0,H*W,500)])
            features.append(f.reshape(-1,f.shape[-1])[idx]);target.append(y.reshape(-1,2)[idx]);coarse.append(b.reshape(-1,2)[idx])
        print('train trajectory',i,time.time()-tic,flush=True)
    F=np.concatenate(features); Y=np.concatenate(target); B=np.concatenate(coarse)
    # Train residual, actual dense nonlinear MLP via Adam mini-batches.
    mu=F.mean(0);std=np.maximum(F.std(0),.025);F=(F-mu)/std;R=Y-B
    rngfit=np.random.default_rng(291)
    pars=[(rngfit.standard_normal((F.shape[1],48))*np.sqrt(2/F.shape[1])).astype('f'),np.zeros(48,'f'),
        (rngfit.standard_normal((48,32))*np.sqrt(2/48)).astype('f'),np.zeros(32,'f'),
        (rngfit.standard_normal((32,2))*.012).astype('f'),np.zeros(2,'f')]
    mom=[np.zeros_like(p) for p in pars];vel=[np.zeros_like(p) for p in pars]; step=0
    for epoch in range(16):
        for batch in np.array_split(rngfit.permutation(len(F)),110):
            x=F[batch];r=R[batch]
            z=x@pars[0]+pars[1];a=np.maximum(z,0)
            z2=a@pars[2]+pars[3];a2=np.maximum(z2,0)
            pred=a2@pars[4]+pars[5];e=pred-r;d=e*2/e.size
            d2=(d@pars[4].T)*(z2>0);d1=(d2@pars[2].T)*(z>0)
            grads=[x.T@d1,d1.sum(0),a.T@d2,d2.sum(0),a2.T@d,d.sum(0)]
            step+=1
            for i,(p,g) in enumerate(zip(pars,grads)):
                mom[i]=.9*mom[i]+.1*g;vel[i]=.999*vel[i]+.001*g*g
                p-=.0018*mom[i]/(1-.9**step)/(np.sqrt(vel[i]/(1-.999**step))+1e-7)
        print('epoch',epoch,'MSE',float(np.mean(e*e)),flush=True)
    np.savez_compressed(S/'weights.npz',mu=mu,std=std,**{f'p{i}':p for i,p in enumerate(pars)})
def infer(f,b,weights):
    x=(f.reshape(-1,f.shape[-1])-weights['mu'])/weights['std']
    a=np.maximum(x@weights['p0']+weights['p1'],0)
    a2=np.maximum(a@weights['p2']+weights['p3'],0)
    res=(a2@weights['p4']+weights['p5']).reshape(H,W,2)
    p=np.clip(b+res*smoothstep(.001,.025,np.maximum(b[...,0],f[...,0]))[...,None],0,1);p[...,1]=np.minimum(p[...,0],p[...,1]); return p
def rgb(v,honey):
    a=v[...,0,None];l=v[...,1,None]
    bg=np.zeros((H,W,3),np.float32)
    xx,yy=np.meshgrid(np.linspace(-1,1,W),np.linspace(1,0,H))
    halo=np.exp(-4*(xx*xx+.48*(yy-.48)**2))
    bg[:]=np.array([.012,.019,.028])+halo[...,None]*np.array([.023,.03,.041])
    if honey:
        amb=np.array([.28,.13,.045]);sun=np.array([1.02,.73,.28])
    else:
        amb=np.array([.15,.18,.24]);sun=np.array([.78,.86,.92])
    c=bg*(1-a)+a*amb+l*sun
    c=np.clip(c,0,1)**(1/2.2)
    return np.uint8(c*255+.5)
def evaluate():
    w=np.load(S/'weights.npz'); out=S/'frames';out.mkdir(exist_ok=True)
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',25)
    small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',17)
    metrics={};k=0
    for j,tr in enumerate(TEST):
        sums=np.zeros(4);temporal=np.zeros(2);n=0;prev=None
        for i,t in enumerate(np.linspace(.08,5.6,48)):
            f,y,b=frame(tr,float(t));p=infer(f,b,w)
            mask=(y[...,0]>.02)|(b[...,0]>.02)
            sums+= [np.sum((b-y)**2),np.sum((p-y)**2),np.sum((b[mask]-y[mask])**2),np.sum((p[mask]-y[mask])**2)]
            n+=np.sum(mask)*2
            if prev is not None:
                by,pred,gt=prev; temporal += [np.mean(((b-by)-(y-gt))**2),np.mean(((p-pred)-(y-gt))**2)]
            prev=(b,p,y)
            # Three honest panels, same color transform for all.
            im=Image.new('RGB',(1116,644),(15,23,33));d=ImageDraw.Draw(im)
            d.text((22,14),('HONEY STEAM' if tr[2] else 'COLD SMOKE')+'  |  Unseen motion trajectory',font=font,fill=(231,226,218))
            labels=['8-step sparse volume','Learned reconstruction','Offline volume reference']
            for col,(name,vals) in enumerate(zip(labels,[b,p,y])):
                xpos=12+col*368
                d.text((xpos+12,52),name,font=small,fill=(223,231,237))
                pic=Image.fromarray(rgb(vals,tr[2])).resize((352,528),Image.Resampling.LANCZOS)
                im.paste(pic,(xpos,80))
            d.text((24,619),'Same camera and lighting   •   Held-out time, wind and seed   •   Offline concept, not game footage',font=small,fill=(158,174,185))
            im.save(out/f'{k:04}.png'); k+=1
        denom=48*H*W*2
        metrics[str(j)]={'coarse_mse':sums[0]/denom,'learned_mse':sums[1]/denom,'coarse_plume_mse':sums[2]/n,'learned_plume_mse':sums[3]/n,'coarse_temporal_delta_error':temporal[0]/47,'learned_temporal_delta_error':temporal[1]/47}
        print('test',j,metrics[str(j)],flush=True)
    (S/'metrics.json').write_text(json.dumps(metrics,indent=2))
    subprocess.run(['ffmpeg','-y','-framerate','15','-i',str(out/'%04d.png'),'-c:v','libx264','-crf','19','-pix_fmt','yuv420p','-movflags','+faststart',str(S/'Neural-Volumetric-Smoke-Honey.mp4')],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    for n,name in [(24,'Honey-Steam-Comparison.png'),(74,'Cold-Smoke-Comparison.png')]:
        import shutil;shutil.copyfile(out/f'{n:04}.png',S/name)
if __name__=='__main__':
    train();evaluate()
