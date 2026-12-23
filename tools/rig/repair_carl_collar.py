#!/usr/bin/env python3
"""Reassign anatomically inappropriate foreleg authority around Carl’s genuine neck collar, preserving all existing geometry and accessory tracks."""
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
assert sha(raw)=='a49068f5099755dcf841d948603b7fee459d15bb'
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
lo,hi,yl,yh,factor=map(float,sys.argv[3:]) if len(sys.argv)>3 else (.05,.25,.23,.42,1.)
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
skin=d['skins'][0];assert len(skin['joints'])==26
ib=get(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
# Reparent the two leg-dependent fitted bell swing pivots to the actual neck.
# Both have unchanged source +X sway and same original pivot origins. Preserve
# role labels/keys, all original skin geometry and other control transforms.
for i,parent in [(23,3),(24,3)]:
 oldp=5 if i==23 else 7;node=skin['joints'][i];d['nodes'][skin['joints'][oldp]]['children'].remove(node);d['nodes'][skin['joints'][parent]].setdefault('children',[]).append(node)
 pivot=np.linalg.inv(ib[i])[:3,3];pg=np.linalg.inv(ib[parent]);d['nodes'][node]['translation']=(ib[parent]@np.r_[pivot,1])[:3].tolist()
 new=pg.copy();new[:3,3]=pivot;ib[i]=np.linalg.inv(new)
# Clapper inherits the newly neck-owned right-control pivot, same +X axis.
i=25;node=skin['joints'][i];pivot=np.linalg.inv(ib[i])[:3,3];pg=np.linalg.inv(ib[24]);d['nodes'][node]['translation']=(ib[24]@np.r_[pivot,1])[:3].tolist();new=pg.copy();new[:3,3]=pivot;ib[i]=np.linalg.inv(new)
skin['inverseBindMatrices']=clone(skin['inverseBindMatrices'],ib.transpose(0,2,1).reshape(-1,16).astype('<f4'))
oldparts=[];newparts=[]
for m in d['meshes']:
 if m['name'] not in ['Meshy_AI_Carl_the_Champion_Cow_20261215_texture','CarlCollarBell','CarlBellClapper']:continue
 p=m['primitives'][0];a=p['attributes'];P=get(a['POSITION'])
 js=np.concatenate([get(a[k]) for k in ['JOINTS_0','JOINTS_1'] if k in a],axis=1);ws=np.concatenate([get(a[k]) for k in ['WEIGHTS_0','WEIGHTS_1'] if k in a],axis=1)
 full=np.zeros((len(P),26));np.add.at(full,(np.arange(len(P))[:,None],js),ws);before=full.copy()
 # Broad smooth field follows the actual sloping collar/front neck. Below shoulder,
 # behind collar and all leg distal joints remain unchanged. Full neck authority
 # at the actual rope anchor; bell and clapper remain coupled exactly to that.
 x,y,z=P.T
 t=smooth(lo,hi,z+.55*(y-.55))*smooth(yl,yh,y)*(1-smooth(.35,.46,z))*(1-smooth(.72,.79,y))*factor
 if m['name']!='Meshy_AI_Carl_the_Champion_Cow_20261215_texture':t=np.ones(len(P))*factor
 leg=[5,6,7,8]
 move=full[:,leg]*t[:,None];full[:,leg]-=move;full[:,3]+=move.sum(1)
 changed=np.any(np.abs(before-full)>1e-7,axis=1)
 if m['name']=='Meshy_AI_Carl_the_Champion_Cow_20261215_texture':
  # preserve original jaw/head regions completely. Existing grip contacts are in this field.
  assert np.all(t[(z>.47)|(y>.79)]==0)
 print(m['name'],'changed',changed.sum(),'max leg before/after',before[:,leg].sum(1).max(),full[:,leg].sum(1).max(),'max influence',np.max((full>1e-8).sum(1)),'new rows beyond4',(np.sum(full>1e-8,axis=1)>4).sum())
 # Retain unchanged indexed row weights order exactly; affected rows sorted, using original 4 when possible, otherwise eight.
 width=8 if ws.shape[1]==8 or np.max((full>1e-8).sum(1))>4 else 4
 newj=np.zeros((len(P),width),dtype=js.dtype);neww=np.zeros((len(P),width),dtype=ws.dtype);newj[:,:js.shape[1]]=js;neww[:,:ws.shape[1]]=ws
 q=np.argsort(-full[changed],axis=1,kind='stable')[:,:width];w=np.take_along_axis(full[changed],q,axis=1)
 newj[changed]=q;neww[changed]=w
 for i in range(width//4):
  a['JOINTS_'+str(i)]=clone(a['JOINTS_0'],newj[:,i*4:i*4+4].copy())
  a['WEIGHTS_'+str(i)]=clone(a['WEIGHTS_0'],neww[:,i*4:i*4+4].copy())
 oldparts.append((P,before));newparts.append((P,full))
# All coincident skin contacts must remain exact between actual body bell or clapper.
def shared(a,b):
 x={tuple(q):i for i,q in enumerate(a[0])};return [(x[tuple(q)],j) for j,q in enumerate(b[0]) if tuple(q) in x]
for ia,ib_ in [(0,1),(1,2)]:
 a,b=newparts[ia],newparts[ib_];pairs=shared(a,b);err=max(np.max(abs(a[1][i]-b[1][j])) for i,j in pairs)
 print('attachment',ia,ib_,len(pairs),err)
 assert err<3e-6
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('sha',sha(result))
