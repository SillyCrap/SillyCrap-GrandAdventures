import numpy as np,struct,json,sys
from pathlib import Path
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def raw(path):
 b=Path(path).read_bytes();n=struct.unpack_from('<I',b,12)[0];d=json.loads(b[20:20+n]);bin=b[n+28:]
 def acc(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=dt,buffer=bin,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
 p=d['meshes'][0]['primitives'][0];a=p['attributes'];P=acc(a['POSITION']);J=np.c_[acc(a['JOINTS_0']),acc(a['JOINTS_1'])];W=np.c_[acc(a['WEIGHTS_0']),acc(a['WEIGHTS_1'])];F=acc(p['indices']).reshape(-1,3);N=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];return P,J,W,F,N
P,J,W,F,N=raw(sys.argv[1]);Q,K,V,G,M=raw(sys.argv[2]);assert np.array_equal(P,Q) and np.array_equal(F,G) and N==M
XYZ,inv=np.unique(P.round(6),axis=0,return_inverse=True);wf=inv[F];E=np.unique(np.sort(np.concatenate([wf[:,[0,1]],wf[:,[1,2]],wf[:,[2,0]]]),axis=1),axis=0)
b=np.sum(W*(J==27),axis=1);w=np.zeros(len(XYZ));np.add.at(w,inv,b);w/=np.bincount(inv);strong=w>.8;es=E[strong[E[:,0]]&strong[E[:,1]]];_,labs=connected_components(coo_matrix((np.ones(len(es)),(es[:,0],es[:,1])),shape=(len(XYZ),len(XYZ))).tocsr(),directed=False);lb,ct=np.unique(labs[strong],return_counts=True);real=np.flatnonzero(labs==lb[np.argmax(ct)]);true_core=np.isin(inv,real)
changed=np.any(J!=K,axis=1)|np.any(W!=V,axis=1)
# Genuine original milk core versus body patch touched by weight repair.
A=F[true_core[F].sum(1)==3];C=F[changed[F].sum(1)>0]
# Exclude adjacent source vertex overlap (different real skin islands).
print('original milk grip core faces',len(A),'affected shoulder body faces',len(C))
def hits(x,y):
 a=x[:,0];d=x[:,1]-a;q0=y[:,0];u=y[:,1]-q0;v=y[:,2]-q0
 h=np.cross(d,v);det=np.einsum('ij,ij->i',u,h);ok=np.abs(det)>1.e-10
 f=np.divide(1.,det,out=np.zeros_like(det),where=ok)
 s=a-q0;u1=f*np.einsum('ij,ij->i',s,h);q=np.cross(s,u);v1=f*np.einsum('ij,ij->i',d,q);t=f*np.einsum('ij,ij->i',v,q)
 eps=1e-5
 return ok&(u1>eps)&(v1>eps)&(u1+v1<1-eps)&(t>eps)&(t<1-eps)
def intersect(X,Y):
 ymin=Y.min(1);ymax=Y.max(1);total=0
 for i in range(0,len(X),256):
  xx=X[i:i+256];xmin=xx.min(1);xmax=xx.max(1);c=np.where(np.all(xmin[:,None,:]<ymax[None,:,:]+1e-7,axis=2)&np.all(xmax[:,None,:]>ymin[None,:,:]-1e-7,axis=2));x=xx[c[0]];y=Y[c[1]];hit=np.zeros(len(x),bool)
  for z in range(3):
   jj=[z,(z+1)%3];hit|=hits(x[:,jj],y)|hits(y[:,jj],x)
  total+=int(hit.sum())
 return total
pose=json.load(open(sys.argv[3]));hp=np.c_[P,np.ones(len(P),np.float32)].astype(np.float32)
ids=np.unique(np.r_[A.ravel(),C.ravel()]);remap=np.full(len(P),-1,np.int32);remap[ids]=np.arange(len(ids));A=remap[A];C=remap[C];old=np.zeros(2,int)
for label,tr in pose.items():
 if not label.startswith(('sip','flex')):continue
 T=np.array([tr[n] for n in N],np.float32)
 def posed(J,W):return np.einsum('pki,pk->pi',np.einsum('pkij,pj->pki',T[J[ids]],hp[ids]),W[ids])
 a=posed(J,W);c=posed(K,V)
 u,v=intersect(a[A],a[C]),intersect(c[A],c[C]);print(label,'body/bottle triangle pairs',u,'->',v,flush=True);old+=[u,v]
print('total source/candidate pairs',old)
