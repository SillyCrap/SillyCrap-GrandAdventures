import numpy as np,json
from scipy.sparse import csr_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.sparse.linalg import spsolve
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load('general_tpose_rebind/weights_v2_512.npz');v=D['v'];ei=D['edges'];L=np.linalg.norm(v[ei[:,0]]-v[ei[:,1]],axis=1);n=len(D['names']);names=list(D['names']);B=D['rest'];N=A['N'];ids=A['ids'];w=A['w'];X=B@np.linalg.inv(N)
P,inv=np.unique(np.round(v*1e6).astype(np.int64),axis=0,return_inverse=True);P=P.astype(float)/1e6;nv=len(P);cnt=np.bincount(inv,minlength=nv)
Wraw=np.zeros((len(v),n),np.float32);np.put_along_axis(Wraw,ids,w,axis=1);W=np.stack([np.bincount(inv,weights=Wraw[:,j],minlength=nv)/cnt for j in range(n)],axis=1)
we=np.unique(np.sort(inv[ei],axis=1),axis=0);we=we[we[:,0]!=we[:,1]];lens=np.linalg.norm(P[we[:,0]]-P[we[:,1]],axis=1);rr=np.r_[we[:,0],we[:,1]];cc=np.r_[we[:,1],we[:,0]];dd=np.tile(lens,2);G=csr_matrix((np.clip(.006/dd,.2,8),(rr,cc)),shape=(nv,nv));Dist=csr_matrix((dd,(rr,cc)),shape=(nv,nv));deg=np.asarray(G.sum(1)).ravel()
staff=names.index('staff');lock=W[:,staff]>.995
def evaluate(W):
 ids=np.argpartition(W,-8,axis=1)[:,-8:];w=np.take_along_axis(W,ids,axis=1);w/=w.sum(1,keepdims=True);i=ids[inv];w=w[inv];M=np.sum(X[i]*w[:,:,None,None],axis=1);p=np.linalg.solve(M[:,:3,:3],(v-M[:,:3,3])[...,None])[...,0];r=np.linalg.norm(p[ei[:,0]]-p[ei[:,1]],axis=1)/L
 return i,w,p,r
best=None
for rep in range(5):
 j,w,p,r=evaluate(W);h=np.flatnonzero(r>1.59);print('iteration',rep,'severe',np.sum(r>1.6),'peak',r.max(),'over1cm',np.sum((r>1.6)&((r-1)*L>.01)),flush=True)
 if best is None or (np.sum(r>1.6),r.max())<best[0]:
  best=((np.sum(r>1.6),r.max()),j,w,p,r)
 if not len(h):break
 seed=np.unique(inv[ei[h]].ravel());dist=dijkstra(Dist,directed=False,indices=seed,limit=.055,min_only=True);region=(dist<.05)&(~lock)
 ix=np.flatnonzero(region);outside=~region;A0=G[ix][:,ix];out=G[ix][:,outside]@W[outside]
 # local harmonic smoothing retains actual parent/neighbour families outside radius and untouched firm shaft.
 lam=.10+8*np.clip((dist[ix]-.03)/.02,0,1)**2;alpha=8
 mat=diags(lam+alpha*deg[ix])-alpha*A0;W[ix]=spsolve(mat.tocsc(),lam[:,None]*W[ix]+alpha*out)
 W=np.maximum(W,0);W/=W.sum(1,keepdims=True)
_,ids,w,p,r=best;np.savez_compressed('general_tpose_rebind/weights_neutral_final.npz',ids=ids,w=w,P=p,N=N,ratio=r)
