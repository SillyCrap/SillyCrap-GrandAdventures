#!/usr/bin/env python3
"""Refine the authentic Super Slug right upper arm using source topology.

Input: exact earlier wrist/waist-repaired native source at 9093edbd (blob
f5cbeea3b9b6e3f36bd70dd20a0b39b2336540cc).
Output: same geometry, texture, binds, and untouched original weights outside
the shoulder/cape mask; local geodesic weight diffusion with eight influences.
Requires numpy/scipy. Never run on an unrigged source or a different revision.
Usage: python refine_super_slug_shoulder.py prior.glb candidate.glb
"""
import argparse
import struct
import json
from pathlib import Path
import hashlib
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.sparse import coo_matrix, diags

def read_glb(p):
 b=Path(p).read_bytes();magic,ver,total=struct.unpack_from('<4sII',b,0)
 assert magic==b'glTF' and ver==2
 n,t=struct.unpack_from('<II',b,12); d=json.loads(b[20:20+n]); ln,typ=struct.unpack_from('<II',b,20+n); binary=bytearray(b[28+n:28+n+ln]);return d,binary

def save_glb(path,d,b):
 d['buffers'][0]['byteLength']=len(b)
 js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);b+=b'\x00'*((-len(b))%4)
 content=struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(b),0x004e4942)+b
 Path(path).write_bytes(struct.pack('<4sII',b'glTF',2,len(content)+12)+content)

def read_accessor(d,b,i):
 a=d['accessors'][i];view=d['bufferViews'][a['bufferView']]
 types={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}
 n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 typ=np.dtype(types[a['componentType']]);off=view.get('byteOffset',0)+a.get('byteOffset',0)
 return np.ndarray((a['count'],n),dtype=typ,buffer=b,offset=off,strides=(view.get('byteStride',n*typ.itemsize),typ.itemsize)).copy()

def add_accessor(d,b,array,component,typ,target=None):
 raw=array.tobytes(order='C');b.extend(b'\0'*((-len(b))%4));off=len(b);b.extend(raw)
 v={'buffer':0,'byteOffset':off,'byteLength':len(raw)}
 if target is not None:v['target']=target
 d['bufferViews'].append(v)
 a={'bufferView':len(d['bufferViews'])-1,'componentType':component,'count':len(array),'type':typ}
 d['accessors'].append(a);return len(d['accessors'])-1

def ss(lo,hi,v):
 t=np.clip((v-lo)/(hi-lo),0,1);return t*t*(3-2*t)


parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('src')
parser.add_argument('dst')
args=parser.parse_args()
src,dst=args.src,args.dst
raw=Path(src).read_bytes()
assert hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()=='f5cbeea3b9b6e3f36bd70dd20a0b39b2336540cc', 'expected exact wrist-repaired source blob'

d,b=read_glb(src);p=d['meshes'][0]['primitives'][0];a=p['attributes']
P=read_accessor(d,b,a['POSITION']);F=read_accessor(d,b,p['indices']).reshape(-1,3);J=read_accessor(d,b,a['JOINTS_0']);w=read_accessor(d,b,a['WEIGHTS_0'])
names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];ids={s:i for i,s in enumerate(names)};W=np.zeros((len(P),len(names)),np.float32);np.put_along_axis(W,J,w,axis=1)
B=d['skins'][0];inv_bind=read_accessor(d,b,B['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);nodes=B['joints'];parents={i:p for p,nd in enumerate(d['nodes']) for i in nd.get('children',[])}
def mats(rot):
 M=[]
 for i,node in enumerate(nodes):
  name=names[i];mat=np.eye(4);mat[:3,3]=d['nodes'][node]['translation']
  if name in rot:mat[:3,:3]=Rotation.from_rotvec(rot[name]).as_matrix()
  pa=parents.get(node,-1);M.append(M[nodes.index(pa)]@mat if pa in nodes else mat)
 return np.array(M)@inv_bind
def deform(W,rot):
 return np.einsum('nki,nk->ni',np.einsum('kij,nj->nki',mats(rot),np.c_[P,np.ones(len(P))])[:,:,:3],W)
E=np.unique(np.sort(np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),axis=1),axis=0);i,k=E.T;L=np.linalg.norm(P[i]-P[k],axis=1);ok=L>.0002;x,y,z=P.T
region=(x>-.045)&(y>.23)&(y<.64)&(z>.02);m=ok&(region[i]|region[k])
rot={'shoulder.R':[0,0,.09],'forearm.R':[0,0,-.70],'hand.R':[.05,0,0]}
def metrics(W):
 de=deform(W,rot);ratio=np.linalg.norm(de[i]-de[k],axis=1)/np.maximum(L,1e-9);v=ratio[m]
 return np.array([v.max(),np.quantile(v,.99),sum(v>1.6),sum(v>2),np.quantile(v,.01)])

Q,inv=np.unique(np.round(P,6),axis=0,return_inverse=True)
QE=np.unique(np.sort(inv[E],axis=1),axis=0);qi,qj=QE.T;D=np.linalg.norm(Q[qi]-Q[qj],axis=1);okq=(D>.000001);qi,qj,D=qi[okq],qj[okq],D[okq]
G=coo_matrix((np.r_[1/D,1/D],(np.r_[qi,qj],np.r_[qj,qi])),shape=(len(Q),len(Q))).tocsr()
G=diags(1/np.maximum(1e-6,np.asarray(G.sum(axis=1)).ravel()))@G
# arm only, outside hand partition, plus cloth overhang that leaked forearm influences (not touching wrist).
mask=ss(.035,.075,x)*ss(.400,.429,y)*(1-ss(.565,.63,y))*ss(.045,.09,z)
cloth=ss(.275,.33,x)*ss(.285,.32,y)*(1-ss(.38,.42,y))*ss(.025,.05,z)*(1-ss(.085,.13,z))
mask=np.maximum(mask,cloth)
count=np.bincount(inv);qmask=np.zeros(len(Q));np.maximum.at(qmask,inv,mask)
S=np.zeros((len(Q),len(names)),dtype=np.float64);np.add.at(S,inv,W);S/=count[:,None]
A=W.copy()
print('before',metrics(W))
for it in range(15):
 S=(S+(G@S)*qmask[:,None]*.85)/(1+qmask[:,None]*.85)
 if it in (0,2,5,9,14,24,34):
  vals=S[inv[mask>0]]
  ix=np.argsort(vals,axis=1)[:,-8:];v=np.take_along_axis(vals,ix,axis=1);v/=v.sum(1,keepdims=True)
  vals[:]=0;np.put_along_axis(vals,ix,v,axis=1);A[mask>0]=vals
  print('smooth8',it+1,metrics(A))
assert metrics(A)[0]<1.6 and metrics(A)[2]==0

# Preserve the existing primary joint/weight rows everywhere outside the local mask.
changed=mask>0
ix=np.argsort(A[changed],axis=1)[:,-8:][:,::-1]
v=np.take_along_axis(A[changed],ix,axis=1); v/=v.sum(1,keepdims=True)
J1=np.zeros_like(J);W1=np.zeros_like(w)
J[changed]=ix[:,:4];w[changed]=v[:,:4];J1[changed]=ix[:,4:];W1[changed]=v[:,4:]
assert np.max(abs(w.sum(1)+W1.sum(1)-1))<1e-5
for key,arr in [('JOINTS_0',J),('WEIGHTS_0',w)]:
 ac=d['accessors'][a[key]];view=d['bufferViews'][ac['bufferView']];off=view.get('byteOffset',0)+ac.get('byteOffset',0);assert view.get('byteStride',arr.dtype.itemsize*4)==arr.dtype.itemsize*4
 b[off:off+arr.nbytes]=arr.tobytes()
a['JOINTS_1']=add_accessor(d,b,J1,5121,'VEC4',34962)
a['WEIGHTS_1']=add_accessor(d,b,W1,5126,'VEC4',34962)
save_glb(dst,d,b)
print('changed',changed.sum(),'of',len(P),'max normalization error',np.max(abs(w.sum(1)+W1.sum(1)-1)))
