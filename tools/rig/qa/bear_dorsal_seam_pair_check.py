import numpy as np,json,struct
from pathlib import Path
from collections import defaultdict
def data(path):
 b=Path(path).read_bytes(); n=struct.unpack_from('<I',b,12)[0];d=json.loads(b[20:20+n]);buf=b[28+n:]
 def read(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]);return np.ndarray((a['count'],typ),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',typ*dt.itemsize),dt.itemsize))
 at=d['meshes'][0]['primitives'][0]['attributes'];P=read(at['POSITION']);J=read(at['JOINTS_0']);W=read(at['WEIGHTS_0']);N=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];M=np.zeros((len(P),len(N)));np.add.at(M,(np.repeat(np.arange(len(P)),4),J.ravel()),W.ravel())
 return P,M,N,read(at['NORMAL'])
P,A,N,norm=data('source.glb');q,B,n2,norm2=data('opt.glb');assert np.array_equal(P,q)
groups=defaultdict(list)
for i,e in enumerate(np.round(P,5)):groups[tuple(e)].append(i)
pairs=[]
for g in groups.values():
 if len(g)>12:continue
 for i,a in enumerate(g):
  for b in g[i+1:]:
   if norm[a]@norm[b]>.89:pairs.append((a,b))
pairs=np.array(pairs); touched=np.any(abs(A-B)>1e-7,axis=1);pairs=pairs[touched[pairs].any(1)];print('touched close normal source seams',len(pairs))
hp=np.c_[P,np.ones(len(P))];sets=json.load(open('clip_poses.json'))
max_before=max_after=0.;new=0
for trans in sets.values():
 tr=np.array([trans[n] for n in N]);v=np.einsum('pki,pk->pi',np.einsum('kij,pj->pki',tr,hp),A);w=np.einsum('pki,pk->pi',np.einsum('kij,pj->pki',tr,hp),B)
 before=np.linalg.norm(v[pairs[:,0]]-v[pairs[:,1]],axis=1);after=np.linalg.norm(w[pairs[:,0]]-w[pairs[:,1]],axis=1)
 max_before=max(max_before,before.max());max_after=max(max_after,after.max());new+=int(((before<=.004)&(after>.004)).sum())
print('before',max_before,'after',max_after,'new >4mm',new)
assert new==0
