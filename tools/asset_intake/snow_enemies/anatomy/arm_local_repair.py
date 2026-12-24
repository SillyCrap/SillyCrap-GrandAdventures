import numpy as np,json,pathlib
from scipy.sparse import csr_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.sparse.linalg import spsolve
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');S=np.load('general_rig_structural/source_data.npz');v=D['v'];L0=np.load('general_tpose_rebind/jump_local_weights_32.npz');ids=L0['ids'];w=L0['w'];names=list(D['names']);parents=D['parents'];B=D['rest'];edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);idx={n:i for i,n in enumerate(names)};n=len(names)
P,inv=np.unique(np.round(v*1e6).astype(np.int64),axis=0,return_inverse=True);P=P.astype(float)/1e6;N=len(P);cnt=np.bincount(inv,minlength=N)
Wraw=np.zeros((len(v),n),np.float32);np.put_along_axis(Wraw,ids,w,axis=1);W=np.stack([np.bincount(inv,weights=Wraw[:,j],minlength=N)/cnt for j in range(n)],axis=1);C=np.stack([np.bincount(inv,weights=S['rgb'][:,j],minlength=N)/cnt for j in range(3)],axis=1)
we=np.unique(np.sort(inv[edges],axis=1),axis=0);we=we[we[:,0]!=we[:,1]];lens=np.linalg.norm(P[we[:,0]]-P[we[:,1]],axis=1);rr=np.r_[we[:,0],we[:,1]];cc=np.r_[we[:,1],we[:,0]];dd=np.tile(lens,2);G=csr_matrix((np.clip(.006/dd,.2,8),(rr,cc)),shape=(N,N));Dist=csr_matrix((dd,(rr,cc)),shape=(N,N));deg=np.asarray(G.sum(1)).ravel()
h=np.load('general_tpose_rebind/arm_hot_edges.npy');seed=np.unique(inv[edges[h]].ravel());dist=dijkstra(Dist,directed=False,indices=seed,limit=.12,min_only=True);region=dist<.095;ix=np.flatnonzero(region);outside=~region;G0=G[ix][:,ix];out=G[ix][:,outside]@W[outside]
x,y,z=P.T;r,g,b=C.T
def sm(x,a,b):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
pink=sm(r-g,.04,.12)*sm(b-g,.01,.06)*sm(r,.16,.34);gold=sm(g-b,.06,.13)*sm(g,.25,.43)*(1-sm(r-g,.22,.36))
# Only known source seam hotspots. Original weights anchored outside 9.5cm; optional anatomically informed correction within localized seeds.
target=W.copy();limbs=[idx[k] for k in ['upper_arm.L','forearm.L','hand.L']]+[k for k,nm in enumerate(names) if nm.startswith(('finger_','claw_')) and nm.endswith('.L')]
for i in seed:
 armamt=W[i,limbs].sum()
 if (y[i]<.79 or z[i]<-.13) and pink[i]<.5:
  gg=[k for k,nm in enumerate(names) if nm.startswith('cape_') or nm in ['hips','chest','pauldron.L']];g0=W[i,gg];target[i,limbs]=0
  if g0.sum()>0:target[i,gg]+=armamt*g0/g0.sum()
  else:target[i,idx['chest']]+=armamt
 elif pink[i]>.42 and x[i]>.30 and z[i]>.06:
  wrong=[k for k,nm in enumerate(names) if nm.startswith('cape_') or nm in ['hips','chest','pauldron.L','head']];am=W[i,wrong].sum();target[i,wrong]=0;g0=W[i,limbs]
  if g0.sum()>0:target[i,limbs]+=am*g0/g0.sum()
  else:target[i,idx['forearm.L']]+=am
 elif pink[i]<.18 and y[i]>.90 and x[i]<.43:
  # Real raised metal shoulder armor follows its pauldron, not the forearm beneath it.
  amt=W[i,limbs].sum();target[i,limbs]=0;target[i,idx['pauldron.L']]+=amt
target/=np.maximum(target.sum(1,keepdims=True),1e-8)
for alpha in [8,32,128]:
 lam=.12+9*np.clip((dist[ix]-.06)/.035,0,1)**2
 M=diags(lam+alpha*deg[ix])-alpha*G0;c=W.copy();c[ix]=spsolve(M.tocsc(),lam[:,None]*(.55*target[ix]+.45*W[ix])+alpha*out);c=np.maximum(c,0);c/=np.maximum(c.sum(1,keepdims=True),1e-8)
 j=np.argpartition(c,-8,axis=1)[:,-8:];ww=np.take_along_axis(c,j,axis=1);ww/=ww.sum(1,keepdims=True);j=j[inv];ww=ww[inv];j[~region[inv]]=ids[~region[inv]];ww[~region[inv]]=w[~region[inv]]
 print(alpha,'repair verts',int(region[inv].sum()),'group delta',np.mean(np.abs(c-W)),flush=True);np.savez_compressed('general_tpose_rebind/arm_local_weights_%s.npz'%alpha,ids=j,w=ww)
