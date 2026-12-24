import numpy as np
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load('general_tpose_rebind/weights_neutral_final.npz');v=D['v'];e=D['edges'];L=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);n=len(D['names']);names=list(D['names']);B=D['rest'];N=A['N'];ids=A['ids'];w=A['w'];X=B@np.linalg.inv(N)
P,inv=np.unique(np.round(v*1e6).astype(np.int64),axis=0,return_inverse=True);P=P.astype(float)/1e6;nv=len(P);cnt=np.bincount(inv,minlength=nv);Wraw=np.zeros((len(v),n));np.put_along_axis(Wraw,ids,w,axis=1);W=np.stack([np.bincount(inv,weights=Wraw[:,j],minlength=nv)/cnt for j in range(n)],axis=1)
staff=names.index('staff');lock=W[:,staff]>.999
we=np.unique(np.sort(inv[e],axis=1),axis=0);we=we[we[:,0]!=we[:,1]]
def eval(W):
 j=np.argpartition(W,-8,axis=1)[:,-8:];w=np.take_along_axis(W,j,axis=1);w/=w.sum(1,keepdims=True);i=j[inv];w=w[inv];M=np.sum(X[i]*w[:,:,None,None],axis=1);p=np.linalg.solve(M[:,:3,:3],(v-M[:,:3,3])[...,None])[...,0];r=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1)/L;return i,w,p,r
best=None
for rep in range(14):
 j,w,p,r=eval(W);severe=int(np.sum(r>1.6));phys=int(np.sum((r>1.6)&((r-1)*L>.01)));peak=float(r.max());score=(phys,severe,peak);print(rep,score,flush=True)
 if best is None or score<best[0]:best=(score,j,w,p,r)
 h=np.flatnonzero(r>1.58)
 if not len(h):break
 hot=np.unique(np.sort(inv[e[h]],axis=1),axis=0)
 # Correct endpoint influence gradient actual physical edge; never move fully rigid staff surface.
 delta=np.zeros(W.shape);deg=np.zeros(len(W))
 for a,b in hot:
  if not lock[a]:delta[a]+=W[b]-W[a];deg[a]+=1
  if not lock[b]:delta[b]+=W[a]-W[b];deg[b]+=1
 mask=deg>0;W[mask]+=.12*delta[mask]/deg[mask,None]
 W=np.maximum(W,0);W/=W.sum(1,keepdims=True)
_,ids,w,p,r=best;np.savez_compressed('general_tpose_rebind/weights_neutral_polished.npz',ids=ids,w=w,P=p,N=N,ratio=r)
