import numpy as np,json,pathlib
from scipy.sparse import csr_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.sparse.linalg import spsolve
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');S=np.load('general_rig_structural/source_data.npz');v=D['v'];ids=D['ids'];w=D['w'];names=list(D['names']);parents=D['parents'];B=D['rest'];edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);idx={n:i for i,n in enumerate(names)};n=len(names)
P,inv=np.unique(np.round(v*1e6).astype(np.int64),axis=0,return_inverse=True);P=P.astype(float)/1e6;N=len(P);cnt=np.bincount(inv,minlength=N)
Wraw=np.zeros((len(v),n),np.float32);np.put_along_axis(Wraw,ids,w,axis=1);W=np.stack([np.bincount(inv,weights=Wraw[:,j],minlength=N)/cnt for j in range(n)],axis=1);C=np.stack([np.bincount(inv,weights=S['rgb'][:,j],minlength=N)/cnt for j in range(3)],axis=1)
we=np.unique(np.sort(inv[edges],axis=1),axis=0);we=we[we[:,0]!=we[:,1]];lens=np.linalg.norm(P[we[:,0]]-P[we[:,1]],axis=1);rr=np.r_[we[:,0],we[:,1]];cc=np.r_[we[:,1],we[:,0]];dd=np.tile(lens,2);G=csr_matrix((np.clip(.006/dd,.2,8),(rr,cc)),shape=(N,N));Dist=csr_matrix((dd,(rr,cc)),shape=(N,N));deg=np.asarray(G.sum(1)).ravel()
h=np.load('general_tpose_rebind/jump_hot_edges.npy');seed=np.unique(inv[edges[h]].ravel());dist=dijkstra(Dist,directed=False,indices=seed,limit=.12,min_only=True);region=dist<.095;ix=np.flatnonzero(region);outside=~region;G0=G[ix][:,ix];out=G[ix][:,outside]@W[outside]
x,y,z=P.T;r,g,b=C.T
def sm(x,a,b):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
pink=sm(r-g,.04,.12)*sm(b-g,.01,.06)*sm(r,.16,.34);gold=sm(g-b,.06,.13)*sm(g,.25,.43)*(1-sm(r-g,.22,.36))
# Only known source seam hotspots. Original weights anchored outside 9.5cm; optional anatomically informed correction within localized seeds.
target=W.copy();left=[idx[k+'.L'] for k in ['thigh','shin','foot']];right=[idx[k+'.R'] for k in ['thigh','shin','foot']]
for i in seed:
 side=left if x[i]>0 else right;opp=right if x[i]>0 else left;amt=W[i,left+right].sum()
 if z[i]<-.14 and pink[i]<.35:
  gg=[k for k,nm in enumerate(names) if nm.startswith('cape_') or nm=='hips'];g0=W[i,gg];target[i,left+right]=0;target[i,gg]+=amt*(g0/max(g0.sum(),1e-8)) if g0.sum() else 0
  if g0.sum()==0:target[i,idx['hips']]+=amt
 elif pink[i]>.45 and y[i]<.37:
  # Correct thigh/shin belongs to visible furry leg, not rear cape. Preserve old pink source foot/hip blending.
  wrong=[k for k,nm in enumerate(names) if nm.startswith('cape_') or nm.startswith('fauld.') or nm=='apron_front']+opp
  am=W[i,wrong].sum();target[i,wrong]=0
  b0=W[i,side];target[i,side]+=am*(b0/max(b0.sum(),1e-8)) if b0.sum() else np.array([1.,0,0])*am
 elif pink[i]<.18 and y[i]>.25 and z[i]>.05:
  # actual hard armor is primarily attached to pelvis/skirts, not thigh.
  keep=[idx['hips'],idx['fauld.L'],idx['fauld.R'],idx['apron_front']];kv=W[i,keep];target[i,left+right]=0;target[i,keep]+=amt*kv/max(kv.sum(),1e-8) if kv.sum() else np.array([1.,0,0,0])*amt
target/=np.maximum(target.sum(1,keepdims=True),1e-8)
for alpha in [8,32,128]:
 lam=.12+9*np.clip((dist[ix]-.06)/.035,0,1)**2
 M=diags(lam+alpha*deg[ix])-alpha*G0;c=W.copy();c[ix]=spsolve(M.tocsc(),lam[:,None]*(.55*target[ix]+.45*W[ix])+alpha*out);c=np.maximum(c,0);c/=np.maximum(c.sum(1,keepdims=True),1e-8)
 j=np.argpartition(c,-8,axis=1)[:,-8:];ww=np.take_along_axis(c,j,axis=1);ww/=ww.sum(1,keepdims=True);j=j[inv];ww=ww[inv];j[~region[inv]]=ids[~region[inv]];ww[~region[inv]]=w[~region[inv]]
 print(alpha,'repair verts',int(region[inv].sum()),'group delta',np.mean(np.abs(c-W)),flush=True);np.savez_compressed('general_tpose_rebind/jump_local_weights_%s.npz'%alpha,ids=j,w=ww)
