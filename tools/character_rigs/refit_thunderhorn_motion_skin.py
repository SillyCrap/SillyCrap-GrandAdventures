#!/usr/bin/env python3
"""Fit only real source geodesic neighborhoods that strain in new hoof IK poses."""
import numpy as np,json,sys,pathlib
from scipy.sparse import csr_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.sparse.linalg import spsolve
from scipy.spatial.transform import Rotation as R
P=pathlib.Path(sys.argv[1]);D=np.load(P/'source_data.npz',allow_pickle=True);M=np.load(P/'pose_frames.npz');v=D['v'];E=D['E'];ji=D['j'];ww=D['w'];p=M['parents'];N=len(p);nv=len(v);L=np.linalg.norm(v[E[:,0]]-v[E[:,1]],axis=1);good=L>=.002
W=np.zeros((nv,N),np.float32);np.put_along_axis(W,ji,ww,axis=1);Ib=np.linalg.inv(M['G0'])
def mats(q,t):
 a=np.tile(np.eye(4),(N,1,1));a[:,:3,:3]=R.from_quat(q).as_matrix();a[:,:3,3]=t
 for i,pa in enumerate(p):
  if pa>=0:a[i]=a[pa]@a[i]
 return a@Ib
frames=[]
for k in range(5):
 q=M[str(k)+'_q'];t=M[str(k)+'_tr'];idx=np.unique(np.r_[np.arange(0,len(q),5),len(q)-1]);frames.extend((k,int(j),mats(q[j],t[j]))for j in idx)
def compress(w):
 j=np.argpartition(w,-8,axis=1)[:,-8:];ww=np.take_along_axis(w,j,axis=1);ww/=ww.sum(1,keepdims=True);return j,ww
def score(w):
 j,ww=compress(w);pairs=[np.where((j==i)&(ww>1.e-8))for i in range(N)];worst=np.zeros(len(E));roles={};floor=1e9
 for role,k,M in frames:
  out=np.zeros_like(v)
  for i,(rr,cc) in enumerate(pairs):out[rr]+=(v[rr]@M[i,:3,:3].T+M[i,:3,3])*ww[rr,cc,None]
  d=np.linalg.norm(out[E[:,0]]-out[E[:,1]],axis=1);r=d/np.maximum(L,1.e-8);r[~good]=0;worst=np.maximum(worst,r)
  roles.setdefault(role,[]).append((float(r.max()),int((r>1.6).sum()),int(((r>1.6)&((d-L)>.009)).sum())))
  floor=min(floor,float(-out[:,2].max()+v[:,2].max()))
 metrics=(int(((worst>1.6)&((worst-1)*L>.009)).sum()),int((worst>1.6).sum()),float(worst.max()))
 print('roles',[(r,max(x[0]for x in q),sum(x[1]for x in q),sum(x[2]for x in q))for r,q in roles.items()],'floor',floor,flush=True)
 return metrics,worst
base,worst=score(W);print('base',base,flush=True)
rr=np.r_[E[:,0],E[:,1]];cc=np.r_[E[:,1],E[:,0]];dd=np.tile(L,2);G=csr_matrix((np.clip(.006/np.maximum(dd,1e-6),.15,12.),(rr,cc)),shape=(nv,nv));Dist=csr_matrix((dd,(rr,cc)),shape=(nv,nv));deg=np.asarray(G.sum(1)).ravel()
bad=np.flatnonzero(worst>1.42);seed=np.unique(E[bad]);dist=dijkstra(Dist,directed=False,indices=seed,limit=.14,min_only=True)
region=dist<.11;ix=np.flatnonzero(region);GG=G[ix][:,ix];outside=~region;outside_bound=G[ix][:,outside]@W[outside]
x,y,z=(v*np.array([1,-1,-1])).T;ax=.52*x+.85*y
# Preserve actual rigid horn tips and source hoof tips; not erase weighting
# everywhere around fused ropes/bells merely to satisfy an edge score.
horn=(W[:,5]>.985)&(z>.35)&(ax<-.13)
hoof_weight=np.max(W[:,[9,13,17,21]],axis=1)
toe=(hoof_weight>.92)&(z<-.74)
print('source-local hot edges',len(bad),'unique affected',len(ix),'horn anchors',int(horn.sum()),'hoof anchors',int(toe.sum()),flush=True)
best=(base,W.copy())
for alpha in [20.,55.,110.]:
 lam=.18+11*np.clip((dist[ix]-.04)/.07,0,1)**2
 lam+=45*horn[ix]+22*toe[ix]
 m=diags(lam+alpha*deg[ix])-alpha*GG
 c=W.copy();c[ix]=spsolve(m.tocsc(),lam[:,None]*W[ix]+alpha*outside_bound);c=np.maximum(c,0);c/=c.sum(1,keepdims=True)
 sc,worst=score(c);print('local',alpha,sc,flush=True)
 if sc<best[0]:best=(sc,c.copy())
 if sc[0]==0 and sc[1]<15:break
s,w=best;j,ww=compress(w);np.savez_compressed(P/'fitted_weights.npz',ids=j.astype(np.uint16),w=ww.astype(np.float32));print('chosen',s,flush=True)
