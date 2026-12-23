#!/usr/bin/env python3
"""Separate authored brass bell body and clapper at its narrow hanger contact.
Never cut organic fur or horn: original bronze ring remains joined to horn.
Source triangles, positions, normals, UV, weights, original binds, materials,
animations, all other nodes and all original binary bytes retained exactly.
The paired contact seam remains co-located under current bell bone animation.
The two pieces are NOT independent-removable closed volumes.
"""
import struct,json,sys,copy,hashlib
from pathlib import Path
import numpy as np

source,out=map(Path,sys.argv[1:3])
raw=source.read_bytes()
expected='9209f1b2a0953eb9b42a0da4e3b9191aada974bc'
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()==expected
size,typ=struct.unpack_from('<II',raw,12);assert typ==0x4e4f534a
doc=json.loads(raw[20:20+size]);blen,btype=struct.unpack_from('<II',raw,20+size);assert btype==0x4e4942
bin_=bytearray(raw[28+size:]);assert len(bin_)==blen
oldbin=bytes(bin_)
def get(i):
 a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']]
 dt={5126:'<f4',5123:'<u2',5121:'u1'}[a['componentType']]
 width={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 assert 'byteStride' not in v and 'sparse' not in a and 'normalized' not in a
 return np.frombuffer(oldbin,dtype=dt,count=a['count']*width,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,width)
def append(i,data):
 a=copy.deepcopy(doc['accessors'][i]); prior=doc['bufferViews'][a['bufferView']]
 while len(bin_)%4:bin_.append(0)
 offset=len(bin_);payload=data.tobytes();bin_.extend(payload)
 a['bufferView']=len(doc['bufferViews']); a['count']=len(data);a.pop('byteOffset',None)
 if 'min' in a:a['min']=data.min(axis=0).tolist()
 if 'max' in a:a['max']=data.max(axis=0).tolist()
 doc['bufferViews'].append({'buffer':0,'byteOffset':offset,'byteLength':len(payload),'target':prior['target']})
 result=len(doc['accessors']);doc['accessors'].append(a);return result
pr=doc['meshes'][0]['primitives'][0];a=pr['attributes'];P=get(a['POSITION']);J=get(a['JOINTS_0']);W=get(a['WEIGHTS_0']);faces=get(pr['indices']).reshape(-1,3)
names=[doc['nodes'][i]['name'] for i in doc['skins'][0]['joints']]
bell=names.index('bell');BW=(W*(J==bell)).sum(axis=1)
# The y=.54 plane crosses the narrow gold bell hanger under the ring;
# select original whole triangles by centroid in that specific bell-weight region.
select=(BW[faces].mean(axis=1)>.5)&(P[faces].mean(axis=1)[:,1]<.54)
assert select.sum()==225 and np.all(BW[np.unique(faces[select])]==1)
V,inv=np.unique(np.round(P,6),axis=0,return_inverse=True)
shared=np.intersect1d(np.unique(inv[faces[select]]),np.unique(inv[faces[~select]]))
assert len(shared)==9 and np.all(BW[np.isin(inv,shared)]==1)
orig_pr=copy.deepcopy(pr)
def split(mask):
 f=faces[mask];rows,remap=np.unique(f,return_inverse=True)
 ix=remap.reshape(-1,1).astype(faces.dtype)
 assert np.array_equal(rows[ix.reshape(-1,3)],f)
 new=copy.deepcopy(orig_pr)
 new['attributes']={k:append(i,get(i)[rows]) for k,i in a.items()}
 new['indices']=append(pr['indices'],ix)
 # exact vertex/normal/UV/joints/weights preservation by selecting original rows
 return new
body=split(~select);part=split(select)
doc['meshes'][0]['primitives']=[body]
mi=len(doc['meshes']);doc['meshes'].append({'name':'StifflesBrassBell','primitives':[part]})
ni=len(doc['nodes']);doc['nodes'].append({'mesh':mi,'name':'StifflesBrassBell','skin':0})
doc['nodes'][34]['children'].append(ni)
while len(bin_)%4:bin_.append(0)
assert bin_[:len(oldbin)]==oldbin
doc['buffers'][0]['byteLength']=len(bin_)
js=json.dumps(doc,separators=(',',':')).encode();js+=b' '*((-len(js))%4)
payload=struct.pack('<III',0x46546c67,2,12+8+len(js)+8+len(bin_))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(bin_),0x4e4942)+bin_
out.write_bytes(payload)
print('Stiffles bell body/clapper:',select.sum(),'faces,','body:',(~select).sum(),'faces, seam:',len(shared),'welded contacts, rigid bell binding. Source geometry/animations identical. Result',hashlib.sha1(b'blob %d\0'%len(payload)+payload).hexdigest())
