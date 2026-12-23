#!/usr/bin/env python3
"""Local Stiffles chest/fore-knee ownership repair. Original 31-bone ear/hind
version pinned. Transfer only misplaced own-knee weight to that foreleg's upper
bone over chest/upper-arm geometry, anatomically well above the knee bind.
Geometry, material, source clip/binds, distal hoof, ear and other weights exact.
Usage: python refine_stiffles_foreleg.py BASE.glb OUTPUT.glb
Requires NumPy.
"""
import hashlib,json,struct,sys
from pathlib import Path
import numpy as np
SOURCE='45cd665f8d5e6f625750da35c0fffd8bbb462130'
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()==SOURCE
n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);buf=bytearray(raw[28+n:]);A=g['accessors'];B=g['bufferViews']
def read(i):
 a=A[i];b=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=buf,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',k*t.itemsize),t.itemsize))
names=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']];assert len(names)==31
at=g['meshes'][0]['primitives'][0]['attributes'];P,J,W=map(read,[at['POSITION'],at['JOINTS_0'],at['WEIGHTS_0']]);old=W.copy()
def smooth(lo,hi,x):
 t=np.clip((x-lo)/(hi-lo),0.,1.);return t*t*(3.-2*t)
# Measured upper Y~-.38, actual knee Y~-.602, hoof Y~-.78.
# The medial/lateral chest has 5–12% distal lower-leg weight at Y~-.41.
# Limit the mask to own-foreleg upper region; no knee/shin or hoof patch.
mask=smooth(-.52,-.44,P[:,1])*(1-smooth(.22,.28,np.abs(P[:,0])))*smooth(-.1,-.02,P[:,2])
for side in ['FL','FR']:
 u,l=[names.index(side+s) for s in ['_upper','_lower']];low=(J==l);up=(J==u)
 delta=(old*low).sum(1)*mask;affected=delta>1e-7
 assert (up[affected].sum(1)==1).all() and (low[affected].sum(1)==1).all()
 W[affected]-=(delta[:,None]*low)[affected];W[affected]+=(delta[:,None]*up)[affected]
 print(side,'upper region rows',affected.sum())
changed=(abs(W-old)>1e-8).any(1)
assert changed.sum()==317 and np.all(W>=0) and np.max(abs(W.sum(1)-old.sum(1)))<2e-6
assert np.array_equal(W[P[:,1]<=-.52],old[P[:,1]<=-.52])
# No foreign bind receives a modified value; total whole-foreleg influence preserved.
for side in ['FL','FR']:
 ids=[names.index(side+s) for s in ['_upper','_lower','_hoof']];assert np.max(abs((W*np.isin(J,ids)).sum(1)-(old*np.isin(J,ids)).sum(1)))<2e-6
unrelated=~np.isin(J,[names.index(s+t) for s in ('FL','FR') for t in ('_upper','_lower')]);assert np.array_equal(W[unrelated],old[unrelated])
out.write_bytes(raw[:28+n]+buf);print('317 localized skin rows, all geometry and other binary bytes unchanged.')
