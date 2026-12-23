"""Verify actual triangle-level preservation, all images and permitted UV remap."""
import sys,struct,json,io,numpy as np
from PIL import Image
from pathlib import Path
def read(path):
 b=Path(path).read_bytes();n=struct.unpack_from('<I',b,12)[0];return json.loads(b[20:20+n]),b[28+n:]
def acc(g,b,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];k={'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1}[a['type']]
 return np.ndarray((a['count'],k),dtype=dt,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*np.dtype(dt).itemsize),np.dtype(dt).itemsize))
def img(g,b,i):
 v=g['bufferViews'][g['images'][i]['bufferView']];return np.array(Image.open(io.BytesIO(b[v['byteOffset']:v['byteOffset']+v['byteLength']])))
A,a=read(sys.argv[1]);B,b=read(sys.argv[2])
for key in ['materials','nodes','skins','animations','textures','samplers','scenes']:
 assert A.get(key)==B.get(key),key
assert b[:A['buffers'][0]['byteLength']]==a[:A['buffers'][0]['byteLength']]
for m,n in zip(A['meshes'],B['meshes']):
 assert len(m['primitives'])==len(n['primitives'])
 for x,y in zip(m['primitives'],n['primitives']):
  old=acc(A,a,x['indices']).reshape(-1,3);new=acc(B,b,y['indices']).reshape(-1,3);assert old.shape==new.shape
  for key in x['attributes']:
   ax=acc(A,a,x['attributes'][key])[old];by=acc(B,b,y['attributes'][key])[new]
   if key!='TEXCOORD_0':assert np.array_equal(ax,by),key
   else:
    changed=np.where(np.any(ax!=by,axis=(1,2)))[0].tolist()
    assert changed in ([],[2366,2367,4019]),changed
 for i in range(3):
  orig=img(A,a,i);out=img(B,b,i);assert orig.shape==out.shape
  factor=1024//orig.shape[0];mask=np.zeros(orig.shape[:2],bool)
  for dx,dy in [(36,888),(44,784)]:mask[dy//factor:(dy+48)//factor,dx//factor:(dx+48)//factor]=True
  assert np.array_equal(orig[~mask],out[~mask])
print('PASS: identical triangle geometry/normals/weights/joints, same material and animation descriptors, only three triangle UV remaps, all original texels outside unused destination tiles preserved.')
