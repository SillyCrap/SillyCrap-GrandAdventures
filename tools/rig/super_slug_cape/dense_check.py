import json,struct,hashlib,sys
from pathlib import Path
import numpy as np
# Exact direct source skin rows, no glTF scene reconstruction approximations.
def reader(path):
 raw=Path(path).read_bytes();ln=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+ln]);buf=raw[ln+28:];pr=g['meshes'][0]['primitives'][0];at=pr['attributes'];N=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]
 def acc(i):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
 P=acc(at['POSITION']);J=np.c_[acc(at['JOINTS_0']),acc(at['JOINTS_1'])];W=np.c_[acc(at['WEIGHTS_0']),acc(at['WEIGHTS_1'])];F=acc(pr['indices']).reshape(-1,3);return raw,g,P,J,W,F,N
a,A,P,J,W,F,N=reader(sys.argv[1]);b,B,Q,K,V,G,M=reader(sys.argv[2])
assert A==B and np.array_equal(P,Q) and np.array_equal(F,G) and N==M
att=A['meshes'][0]['primitives'][0]['attributes'];mask=np.zeros(len(a),bool);off=28+struct.unpack_from('<I',a,12)[0]
for n in ('JOINTS_0','JOINTS_1','WEIGHTS_0','WEIGHTS_1'):
 ac=A['accessors'][att[n]];v=A['bufferViews'][ac['bufferView']];start=off+v.get('byteOffset',0)+ac.get('byteOffset',0);mask[start:start+v['byteLength']]=True
assert np.array_equal(np.frombuffer(a,np.uint8)[~mask],np.frombuffer(b,np.uint8)[~mask])
changed=np.any(J!=K,axis=1)|np.any(W!=V,axis=1);q,iv=np.unique(P.round(6),axis=0,return_inverse=True);ix=np.unique(iv,return_index=True)[1];ww=np.zeros((len(P),42),np.float32);vv=np.zeros_like(ww);np.add.at(ww,(np.arange(len(P))[:,None],J),W);np.add.at(vv,(np.arange(len(P))[:,None],K),V)
oldseam=np.max(abs(ww-ww[ix][iv]),axis=1);newseam=np.max(abs(vv-vv[ix][iv]),axis=1)
assert not np.any(newseam>oldseam+1e-7) and np.max(abs(V.sum(1)-1))<1e-5
print('exact all non-skin bytes, actual 42 bones, source texture, original geometry; raw changed',changed.sum(),'welded',len(np.unique(iv[changed])),'max changed seam diff',newseam[changed].max(),'new mismatched seams',sum(newseam>oldseam+1e-7),'weight norm error',max(abs(V.sum(1)-1)),flush=True)
E=np.unique(np.sort(F[:,[0,1,1,2,2,0]].reshape(-1,2),axis=1),axis=0);L=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1);sel=(L>.008)&changed[E].any(1);E=E[sel];L=L[sel];ix=np.unique(E);mm=np.full(len(P),-1,int);mm[ix]=np.arange(len(ix));u,v=mm[E].T
hp=np.c_[P[ix],np.ones(len(ix),np.float32)];J=J[ix];K=K[ix];W=W[ix];V=V[ix]
groups={};reg=[]
for label,tr in json.load(open(sys.argv[3])).items():
 T=np.array([tr[n] for n in N],np.float32)
 def pose(j,w):return np.einsum('pki,pk->pi',np.einsum('pkij,pj->pki',T[j],hp),w)
 p=pose(J,W);q=pose(K,V);l=np.linalg.norm(p[u]-p[v],axis=1);m=np.linalg.norm(q[u]-q[v],axis=1);r=l/L;s=m/L
 t=[sum(r>1.6),sum(s>1.6),sum((r>1.6)&(l-L>.008)),sum((s>1.6)&(m-L>.008)),float(r.max()),float(s.max())]
 group=label.rsplit('-',2)[0];groups.setdefault(group,[]).append(t)
 if t[3]>t[2] or t[1]>t[0] or t[5]>t[4]+.02:reg.append((label,t))
for g,t in groups.items():
 a=np.array(t);print(g,len(t),'raw severe',a[:,0].sum(),a[:,1].sum(),'physical',a[:,2].sum(),a[:,3].sum(),'peak',a[:,4].max(),a[:,5].max())
print('total poses',sum(map(len,groups.values())),'regressions',len(reg),reg[:10],flush=True)
