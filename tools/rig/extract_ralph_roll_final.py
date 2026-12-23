#!/usr/bin/env python3
"""Separate Ralph's actual fused rolled honey weed, reconstruct both cut surfaces,
retain the original exterior geometry/texture, fit independent head-child control.
Run: python extract_ralph_roll.py BASE.glb CANDIDATE.glb.
"""
import sys, struct, json, hashlib, copy
from pathlib import Path
from collections import Counter
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='6b9f639e3de50f1c499bb7c6d6682f4ec5696a75'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);orig=raw[28+n:];buf=bytearray(orig)
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],k),dtype=dt,buffer=orig,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',dt.itemsize*k),dt.itemsize))
def app(a,t,c,tar=None,limits=False):
 a=np.ascontiguousarray(a)
 while len(buf)%4:buf.append(0)
 v={'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes}
 if tar:v['target']=tar
 d['bufferViews'].append(v);buf.extend(a.tobytes());q={'bufferView':len(d['bufferViews'])-1,'componentType':c,'count':len(a),'type':t}
 if limits:q.update(min=a.min(0).reshape(-1).tolist(),max=a.max(0).reshape(-1).tolist())
 d['accessors'].append(q);return len(d['accessors'])-1
pr=copy.deepcopy(d['meshes'][0]['primitives'][0]);A=pr['attributes'];p,N,U,J0,W0,J1,W1=[get(A[k]).copy() for k in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0','JOINTS_1','WEIGHTS_1']];I=get(pr['indices']).reshape(-1,3)
v,iv=np.unique(np.round(p,6),axis=0,return_inverse=True);f=iv[I];e=np.sort(np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),axis=1)
base=np.array([.12,.79,.185]);axis=np.array([.11,-.025,.095]);axis/=np.linalg.norm(axis);dist=(v-base)@axis
mask=(dist>=.015)&(v[:,1]>.69)&(v[:,1]<.85)&(v[:,2]>.14)&(v[:,0]>.045);E=e[np.all(mask[e],axis=1)];_,lab=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(v),len(v))).tocsr(),directed=False);m=mask&(lab==lab[np.argmax(dist*mask)]);S=np.any(m[f],axis=1);assert S.sum()==104
F=f[S];ec=Counter(tuple(sorted((int(a),int(b)))) for z in F for a,b in ((z[0],z[1]),(z[1],z[2]),(z[2],z[0])));direc=[(int(a),int(b)) for z in F for a,b in ((z[0],z[1]),(z[1],z[2]),(z[2],z[0])) if ec[tuple(sorted((int(a),int(b))))]==1];nexts=dict(direc);assert len(nexts)==12
start=min(nexts);loop=[start];i=nexts[start]
while i!=start:loop.append(i);i=nexts[i]
assert len(loop)==12
rows=np.array([np.flatnonzero(iv==i)[0] for i in loop]);pivot=p[rows].mean(0)
skin=d['skins'][0];names=[d['nodes'][i]['name'] for i in skin['joints']];head=names.index('head');ibm=get(skin['inverseBindMatrices']);H=np.linalg.inv(ibm[head].reshape(4,4).T);G=H.copy();G[:3,3]=pivot;local=np.linalg.inv(H)@np.r_[pivot,1]
j=len(skin['joints']);nidx=len(d['nodes']);d['nodes'].append({'name':'rolled_honey_weed','translation':local[:3].tolist()});d['nodes'][skin['joints'][head]].setdefault('children',[]).append(nidx);skin['joints'].append(nidx);skin['inverseBindMatrices']=app(np.vstack([ibm,np.linalg.inv(G).T.reshape(1,16)]).astype('<f4'),'MAT4',5126)
# Original body rows/indices and material retained byte-for-byte; all prop rows now
# rigid to the fitted child joint, independent of unrelated limbs/jaw.
def prim(P,N,T,H0,V0,H1,V1,idx):
 return {'attributes':{'POSITION':app(P.astype('<f4'),'VEC3',5126,34962,True),'NORMAL':app(N.astype('<f4'),'VEC3',5126,34962),'TEXCOORD_0':app(T.astype('<f4'),'VEC2',5126,34962),'JOINTS_0':app(H0.astype(J0.dtype),'VEC4',d['accessors'][A['JOINTS_0']]['componentType'],34962),'WEIGHTS_0':app(V0.astype('<f4'),'VEC4',5126,34962),'JOINTS_1':app(H1.astype(J1.dtype),'VEC4',d['accessors'][A['JOINTS_1']]['componentType'],34962),'WEIGHTS_1':app(V1.astype('<f4'),'VEC4',5126,34962)},'indices':app(idx.reshape(-1,1).astype(I.dtype),'SCALAR',d['accessors'][pr['indices']]['componentType'],34963),'material':0}
def rigid(num):
 h0=np.zeros((num,4),dtype=J0.dtype);h0[:,0]=j;w0=np.zeros((num,4),np.float32);w0[:,0]=1;return h0,w0,np.zeros((num,4),dtype=J1.dtype),np.zeros((num,4),np.float32)
def compact(tris,rr=False):
 rows,ix=np.unique(tris,return_inverse=True);weights=rigid(len(rows)) if rr else (J0[rows],W0[rows],J1[rows],W1[rows]);return prim(p[rows],N[rows],U[rows],*weights,ix)
body=compact(I[~S]);roll=compact(I[S],True)
W=np.zeros((len(p),len(names)))
for js,ws in [(J0,W0),(J1,W1)]:np.add.at(W,(np.arange(len(p))[:,None],js),ws)
for k in loop:assert np.ptp(W[iv==k],axis=0).max()<1e-6
# Cap both actual cut surfaces. Fan includes new center slightly recessed into each
# volume, avoids a coincident triangulation edge. Original cut positions retained.
# Mouth cap UV maps to a real source inner-lip texture triangle (4259); roll cap UV
# maps to actual paper/roll source triangle (6122), not a replacement material.
def cap(body_side):
 r=rows if body_side else rows[::-1]
 rim=p[r];cen=rim.mean(0)+axis*(-.011 if body_side else .002)
 P=np.vstack([rim,cen]);idx=np.array([[i,(i+1)%12,12] for i in range(12)])
 Ns=np.zeros_like(P)
 for a,b,c in idx:
  fn=np.cross(P[b]-P[a],P[c]-P[a]);Ns[[a,b,c]]+=fn
 Ns/=np.maximum(np.linalg.norm(Ns,axis=1,keepdims=True),1e-9)
 # Source texture patch centered on measured lip/paper UVs; small differential
 # in chart keeps original normal and roughness texture fit.
 chart=U[I[4259 if body_side else 6122]];mean=chart.mean(0);coords=np.array([[np.cos(2*np.pi*i/12),np.sin(2*np.pi*i/12)] for i in range(12)]+[[0,0.]])
 Tr=mean+coords[:,0,None]*(chart[0]-mean)*.35+coords[:,1,None]*(chart[1]-mean)*.35
 if body_side:
  ww=W[r].mean(0);top=np.argsort(-ww)[:8];vals=ww[top];vals/=vals.sum()
  h0=np.vstack([J0[r],top[:4]]);v0=np.vstack([W0[r],vals[:4]]);h1=np.vstack([J1[r],top[4:]]);v1=np.vstack([W1[r],vals[4:]])
 else:h0,v0,h1,v1=rigid(13)
 return prim(P,Ns,Tr,h0,v0,h1,v1,idx)
d['meshes'][0]['primitives']=[body,cap(True)];mi=len(d['meshes']);d['meshes'].append({'name':'RalphRolledHoneyWeed','primitives':[roll,cap(False)]});ni=len(d['nodes']);d['nodes'].append({'name':'RalphRolledHoneyWeed','mesh':mi,'skin':0});d['nodes'][16]['children'].append(ni)
while len(buf)%4:buf.append(0)
d['buffers'][0]['byteLength']=len(buf);s=json.dumps(d,separators=(',',':')).encode();s+=b' '*(-len(s)%4);new=struct.pack('<III',0x46546C67,2,28+len(s)+len(buf))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(buf),0x004E4942)+buf;out.write_bytes(new);print('Ralph genuine roll 104 faces, two caps +24, pivot',pivot,sha(new))
