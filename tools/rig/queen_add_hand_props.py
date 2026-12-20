"""Append spoon/holding wrist and jar/supporting claw morphs to the deep-sag Queen GLB.

Usage: python queen_add_spoon.py INPUT.glb OUTPUT.glb
Does not replace animations, skin, existing morphs, UVs, materials, or nodes.
"""
from pathlib import Path
import argparse,json,struct
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('dest',type=Path);a=p.parse_args()
assert a.source.resolve()!=a.dest.resolve()
b=a.source.read_bytes(); assert b[:4]==b'glTF'; ln=struct.unpack_from('<I',b,12)[0]
j=json.loads(b[20:20+ln]);raw=bytearray(b[28+ln:]); m=j['meshes'][0]
assert m.get('extras',{}).get('targetNames')==['SoftSag','SeatedSpread'], 'Expected Queen with current deep sag'
assert {j['nodes'][c['target']['node']]['name'] for c in j['animations'][0]['channels']}=={'WingInner.L','WingOuter.L','WingInner.R','WingOuter.R'}
def read(i,n):
 r=j['accessors'][i]; bv=j['bufferViews'][r['bufferView']]
 dt={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[r['componentType']]
 return np.ndarray((r['count'],n),dt,buffer=raw,offset=bv.get('byteOffset',0)+r.get('byteOffset',0)).copy()
def smooth(a,b,x):
 z=np.clip((x-a)/(b-a),0.,1.)
 return z*z*(3.-2.*z)
def sparse_delta(d):
 active=np.flatnonzero(np.linalg.norm(d,axis=1)>1e-7)
 def view(data):
  raw.extend(bytes((-len(raw))%4)); i=len(j['bufferViews'])
  j['bufferViews'].append(dict(buffer=0,byteOffset=len(raw),byteLength=len(data)));raw.extend(data)
  return i
 v={'componentType':5126,'count':len(d),'type':'VEC3','min':d.min(0).tolist(),'max':d.max(0).tolist()}
 if len(active):
  v['sparse']={'count':len(active),'indices':{'bufferView':view(active.astype('<u2').tobytes()),'componentType':5123},'values':{'bufferView':view(d[active].tobytes())}}
 else:
  v['bufferView']=view(d.tobytes())
 i=len(j['accessors']);j['accessors'].append(v);return i
new_delta=[]
jar_delta=[]
for i,prim in enumerate(m['primitives']):
 v=read(prim['attributes']['POSITION'],3); d=np.zeros_like(v); jd=np.zeros_like(v)
 if i==0:
  t=read(prim['indices'],1).reshape(-1,3)
  pos,iv=np.unique(np.round(v,5),axis=0,return_inverse=True);wt=iv[t]
  _,lab=connected_components(coo_matrix((np.ones(wt.size),(wt.ravel(),np.roll(wt,1,axis=1).ravel())),shape=(len(pos),len(pos))).tocsr(),directed=False)
  count=np.bincount(lab[wt[:,0]])
  labels=[k for k in np.flatnonzero(count==630) if np.min(pos[lab==k,1])>.57]
  assert len(labels)==1
  steam=lab[iv]==labels[0] # Gold curl distinct from the actual attached spoon.
  hand_v=pos[iv]; x,y,z=hand_v.T
  wrist=smooth(.133,.215,x)*smooth(.402,.493,y)*(1-smooth(.579,.629,y))*smooth(.196,.289,z)
  axis=.503+.215*(x-.036)
  spoon=smooth(-.004,.039,x)*smooth(.269,.307,z)*(1-smooth(.031,.049,abs(y-axis)))
  # A thin baked filament descends from dish to lid. Stretch only this narrow passage,
  # which stays in front of the face; spoon and jar approach remain independent.
  filament=smooth(-.014,.024,x)*(1-smooth(.115,.15,x))*smooth(.278,.319,z)
  filament*=smooth(.402,.490,y)*(1-smooth(.528,.568,y))
  hand=np.maximum.reduce([wrist,spoon,filament]);hand[spoon>.994]=1.;hand[steam]=0.
  direction=np.array([-.019,.026,-.007],np.float32)
  d=(hand[:,None]*direction).astype('<f4')
  rigid_spoon=(spoon>.9999)&~steam
  assert np.ptp(d[rigid_spoon],axis=0).max()==0
  assert not np.any(d[steam]), 'Do not move the separate gold curl.'
  assert not np.any(d[(y>.64)]), 'No touch to face/crown'
  core=(x>.217)&(y>.495)&(y<.574)&(z>.292)&~steam
  assert sum(core)>60 and np.min(hand[core])>.998
  assert np.max(abs(d[(y<.402)]))==0,'Protect jar/underbody from spoon lift'
  e=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]); move=v+d
  lens=np.linalg.norm(v[e[:,1]]-v[e[:,0]],axis=1); newlens=np.linalg.norm(move[e[:,1]]-move[e[:,0]],axis=1)
  valid=(lens>.001)&(np.linalg.norm(d[e[:,1]]-d[e[:,0]],axis=1)>1e-5)
  factor=newlens[valid]/lens[valid]
  print('rigid shaft/dish cores',sum(rigid_spoon),'unaffected curl positions',sum(lab==labels[0]),'exact grip core',sum(core),'hand moved',sum((hand>0)&~rigid_spoon),'wrist stretch pct 05/50/95/99/100',np.round(np.quantile(factor,[.05,.5,.95,.99,1]),3))
  # Shape the exposed ceramic shell and the negative-X supporting grip as one assembly.
  # Top and bottom fades avoid the baked drips and belly; folded rear weld is not cut.
  bowl=smooth(.232,.303,z)*smooth(.170,.222,y)*(1-smooth(.398,.456,y))
  bowl*=smooth(-.195,-.123,x)*(1-smooth(.168,.213,x))
  jar_hand=smooth(.188,.281,z)*smooth(.252,.301,y)*(1-smooth(.383,.435,y))
  jar_hand*=smooth(-.27,-.213,x)*(1-smooth(-.097,-.046,x))
  jar_filament=smooth(-.014,.024,x)*(1-smooth(.115,.15,x))*smooth(.278,.319,z)*smooth(.361,.394,y)*(1-smooth(.422,.494,y))
  jar=np.maximum.reduce([bowl,jar_hand,jar_filament]);jar[steam]=0.
  jd=(jar[:,None]*np.array([.006,.019,.008],dtype=np.float32)).astype('<f4')
  jar_core=((x>-.123)&(x<.168)&(y>.222)&(y<.398)&(z>.303))
  jar_fingers=((x>-.213)&(x<-.097)&(y>.301)&(y<.383)&(z>.281))
  assert np.ptp(jd[jar_core],axis=0).max()==0 and np.ptp(jd[jar_fingers],axis=0).max()==0
  assert np.max(np.linalg.norm(jd[steam],axis=1))==0
  newjar=v+jd
  use=(lens>.001)&(np.linalg.norm(jd[e[:,1]]-jd[e[:,0]],axis=1)>1e-5)
  factor=np.linalg.norm(newjar[e[:,1]]-newjar[e[:,0]],axis=1)[use]/lens[use]
  print('Jar ceramic core',sum(jar_core),'support claw core',sum(jar_fingers),'Jar stretch p95,99,max',np.round(np.quantile(factor,[.95,.99,1]),3))
  print('  grip bounds' ,v[core].min(0),v[core].max(0),'spoon bounds',v[rigid_spoon].min(0),v[rigid_spoon].max(0))
 new_delta.append(d)
 jar_delta.append(jd)
for prim,d,jd in zip(m['primitives'],new_delta,jar_delta):
 prim['targets'].append({'POSITION':sparse_delta(d)})
 prim['targets'].append({'POSITION':sparse_delta(jd)})
m['extras']['targetNames']+=['SpoonAndGrip','JarAndGrip']
if 'weights' not in m: m['weights']=[0.0,0.0]
m['weights'] += [0.0,0.0]
for node in j['nodes']:
 if 'weights' in node and node.get('mesh')==0: node['weights'] += [0.0,0.0]
j['buffers'][0]['byteLength']=len(raw)
meta=json.dumps(j,separators=(',',':')).encode();meta+=b' '*((-len(meta))%4);raw.extend(bytes((-len(raw))%4))
a.dest.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(meta)+len(raw))+struct.pack('<I4s',len(meta),b'JSON')+meta+struct.pack('<I4s',len(raw),b'BIN\0')+raw)
