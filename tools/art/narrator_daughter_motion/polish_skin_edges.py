import numpy as np,json,pathlib
from scipy.spatial.transform import Rotation
P=pathlib.Path('narrator_daughter_rig');D=np.load(P/'source_data.npz');M=np.load(P/'motion_frames.npz');A=np.load(P/'fitted_weights_local.npz');v=D['V'].astype(np.float64);e=D['edges'];L=np.maximum(np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1),1e-8);names=[b['name'] for b in json.load(open(P/'bones.json'))];N=len(names);nv=len(v);ids=A['ids'];w=A['w'];W=np.zeros((nv,N),np.float32);np.put_along_axis(W,ids,w,axis=1);base=W.copy();p=M['parents'];IB=np.linalg.inv(M['G0'])
def mats(q,tr):
 a=np.tile(np.eye(4),(N,1,1));a[:,:3,:3]=Rotation.from_quat(q).as_matrix();a[:,:3,3]=tr
 for i,pa in enumerate(p):
  if pa>=0:a[i]=a[pa]@a[i]
 return a@IB
Ms=[]
for role in ['idle','walk','salute','shadow_react']:
 q=M[role+'_q'];t=M[role+'_tr'];idx=np.unique(np.r_[np.arange(0,len(q),4),len(q)-1]);Ms.extend(mats(q[k],t[k])for k in idx)
def skin_full(M):
 out=np.zeros_like(v)
 for j,(r,c) in enumerate(pairs):out[r]+=(v[r]@M[j,:3,:3].T+M[j,:3,3])*w[r,c,None]
 return out
pairs=[np.where((ids==i)&(w>1e-8))for i in range(N)]
worst=np.zeros(len(e))
for mat in Ms:
 q=skin_full(mat);r=np.linalg.norm(q[e[:,0]]-q[e[:,1]],axis=1)/L;worst=np.maximum(worst,r)
hot=np.flatnonzero(worst>1.45);region=np.zeros(nv,bool);region[np.unique(e[hot])]=True
print('base local polish',len(hot),int(np.sum(worst>1.6)),float(worst.max()),flush=True)
best=None;changed=np.zeros(nv,bool)
# preserve actual fully rigid source staff extremities and face unaffected. Only localized weighted edge repair, no positions or texture edit.
staff=names.index('staff');lock=(W[:,staff]>.994)&((v[:,1]>1.64)|(v[:,0]>.35))
for rep in range(55):
 em=np.flatnonzero(region[e].any(1));li,rem=np.unique(e[em],return_inverse=True);rem=rem.reshape(-1,2);Wa=W[li]
 j=np.argpartition(Wa,-8,axis=1)[:,-8:];ww=np.take_along_axis(Wa,j,axis=1);ww/=ww.sum(1,keepdims=True)
 worst=np.zeros(len(em))
 for mat in Ms:
  posed=np.sum((np.einsum('vkij,vj->vki',mat[j,:3,:3],v[li])+mat[j,:3,3])*ww[:,:,None],axis=1)
  r=np.linalg.norm(posed[rem[:,0]]-posed[rem[:,1]],axis=1)/L[em];worst=np.maximum(worst,r)
 score=(int(np.sum((worst>1.6)&((worst-1)*L[em]>.01))),int(np.sum(worst>1.6)),float(worst.max()))
 print(rep,score,'changed',int(changed.sum()),'incident edges',len(em),flush=True)
 if best is None or score<best[0]:best=(score,W.copy())
 he=em[worst>1.50]
 if len(he)==0:break
 delta=np.zeros_like(W);deg=np.zeros(nv,np.float32)
 a,b=e[he].T;sa=~lock[a];sb=~lock[b]
 np.add.at(delta,a[sa],W[b[sa]]-W[a[sa]]);np.add.at(deg,a[sa],1)
 np.add.at(delta,b[sb],W[a[sb]]-W[b[sb]]);np.add.at(deg,b[sb],1)
 mask=deg>0;changed[mask]=True;region[mask]=True;W[mask]+=.18*delta[mask]/deg[mask,None];W[mask]=np.maximum(0,W[mask]);W[mask]/=W[mask].sum(1,keepdims=True)
 if rep>20 and score[1]==0:break
score,W=best;print('FINAL',score,flush=True);j=np.argpartition(W,-8,axis=1)[:,-8:];ww=np.take_along_axis(W,j,axis=1);ww/=ww.sum(1,keepdims=True);np.savez_compressed(P/'fitted_weights_polished.npz',ids=j.astype(np.uint16),w=ww.astype(np.float32),orig=A['orig'])
