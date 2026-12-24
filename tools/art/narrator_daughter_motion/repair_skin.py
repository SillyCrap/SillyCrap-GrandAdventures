import numpy as np,json,sys,pathlib
from scipy.sparse import csr_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.sparse.linalg import spsolve
from scipy.spatial.transform import Rotation
P=pathlib.Path('narrator_daughter_rig')
D=np.load(P/'source_data.npz');M=np.load(P/'motion_frames.npz');A=np.load(P/'fitted_weights.npz');v=D['V'].astype(np.float64);e=D['edges'];names=[x['name']for x in json.load(open(P/'bones.json'))];I={n:i for i,n in enumerate(names)};N=len(names);nv=len(v);L=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);L=np.maximum(L,1e-8);baseids=A['ids'];basew=A['w'];W=np.zeros((nv,N),np.float32);np.put_along_axis(W,baseids,basew,1)
p=M['parents'];IB=np.linalg.inv(M['G0'])
def mats(q,t):
 a=np.tile(np.eye(4),(N,1,1));a[:,:3,:3]=Rotation.from_quat(q).as_matrix();a[:,:3,3]=t
 for i,pa in enumerate(p):
  if pa>=0:a[i]=a[pa]@a[i]
 return a@IB
frames=[]
for role in ['idle','walk','salute','shadow_react']:
 q=M[role+'_q'];t=M[role+'_tr'];idx=np.unique(np.r_[np.arange(0,len(q),5),len(q)-1]);frames.extend((role,int(k),mats(q[k],t[k]))for k in idx)
def compress(w):
 j=np.argpartition(w,-8,axis=1)[:,-8:];ww=np.take_along_axis(w,j,axis=1);ww/=np.maximum(ww.sum(1,keepdims=True),1e-12);return j,ww
def skin(ids,w,M,verts=v):
 out=np.zeros_like(verts,dtype=float)
 for i in range(N):
  rr,cc=np.where((ids==i)&(w>1e-8));out[rr]+=(verts[rr]@M[i,:3,:3].T+M[i,:3,3])*w[rr,cc,None]
 return out
def score(w,verbose=False):
 j,ww=compress(w);worst=np.zeros(len(e));roles={}
 for role,k,m in frames:
  sv=skin(j,ww,m);r=np.linalg.norm(sv[e[:,0]]-sv[e[:,1]],axis=1)/L;worst=np.maximum(worst,r)
  roles.setdefault(role,[]).append((float(r.max()),int(np.sum(r>1.6)),int(np.sum((r>1.6)&((r-1)*L>.01)))))
 data=(int(np.sum((worst>1.6)&((worst-1)*L>.01))),int(np.sum(worst>1.6)),float(worst.max()))
 if verbose:print('roles',[(a,max(t[0]for t in b),sum(t[1]for t in b),sum(t[2]for t in b))for a,b in roles.items()],flush=True)
 return data,worst
bscore,worst=score(W,True);print('base',bscore,flush=True)
h=np.flatnonzero(worst>1.45);seed=np.unique(e[h].ravel());rr=np.r_[e[:,0],e[:,1]];cc=np.r_[e[:,1],e[:,0]];dd=np.tile(L,2);G=csr_matrix((np.clip(.006/dd,.2,10),(rr,cc)),shape=(nv,nv));Dist=csr_matrix((dd,(rr,cc)),shape=(nv,nv));deg=np.asarray(G.sum(1)).ravel()
dist=dijkstra(Dist,directed=False,indices=seed,limit=.14,min_only=True);region=dist<.105;ix=np.flatnonzero(region);outside=~region;GG=G[ix][:,ix];out=G[ix][:,outside]@W[outside]
print('hot',len(h),'repair region',len(ix),flush=True)
# Source-anatomical leakage repair only within actual hot neighborhoods. Keep real staff extremities and original rigid geometry identity.
target=W.copy();x,y,z=v.T
def transfer(i,remove,keep,amount):
 remove=[j for j in remove if j not in keep];w0=target[i,remove].sum()*amount;target[i,remove]*=1-amount;ks=target[i,keep];target[i,keep]+=w0*ks/ks.sum() if ks.sum()>1e-8 else w0/len(keep)
for i in seed:
 side='L' if x[i]>0 else 'R';arm=[I[n+'.'+side]for n in ['clavicle','upper_arm','forearm','hand']]
 leg=[I[n+'.'+side]for n in ['thigh','shin','foot','toe']]
 props=[I[n]for n in ['belt_rope','belt_rope_tip','belt_bell']]+[I['hip_pouch.'+side]]
 hweights=[j for j,n in enumerate(names)if n.startswith('hair')]
 if abs(x[i])>.32 and 1.22<y[i]<1.49 and z[i]>-.075:
  transfer(i,[j for j in range(N)if j not in arm],arm,.78)
 elif 0.47<y[i]<.90 and abs(x[i])<.26 and z[i]>.025 and target[i,leg].sum()>.15:
  transfer(i,props,leg,.66)
 elif y[i]<.86 and x[i]>.28 and z[i]<.02 and target[i,I['staff']]>.30:
  transfer(i,list(range(N)),[I['staff']],.72)
 elif y[i]>1.42 and 0.18<abs(x[i])<.29 and target[i,arm].sum()>.15:
  # source shoulder seam: smooth already assigned actual skin/hair, don't hard separate fused armpit.
  pass
target/=np.maximum(target.sum(1,keepdims=True),1e-12)
best=(bscore,W.copy())
for alpha in [12,40,120]:
 lam=.15+12*np.clip((dist[ix]-.045)/.06,0,1)**2
 # Keep strong rigid staff head and toe areas anchored; actual attachment transitions free to solve.
 lam+=12*(W[ix,I['staff']]>.98)*(abs(x[ix])>.31)*(y[ix]>1.60)
 mat=diags(lam+alpha*deg[ix])-alpha*GG;c=W.copy();c[ix]=spsolve(mat.tocsc(),lam[:,None]*(.4*target[ix]+.6*W[ix])+alpha*out);c=np.maximum(c,0);c/=np.maximum(c.sum(1,keepdims=True),1e-12)
 s,worst=score(c);print('local',alpha,s,flush=True)
 if s<best[0]:best=(s,c.copy())
s,W=best;print('chosen',s,flush=True);j,ww=compress(W);np.savez_compressed(P/'fitted_weights_local.npz',ids=j.astype(np.uint16),w=ww.astype(np.float32),orig=A['orig'])
