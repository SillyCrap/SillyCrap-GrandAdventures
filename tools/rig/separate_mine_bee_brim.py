#!/usr/bin/env python3
"""Lossless component extraction: actual woven Mine Bee brim, independently named
skinned node, retaining source material, bind matrices, all vertex attributes
and triangle winding. No reconstruction, mirroring or reweighting needed.
Usage: python3 separate_mine_bee_brim.py BASELINE.glb CANDIDATE.glb
"""
import sys, json, struct, hashlib, copy
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
src,out=map(Path,sys.argv[1:3])
raw=src.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="3b523be40e0b00aa5da8da9ef4a2749cb987051d"
n=struct.unpack_from("<I",raw,12)[0]; doc=json.loads(raw[20:20+n]); data=raw[28+n:]
source=copy.deepcopy(doc); pr=source['meshes'][0]['primitives'][0]
def view(i):
 v=source['bufferViews'][i]; a=v.get('byteOffset',0); return data[a:a+v['byteLength']]
def read(i):
 a=source['accessors'][i]; v=source['bufferViews'][a['bufferView']]; dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']]); k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 assert 'byteStride' not in v and 'sparse' not in a
 return np.frombuffer(view(a['bufferView']),dtype=dt,count=a['count']*k,offset=a.get('byteOffset',0)).reshape(-1,k)
P=read(pr['attributes']['POSITION']); F=read(pr['indices']).reshape(-1,3)
q,iv=np.unique(np.round(P,6),axis=0,return_inverse=True)
e=iv[F[:,[0,1,1,2,2,0]]].reshape(-1,2)
count,c=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(q),len(q))),directed=False)
seed=np.argmin(np.linalg.norm(P-np.array([.19342136,.7954145,-.04224172]),axis=1))
mask=c[iv]==c[iv[seed]]; hatfaces=mask[F[:,0]]
assert np.all(mask[F]==hatfaces[:,None]) and mask.sum()==418 and hatfaces.sum()==222
assert (np.unique(iv[mask]).size)==113
skin=source['skins'][0];names=[source['nodes'][i]['name'] for i in skin['joints']]
J,W=[read(pr['attributes'][key]) for key in ('JOINTS_0','WEIGHTS_0')]
assert np.allclose((W[mask]*(J[mask]==names.index('Head'))).sum(1),1)
newbin=bytearray(); newviews=doc['bufferViews'];newaccess=doc['accessors']
def writeview(cfg,bytes_,i=None):
 while len(newbin)%4:newbin.append(0)
 v=dict(cfg,byteOffset=len(newbin),byteLength=len(bytes_))
 if i is None:i=len(newviews);newviews.append(v)
 else:newviews[i]=v
 newbin.extend(bytes_)
 return i
# Existing body and unrelated asset views retain their original indices, preserve
# three exact texture payloads and the original inverse bind byte array.
for i,v in enumerate(source['bufferViews']):
 if i not in {source['accessors'][k]['bufferView'] for k in [*pr['attributes'].values(),pr['indices']]}:writeview(v,view(i),i)
def build_part(vertex_mask,face_mask,body):
 rows=np.flatnonzero(vertex_mask);remap=np.full(len(P),-1,dtype=np.int64);remap[rows]=np.arange(len(rows))
 meshprim=copy.deepcopy(pr)
 for key,srcindex in pr['attributes'].items():
  a=copy.deepcopy(source['accessors'][srcindex]); oldv=a['bufferView'];vals=read(srcindex)[rows]
  a['bufferView']=writeview(source['bufferViews'][oldv],vals.tobytes(),oldv if body else None);a['count']=len(rows);a.pop('byteOffset',None)
  if 'min' in a:a['min']=vals.min(axis=0).tolist()
  if 'max' in a:a['max']=vals.max(axis=0).tolist()
  if body:newaccess[srcindex]=a
  else:meshprim['attributes'][key]=len(newaccess);newaccess.append(a)
 ai=pr['indices'];a=copy.deepcopy(source['accessors'][ai]);oldv=a['bufferView']
 f=remap[F[face_mask]]; assert np.all(f>=0); assert np.array_equal(rows[f],F[face_mask]); f=f.astype(read(ai).dtype)
 a['bufferView']=writeview(source['bufferViews'][oldv],f.tobytes(),oldv if body else None);a['count']=f.size;a.pop('byteOffset',None)
 if 'min' in a:a['min']=[int(f.min())]
 if 'max' in a:a['max']=[int(f.max())]
 if body:newaccess[ai]=a
 else:meshprim['indices']=len(newaccess);newaccess.append(a)
 return meshprim
doc['meshes'][0]['primitives']=[build_part(~mask,~hatfaces,True)]
doc['meshes'].append({'name':'MineBee_WovenHatBrim','primitives':[build_part(mask,hatfaces,False)]})
doc['nodes'].append({'mesh':1,'name':'MineBee_WovenHatBrim','skin':0})
doc['scenes'][doc['scene']]['nodes'].append(len(doc['nodes'])-1)
while len(newbin)%4:newbin.append(0)
doc['buffers'][0]['byteLength']=len(newbin)
j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(newbin))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(newbin),0x004e4942)+newbin)
print('separated brim',mask.sum(),hatfaces.sum(),'remaining body',(~mask).sum(),(~hatfaces).sum())
print('All original source vertices, triangles, winding, skin weights/materials/images retained exactly.')
