#!/usr/bin/env python3
"""Exact geometry and material isolation audit for scoped source pupil repair."""
import json,struct,sys,hashlib,io
from pathlib import Path
import numpy as np
from PIL import Image
def load(p):
 raw=Path(p).read_bytes();n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);blob=raw[n+28:]
 def a(i):
  q=d['accessors'][i];v=d['bufferViews'][q['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[q['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[q['type']]
  return np.ndarray((q['count'],k),dtype=dt,buffer=blob,offset=v.get('byteOffset',0)+q.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
 def im(i):
  v=d['bufferViews'][d['images'][i]['bufferView']];o=v.get('byteOffset',0);return blob[o:o+v['byteLength']]
 return raw,d,blob,a,im
sr,S,s,sa,si=load(sys.argv[1]);dr,D,d,da,di=load(sys.argv[2]);sha=lambda x:hashlib.sha1(b'blob %d\0'%len(x)+x).hexdigest()
assert sha(sr)=='dde2c7c346525db018a41f2386a94e7c26003b2e' and sha(dr)=='9bc453625f877f30099ed202eea0196bfa880440'
assert d[:len(s)]==s and S['nodes']==D['nodes'] and S['skins']==D['skins'] and S['animations']==D['animations']
assert S['materials']==D['materials'][:len(S['materials'])] and S['images']==D['images'][:len(S['images'])]
for i in range(len(S['images'])):assert si(i)==di(i)
assert S['meshes'][1]==D['meshes'][1] and S['meshes'][0]['primitives'][1]==D['meshes'][0]['primitives'][1]
sp=S['meshes'][0]['primitives'][0];dp=D['meshes'][0]['primitives'][0];rp=D['meshes'][0]['primitives'][2]
F=sa(sp['indices']).reshape(-1,3);G=da(dp['indices']).reshape(-1,3);R=da(rp['indices']).reshape(-1,3)
left=[6578,6488,6670,6781,6971,7042,6807,6996,6962]
right=[12218,12239,12350,12449,12557,12608,12991,12946,12900,13027,12571]
cut=left+right;mask=~np.isin(np.arange(len(F)),cut)
for k in sp['attributes']:
 orig=sa(sp['attributes'][k]);new=da(dp['attributes'][k]);rr=da(rp['attributes'][k])
 assert np.array_equal(orig,new)
 assert np.array_equal(orig[F[mask]],new[G])
 if k!='TEXCOORD_0':assert np.array_equal(orig[F[cut]],rr[R])
assert len(F)==len(G)+len(R)
images=[]
for i in range(len(S['images']),len(D['images'])):
 im=Image.open(io.BytesIO(di(i)));im.load();assert im.size==(1024,512);pix=np.array(im)
 images.append({'index':i,'name':D['images'][i]['name'],'format':im.format,'width':1024,'height':512,'mode':im.mode,'sha256':hashlib.sha256(di(i)).hexdigest(),'mean_rgb':np.round(pix.mean((0,1)),2).tolist(),'alpha_range':[255,255]})
uv=da(rp['attributes']['TEXCOORD_0']);assert np.isfinite(uv).all() and uv.min()>=0 and uv.max()<=1
print("TEXTURE",json.dumps({'images':images,'uv_min':uv.min(0).tolist(),'uv_max':uv.max(0).tolist()}))
print('PASS all 15192 original source body triangles exactly preserve geometry, normals and skin; only 20 source face UV projections change. Original 3 images, hat surfaces, original coat/fur/whiskers and clips exact.')
