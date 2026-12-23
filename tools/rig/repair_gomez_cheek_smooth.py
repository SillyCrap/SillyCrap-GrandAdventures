#!/usr/bin/env python3
"""Repair authentic Gomez right cheek and whisker region arm-weight leakage, leaving source geometry, images and animation clips intact."""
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
assert sha(raw)=='232af9fda24c106665932da6a866d77d0f1e6ff1'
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
P,UV=map(get,[attr["POSITION"],attr["TEXCOORD_0"]]);J=np.c_[get(attr["JOINTS_0"]),get(attr["JOINTS_1"])];W=np.c_[get(attr["WEIGHTS_0"]),get(attr["WEIGHTS_1"])];F=get(p["indices"]).reshape(-1,3)
XYZ,inv=np.unique(np.round(P,6),axis=0,return_inverse=True)
skin=d["skins"][0];assert len(skin["joints"])==27
full=np.zeros((len(P),27));np.add.at(full,(np.arange(len(P))[:,None],J),W);before=full.copy()
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
from scipy.optimize import lsq_linear
from scipy.sparse import coo_matrix,vstack
# Solve absolute arm-to-head transfer on welded source points. Fit a smooth
# gradient for both head and arm authority, with bounded anatomical target.
M=np.zeros((len(XYZ),27));np.add.at(M,inv,before);M/=np.bincount(inv)[:,None]
x,y,z=XYZ.T;limbs=[7,8,21,22];arm=M[:,limbs].sum(1);head=M[:,[4,16,17,18]].sum(1)
strength,lam,width=map(float,sys.argv[3:]) if len(sys.argv)>3 else (.65,.5,.07)
# True cheek above collar; wider taper allows natural head/neck gradient while
# keeping distal paw, shoulder and entirely separate coat hem outside.
offset=.065*(1-smooth(.015,.18,z));t=smooth(.07,.17,x)*smooth(.59+offset,.69+offset,y)
bound=arm*t;active=bound>1.e-6;ids=np.flatnonzero(active);ix=np.full(len(XYZ),-1);ix[ids]=np.arange(len(ids))
E=np.unique(np.sort(np.concatenate([inv[F][:,[0,1]],inv[F][:,[1,2]],inv[F][:,[2,0]]]),axis=1),axis=0)
E=E[(E[:,0]!=E[:,1])&(active[E[:,0]]|active[E[:,1]])];L=np.linalg.norm(XYZ[E[:,1]]-XYZ[E[:,0]],axis=1);E=E[L>1.e-6];L=L[L>1.e-6]
# Target cheek ownership is regularized over true surface edge lengths and existing
# combined hierarchy influence. Retain jaw, all other original weight groups.
a,b=E.T;R=[];C=[];V=[];rhs=[]
def edges(old,coefficient,weight):
 for k,(i,j) in enumerate(E):
  r=len(rhs);w=float(weight[k]);rhs.append(-(old[i]-old[j])*w)
  if active[i]:R.append(r);C.append(ix[i]);V.append(coefficient[i]*w)
  if active[j]:R.append(r);C.append(ix[j]);V.append(-coefficient[j]*w)
w=np.minimum(width/np.maximum(L,.004),12.)
edges(head,np.ones(len(XYZ)),w);edges(arm,-np.ones(len(XYZ)),w*.65)
# Forearm-dominant whisker/cheek tips should not inherit arm motion.
fr=np.divide(M[:,[8,21,22]].sum(1),arm,out=np.zeros_like(arm),where=arm>1.e-8)
edges(M[:,[8,21,22]].sum(1),-fr,w*.5)
for i in ids:
 r=len(rhs);R.append(r);C.append(ix[i]);V.append(lam);rhs.append(lam*bound[i]*strength)
A=coo_matrix((V,(R,C)),shape=(len(rhs),len(ids))).tocsr()
sol=lsq_linear(A,np.array(rhs),bounds=(np.zeros(len(ids)),bound[ids]),tol=1.e-7,lsmr_tol="auto",max_iter=100)
t=np.zeros(len(XYZ));t[ids]=sol.x
r=np.divide(t,arm,out=np.zeros_like(t),where=arm>1e-8)[inv]
target=before.copy();transfer=target[:,limbs].sum(1)*r;target[:,4]+=transfer;target[:,limbs]*=(1-r[:,None]);full=target
print("actual transfer max",t.max(),"mean",t[active].mean(),"active welded",len(ids),"solution",sol.cost)
assert np.max(abs(full.sum(1)-before.sum(1)))<1e-7
changed=np.any(abs(full-before)>1e-7,axis=1)
print("changed",changed.sum(),"bounds",P[changed].min(0),P[changed].max(0),"max influence",np.max((full>1e-8).sum(1)))
js=np.argsort(-full[changed],axis=1,kind="stable")[:,:8];ws=np.take_along_axis(full[changed],js,axis=1);assert np.max((full[changed]>1e-8).sum(1))<=8
JJ=J.copy();WW=W.copy();JJ[changed]=js;WW[changed]=ws
for i in range(2):
 attr["JOINTS_"+str(i)]=clone(attr["JOINTS_"+str(i)],JJ[:,i*4:i*4+4].copy());attr["WEIGHTS_"+str(i)]=clone(attr["WEIGHTS_"+str(i)],WW[:,i*4:i*4+4].copy())
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('sha',sha(result))
