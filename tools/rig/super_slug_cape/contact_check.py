import numpy as np, json,sys
from pathlib import Path
from scipy.spatial import cKDTree
# use exact source decoder from dense_check without launching its report
exec(Path(__file__).with_name('dense_check.py').read_text().split('a,A,P,J,W,F,N=')[0])
raw,A,P,J,W,F,N=reader(sys.argv[1]);out,B,Q,K,V,G,M=reader(sys.argv[2])
changed=np.any(J!=K,axis=1)|np.any(W!=V,axis=1)
q,iv=np.unique(P.round(6),axis=0,return_inverse=True)
# Actual affected cones of cloth; compare every changed face with unmodified
# real neighboring source surfaces (cloth, thighs, waist and tail), exclude
# connected edges/UV duplicate vertices from intersection pairs.
a=np.flatnonzero(changed[F].any(1));X=F[a]
# Original local spatial bounding box + 0.16m articulation envelope. Flight
# cape moves <0.15m at this scale; original legs/tail swing <0.13m.
lo=P[X].reshape(-1,3).min(0)-.19;hi=P[X].reshape(-1,3).max(0)+.19
pF=P[F];mask=np.all(pF.max(1)>=lo,axis=1)&np.all(pF.min(1)<=hi,axis=1)
b=np.flatnonzero(mask);Y=F[b];uid=np.unique(np.r_[X.ravel(),Y.ravel()]);remap=np.full(len(P),-1,int);remap[uid]=np.arange(len(uid));XX=remap[X];YY=remap[Y];gx=iv[X];gy=iv[Y]
hp=np.c_[P[uid],np.ones(len(uid),np.float32)]
def hits(x,y):
 a=x[:,0];d=x[:,1]-a;q0=y[:,0];u=y[:,1]-q0;v=y[:,2]-q0
 h=np.cross(d,v);det=np.einsum('ij,ij->i',u,h);ok=np.abs(det)>1.e-10
 f=np.divide(1.,det,out=np.zeros_like(det),where=ok)
 s=a-q0;u1=f*np.einsum('ij,ij->i',s,h);q=np.cross(s,u);v1=f*np.einsum('ij,ij->i',d,q);t=f*np.einsum('ij,ij->i',v,q)
 eps=1e-5
 return ok&(u1>eps)&(v1>eps)&(u1+v1<1-eps)&(t>eps)&(t<1-eps)
def intersect(p):
 x=p[XX];y=p[YY];xc=x.mean(1);yc=y.mean(1);xr=np.linalg.norm(x-xc[:,None],axis=-1).max(1);yr=np.linalg.norm(y-yc[:,None],axis=-1).max(1)
 tree=cKDTree(yc);mn=y.min(1);mx=y.max(1);sm=x.min(1);sx=x.max(1);pairs=[]
 for base in range(0,len(x),512):
  links=tree.query_ball_point(xc[base:base+512],r=xr[base:base+512]+yr.max()+1e-7)
  lengths=np.fromiter(map(len,links),dtype=int);ii=np.repeat(np.arange(base,min(base+512,len(x))),lengths);jj=np.concatenate(links).astype(int)
  ok=(a[ii]!=b[jj])&(np.linalg.norm(xc[ii]-yc[jj],axis=1)<=xr[ii]+yr[jj]+1e-7)&np.all(sm[ii]<=mx[jj]+1e-7,axis=1)&np.all(sx[ii]>=mn[jj]-1e-7,axis=1)
  ii=ii[ok];jj=jj[ok];ok=~np.any(gx[ii,:,None]==gy[jj,None,:],axis=(1,2));ii=ii[ok];jj=jj[ok]
  A=x[ii];B=y[jj];hit=np.zeros(len(ii),bool)
  for k in range(3):
   ij=[k,(k+1)%3];hit|=hits(A[:,ij],B)|hits(B[:,ij],A)
  if hit.any():pairs.extend(zip(np.minimum(a[ii[hit]],b[jj[hit]]),np.maximum(a[ii[hit]],b[jj[hit]])))
 return set(pairs)
def pose(T,j,w):return np.einsum('pki,pk->pi',np.einsum('pkij,pj->pki',T[j[uid]],hp),w[uid])
records=json.load(open(sys.argv[3]));total=np.zeros(3,int);max_new=0
print('actual changed face candidates',len(a),'neighbor face candidates',len(b),'local vertices',len(uid),flush=True)
for label,tr in records.items():
 T=np.array([tr[n] for n in N],np.float32);p=pose(T,J,W);q=pose(T,K,V);old=intersect(p);new=intersect(q)
 total+=len(old),len(new),len(new-old);max_new=max(max_new,len(new-old))
 print(label,len(old),'->',len(new),'new',len(new-old),flush=True)
print('aggregate old / new / new pairs',total.tolist(),'peak new',max_new,flush=True)
