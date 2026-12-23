#!/usr/bin/env python3
"""Restore the actual adult rat curled tail tip to its articulated tail hierarchy, leaving source geometry, images and animation clips intact."""
import sys,struct,json,hashlib,copy
from io import BytesIO
from pathlib import Path
from collections import Counter
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components,maximum_flow,breadth_first_order,dijkstra
from scipy.spatial.transform import Rotation
source,out=map(Path,sys.argv[1:3]);raw=source.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='f64609be6c00c79501c5e2b3070ad57c8b6857dd'
n,typ=struct.unpack_from('<II',raw,12);assert typ==0x4e4f534a
d=json.loads(raw[20:20+n]);data=bytearray(raw[n+28:]);assert len(data)==struct.unpack_from('<I',raw,n+20)[0];old=bytes(data)
p=d['meshes'][0]['primitives'][0];attr=p['attributes']
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]
 assert 'sparse' not in a
 return np.ndarray((a['count'],k),dtype=dt,buffer=old,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*np.dtype(dt).itemsize),np.dtype(dt).itemsize))
def append(a,arr,target=None):
 a=copy.deepcopy(a)
 while len(data)%4:data.append(0)
 start=len(data);buf=arr.tobytes();data.extend(buf)
 a.pop('byteOffset',None);a['bufferView']=len(d['bufferViews']);a['count']=len(arr)
 for k,f in [('min',np.min),('max',np.max)]:
  if k in a:a[k]=f(arr,axis=0).tolist()
 v={'buffer':0,'byteOffset':start,'byteLength':len(buf)}
 if target is not None:v['target']=target
 d['bufferViews'].append(v);i=len(d['accessors']);d['accessors'].append(a);return i
def clone(i,arr):return append(d['accessors'][i],arr,d['bufferViews'][d['accessors'][i]['bufferView']].get('target'))
P,UV=map(get,[attr["POSITION"],attr["TEXCOORD_0"]]);J=get(attr["JOINTS_0"]);W=get(attr["WEIGHTS_0"]);F=get(p["indices"]).reshape(-1,3)
XYZ,inv=np.unique(np.round(P,6),axis=0,return_inverse=True)
skin=d["skins"][0];assert len(skin["joints"])==27
full=np.zeros((len(P),27));np.add.at(full,(np.arange(len(P))[:,None],J),W);before=full.copy()
M=np.zeros((len(XYZ),27));np.add.at(M,inv,before);M/=np.bincount(inv)[:,None]
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
low,high,amount=map(float,sys.argv[3:]) if len(sys.argv)>3 else (.17,.25,1.)
x,y,z=XYZ.T;tail=M[:,[15,23,24]].sum(1);only_tail=(M[:,[0,15,23,24]].sum(1)>.995)&(tail>.1)&(y<.09)
t=smooth(low,high,-x)*only_tail*amount
# Fully distal curled tail should never stay weighted to the actor root/pelvis
# while its anatomical tail tip bends. Keep middle-chain flex transition.
target=before.copy();target[:,24]+=target[:,0]+target[:,15];target[:,0]=0;target[:,15]=0
full=before*(1-t[inv,None])+target*t[inv,None]
assert np.max(abs(full.sum(1)-before.sum(1)))<1e-7
changed=np.any(abs(full-before)>1e-7,axis=1)
print("changed",changed.sum(),"welded",len(np.unique(inv[changed])),"bounds",P[changed].min(0),P[changed].max(0),"max influence",np.max((full>1e-8).sum(1)))
js=np.argsort(-full[changed],axis=1,kind="stable")[:,:4];ws=np.take_along_axis(full[changed],js,axis=1);assert np.max((full[changed]>1e-8).sum(1))<=4
JJ=J.copy();WW=W.copy();JJ[changed]=js;WW[changed]=ws
attr["JOINTS_0"]=clone(attr["JOINTS_0"],JJ.copy());attr["WEIGHTS_0"]=clone(attr["WEIGHTS_0"],WW.copy())
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('sha',sha(result))
