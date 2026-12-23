#!/usr/bin/env python3
"""Refine the authentic Super Slug left waist cape leakage using source topology.

Input: exact shoulder-repaired native source at 3c2efcfd (blob
d7af6f5217af07807a6f83270528eb122a099139).
Output: same geometry, texture, binds, and untouched original weights outside
the left waist/cape mask; local geodesic weight diffusion with eight influences.
Requires numpy/scipy. Never run on an unrigged source or a different revision.
Usage: python refine_super_slug_waist.py prior.glb candidate.glb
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
assert hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()=='d7af6f5217af07807a6f83270528eb122a099139', 'expected exact shoulder-repaired source blob'

d,b=read_glb(src);p=d['meshes'][0]['primitives'][0];a=p['attributes']
P=read_accessor(d,b,a['POSITION']);F=read_accessor(d,b,p['indices']).reshape(-1,3);J=read_accessor(d,b,a['JOINTS_0']);w=read_accessor(d,b,a['WEIGHTS_0'])
names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];ids={s:i for i,s in enumerate(names)};W=np.zeros((len(P),len(names)),np.float32);J1=read_accessor(d,b,a["JOINTS_1"]);W1=read_accessor(d,b,a["WEIGHTS_1"]);np.add.at(W,(np.repeat(np.arange(len(P)),4),J.flatten()),w.flatten());np.add.at(W,(np.repeat(np.arange(len(P)),4),J1.flatten()),W1.flatten())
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

def pose(age,speed=1,flex=0,flying=True,sip=0):
 from math import sin,pi
 cycle=age*7.2;stride=speed
 r={'spine':[.012*sin(age*3)-.018*flex,0,0],'chest':[.015*sin(age*3)-.025*flex,0,0],'neck':[.04*sip,0,0],'head':[0,-.065*sip+.022*sin(age*1.4),0],'jaw':[.09*sip+.014*sin(age*3.5),0,0],'shoulder.L':[0,0,.15*flex],'upperarm.L':[0,0,.12*sip+.032*sin(cycle)*stride],'forearm.L':[0,0,-.87*sip+.25*flex],'hand.L':[0,0,-.13*sip],'shoulder.R':[0,0,.09*flex-.04*flying],'forearm.R':[0,0,-.70*flex+.015*sin(cycle)*stride],'hand.R':[.05*flex,0,0]}
 for j,s in enumerate(['.L','.R']):
  side=1 if j==0 else -1;swing=sin(cycle+pi*j)*stride*(.24 if flying else 1.)
  for n,axis,v in [('thigh',0,.15*swing+.12*flying),('shin',0,-.17*max(0,swing)-.19*flying),('foot',0,.09*swing),('toe',0,-.045*max(0,swing)),('stalk',2,.035*sin(age*1.9+side)),('stalkMid',0,.025*sin(age*2.6+side)),('eye',1,.032*sin(age*1.5+side)),('cape',0,.035*sin(age*2.6+side)+.07*flying),('capeHem',0,.07*sin(age*3.8+side)+.12*flying)]:
   rr=[0.,0.,0.];rr[axis]=v;r[n+s]=rr
 for n,ax,v in [('tailBase',1,.065*sin(age*3)*(.4+stride)),('tailMid',1,.09*sin(age*3-.8)*(.3+stride)),('tailTip',1,.13*sin(age*3-1.4)*(.3+stride)),('shell',0,.012*sin(age*2.2))]:
  rr=[0.,0.,0.];rr[ax]=v;r[n]=rr
 return r
cids=[ids[n] for n in ['cape.L','capeHem.L','cape.R','capeHem.R']]
mask=ss(.05,.095,z)*(1-ss(-.075,-.045,x))*ss(.255,.33,y)*(1-ss(.50,.54,y))
# full belt if front left, gold pixels already known. reduce cape influence, preserve other bone distribution.
A=W.copy();cap=W[:,cids].sum(1);A[:,cids]*=(1-mask[:,None])
left=1-ss(.28,.48,y);A[:,ids['pelvis']]+=cap*mask*left;A[:,ids['spine']]+=cap*mask*(1-left)
# add diffusion on original cape contact transition to counter abrupt texture color noise; geodesic, patch only.
Q,inv=np.unique(np.round(P,6),axis=0,return_inverse=True)
QE=np.unique(np.sort(inv[E],axis=1),axis=0);qi,qj=QE.T;D=np.linalg.norm(Q[qi]-Q[qj],axis=1);okq=D>.000001;qi,qj,D=qi[okq],qj[okq],D[okq]
G=coo_matrix((np.r_[1/D,1/D],(np.r_[qi,qj],np.r_[qj,qi])),shape=(len(Q),len(Q))).tocsr();G=diags(1/np.maximum(1e-6,np.asarray(G.sum(axis=1)).ravel()))@G
qmask=np.zeros(len(Q));patch=ss(.01,.07,z)*(1-ss(-.075,-.045,x))*ss(.28,.34,y)*(1-ss(.50,.54,y))
np.maximum.at(qmask,inv,patch)
S=np.zeros((len(Q),len(names)));np.add.at(S,inv,A);S/=np.bincount(inv)[:,None]
region=(patch>0)|(mask>0);ix0=np.flatnonzero(region)
metric=(ok&(region[i]|region[k]))
for j in range(25):
 S=(S+(G@S)*qmask[:,None]*.85)/(1+qmask[:,None]*.85)
C=A.copy()
vals=S[inv[ix0]];ix=np.argsort(vals,axis=1)[:,-8:];v=np.take_along_axis(vals,ix,axis=1);v/=v.sum(1,keepdims=True);vals[:]=0;np.put_along_axis(vals,ix,v,axis=1);C[ix0]=vals
assert not np.any(region & (x>-.045))
assert not np.any(region & (y>.54))
assert metrics(C)[2]==0
def scenarios(C):
 vals=np.zeros(len(E))
 for age in np.arange(0,4,.25):
  q=deform(C,pose(age));v=np.linalg.norm(q[i]-q[k],axis=1)/np.maximum(L,1e-9);vals=np.maximum(vals,v)
 return np.array([max(vals[ok]),sum(vals[ok]>1.6),max(vals[metric]),sum(vals[metric]>1.6),np.quantile(vals[metric],.99)])
base=scenarios(W);new=scenarios(C)
print("before / after:",base,new)
assert new[0]<base[0] and new[3]<base[3]*.1
ix=np.argsort(C[region],axis=1)[:,-8:][:,::-1];v=np.take_along_axis(C[region],ix,axis=1);v/=v.sum(1,keepdims=True)
J[region]=ix[:,:4];w[region]=v[:,:4];J1[region]=ix[:,4:];W1[region]=v[:,4:]
assert np.max(abs(w.sum(1)+W1.sum(1)-1))<1e-5
for key,arr in [('JOINTS_0',J),('WEIGHTS_0',w),('JOINTS_1',J1),('WEIGHTS_1',W1)]:
 ac=d['accessors'][a[key]];view=d['bufferViews'][ac['bufferView']];off=view.get('byteOffset',0)+ac.get('byteOffset',0);assert view.get('byteStride',arr.dtype.itemsize*4)==arr.dtype.itemsize*4
 b[off:off+arr.nbytes]=arr.tobytes()
save_glb(dst,d,b)
print("changed",sum(region))
