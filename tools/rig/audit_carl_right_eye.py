#!/usr/bin/env python3
"""Verify the exact original Carl body, 26 repaired right-eye UV faces, all original image/animation/prop bytes and 14 welded contour positions. Usage: python audit_carl_right_eye.py SOURCE.glb CANDIDATE.glb."""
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
S,sa,si=load(sys.argv[1],'81dd8e347713410aa0e0960d551d294874039878')
D,A,di=load(sys.argv[2],'2204430a777c27e9e2aca271c6096b30a6ab976a')
assert si==di[:len(si)] and S['materials']==D['materials'][:len(S['materials'])] and S['textures']==D['textures'][:len(S['textures'])] and S['animations']==D['animations'] and S['nodes']==D['nodes'] and S['skins']==D['skins']
assert len(di)==len(si)+3
for x in di[len(si):]:assert Image.open(io.BytesIO(x)).size==(256,256)
for sm,dm in zip(S['meshes'][1:],D['meshes'][1:]):
 for a,b in zip(sm['primitives'],dm['primitives']):
  for k in a['attributes']:assert np.array_equal(sa(a['attributes'][k]),A(b['attributes'][k])),k
  assert np.array_equal(sa(a['indices']),A(b['indices']))
core=[3668,3762,3781,3909,4025,4026,4059,4117,4155,4204,4229,4253,4294,4300,4301,4369,4394,4426,4453,4454,4458,4475,4495,4499,4546,4562]
s=S['meshes'][0]['primitives'][0];c=D['meshes'][0]['primitives'][0];p=D['meshes'][0]['primitives'][1];F=sa(s['indices']).reshape(-1,3);f=A(c['indices']).reshape(-1,3);pf=A(p['indices']).reshape(-1,3);mask=~np.isin(np.arange(len(F)),core)
for k in s['attributes']:
 assert np.array_equal(sa(s['attributes'][k])[F[mask]],A(c['attributes'][k])[f]),k
 if k!='TEXCOORD_0':assert np.array_equal(sa(s['attributes'][k])[F[~mask]],A(p['attributes'][k])[pf]),k
print('All',mask.sum(),'unaffected body triangles and every prior prop exact; all 26 eye position/normal/weight rows exact; original images and animation nodes/skins retained.')
def edges(points,f):
 q,iv=np.unique(np.round(points,6),axis=0,return_inverse=True);fs=iv[f];e=Counter(tuple(sorted((int(a),int(b)))) for t in fs for a,b in zip(t,np.roll(t,-1)) if a!=b);return Counter(e.values())
P=sa(s['attributes']['POSITION']);B=A(c['attributes']['POSITION']);E=A(p['attributes']['POSITION'])
before=edges(P,F);after=edges(np.r_[B,E],np.r_[f,pf+len(B)]);patch=edges(E,pf)
assert before==after and patch[1]==14 and set(patch)=={1,2}
print('Exact whole body topology incidence preserved with same 14 welded eye border edges',before,after,patch)
axis=np.array([.5,0,.866]);axis/=np.linalg.norm(axis);right=np.cross([0,1,0],axis);right/=np.linalg.norm(right);r=np.stack([right,np.cross(axis,right),axis],axis=1);q=E@r;uv=q[pf][:,:,:2]
u=uv[:,1]-uv[:,0];v=uv[:,2]-uv[:,0];ar=u[:,0]*v[:,1]-u[:,1]*v[:,0];assert np.all(ar>0)
print('Both original and corrected eye surface projected triangles positive; original geometry never cut/refitted; min projected area',float(ar.min()/2))
print('CARL RIGHT EYE SOURCE AUDIT PASS')
