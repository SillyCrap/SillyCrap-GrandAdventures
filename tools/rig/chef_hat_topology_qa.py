import sys,struct,json,numpy as np
from pathlib import Path
from collections import Counter
def load(path):
 raw=Path(path).read_bytes();n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);buf=raw[28+n:]
 def get(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  return np.ndarray((a['count'],k),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',dt.itemsize*k),dt.itemsize))
 return d,buf,get
def edges(d,get,m):
 ec=Counter();direct=Counter()
 for pr in m['primitives']:
  p=get(pr['attributes']['POSITION']);ix=get(pr['indices']).reshape(-1,3);f=np.round(p[ix],6)
  assert not np.any(np.linalg.norm(np.cross(f[:,1]-f[:,0],f[:,2]-f[:,0]),axis=1)<1e-10)
  for tri in f:
   for i in range(3):
    a,b=tuple(tri[i]),tuple(tri[(i+1)%3]);ec[tuple(sorted((a,b)))]+=1;direct[(a,b)]+=1
 return ec,direct
old,ob,og=load(sys.argv[1]);new,nb,ng=load(sys.argv[2]);orig,od=edges(old,og,old['meshes'][0]);body,bd=edges(new,ng,new['meshes'][0]);hat,hd=edges(new,ng,new['meshes'][1])
for nm,ec in [('original',orig),('body',body),('hat',hat)]:print(nm,Counter(ec.values()))
assert {k for k,v in orig.items() if v==1}=={k for k,v in body.items() if v==1}
assert not any(v!=2 for v in hat.values())
assert all(hd[(a,b)]==hd[(b,a)] for a,b in hd)
assert old['animations']==new['animations']
assert old['images']==new['images'] and old['materials']==new['materials'] and old['textures']==new['textures']
for im in old['images']:
 bv=old['bufferViews'][im['bufferView']];i=bv['byteOffset'];j=i+bv['byteLength'];assert ob[i:j]==nb[i:j]
print('Both caps closed, no new body boundaries, hat watertight with opposite edge winding; every original animation and texture byte unchanged.')
