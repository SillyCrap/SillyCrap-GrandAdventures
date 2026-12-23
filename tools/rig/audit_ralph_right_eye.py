#!/usr/bin/env python3
"""Verify exact original source body surface outside the 42 repaired eye
triangles, retained original image/clip/prop bytes, no material-boundary weld
holes, and the fitted spectacles' front-axis clearance over the repaired globe.
Usage: python audit_ralph_right_eye.py SOURCE.glb CANDIDATE.glb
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
S,sa,si=load(sys.argv[1],'165d7f919af3f09151ee0486b2bce894e4c7c03e')
D,A,di=load(sys.argv[2],'9a41d55eb76d0580077f69d1ef5d8f096fae80e7')
assert si==di[:len(si)] and S['materials']==D['materials'][:len(S['materials'])] and S['textures']==D['textures'][:len(S['textures'])] and S['animations']==D['animations']
for x in di[len(si):]:assert Image.open(io.BytesIO(x)).size==(384,384)
for sm,dm in [(S['meshes'][1]['primitives'][0],D['meshes'][1]['primitives'][0]),(S['meshes'][1]['primitives'][1],D['meshes'][1]['primitives'][1]),(S['meshes'][2]['primitives'][0],D['meshes'][2]['primitives'][0]),(S['meshes'][0]['primitives'][1],D['meshes'][0]['primitives'][1])]:
 for k in sm['attributes']:assert np.array_equal(sa(sm['attributes'][k]),A(dm['attributes'][k])),k
 assert np.array_equal(sa(sm['indices']),A(dm['indices']))
core=[4862,4901,4953,4974,4980,4989,4997,5026,5036,5087,5115,5155,5183,5197,5218,5229,5247,5344,5347,5354,5358,5431,5435,5470,5488,5492,5493,5498,5508,5511,5521,5529,5561,5638,5702,5787,5349,5417,5467,5624,5832,5607]
s=S['meshes'][0]['primitives'][0];c=D['meshes'][0]['primitives'][0];p=D['meshes'][0]['primitives'][2];F=sa(s['indices']).reshape(-1,3);f=A(c['indices']).reshape(-1,3);pf=A(p['indices']).reshape(-1,3);mask=~np.isin(np.arange(len(F)),core)
for k in s['attributes']:assert np.array_equal(sa(s['attributes'][k])[F[mask]],A(c['attributes'][k])[f]),k
print('All',mask.sum(),'unaffected body triangles retain exact positions/normals/UVs/weights; original images and prior prop geometry exact')
P=sa(s['attributes']['POSITION']);B=A(c['attributes']['POSITION']);E=A(p['attributes']['POSITION'])
def edges(points,f):
 q,iv=np.unique(np.round(points,6),axis=0,return_inverse=True);fs=iv[f];e=Counter(tuple(sorted((int(a),int(b)))) for t in fs for a,b in zip(t,np.roll(t,-1)) if a!=b);return Counter(e.values()),len(q)
before,_=edges(P,F);after,_=edges(np.r_[B,E],np.r_[f,pf+len(B)]);patch,_=edges(E,pf)
assert before[1]==after[1] and before[4]==after[4] and before[6]==after[6] and patch[1]==16 and set(patch)=={1,2}
print('Body weld incidence unchanged (old boundary/nonmanifold counts retained), new patch exactly 16-edge original contour',before,after,patch)
# The reconstructed eye bulb is a graph of depth over local projection;
# verify all triangle projected areas positive with no folded facing.
axis=np.array([.57,.04,.82]);axis/=np.linalg.norm(axis);right=np.cross([0,1,0],axis);right/=np.linalg.norm(right);vertical=np.cross(axis,right);r=np.stack([right,vertical,axis],axis=1);q=E@r;uv=q[pf][:,:,:2]
u=uv[:,1]-uv[:,0];v=uv[:,2]-uv[:,0];ar=u[:,0]*v[:,1]-u[:,1]*v[:,0];assert np.all(ar>0)
print('Projected ocular surface no reversed/folded triangles; min projected area',float(ar.min()/2))
# Same front-axis frame clearance as repaired frame, now checked over new globe.
tri=np.r_[B[f],E[pf]];tri=tri[np.any(tri[:,:,1]>.84,axis=1)]
def front_surface(x,y):
 s=tri[:,:,:2];p=s[:,0,:];u=s[:,1,:]-p;v=s[:,2,:]-p;delta=np.array([x,y])-p;det=u[:,0]*v[:,1]-u[:,1]*v[:,0]
 with np.errstate(divide='ignore',invalid='ignore'):
  aa=(delta[:,0]*v[:,1]-delta[:,1]*v[:,0])/det;bb=(u[:,0]*delta[:,1]-u[:,1]*delta[:,0])/det
 q=(aa>=-1e-6)&(bb>=-1e-6)&(aa+bb<=1+1e-6)
 if not q.any():return np.nan
 zz=tri[:,0,2]+aa*(tri[:,1,2]-tri[:,0,2])+bb*(tri[:,2,2]-tri[:,0,2]);return zz[q].max()
g=D['meshes'][2]['primitives'][0];V=A(g['attributes']['POSITION']);GF=A(g['indices']).reshape(-1,3)
for label,faces in [('left rim',GF[:640]),('right rim',GF[640:1280]),('bridge',GF[1280:1600])]:
 v=np.unique(V[faces].reshape(-1,3),axis=0);gaps=np.array([x[2]-front_surface(*x[:2]) for x in v]);assert not np.any(gaps[np.isfinite(gaps)]<0);print(label,'min front-axis clearance',float(np.nanmin(gaps)))
print('Ralph right eye actual source integrity PASS')
