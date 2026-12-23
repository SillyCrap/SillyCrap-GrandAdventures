#!/usr/bin/env python3
"""Verify only exact hat and ear UVs and new single local hat image changed."""
import sys,json,struct,hashlib,io,copy
from pathlib import Path
import numpy as np
from PIL import Image
def load(p):
 raw=Path(p).read_bytes();n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);b=raw[n+28:]
 def a(i):
  q=d['accessors'][i];v=d['bufferViews'][q['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[q['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[q['type']]
  return np.ndarray((q['count'],k),dtype=dt,buffer=b,offset=v.get('byteOffset',0)+q.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
 def im(i):
  v=d['bufferViews'][d['images'][i]['bufferView']];p=v.get('byteOffset',0);return b[p:p+v['byteLength']]
 return raw,d,b,a,im
sr,S,s,sa,si=load(sys.argv[1]);dr,D,d,da,di=load(sys.argv[2]);hashblob=lambda x:hashlib.sha1(b'blob %d\0'%len(x)+x).hexdigest()
assert hashblob(sr)=='3d795a8858655614a192e1cb7c232d09fea69be2';assert hashblob(dr)=='17dec5125a47b3e39b7048b27d417a560d09cc87'
assert d[:len(s)]==s and D['bufferViews'][:len(S['bufferViews'])]==S['bufferViews'] and D['accessors'][:len(S['accessors'])]==S['accessors']
assert S['nodes']==D['nodes'] and S['skins']==D['skins'] and S['animations']==D['animations']
assert len(D['images'])==len(S['images'])+1 and D['images'][:-1]==S['images']
for i in range(len(S['images'])):assert si(i)==di(i)
for i,sm in enumerate(S['meshes']):
 for j,sp in enumerate(sm['primitives']):
  dp=D['meshes'][i]['primitives'][j];assert sp['indices']==dp['indices']
  for k,ind in sp['attributes'].items():
   if (i,j) not in ((0,0),(1,0)) or k!='TEXCOORD_0':assert ind==dp['attributes'][k]
  if (i,j) not in ((0,0),(1,0)):assert sp==dp
  else:
   u=sa(sp['attributes']['TEXCOORD_0']);v=da(dp['attributes']['TEXCOORD_0']);chg=np.any(u!=v,axis=1);assert len(u)==len(v);assert np.isfinite(v).all() and v.min()>=0 and v.max()<=1
   if i==0:
    jn=[S['nodes'][x]['name'] for x in S['skins'][0]['joints']];J=sa(sp['attributes']['JOINTS_0']);w=sa(sp['attributes']['WEIGHTS_0']);mask=np.isin(J,[jn.index('casey_ear.R'),jn.index('casey_ear.L')]) & (w>.9);assert np.array_equal(chg,mask.any(1));assert chg.sum()==148
   else:assert chg.sum()==506
   print('UV mesh',i,'changed rows',chg.sum(),'min',v.min(0).tolist(),'max',v.max(0).tolist())
m=copy.deepcopy(D['materials']);m[1]['pbrMetallicRoughness']['baseColorTexture']['index']=S['materials'][1]['pbrMetallicRoughness']['baseColorTexture']['index'];assert S['materials']==m
im=Image.open(io.BytesIO(di(len(S['images']))));im.load();assert im.size==(1024,1024) and im.mode=='RGB'
pix=np.array(im);print('NEW HAT IMAGE',json.dumps({'index':len(S['images']),'name':D['images'][-1]['name'],'format':im.format,'width':1024,'height':1024,'mode':im.mode,'sha256':hashlib.sha256(di(len(S['images']))).hexdigest(),'mean_rgb':np.round(pix.mean((0,1)),2).tolist(),'alpha_range':[255,255]}))
print('PASS exact original binary payload, 13 original images, all controls, original clips and all other source accessors preserved')
