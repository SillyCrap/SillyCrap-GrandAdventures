import sys,struct,json,hashlib
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix,diags
from scipy.sparse.csgraph import connected_components,dijkstra
base=Path('candidate-no-neck.glb').read_bytes();orig=Path('source.glb').read_bytes()
def read(raw):
 n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);buf=bytearray(raw[n+28:]);p=d['meshes'][0]['primitives'][0];a=p['attributes']
 def get(i):
  q=d['accessors'][i];v=d['bufferViews'][q['bufferView']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[q['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[q['type']]
  return np.ndarray((q['count'],k),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+q.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
 P=get(a['POSITION']);F=get(p['indices']).reshape(-1,3);J=np.c_[get(a['JOINTS_0']),get(a['JOINTS_1'])];W=np.c_[get(a['WEIGHTS_0']),get(a['WEIGHTS_1'])]
 return n,d,buf,a,P,F,J,W
n,d,buf,a,P,F,J,W=read(base);_,_,_,_,PP,FF,Js,Ws=read(orig);assert np.array_equal(P,PP) and np.array_equal(F,FF)
Q,inv=np.unique(P.round(6),axis=0,return_inverse=True);wf=inv[F];E=np.unique(np.sort(np.concatenate([wf[:,[0,1]],wf[:,[1,2]],wf[:,[2,0]]]),axis=1),axis=0);D=np.linalg.norm(Q[E[:,0]]-Q[E[:,1]],axis=1);E=E[D>1e-7];D=D[D>1e-7]
A=np.zeros((len(P),42));O=A.copy();np.add.at(A,(np.arange(len(P))[:,None],J),W);np.add.at(O,(np.arange(len(P))[:,None],Js),Ws)
M=np.zeros((len(Q),42));OM=M.copy();np.add.at(M,inv,A);np.add.at(OM,inv,O);M/=np.bincount(inv)[:,None];OM/=np.bincount(inv)[:,None]
bottle=OM[:,27];strong=bottle>.8;es=E[strong[E[:,0]]&strong[E[:,1]]];_,labels=connected_components(coo_matrix((np.ones(len(es)),(es[:,0],es[:,1])),shape=(len(Q),len(Q))).tocsr(),directed=False);lb,ct=np.unique(labels[strong],return_counts=True);assert sorted(ct.tolist())==[516,2172]
body=np.flatnonzero(labels==lb[np.argmin(ct)]);real=np.flatnonzero(labels==lb[np.argmax(ct)])
graph=coo_matrix((D,(E[:,0],E[:,1])),shape=(len(Q),len(Q))).tocsr();db=dijkstra(graph,directed=False,indices=body,min_only=True);dr=dijkstra(graph,directed=False,indices=real,min_only=True)
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
G=coo_matrix((np.r_[1/D,1/D],(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),shape=(len(Q),len(Q))).tocsr();G=diags(1/np.maximum(np.asarray(G.sum(1)).ravel(),1.e-6))@G
radius,confidence,iters,amount=map(float,sys.argv[2:]);qmask=(1-smooth(radius*.42,radius,db))*smooth(.015,.040,dr)
qmask*=smooth(-.375,-.33,Q[:,0])*(1-smooth(-.16,-.11,Q[:,0]))*smooth(.435,.48,Q[:,1])*(1-smooth(.70,.75,Q[:,1]))
qmask[real]=0.;qmask*=amount
# Keep any strong genuine grip source row exactly unchanged. Outside local
# shoulder treatment no source control moves. Smooth all authority only where
# measured physical short-edge discontinuities were in the repaired shoulder.
S=M.copy()
for _ in range(int(iters)):
 temp=(confidence*M+G@S)/(confidence+1)
 S=S*(1-qmask[:,None])+temp*qmask[:,None]
 # The isolated erroneous strong body island may not regain bottle motion.
 val=S[body,27].copy();S[body,27]=0.;S[body,23]+=val
S/=np.maximum(S.sum(1,keepdims=True),1.e-9)
out=A.copy();delta=(S-M)[inv];mask=(qmask[inv]>.0001)&(~np.isin(inv,real))
out[mask]=np.maximum(0.,A[mask]+delta[mask]);out[mask]/=out[mask].sum(1,keepdims=True)
ix=np.argsort(-out[mask],axis=1,kind='stable')[:,:8];val=np.take_along_axis(out[mask],ix,axis=1);val/=val.sum(1,keepdims=True)
JJ=J.copy();WW=W.copy();JJ[mask]=ix;WW[mask]=val
for name,arr in [('JOINTS_0',JJ[:,:4]),('WEIGHTS_0',WW[:,:4]),('JOINTS_1',JJ[:,4:]),('WEIGHTS_1',WW[:,4:])]:
 ac=d['accessors'][a[name]];v=d['bufferViews'][ac['bufferView']];off=v.get('byteOffset',0)+ac.get('byteOffset',0);assert v.get('byteStride',arr.dtype.itemsize*4)==arr.dtype.itemsize*4
 buf[off:off+arr.nbytes]=arr.copy().tobytes()
res=base[:n+28]+buf;Path(sys.argv[1]).write_bytes(res);print('modified shoulder rows',mask.sum(),'true core',len(real),'sha',hashlib.sha1(b'blob %d\0'%len(res)+res).hexdigest())
