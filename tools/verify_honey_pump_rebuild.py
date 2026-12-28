"""Read-only proof of original-face, source roof and split asset parity."""
import json,struct,sys,hashlib
from pathlib import Path
import numpy as np
from PIL import Image
old,prior,packed,split=map(Path,sys.argv[1:5])
def load(p):
 if p.suffix=='.glb':
  b=p.read_bytes();n,_=struct.unpack_from('<II',b,12);j=json.loads(b[20:20+n]);raw=b[28+n:]
 else:
  j=json.loads(p.read_text());raw=(p.parent/j['buffers'][0]['uri']).read_bytes()
 def a(i):
  d=j['accessors'][i];v=j['bufferViews'][d['bufferView']];c={'VEC3':3,'SCALAR':1,'VEC2':2,'VEC4':4}[d['type']]
  return np.frombuffer(raw,{5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[d['componentType']],count=d['count']*c,offset=v.get('byteOffset',0)+d.get('byteOffset',0)).reshape(-1,c)
 def mesh(d):
  p=d['primitives'][0];at=p['attributes'];return a(at['POSITION']),a(at['TEXCOORD_0']),a(p['indices']).reshape(-1,3)
 def image(d):
  if 'uri' in d:return (p.parent/d['uri']).read_bytes()
  v=j['bufferViews'][d['bufferView']];o=v.get('byteOffset',0);return raw[o:o+v['byteLength']]
 return j,mesh,image
def tx(q):
 p,uv,f=q;v=np.concatenate([p[f],uv[f]],2)
 order=np.lexsort([v[:,:,i] for i in (4,3,2,1,0)],axis=1)[:,0,None]
 ix=(order+np.arange(3)[None,:])%3
 v=np.take_along_axis(v,ix[:,:,None],axis=1);v[v==0]=0
 return v.reshape(-1,15).copy().view('V60').ravel(),uv[f].mean(1)
O,om,oi=load(old);P,pm,pi=load(prior);B,bm,bi=load(packed);S,sm,si=load(split)
o,uv=tx(om(O['meshes'][0]));p,_=tx(pm(P['meshes'][0]));b,_=tx(bm(B['meshes'][0]))
assert len(b)==20862 and np.isin(b,o).all() and np.isin(b,p).all()
print('PASS retained authentic source triangles',len(b),'exact positions UV cyclic winding')
# Atlas sampling overlaps scattered chart borders; combine mapped UV with
# the actual physical front fascia/price board region surveyed in source.
pos,_,faces=om(O['meshes'][0]);world=pos[faces].mean(1)[:,[0,2,1]].copy();world[:,1]*=-1
x,y,z=world.T
for label,sel in [('physical fascia',(uv[:,0]>.345)&(uv[:,0]<.402)&(uv[:,1]>.825)&(uv[:,1]<.960)&(y>.04)&(z>.15)&(abs(x)<.5)),('physical price board',(uv[:,0]>.631)&(uv[:,0]<.655)&(uv[:,1]>.437)&(uv[:,1]<.478)&(x<-.415)&(y>-.325)&(z>.5))]:
 # Only original triangles existing in earlier roof variant: this pump candidate
 # must preserve every actual price-board and fascia triangle from that variant.
 q=o[sel];q=q[np.isin(q,p)]
 assert np.isin(q,b).all()
 print('PASS',label,len(q),'exact retained faces')
assert B['nodes'][0]['rotation']==O['nodes'][0]['rotation']
for i in range(1,6):
 q,_=tx(pm(P['meshes'][i]));r,_=tx(bm(B['meshes'][i]));assert len(q)==len(r) and np.isin(q,r).all()
 print('PASS earlier roof/awning geometry exact',B['meshes'][i]['name'],len(r))
all_v=[]
for i,d in enumerate(B['meshes']):
 v,uv,f=bm(d);r=v[f];area=np.linalg.norm(np.cross(r[:,1]-r[:,0],r[:,2]-r[:,0]),axis=1)*.5
 assert np.isfinite(v).all() and area.min()>1e-10
 if i>=6:all_v.append(v)
 q,_=tx((v,uv,f));t,_=tx(sm(S['meshes'][i]))
 assert len(q)==len(t) and np.isin(q,t).all(),d['name']
 print('PASS split exact position UV winding',d['name'],len(q))
v=np.concatenate(all_v);lo=v.min(0);hi=v.max(0)
assert np.all(lo>=[-.524,-.686,.548]) and np.all(hi<=[.142,-.208,.7963])
print('PASS pump authored source envelope',lo,hi)
# Exact original source color is reused, identical all texture image bytes
# between packed and split. No image resampling/quality reduction.
original=oi(O['images'][0]);color=next(i for i in B['images'] if i['name']=='station_source_color')
assert bi(color)==original
for a,d in zip(B['images'],S['images']):
 assert a['name']==d['name'] and bi(a)==si(d),a['name']
 print('PASS byte-identical embedded/external texture',a['name'],len(bi(a)))
assert len(B['nodes'])==len(S['nodes'])==16
assert all('mesh' in n for n in S['nodes'])
print('PASS only render nodes, no collider replacement, packed bytes',packed.stat().st_size)
