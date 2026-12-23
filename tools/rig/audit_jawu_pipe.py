#!/usr/bin/env python3
"""Exact source comparison for physical Ja-Wu pipe recovery."""
import json,struct,sys,hashlib,io
from pathlib import Path
from collections import Counter
import numpy as np
def load(p):
 raw=Path(p).read_bytes();n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);blob=raw[n+28:]
 def a(i):
  q=d['accessors'][i];v=d['bufferViews'][q['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[q['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[q['type']]
  return np.ndarray((q['count'],k),dtype=dt,buffer=blob,offset=v.get('byteOffset',0)+q.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
 return raw,d,blob,a
sr,S,s,sa=load(sys.argv[1]);dr,D,d,da=load(sys.argv[2]);sha=lambda x:hashlib.sha1(b'blob %d\0'%len(x)+x).hexdigest()
assert sha(sr)=='1fe3f6abef5cbf7aa0d9365afc0b997f765442c0' and sha(dr)=='93b6033f6e86c13c7df0ddc98879f2c7a2380cae'
assert d[:len(s)]==s and S['images']==D['images'] and S['materials']==D['materials'] and S['textures']==D['textures']
assert len(D['skins'][0]['joints'])==27 and S['skins'][0]['joints']==D['skins'][0]['joints'][:26]
assert np.array_equal(sa(S['skins'][0]['inverseBindMatrices']),da(D['skins'][0]['inverseBindMatrices'])[:26])
for i,node in enumerate(S['nodes']):
 new=D['nodes'][i].copy()
 if i==23:new['children']=new['children'][:-1] 
 elif node.get('children')!=new.get('children'):
  assert len(new['children'])==len(node.get('children',[]))+1 and D['nodes'][new['children'][-1]]['name']=='JaWu_Pipe';new['children']=new['children'][:-1]
 if 'children' not in node and not new.get('children'):new.pop('children',None)
 assert node==new,(i,node,new)
for old,new in zip(S['animations'],D['animations']):
 assert old['name']==new['name'] and old['channels']==new['channels'][:-2] and old['samplers']==new['samplers'][:-2]
 assert {c['target']['path'] for c in new['channels'][-2:]}=={'rotation','translation'}
 assert all(D['nodes'][c['target']['node']]['name']=='pipe.prop' for c in new['channels'][-2:])
sp=S['meshes'][0]['primitives'][0];dp=D['meshes'][0]['primitives'][0];cap=D['meshes'][0]['primitives'][2];pipe=D['meshes'][1]['primitives'][0]
assert S['meshes'][0]['primitives'][1]==D['meshes'][0]['primitives'][1]
orig=np.array([i for i in range(11974) if i not in [5031,5319,5524,5700,5953]])
ids={9011,9025,9284,9310,9329,9375,9575,10209,10356,10436,10505,10673,10776,10866,10908,11033,11141,11156,11181,11251,11303,11320,11333,11349,11477,11541,11561,11608,11683,11693,11695,11726,11757,11771,11817,11830,11836,11843,11846,11858,11861,11862,11867,11882,11887,11891,11897,11900,11903,11913,11914,11915,11916,11917,11918,11926,11928,11931,11932,11933,11934,11935,11936,11937,11938,11939,11940,11941,11942,11943,11950,11957,11961,11963,11967,11971,8547,11653,11769,11784,8058}
F=sa(sp['indices']).reshape(-1,3);G=da(dp['indices']).reshape(-1,3);mask=~np.isin(orig,list(ids));P=da(pipe['indices']).reshape(-1,3);retain=np.isin(orig,[f for f in ids if f<11141 or f>=11817])
assert sum(~mask)==81 and sum(retain)==60
for k in sp['attributes']:
 old=sa(sp['attributes'][k]);new=da(dp['attributes'][k]);assert np.array_equal(old,new) and np.array_equal(old[F[mask]],new[G])
 if k not in ('JOINTS_0','WEIGHTS_0'):assert np.array_equal(old[F[retain]],da(pipe['attributes'][k])[P[:60]])
assert np.all(da(pipe['attributes']['JOINTS_0'])[:,0]==26) and np.all(da(pipe['attributes']['WEIGHTS_0'])[:,0]==1) and np.all(da(pipe['attributes']['WEIGHTS_0'])[:,1:]==0)
assert len(da(cap['indices']))==39 and len(P)==80
for pr in [cap,pipe]:
 uv=da(pr['attributes']['TEXCOORD_0']);assert np.isfinite(uv).all() and uv.min()>=0 and uv.max()<=1
def edge_stats(mesh,read):
 ps=[];fs=[];off=0
 for p in mesh['primitives']:
  v=read(p['attributes']['POSITION']);f=read(p['indices']).reshape(-1,3);ps.append(v);fs.append(f+off);off+=len(v)
 v=np.concatenate(ps);f=np.concatenate(fs);q,w=np.unique(np.round(v,6),axis=0,return_inverse=True);t=w[f];e=Counter();o=Counter()
 for tile in t:
  for i,j in [(0,1),(1,2),(2,0)]:
   u,v=tile[i],tile[j];e[tuple(sorted((u,v)))]+=1;o[(u,v)]+=1
 return Counter(e.values()),sum(o[(u,v)]!=o[(v,u)] for u,v in e),len(q)
before,bo,_=edge_stats(S['meshes'][0],sa);after,ao,_=edge_stats(D['meshes'][0],da);pe,po,pv=edge_stats(D['meshes'][1],da)
assert all(before[k]==after[k] for k in before if k!=2) and bo==ao==18 and pe==Counter({2:120}) and po==0 and pv==40
print('Exact source body 81 welded original faces removed, 13 fitted cap faces, 60 authentic retained pipe faces +20 hidden reconstruction, closed pipe 80 triangles/40 vertices/120 paired edges.')
print('All original six embedded images/materials, all other source geometry/UV/weights, pupil chart, original 26 controls/inverse binds and 8 authored clip channels exact.')
print('Pre-existing body nonmanifold distribution unchanged:',{k:v for k,v in before.items() if k!=2},'oriented irregular edges',bo)
