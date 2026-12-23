#!/usr/bin/env python3
"""Restore anatomically appropriate waist belt and adjacent uniform skin ownership on Officer Brock, leaving source geometry, images and animation clips intact."""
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
assert sha(raw)=='c92cfe14956c0ddcc758b0f36ad636069a69c878'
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
P,UV,J,W=map(get,[attr['POSITION'],attr['TEXCOORD_0'],attr['JOINTS_0'],attr['WEIGHTS_0']]);F=get(p['indices']).reshape(-1,3);C=P[F].mean(1)
XYZ,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);wf=inv[F];count=len(F)
v=d['bufferViews'][d['images'][0]['bufferView']];img=np.asarray(Image.open(BytesIO(old[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB'));uv=UV[F].mean(1);xy=np.clip((uv*np.array([img.shape[1],img.shape[0]])).astype(int),0,[img.shape[1]-1,img.shape[0]-1]);color=img[xy[:,1],xy[:,0]].astype(float)/255.
R,G,B=color.T
ef={}
for i,f in enumerate(wf):
 for a,b in zip(f,np.roll(f,-1)):ef.setdefault(tuple(sorted((int(a),int(b)))),[]).append(i)
pairs=np.array([(i,j) for fs in ef.values() for i in fs for j in fs if i<j])
def comps(sel):
 a=pairs[sel[pairs[:,0]]&sel[pairs[:,1]]];_,l=connected_components(coo_matrix((np.ones(len(a)),(a[:,0],a[:,1])),shape=(len(F),len(F))),directed=False);return l
roi=(abs(C[:,1]-(.373-.15*C[:,2]))<.045)&(C[:,2]<.17)&(C[:,2]>-.4)&(abs(C[:,0])<.30)
brown=roi&(R>G*1.13)&(G>B*1.12)&(R>.15)&(R<.80);l=comps(brown);belt=l==Counter(l[brown]).most_common(1)[0][0];assert belt.sum()==295
rows=np.unique(F[belt]);seed=np.unique(wf[belt]);assert len(rows)==410
skin=d['skins'][0];assert len(skin['joints'])==24
full=np.zeros((len(P),24));np.add.at(full,(np.arange(len(P))[:,None],J),W);before=full.copy()
edges=np.array(list(ef),int);length=np.linalg.norm(XYZ[edges[:,0]]-XYZ[edges[:,1]],axis=1)
dist=dijkstra(coo_matrix((length,(edges[:,0],edges[:,1])),shape=(len(XYZ),len(XYZ))).tocsr(),directed=False,indices=seed,min_only=True)
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
radius,hip,amount=map(float,sys.argv[3:]) if len(sys.argv)>3 else (.24,.30,.45)
x,y,z=P.T
t=(1-smooth(0,radius,dist[inv]))*(1-smooth(.14,.20,z))*(1-smooth(.282,.34,abs(x)))
t=np.maximum(t,np.isin(inv,seed).astype(float));t*=amount
# Belt itself follows true waist. Nearby cloth receives smooth transition,
# without moving the original cuffs, face, paw tips or distal leg art.
target=before.copy();limbs=[5,6,7,8,17,18,21,22];target[:,3]+=target[:,limbs].sum(1);target[:,limbs]=0
# Conservatively blend existing shares; every duplicate welded row uses
# identical source coordinate and target to prevent split seams.
full=before*(1-t[:,None])+target*t[:,None]
assert np.max(abs(full.sum(1)-before.sum(1)))<1e-7
changed=np.any(abs(full-before)>1e-7,axis=1)
print('belt rows',len(rows),'changed',changed.sum(),'bounds',P[changed].min(0),P[changed].max(0),'max influence',np.max((full>1e-8).sum(1)))
js=np.argsort(-full[changed],axis=1,kind='stable')[:,:8];ws=np.take_along_axis(full[changed],js,axis=1);assert np.max((full[changed]>1e-8).sum(1))<=8
JJ=np.zeros((len(P),8),J.dtype);WW=np.zeros((len(P),8),W.dtype);JJ[:,:4]=J;WW[:,:4]=W;JJ[changed]=js;WW[changed]=ws
for i in range(2):
 attr['JOINTS_'+str(i)]=clone(attr['JOINTS_0'],JJ[:,i*4:i*4+4].copy());attr['WEIGHTS_'+str(i)]=clone(attr['WEIGHTS_0'],WW[:,i*4:i*4+4].copy())
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('sha',sha(result))
