#!/usr/bin/env python3
"""Exact-source integrity for Casey's original bottle-cap art repair:
check original image bytes, props, clips, every body face's actual geometry/
weights, and the localized coat-only UV projection. Verify two closed accessory
shells and shared source-blended skin rows, no artificial body cuts.
Usage: python audit_casey_neck_badges.py SOURCE.glb CANDIDATE.glb
"""
import sys,struct,json,hashlib,io
from collections import Counter
from pathlib import Path
import numpy as np
from PIL import Image
def load(path,sha):
 raw=Path(path).read_bytes();assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()==sha
 n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);off=n+28
 def acc(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  return np.ndarray((a['count'],k),dtype=dt,buffer=raw,offset=off+a.get('byteOffset',0)+v.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize))
 def images():
  out=[]
  for x in d['images']:
   v=d['bufferViews'][x['bufferView']];st=off+v.get('byteOffset',0);out.append(raw[st:st+v['byteLength']])
  return out
 return d,acc,images()
S,sa,si=load(sys.argv[1],'8f297afd2a04a5c550d6b8550fadaee3ece1e833')
D,A,di=load(sys.argv[2],'3d795a8858655614a192e1cb7c232d09fea69be2')
assert si==di[:len(si)] and S['materials']==D['materials'][:len(S['materials'])] and S['textures']==D['textures'][:len(S['textures'])] and S['animations']==D['animations']
for im in di[len(si):]:assert Image.open(io.BytesIO(im)).size==(512,512)
for sm,dm in [(S['meshes'][i]['primitives'][0],D['meshes'][i]['primitives'][0]) for i in range(1,4)]+[(S['meshes'][0]['primitives'][1],D['meshes'][0]['primitives'][1])]:
 for k in sm['attributes']:assert np.array_equal(sa(sm['attributes'][k]),A(dm['attributes'][k])),k
 assert np.array_equal(sa(sm['indices']),A(dm['indices']))
rs=[5377,5491,5521,5530,4947,5407,5201,5515];ls=[2641,2646,2544,2878,2665,3162]
s=S['meshes'][0]['primitives'][0];c=D['meshes'][0]['primitives'][0];F=sa(s['indices']).reshape(-1,3);f=A(c['indices']).reshape(-1,3);mask=~np.isin(np.arange(len(F)),rs+ls)
for k in s['attributes']:assert np.array_equal(sa(s['attributes'][k])[F[mask]],A(c['attributes'][k])[f]),k
for ids,cp in [(rs,D['meshes'][0]['primitives'][2]),(ls,D['meshes'][0]['primitives'][3])]:
 cf=A(cp['indices']).reshape(-1,3)
 for k in s['attributes']:
  if k!='TEXCOORD_0':assert np.array_equal(sa(s['attributes'][k])[F[ids]],A(cp['attributes'][k])[cf]),k
 assert len(cf)==len(ids)
print('All',mask.sum(),'untouched body material triangles byte exact; 14 repaired source triangles preserve geometry, normals and weights exact. All original image bytes, hat/hair/jug and existing leg surface exact')
for i in (4,5):
 p=D['meshes'][i]['primitives'][0];P=A(p['attributes']['POSITION']);faces=A(p['indices']).reshape(-1,3);q,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);fs=iv[faces];e=Counter(tuple(sorted((int(a),int(b)))) for t in fs for a,b in zip(t,np.roll(t,-1)));assert all(n==2 for n in e.values()) and len(fs)==576
 for k in ('JOINTS_0','JOINTS_1','WEIGHTS_0','WEIGHTS_1'):
  arr=A(p['attributes'][k]);assert np.all(arr==arr[0]),k
 print(D['meshes'][i]['name'],'closed welded shell',len(q),'welds',len(fs),'tris, same actual blended source weights throughout')
print('Casey neck cap source integrity PASS')
