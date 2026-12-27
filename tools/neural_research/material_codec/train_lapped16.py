"""Train a lapped 16x16 neural material decoder from the same authentic 4K maps.
Each 16x16 patch overlaps by 8 pixels; 64/128 quantized latent values per patch
are effectively 64/128 code bytes per 64 source texels (excluding borders).
Decoder learned only from non-held-out macrotiles. Encoding still uses source
material maps; this is learned texture compression, not hypothetical generation.
"""
from pathlib import Path
import numpy as np,time,json
from PIL import Image,ImageDraw,ImageFont
R=Path(__file__).resolve().parent; S=R.parent/'neural-shading/photographic_teacher'
M=[('Snow','snow_02','diff'),('Stone','rock_surface','diff'),('Wood','fine_grained_wood','col')]
rng=np.random.default_rng(3428); N=16;D=N*N*7
def source(s,c):return np.concatenate([np.array(Image.open(S/f'{s}_{c}_4k.jpg').convert('RGB')),np.array(Image.open(S/f'{s}_nor_gl_4k.jpg').convert('RGB')),np.array(Image.open(S/f'{s}_rough_4k.jpg').convert('L'))[:,:,None]],axis=2)
def patches(a,count,held):
    yy,xx=np.indices((511,511));yy=yy.ravel()*8;xx=xx.ravel()*8
    valid=((yy//128+3*0)==yy//128) # explicit whole-macrotile check below
    valid=((yy//128==(yy+15)//128)&(xx//128==(xx+15)//128))
    valid&=((xx//128+3*(yy//128))%5==4)==held
    ix=rng.choice(np.flatnonzero(valid),count,replace=False)
    return np.stack([a[y:y+N,x:x+N].reshape(-1) for y,x in zip(yy[ix],xx[ix])]).astype(np.float32)/255
X=[];Y=[]
for name,s,c in M:
    a=source(s,c);X.append(patches(a,12000,False));Y.append(patches(a,3000,True));del a
X=np.concatenate(X);Y=np.concatenate(Y)
mu=X.reshape(-1,7).mean(0);sig=np.maximum(X.reshape(-1,7).std(0),.025)
def norm(a):return ((a.reshape(-1,N*N,7)-mu)/sig).reshape(-1,D)
def denorm(a):return np.clip(a.reshape(-1,N*N,7)*sig+mu,0,1).reshape(-1,D)
X=norm(X);Yraw=Y;Y=norm(Y)
cov=X.T@X/len(X);val,basis=np.linalg.eigh(cov);basis=basis[:,::-1].copy();del cov
window=np.sin(np.pi*(np.arange(16)+.5)/16)**2; window=(window[:,None]*window[None,:])
weighted=np.repeat((.20+.80*window).reshape(-1),7).astype(np.float32);weighted/=weighted.mean()
def metric(p,y):
 d=(p-y).reshape(-1,7);q=np.mean(d*d,axis=0)
 return [float(-10*np.log10(q[:3].mean())),float(-10*np.log10(q[3:6].mean())),float(-10*np.log10(q[6])),float(np.abs(d).mean())]
report={'train':len(X),'heldout':len(Y),'patch':16,'stride':8,'models':{}}
for k in (64,128):
 B=basis[:,:k];z=X@B;v=Y@B;scale=(np.maximum(np.quantile(np.abs(z),.999,axis=0),.001)/127).astype(np.float32)
 def quant(x):return np.clip(np.rint(x/scale),-127,127).astype(np.int8).astype(np.float32)*scale
 z=quant(z);v=quant(v)
 p=[(rng.normal(size=(k,128))*.08).astype(np.float32),np.zeros(128,np.float32),np.zeros((128,D),np.float32),np.zeros(D,np.float32)]
 m=[np.zeros_like(x) for x in p];s2=[np.zeros_like(x) for x in p]; pre=metric(denorm(v@B.T),Yraw)
 for step in range(1,1301):
  j=rng.integers(0,len(z),256);b=z[j];h=np.maximum(b@p[0]+p[1],0);err=b@B.T+h@p[2]+p[3]-X[j];g=2*err*weighted/err.size
  dh=(g@p[2].T)*(h>0);grad=[b.T@dh,dh.sum(0),h.T@g,g.sum(0)]
  lr=.0006*(.25+.75*(1+np.cos(np.pi*step/1300))/2)
  for q,m1,s1,gg in zip(p,m,s2,grad):
   m1*=.9;m1+=.1*gg;s1*=.999;s1+=.001*gg*gg;q-=lr*m1/(1-.9**step)/(np.sqrt(s1/(1-.999**step))+1e-8)
  if step%400==0:print(k,step,flush=True)
 after=metric(denorm(v@B.T+np.maximum(v@p[0]+p[1],0)@p[2]+p[3]),Yraw)
 report['models'][str(k)]={'linear':pre,'neural':after};(R/'lapped16_train_metrics.json').write_text(json.dumps(report,indent=2))
 np.savez_compressed(R/f'lapped16_weights{k}.npz',basis=B,mu=mu,sigma=sig,scale=scale,W0=p[0],B0=p[1],W1=p[2],B1=p[3]);print(k,pre,after,flush=True)
