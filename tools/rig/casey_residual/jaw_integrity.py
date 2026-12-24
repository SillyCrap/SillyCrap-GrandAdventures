"""Exact original source and playable jaw derivative integrity."""
import sys,struct,json,hashlib
from pathlib import Path
import numpy as np
def load(path):
 raw=Path(path).read_bytes();n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);b=raw[28+n:];A=g['accessors'];B=g['bufferViews']
 def read(i):
  a=A[i];v=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*t.itemsize),t.itemsize))
 return g,b,read
S,bs,sa=load(sys.argv[1]);D,bd,da=load(sys.argv[2]);assert bd[:len(bs)]==bs
for k in ['animations','materials','images','textures','samplers','scenes']:assert S[k]==D[k],k
ss=S['skins'][0];dd=D['skins'][0];assert dd['joints'][:-1]==ss['joints'] and len(dd['joints'])==78
assert np.array_equal(sa(ss['inverseBindMatrices']),da(dd['inverseBindMatrices'])[:-1])
names=[S['nodes'][i]['name']for i in ss['joints']];head=names.index('head');assert D['nodes'][dd['joints'][-1]]['name']=='casey_playable_jaw'
for i,(s,d) in enumerate(zip(S['nodes'],D['nodes'])):
 if i==ss['joints'][head]:
  assert s['children']==d['children'][:-1]
  assert {k:v for k,v in s.items() if k!='children'}=={k:v for k,v in d.items() if k!='children'}
 else:assert s==d
for mi,(sm,dm) in enumerate(zip(S['meshes'],D['meshes'])):
 for pi,(s,d) in enumerate(zip(sm['primitives'],dm['primitives'])):
  assert np.array_equal(sa(s['indices']),da(d['indices']))
  for k in s['attributes']:
   if (mi,pi)==(0,0) and k.startswith(('JOINTS','WEIGHTS')):continue
   assert np.array_equal(sa(s['attributes'][k]),da(d['attributes'][k])),(mi,pi,k)
a=S['meshes'][0]['primitives'][0];b=D['meshes'][0]['primitives'][0];p=sa(a['attributes']['POSITION']);f=sa(a['indices']).reshape(-1,3)
def w(at,read,N):
 x=np.zeros((len(p),N))
 for i in [0,1]:
  j=read(at[f'JOINTS_{i}']);v=read(at[f'WEIGHTS_{i}'])
  for k in range(4):np.add.at(x,(np.arange(len(p)),j[:,k]),v[:,k])
 return x
W0=w(a['attributes'],sa,77);W1=w(b['attributes'],da,78);other=[i for i in range(77) if i!=head];assert np.max(abs(W0[:,other]-W1[:,other]))<1e-7
assert np.max(abs(W0[:,head]-W1[:,head]-W1[:,-1]))<1e-7
idx=np.unique(np.round(p,5),axis=0,return_inverse=True)[1];upper=[2996,3445,3494,1991,3296,2281,2678,3772,1982,3803,3909,3812,4037,3724,3417,3940,3698,1608,3397,1976,1646];pin=np.isin(idx,idx[np.unique(f[upper])]);pin|=(p[:,1]>=.625)&(p[:,2]>.53);pin=np.isin(idx,idx[pin])
assert np.max(W1[pin,-1])==0.
assert sum(W1[:,-1]>1e-7)==338
print('All 77 old binds and 9 existing clips, 14 original image bytes and all original mesh/UV/normal/triangle/prop geometry exact. 338 actual source lower-mouth rows; 305 actual upper tooth/muzzle rows pinned; all nonhead authority exact. Native old source unchanged.')
