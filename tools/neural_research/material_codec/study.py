"""Offline photographic material codec; no game runtime changed.
Train shared neural patch decoder on source RGB, tangent-space normal, roughness.
Held-out checkerboard macrotiles excluded from training; encoded latents contain
information from their own reference patches, as expected for a material codec.
Exact source resolution 4096^2; no generative or performance claim.
"""
from pathlib import Path
import json,time,sys
import numpy as np
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parent
SRC=ROOT.parent/'neural-shading/photographic_teacher'
N=8; D=N*N*7
rng=np.random.default_rng(7116)
MATS=[('Snow','snow_02','diff'),('Stone','rock_surface','diff'),('Wood','fine_grained_wood','col')]
def data(stem,col):
    return np.concatenate([np.array(Image.open(SRC/f'{stem}_{col}_4k.jpg').convert('RGB')),np.array(Image.open(SRC/f'{stem}_nor_gl_4k.jpg').convert('RGB')),np.array(Image.open(SRC/f'{stem}_rough_4k.jpg').convert('L'))[:,:,None]],axis=2)
def blocks(img):return img.reshape(512,N,512,N,7).transpose(0,2,1,3,4).reshape(-1,D)
def unblock(b,h,w):return b.reshape(h//N,w//N,N,N,7).transpose(0,2,1,3,4).reshape(h,w,7)
yy,xx=np.indices((512,512)); held=((xx//16+3*(yy//16))%5==4).ravel()
train=[];val=[]
for name,stem,col in MATS:
    src=data(stem,col); b=blocks(src)
    i=rng.choice(np.flatnonzero(~held),28000,replace=False);j=rng.choice(np.flatnonzero(held),8000,replace=False)
    train.append(b[i].astype(np.float32)/255);val.append(b[j].astype(np.float32)/255)
    del src,b
X=np.concatenate(train);Y=np.concatenate(val); del train,val
flat=X.reshape(-1,7); mu=flat.mean(0);sig=np.maximum(flat.std(0),.025);del flat
norm=lambda z:((z.reshape(-1,N*N,7)-mu)/sig).reshape(-1,D)
Xn=norm(X);Yn=norm(Y)
cov=Xn.T@Xn / len(Xn)
v,e=np.linalg.eigh(cov); basis=e[:,::-1].copy()
def unnorm(z):return np.clip(z.reshape(-1,N*N,7)*sig+mu,0,1).reshape(-1,D)
def metrics(a,b):
    err=(a-b).reshape(-1,7);mse=np.mean(err**2,axis=0)
    return {'rgb_psnr':float(-10*np.log10(np.mean(mse[:3]))),'normal_rgb_psnr':float(-10*np.log10(np.mean(mse[3:6]))),'roughness_psnr':float(-10*np.log10(mse[6])),'combined_mae':float(np.abs(err).mean())}
report={'training_patches':len(X),'heldout_patches':len(Y),'input_file_resolution':4096,'patch_size':8,'models':{}}
for k in (16,32,64):
    B=basis[:,:k]; Z=Xn@B; V=Yn@B
    scale=np.maximum(np.quantile(np.abs(Z),.999,axis=0),.001).astype(np.float32)/127
    quant=lambda z:np.clip(np.rint(z/scale),-127,127).astype(np.int8).astype(np.float32)*scale
    Z=quant(Z);V=quant(V)
    p=[(rng.normal(size=(k,96))*.15).astype(np.float32),np.zeros(96,np.float32),np.zeros((96,D),np.float32),np.zeros(D,np.float32)]
    m=[np.zeros_like(x) for x in p];s=[np.zeros_like(x) for x in p]
    def decode(z):
        return z@B.T+np.maximum(z@p[0]+p[1],0)@p[2]+p[3]
    pre=metrics(unnorm(V@B.T),Y)
    for step in range(1,1801):
        j=rng.integers(0,len(Z),384);z=Z[j];h=np.maximum(z@p[0]+p[1],0)
        pred=z@B.T+h@p[2]+p[3];g=2*(pred-Xn[j])/pred.size
        dh=(g@p[2].T)*(h>0);gr=[z.T@dh,dh.sum(0),h.T@g,g.sum(0)]
        lr=.00075*(.25+.75*(1+np.cos(np.pi*step/1800))/2)
        for a,b,c,d in zip(p,m,s,gr):
            b*=.9;b+=.1*d;c*=.999;c+=.001*d*d;a-=lr*b/(1-.9**step)/(np.sqrt(c/(1-.999**step))+1e-8)
    after=metrics(unnorm(decode(V)),Y)
    report['models'][str(k)]={'linear':pre,'neural':after,'latent_bytes_per_patch':k,'reference_bytes_per_patch':D}
    np.savez_compressed(ROOT/f'weights{k}.npz',basis=B,mu=mu,sigma=sig,scale=scale,W0=p[0],B0=p[1],W1=p[2],B1=p[3])
    print(k,pre,after,flush=True)
    for idx,(name,stem,col) in enumerate(MATS):
        sl=slice(idx*8000,(idx+1)*8000);report['models'][str(k)][name]=metrics(unnorm(decode(V[sl])),Y[sl])
    (ROOT/'metrics.json').write_text(json.dumps(report,indent=2))
# Render true withheld crop. 128x128 macrotiles are withheld; repeat adjacent
# heldout crops in a comparison, 3 materials x 4 columns; no screenshot claims.
def illum(img):
    rgb=img[:,:,:3]/255.; n=img[:,:,3:6]/127.5-1; n=n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-6)
    r=img[:,:,6]/255.;light=np.array([-.48,-.25,.84]);light/=np.linalg.norm(light)
    direct=np.maximum(n@light,0);half=np.array([-.25,-.13,.96]);spec=np.maximum(n@half,0)**(4+60*(1-r))
    return np.clip((rgb**2.2*(.30+.78*direct[:,:,None]) + .07*spec[:,:,None])**(1/2.2),0,1)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def txt(d,xy,t,s=20):d.text(xy,t,font=ImageFont.truetype(font,s),fill='#e6ecf3')
C=256; canv=Image.new('RGB',(4*C+64,3*(C+44)+100),'#141d29');d=ImageDraw.Draw(canv);txt(d,(16,10),'4K PHOTOGRAPHIC MATERIALS | shared neural patch decoder',23)
for j,label in enumerate(['64-value code','32-value code','16-value code','4K original']):txt(d,(16+j*(C+16),51),label,17)
def reconstruct(crop,k):
    w=np.load(ROOT/f'weights{k}.npz'); b=blocks_like(crop).astype(np.float32)/255
    n=((b.reshape(-1,64,7)-w['mu'])/w['sigma']).reshape(-1,D);z=n@w['basis'];z=np.clip(np.rint(z/w['scale']),-127,127).astype(np.int8).astype(np.float32)*w['scale']
    pred=z@w['basis'].T+np.maximum(z@w['W0']+w['B0'],0)@w['W1']+w['B1'];pred=np.clip(pred.reshape(-1,64,7)*w['sigma']+w['mu'],0,1)
    return (unblock(pred,128,128)*255+.5).astype(np.uint8)
def blocks_like(img):return img.reshape(16,N,16,N,7).transpose(0,2,1,3,4).reshape(-1,D)
for idx,(name,stem,col) in enumerate(MATS):
    # all coordinates in heldout macrotiles; pick a high-detail candidate by normal variation.
    source=data(stem,col); candidates=[]
    for y in range(0,4096,128):
        for x in range(0,4096,128):
            if (x//128+3*(y//128))%5==4:
                a=source[y:y+128,x:x+128];candidates.append((np.std(a[:,:,3:5].astype(float)),y,x))
    _,y,x=sorted(candidates)[int(len(candidates)*.85)];crop=source[y:y+128,x:x+128];del source
    for j,k in enumerate((64,32,16,0)):
        a=reconstruct(crop,k) if k else crop
        im=Image.fromarray((illum(a)*255+.5).astype(np.uint8)).resize((C,C),Image.Resampling.NEAREST)
        canv.paste(im,(16+j*(C+16),85+idx*(C+44)))
    txt(d,(16,85+idx*(C+44)+C+4),f'{name} • held-out 128×128 crop at 2× • same analytical light',17)
canv.save(ROOT/'4K-Neural-Material-Detail.png')
print('DONE',flush=True)
