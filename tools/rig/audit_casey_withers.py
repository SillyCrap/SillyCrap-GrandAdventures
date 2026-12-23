"""Audit exact prior and repaired Casey source, all 42 signed world-axis bends per touched surface."""
import struct,json,sys,numpy as np
from pathlib import Path
from scipy.spatial.transform import Rotation
def load(path):
 raw=Path(path).read_bytes();ln=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+ln]);b=raw[28+ln:];A=g['accessors'];B=g['bufferViews']
 def read(i):
  a=A[i];v=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*t.itemsize),t.itemsize))
 return g,b,read
s,bs,rs=load(sys.argv[1]);d,bd,rd=load(sys.argv[2]);assert bd[:len(bs)]==bs
assert s['nodes']==d['nodes'] and s['animations']==d['animations'] and s['skins']==d['skins'] and s['materials']==d['materials'] and s['images']==d['images'] and s['textures']==d['textures']
skin=s['skins'][0];ns=[s['nodes'][n]['name'] for n in skin['joints']];R=np.linalg.inv(rs(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));parent={c:i for i,n in enumerate(s['nodes']) for c in n.get('children',[])}
def affected(bone):
 r=[]
 for k,n in enumerate(skin['joints']):
  target=skin['joints'][ns.index(bone)]
  while n in parent and n!=target:n=parent[n]
  if n==target:r.append(k)
 return r
adj=['chest','casey_withers','neck','casey_upper_neck','head','casey_mane','casey_mane_back','casey_forelock'];frozen=[i for i,q in enumerate(ns) if q not in adj]
for pi,(old,new) in enumerate(zip(s['meshes'][0]['primitives'],d['meshes'][0]['primitives'])):
 a=old['attributes'];b=new['attributes'];assert np.array_equal(rs(old['indices']),rd(new['indices']));assert old['material']==new['material']
 for k in a:
  if not k.startswith(('JOINTS','WEIGHTS')):assert np.array_equal(rs(a[k]),rd(b[k]))
 p=rs(a['POSITION']);tri=rs(old['indices']).reshape(-1,3)
 def weights(attrs,read):
  w=np.zeros((len(p),len(ns)))
  for slot in [0,1]:
   if f'JOINTS_{slot}' not in attrs:continue
   j=read(attrs[f'JOINTS_{slot}']);v=read(attrs[f'WEIGHTS_{slot}'])
   for k in range(4):np.add.at(w,(np.arange(len(p)),j[:,k]),v[:,k])
  return w
 w0=weights(a,rs);w1=weights(b,rd)
 print('surface',pi,'changed',np.sum(np.max(abs(w0-w1),axis=1)>1e-7),'frozen max',np.max(abs(w0[:,frozen]-w1[:,frozen])), 'weight sum error',max(abs(w1.sum(1)-1)))
 assert np.max(abs(w0[:,frozen]-w1[:,frozen]))<1e-7
 assert np.max(abs(w1.sum(1)-1))<2e-5
 if not np.any(abs(w0-w1)>1e-7):continue
 e=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),1),axis=0);l=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);e=e[l>.008];l=l[l>.008]
 for bone in ['casey_withers','casey_upper_neck','casey_mane','casey_mane_back','casey_forelock','head','neck']:
  pivot=R[ns.index(bone),:3,3];af=affected(bone);v0=w0[:,af].sum(1);v1=w1[:,af].sum(1)
  for axis in range(3):
   for angle in [25,-25]:
    r=Rotation.from_rotvec(np.eye(3)[axis]*np.deg2rad(angle)).as_matrix();delta=(p-pivot)@r.T+pivot-p;r0=p+delta*v0[:,None];r1=p+delta*v1[:,None]
    b0=np.linalg.norm(r0[e[:,0]]-r0[e[:,1]],axis=1)/l;b1=np.linalg.norm(r1[e[:,0]]-r1[e[:,1]],axis=1)/l
    print('pose',bone,axis,angle,'max',round(b0.max(),4),round(b1.max(),4),'edges',sum(b0>1.6),sum(b1>1.6))
    assert sum(b1>1.6)<=sum(b0>1.6) and b1.max()<=b0.max()+.01, (pi,bone,axis,angle)
print('SOURCE AUDIT PASS')
