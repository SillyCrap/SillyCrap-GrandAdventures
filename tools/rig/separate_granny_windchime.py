#!/usr/bin/env python3
"""Extract Granny Ram's real fused dangling chime below the upper red suspension
cord. Preserve every authored exterior face/UV/normal and 23 joints/role clips.
Close the narrow quad cut with dedicated cap faces; retarget only the chime skin
and its upper attachment to eliminate leg influence and enable clean independent
motion. Usage: python3 separate_granny_windchime.py BASELINE.glb CANDIDATE.glb
"""
import sys,json,struct,hashlib,copy
from pathlib import Path
from collections import Counter
import numpy as np
src,out=map(Path,sys.argv[1:3])
raw=src.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="009aeb7bf9df2e63acf4d835fcf3c27f63c0fcfb"
nl=struct.unpack_from("<I",raw,12)[0];doc=json.loads(raw[20:20+nl]);data=raw[28+nl:]
source=copy.deepcopy(doc);pr=source['meshes'][0]['primitives'][0]
def view(i):
 v=source['bufferViews'][i];o=v.get('byteOffset',0);return data[o:o+v['byteLength']]
def read(i):
 a=source['accessors'][i];v=source['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 assert 'byteStride' not in v and 'sparse' not in a
 return np.frombuffer(view(a['bufferView']),dtype=dt,count=a['count']*k,offset=a.get('byteOffset',0)).reshape(-1,k)
attrs={k:read(a) for k,a in pr['attributes'].items()};P=attrs['POSITION'];F=read(pr['indices']).reshape(-1,3);C=P[F].mean(1)
Q,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);faces=iv[F]
part=(C[:,0]<-.265)&(C[:,2]>.15)&(C[:,1]<.59)
def edges(fs):return Counter(tuple(sorted(e)) for e in fs[:,[0,1,1,2,2,0]].reshape(-1,2) if e[0]!=e[1])
seam=set(edges(faces[part]))&set(edges(faces[~part]));seamv=set(v for e in seam for v in e)
assert part.sum()==907 and len(seam)==len(seamv)==4 and set(Counter(v for e in seam for v in e).values())=={2}
assert len(np.unique(F[part]))==1499
assert set(np.unique(F[part]))&set(np.unique(F[~part]))==set(np.intersect1d(F[part].ravel(),F[~part].ravel()))
skin=source['skins'][0];names=[source['nodes'][i]['name'] for i in skin['joints']];hand=names.index('hand_chime.L');hang=names.index('chime.hang')
# Every upper body vert touched by hanging bone is on its original narrow cord
# attachment. Redistribute only this influence to its holding hand; unrelated
# body and all existing skeletal transforms/role clips remain byte exact.
J=attrs['JOINTS_0'];W=attrs['WEIGHTS_0'];assert J.shape[1]==W.shape[1]==4
newbin=bytearray();nviews=doc['bufferViews'];nacc=doc['accessors']
def writeview(cfg,b,i=None):
 while len(newbin)%4:newbin.append(0)
 v=dict(cfg,byteOffset=len(newbin),byteLength=len(b))
 if i is None:i=len(nviews);nviews.append(v)
 else:nviews[i]=v
 newbin.extend(b);return i
for i,v in enumerate(source['bufferViews']):
 if i not in {source['accessors'][k]['bufferView'] for k in [*pr['attributes'].values(),pr['indices']]}:writeview(v,view(i),i)
def ring_order(fs):
 # Existing exterior faces run along each boundary edge in the same directed
 # boundary orientation. Reverse for the new underlying cap.
 directed=[]
 for f in fs:
  for a,b in zip(f,np.roll(f,-1)):
   if tuple(sorted((a,b))) in seam:directed.append((int(b),int(a)))
 assert len(directed)==4 and len(set(x for x,y in directed))==4
 by=dict(directed);seq=[min(by)]
 for _ in range(3):seq.append(by[seq[-1]])
 assert by[seq[-1]]==seq[0] and len(set(seq))==4
 return seq
def build(mask,isbody):
 rows=np.unique(F[mask]);remap=np.full(len(P),-1,dtype=np.int64);remap[rows]=np.arange(len(rows))
 f=remap[F[mask]];assert np.all(f>=0) and np.array_equal(rows[f],F[mask])
 vals={k:a[rows].copy() for k,a in attrs.items()}
 boundary=np.isin(iv[rows],list(seamv));j,w=vals['JOINTS_0'],vals['WEIGHTS_0'];was=j.copy();old=w.copy()
 if isbody:
  a=np.zeros((len(rows),len(names)),dtype=np.float64);np.add.at(a,(np.arange(len(rows))[:,None],j),w)
  leakage=a[:,hang]>.00000001
  a[:,hand]+=a[:,hang];a[:,hang]=0
  for i in np.flatnonzero(leakage & ~boundary):
   inds=np.argsort(-a[i])[:4];j[i]=inds;w[i]=a[i,inds]/a[i,inds].sum()
  j[boundary]=[hand,0,0,0];w[boundary]=[1,0,0,0]
  print('body localized chime attachment rows corrected',((j!=was).any(axis=1)|(w!=old).any(axis=1)).sum())
 else:
  # Rigid hanging pipes, central tassel and suspension cluster; just the
  # uppermost flexible red tether bends between the hand and chime bone.
  y=vals['POSITION'][:,1];t=np.clip((.579-y)/.033,0,1);t=t*t*(3-2*t);t[boundary]=0
  j[:]=[hang,hand,0,0];w[:,0]=t;w[:,1]=1-t;w[:,2:]=0
  assert np.all(w[y<.546,0]==1)
  print('dangling rigid source rows',int((t==1).sum()),'flexible cord rows',int((t<1).sum()))
 # Existing source polygon geometry and bind-weighted upper attachment now
 # share the exact same rest coordinates and hand weight on both sides.
 seq=ring_order(faces[mask]);capids=[int(np.where(iv[rows]==v)[0][0]) for v in seq]
 cp=vals['POSITION'][capids];normal=np.cross(cp[1]-cp[0],cp[2]-cp[0])+np.cross(cp[2]-cp[0],cp[3]-cp[0]);normal/=np.linalg.norm(normal)
 start=len(rows);capf=np.array([[start,start+1,start+2],[start,start+2,start+3]],dtype=f.dtype)
 for k,v in vals.items():
  cap=v[capids].copy()
  if k=='NORMAL':cap[:]=normal
  if k=='JOINTS_0':cap[:]=[hand,0,0,0]
  if k=='WEIGHTS_0':cap[:]=[1,0,0,0]
  vals[k]=np.concatenate([v,cap])
 f=np.concatenate([f,capf]).astype(read(pr['indices']).dtype)
 prim=copy.deepcopy(pr)
 for key,srcidx in pr['attributes'].items():
  a=copy.deepcopy(source['accessors'][srcidx]);oldv=a['bufferView'];v=vals[key];a['bufferView']=writeview(source['bufferViews'][oldv],v.tobytes(),oldv if isbody else None);a['count']=len(v);a.pop('byteOffset',None)
  if 'min' in a:a['min']=v.min(axis=0).tolist()
  if 'max' in a:a['max']=v.max(axis=0).tolist()
  if isbody:nacc[srcidx]=a
  else:prim['attributes'][key]=len(nacc);nacc.append(a)
 ai=pr['indices'];a=copy.deepcopy(source['accessors'][ai]);oldv=a['bufferView'];a['bufferView']=writeview(source['bufferViews'][oldv],f.tobytes(),oldv if isbody else None);a['count']=f.size;a.pop('byteOffset',None)
 if 'min' in a:a['min']=[int(f.min())]
 if 'max' in a:a['max']=[int(f.max())]
 if isbody:nacc[ai]=a
 else:prim['indices']=len(nacc);nacc.append(a)
 return prim
doc['meshes'][0]['primitives']=[build(~part,True)]
doc['meshes'].append({'name':'GrannyRam_HangingWindChime','primitives':[build(part,False)]})
# Place alongside original body node in scene, same skeletal bind.
body_node=next(i for i,n in enumerate(doc['nodes']) if n.get('mesh')==0 and 'skin' in n)
doc['nodes'].append({'mesh':len(doc['meshes'])-1,'name':'GrannyRam_HangingWindChime','skin':doc['nodes'][body_node]['skin']})
par=next((n for n in doc['nodes'] if body_node in n.get('children',[])),None)
if par is not None:par['children'].append(len(doc['nodes'])-1)
else:
 sc=doc['scenes'][doc['scene']];assert body_node in sc['nodes'];sc['nodes'].append(len(doc['nodes'])-1)
while len(newbin)%4:newbin.append(0)
doc['buffers'][0]['byteLength']=len(newbin)
j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(newbin))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(newbin),0x004e4942)+newbin)
print('source exterior triangles',len(F),'separate hanging exterior',part.sum(),'four reconstructed cap triangles; corner count',len(seamv))
