import struct,json,hashlib,sys
from pathlib import Path
from collections import defaultdict
import numpy as np
from scipy.spatial.transform import Rotation
def load(path):
 raw=Path(path).read_bytes();n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);b=raw[28+n:];A=g['accessors'];B=g['bufferViews']
 def read(i):
  a=A[i];v=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*t.itemsize),t.itemsize))
 return g,b,read
S,b0,ra=load(sys.argv[1]);D,b1,rb=load(sys.argv[2]);assert b1[:len(b0)]==b0
for k in ('nodes','skins','animations','materials','images','textures','samplers','scenes'):assert S[k]==D[k],k
for mi,(sm,dm) in enumerate(zip(S['meshes'],D['meshes'])):
 for pi,(s,d) in enumerate(zip(sm['primitives'],dm['primitives'])):
  assert np.array_equal(ra(s['indices']),rb(d['indices']))
  for key in s['attributes']:
   if (mi,pi)==(0,0) and key.startswith(('JOINTS','WEIGHTS')):continue
   assert np.array_equal(ra(s['attributes'][key]),rb(d['attributes'][key])),(mi,pi,key)
ns=[S['nodes'][n]['name'] for n in S['skins'][0]['joints']]
sk=S['skins'][0];R=np.linalg.inv(ra(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));parent={c:i for i,n in enumerate(S['nodes']) for c in n.get('children',[])}
def affected(bone):
 r=[]
 for k,n in enumerate(sk['joints']):
  target=sk['joints'][ns.index(bone)]
  while n in parent and n!=target:n=parent[n]
  if n==target:r.append(k)
 return r
a=S['meshes'][0]['primitives'][0]['attributes'];d=D['meshes'][0]['primitives'][0]['attributes'];p=ra(a['POSITION']);n=ra(a['NORMAL'])
def w(at,read):
 x=np.zeros((len(p),len(ns)))
 for i in [0,1]:
  j=read(at[f'JOINTS_{i}']);v=read(at[f'WEIGHTS_{i}'])
  for k in range(4):np.add.at(x,(np.arange(len(p)),j[:,k]),v[:,k])
 return x
A=w(a,ra);B=w(d,rb);changed=np.max(abs(A-B),1)>1e-7
unrelated=[i for i,b in enumerate(ns) if b not in ['chest','casey_withers','neck','casey_upper_neck','head','casey_mane','casey_mane_back','casey_forelock','frontupper.L','frontupper.R','forescapula.L','forescapula.R']]
print('unchanged source faces, UVs, normals, original all image payloads, clips and prop meshes; changed rows',changed.sum(),'unrelated skin authority max',np.max(abs(A[:,unrelated]-B[:,unrelated])),'sum error',max(abs(B.sum(1)-1)))
assert np.max(abs(A[:,unrelated]-B[:,unrelated]))<1e-7
assert max(abs(B.sum(1)-1))<.00002
_,idx=np.unique(np.round(p,5),axis=0,return_inverse=True);gr=defaultdict(list)
for i,v in enumerate(idx):gr[v].append(i)
pairs=np.array([(a,b) for g in gr.values() for a in g for b in g if a<b and n[a]@n[b]>.95 and (changed[a] or changed[b])])
print('affected same-normal coincident source corner pairs',len(pairs));u,v=pairs.T
rows=[];new_open=0;before_open=0;after_open=0;max_new=0.
for bone in ['casey_withers','casey_upper_neck','casey_mane','casey_mane_back','casey_forelock','head','neck','frontupper.L','frontupper.R','forescapula.L','forescapula.R','foreelbow.L','foreelbow.R','frontlower.L','frontlower.R','chest','casey_lumbar','hips','casey_ear.L','casey_ear.R','casey_lock_0_0','casey_lock_1_0','casey_lock_2_0']:
 pivot=R[ns.index(bone),:3,3];a0=A[:,affected(bone)].sum(1);b0=B[:,affected(bone)].sum(1)
 for axis in range(3):
  for angle in [25,-25]:
   r=Rotation.from_rotvec(np.eye(3)[axis]*np.deg2rad(angle)).as_matrix();delta=(p-pivot)@r.T+pivot-p;x=p+delta*a0[:,None];y=p+delta*b0[:,None]
   q=np.linalg.norm(x[u]-x[v],axis=1);z=np.linalg.norm(y[u]-y[v],axis=1);new=(z>.001)&(q<=.001)
   before_open+=sum(q>.001);after_open+=sum(z>.001);new_open+=sum(new);max_new=max(max_new,max(z[new],default=0.))
   if new.any():rows.append([bone,axis,angle,int(new.sum()),float(z[new].max())])
print('open same-normal pairs across 138 stress poses',before_open,'->',after_open,'new',new_open,'peak new',max_new,rows)
assert new_open==0,rows
print('SOURCE INTEGRITY PASS')
