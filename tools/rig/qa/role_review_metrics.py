"""Role-aware source skin test from actual Godot joint matrices.
Usage: python role_review_metrics.py turtle|snail source.glb native-poses.json
No source changes; verifies the exact reviewed role source only.
"""
import sys,hashlib,json,struct,numpy as np
from pathlib import Path
kind=sys.argv[1];raw=Path(sys.argv[2]).read_bytes();sha=hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()
assert sha=={'turtle':'6fb7ab45a9e2c893fdbdc257d9fa0b1aa43974bb','snail':'901b087c0e76298110aa8d3544a3fbed45cb4572'}[kind]
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);buf=raw[28+n:]
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]);return np.ndarray((a['count'],typ),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',typ*dt.itemsize),dt.itemsize))
a=d['meshes'][0]['primitives'][0]['attributes'];P=read(a['POSITION']);J=read(a['JOINTS_0']);W=read(a['WEIGHTS_0']);T=read(d['meshes'][0]['primitives'][0]['indices']).reshape(-1,3);N=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']]
e=np.unique(np.sort(T[:,[0,1,1,2,2,0]].reshape(-1,2),axis=1),axis=0);L=np.linalg.norm(P[e[:,0]]-P[e[:,1]],axis=1);e=e[L>.008];L=L[L>.008];hp=np.c_[P,np.ones(len(P))].astype(np.float32)
m=json.load(open(sys.argv[3]));assert len(m)==96
peak=0;count=0
for v in m.values():
 trans=np.array([v[n] for n in N],np.float32);q=np.einsum('pki,pk->pi',np.einsum('pkij,pj->pki',trans[J],hp),W)
 ratio=np.linalg.norm(q[e[:,0]]-q[e[:,1]],axis=1)/L;peak=max(peak,float(ratio.max()));count+=int(np.sum(ratio>1.6))
print(kind,'native actual samples',len(m),'source edges > 0.008m',len(e),'max ratio',peak,'severe instances >1.6',count)
assert count==0
regions={}
if kind=='turtle':
 regions['central court']=(abs(P[:,0])<.30)&(P[:,2]<.45)&(P[:,2]>-.65);bone='Shell'
else:
 regions['upper shell']=(P[:,2]<0)&(P[:,1]>.50)
 regions['roof']=(P[:,2]<0)&(P[:,1]>.80);bone='shell'
for key,mask in regions.items():
 authority=np.where(J[mask]==N.index(bone),W[mask],0.).sum(1)
 print(key,'source rows',mask.sum(),'minimum shell authority',authority.min())
 assert authority.min()>.9999
