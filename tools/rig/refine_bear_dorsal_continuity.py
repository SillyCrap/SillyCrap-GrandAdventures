import sys,json,struct,hashlib,numpy as np
from pathlib import Path
from scipy.spatial.transform import Rotation
source,poses,dest=map(Path,sys.argv[1:]);raw=source.read_bytes();sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='0c9ae34d08e65c04203573a39799d18c4a70ba79'
n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);buf=bytearray(raw[28+n:])
def read(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]);return np.ndarray((a['count'],typ),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',typ*dt.itemsize),dt.itemsize))
pr=g['meshes'][0]['primitives'][0];a=pr['attributes'];P=read(a['POSITION']);J=read(a['JOINTS_0']);W=read(a['WEIGHTS_0']);T=read(pr['indices']).reshape(-1,3);skin=g['skins'][0];N=[g['nodes'][i]['name'] for i in skin['joints']];M=np.zeros((len(P),len(N)));np.add.at(M,(np.repeat(np.arange(len(P)),4),J.ravel()),W.ravel())
_,first,iv=np.unique(np.c_[np.round(P,6),np.round(M,6)],axis=0,return_index=True,return_inverse=True);p=P[first];w=M[first].copy();x,y,z=p.T
edges=np.unique(np.sort(iv[T][:,[0,1,1,2,2,0]].reshape(-1,2),axis=1),axis=0);L=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1);edges=edges[L>.004];L=L[L>.004]
A=[N.index(k) for k in ['hips','spine','chest','thigh.L','thigh.R']]
B=[N.index(k) for k in ['upperarm.L','upperarm.R','forearm.L','forearm.R']]
def smooth(q):q=np.clip(q,0,1);return q*q*(3-2*q)
mask=smooth((.18-abs(x))/.045)*smooth((y-.415)/.058)*smooth((.70-y)/.055)*smooth((-.155-z)/.045)
active=mask>0; e_mask=active[edges[:,0]]|active[edges[:,1]];e=edges[e_mask];el=L[e_mask];ea,eb=e.T;verts=np.unique(e);rem=np.full(len(p),-1);rem[verts]=np.arange(len(verts));qa,qb=rem[ea],rem[eb];pv=p[verts];wv=w[verts];hp=np.c_[pv,np.ones(len(pv))]
sets=json.loads(poses.read_text());keys=list(sets);mats=[np.array([sets[q][nm] for nm in N],dtype=np.float32) for q in keys]
rest=np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));parent={c:i for i,n in enumerate(g['nodes']) for c in n.get('children',[])}
for bone in range(1,len(N)):
 ds=[]
 for j,node in enumerate(skin['joints']):
  while node in parent and node!=skin['joints'][bone]:node=parent[node]
  if node==skin['joints'][bone]:ds.append(j)
 R=rest[bone,:3,:3];axes=np.concatenate([np.eye(3),R.T/np.linalg.norm(R,axis=0)[:,None]]);pos=rest[bone,:3,3]
 for ax in axes:
  for angle in [-25,25]:
   r=Rotation.from_rotvec(ax*np.deg2rad(angle)).as_matrix();t=pos-r@pos;m=np.tile(np.c_[np.eye(3),np.zeros(3)],(len(N),1,1));m[ds]=np.c_[r,t];mats.append(m.astype(np.float32))
tr=np.einsum('pkij,vj->pvki',np.array(mats,dtype=np.float32),hp.astype(np.float32))
def stress(v):
 q=np.einsum('pvki,vk->pvi',tr,v[verts].astype(np.float32));return np.linalg.norm(q[:,qa]-q[:,qb],axis=2)/el
orig=stress(w);print('active',active.sum(),'edges',len(e),'actual',int((orig[:len(keys)]>1.6).sum()),'max',orig[:len(keys)].max(),flush=True)
# Optimize only source weight controls already present at each vertex. 
# Signed native real clips plus all isolated probes are gates.
from scipy.optimize import minimize
src=w[verts].copy()
ractive=np.flatnonzero(active[verts]);supports=[np.flatnonzero(src[j]>1e-8) for j in ractive]
vr=np.repeat(ractive,[len(k) for k in supports]);kc=np.concatenate(supports); x0=src[vr,kc]
nvar=len(x0); rowi=np.repeat(np.arange(len(ractive)),[len(k) for k in supports]); nrow=len(ractive)
# Piecewise soft barrier for preexisting severe edges and fresh severe edges.
# Use 1.56 to maintain margin below final strict gate.
target=np.where(orig>1.6,1.55, np.maximum(orig+.015,1.56)).astype(np.float32)
importance=np.ones((len(mats),1),np.float32);importance[len(keys):]=.6
# Maintain exact vertex mass via linear equality constraints.
from scipy.optimize import LinearConstraint
C=np.zeros((nrow,nvar));C[rowi,np.arange(nvar)]=1
def compute(vv,reg):
 q=src.copy();q[vr,kc]=vv
 pos=np.einsum('pvki,vk->pvi',tr,q.astype(np.float32));diff=pos[:,qa]-pos[:,qb];lens=np.linalg.norm(diff,axis=2);rat=lens/el;over=np.maximum(rat-target,0)
 value=np.sum(over**2*importance)+reg*np.sum((vv-x0)**2)
 gd=2*importance[:,:,None]*over[:,:,None]*diff/np.maximum(lens[:,:,None],1e-9)/el[None,:,None]
 pq=np.zeros_like(pos)
 for i in range(len(mats)):
  np.add.at(pq[i],qa,gd[i]);np.add.at(pq[i],qb,-gd[i])
 grad=np.einsum('pvki,pvi->vk',tr,pq);return value,grad[vr,kc]+2*reg*(vv-x0)
# Eliminate equality constraints by using SLSQP for ~400 local scalar variables.
bounds=[(max(0,q-.20),min(1,q+.20)) for q in x0]
best=None
for reg in [4.,1.,.25,.06]:
 res=minimize(compute,x0,args=(reg,),method='SLSQP',jac=True,bounds=bounds,constraints=[LinearConstraint(C,C@x0,C@x0)],options={'maxiter':55,'ftol':1e-6})
 proposal=w.copy();proposal[verts[vr],kc]=res.x
 for f in [1.,.85,.65,.45,.30,.15]:
  v=w+(proposal-w)*f;cur=stress(v)
  new=np.sum((cur>1.6)&(orig<=1.6));score=(new,int((cur[:len(keys)]>1.6).sum()),float(cur[:len(keys)].max()),int((cur[len(keys):]>1.6).sum()))
  print('opt',reg,f,score,res.nit,flush=True)
  if best is None or score<best[0]:best=(score,v.copy(),cur.copy())
assert best is not None
score,v,cur=best;print('best',score)
changed=(np.max(abs(v-w),axis=1)>1e-7)[iv];candidate=v[iv];candidate[~changed]=M[~changed];assert np.max(np.count_nonzero(candidate>1e-8,axis=1))<=4
top=np.argsort(-candidate,axis=1,kind='stable')[:,:4];val=np.take_along_axis(candidate,top,axis=1);top[~changed]=J[~changed];val[~changed]=W[~changed];J[:]=top;W[:]=val;final=raw[:28+n]+bytes(buf);dest.write_bytes(final);print('changed rows',changed.sum(),'max change',abs(candidate-M).max(),'FINAL',sha(final))
