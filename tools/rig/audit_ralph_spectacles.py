#!/usr/bin/env python3
"""Exact raw source & reconstructed spectacles integrity:
verify sphere-facing rim/bridge clearance along view-axis (not a guarantee
of all future animation/collision angles), welded rod closure and retained
body boundary count, original PBR payloads/animations and fitted prop geometry.
Usage: python audit_ralph_spectacles.py SOURCE.glb CANDIDATE.glb
"""
import sys,struct,json,hashlib
from collections import Counter
from pathlib import Path
import numpy as np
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
S,sa,si=load(sys.argv[1],'1da717c3c6dbbb4221587673bf325a392f9e6132')
D,A,di=load(sys.argv[2],'165d7f919af3f09151ee0486b2bce894e4c7c03e')
assert si==di and S['materials']==D['materials'] and S['textures']==D['textures'] and S['animations']==D['animations']
for sm,dm in zip(S['meshes'][1]['primitives'],D['meshes'][1]['primitives']):
 for k in sm['attributes']:assert np.array_equal(sa(sm['attributes'][k]),A(dm['attributes'][k])),k
 assert np.array_equal(sa(sm['indices']),A(dm['indices']))
print('Original images, materials, textures, authored animation metadata and detached honey weed exact')
def mesh(d,a,i):
 pr=d['meshes'][i]['primitives'][0];return a(pr['attributes']['POSITION']),a(pr['indices']).reshape(-1,3)
P,PF=mesh(S,sa,0);B,BF=mesh(D,A,0);V,F=mesh(D,A,2)
tri=B[BF];tri=tri[np.any(tri[:,:,1]>.84,axis=1)]
def front_surface(x,y):
 s=tri[:,:,:2];p=s[:,0,:];u=s[:,1,:]-p;v=s[:,2,:]-p;delta=np.array([x,y])-p;det=u[:,0]*v[:,1]-u[:,1]*v[:,0]
 with np.errstate(divide='ignore',invalid='ignore'):
  a=(delta[:,0]*v[:,1]-delta[:,1]*v[:,0])/det;b=(u[:,0]*delta[:,1]-u[:,1]*delta[:,0])/det
 q=(a>=-1e-6)&(b>=-1e-6)&(a+b<=1+1e-6)
 if not q.any():return np.nan
 zz=tri[:,0,2]+a*(tri[:,1,2]-tri[:,0,2])+b*(tri[:,2,2]-tri[:,0,2]);return zz[q].max()
for label,faces in [('left rim',F[:640]),('right rim',F[640:1280]),('bridge',F[1280:1600])]:
 v=np.unique(V[faces].reshape(-1,3),axis=0);gap=np.array([p[2]-front_surface(*p[:2]) for p in v]);mask=np.isfinite(gap)
 assert not np.any(gap[mask]<0);print(label,'overlapping front-ray points',mask.sum(),'min clearance metres',float(np.nanmin(gap)))
def edges(p,f):
 q,iv=np.unique(np.round(p,6),axis=0,return_inverse=True);fs=iv[f];e=Counter(tuple(sorted((int(a),int(b)))) for t in fs for a,b in zip(t,np.roll(t,-1)) if a!=b);return Counter(e.values())
src=edges(P,PF);dst=edges(B,BF);assert all(src[k]==dst[k] for k in src if k!=2);print('Body retains all preexisting nonmanifold/boundary incidence counts',dict(src),dict(dst))
for label,f in [('left rim',F[:640]),('right rim',F[640:1280]),('bridge',F[1280:1600]),('left temple',F[1600:1984]),('right temple',F[1984:])]:
 e=edges(V,f);assert set(e)=={2};print(label,'closed welded shell',dict(e))
print('Ralph spectacles source integrity PASS')
