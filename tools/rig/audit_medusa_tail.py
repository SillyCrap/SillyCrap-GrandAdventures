#!/usr/bin/env python3
import json,struct,sys,hashlib
from pathlib import Path
import numpy as np
def load(p):
 raw=Path(p).read_bytes();n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);blob=raw[n+28:]
 def a(i):
  q=d['accessors'][i];v=d['bufferViews'][q['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[q['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[q['type']]
  return np.ndarray((q['count'],k),dtype=dt,buffer=blob,offset=v.get('byteOffset',0)+q.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
 return raw,d,blob,a
sr,S,s,sa=load(sys.argv[1]);dr,D,d,da=load(sys.argv[2]);sha=lambda x:hashlib.sha1(b'blob %d\0'%len(x)+x).hexdigest()
assert sha(sr)=='9d8e47eac9c660e55cd676bdff2b991b61c1b454' and sha(dr)=='f215992960ff21015e41352c8e0afd6f0b856f67'
assert d[:len(s)]==s and all(S[k]==D[k] for k in ['nodes','skins','animations','materials','images','textures'])
a=S['meshes'][0]['primitives'][0]['attributes'];b=D['meshes'][0]['primitives'][0]['attributes'];assert S['meshes'][0]['primitives'][0]['indices']==D['meshes'][0]['primitives'][0]['indices']
for k in ['POSITION','NORMAL','TEXCOORD_0']:assert np.array_equal(sa(a[k]),da(b[k]))
P=sa(a['POSITION']);J0=sa(a['JOINTS_0']);W0=sa(a['WEIGHTS_0']);J1=da(b['JOINTS_0']);W1=da(b['WEIGHTS_0'])
names=[S['nodes'][j]['name'] for j in S['skins'][0]['joints']];ids=[names.index(k) for k in ['tail','tail.mid','tail.tip']]
def dense(j,w):
 r=np.zeros((len(j),len(names)),dtype=np.float32)
 for i in range(4): np.add.at(r,(np.arange(len(j)),j[:,i]),w[:,i])
 return r
A=dense(J0,W0);B=dense(J1,W1);sel=np.any(np.abs(A-B)>1e-7,axis=1);assert sum(sel)==430
assert np.array_equal(J0[~sel],J1[~sel]) and np.array_equal(W0[~sel],W1[~sel])
other=[i for i in range(len(names)) if i not in ids]
assert np.abs(A[:,other]-B[:,other]).max()<2e-7
assert np.abs(A[:,ids].sum(1)-B[:,ids].sum(1)).max()<2e-7
Q,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);assert len(np.unique(inv[sel]))==215
def seam_diff(weight):
 mi=np.full((len(Q),len(names)),np.inf,dtype=np.float32);mx=np.full_like(mi,-np.inf);np.minimum.at(mi,inv,weight);np.maximum.at(mx,inv,weight);return np.max(mx-mi,axis=1)
s0=seam_diff(A);s1=seam_diff(B);assert (s1-s0).max()<2e-7
assert np.max(abs(W1.sum(1)-1))<.0001
print('430 actual rows / 215 welded positions; original geometry normals UV, 70 controls, clips, three atlas images byte-exact; non-tail weight drift',np.abs(A[:,other]-B[:,other]).max(),'tail family sum delta',np.abs(A[:,ids].sum(1)-B[:,ids].sum(1)).max(),'weld seam delta',np.max(s1-s0))
print('Original/candidate welded source weight seam max',s0.max(),s1.max())
