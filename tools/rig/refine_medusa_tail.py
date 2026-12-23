#!/usr/bin/env python3
"""Recover anatomically continuous Medusa tail weights along the actual
welded source surface, eliminating distant coil leakage from tail.mid/tip.
No new bones or geometry/UV/animations/texture modifications.
"""
import sys,json,struct,hashlib,copy
from pathlib import Path
import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes();assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='9d8e47eac9c660e55cd676bdff2b991b61c1b454'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);old=raw[n+28:];blob=bytearray(old)
def a(i):
 q=d['accessors'][i];v=d['bufferViews'][q['bufferView']];t=np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[q['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[q['type']]
 return np.ndarray((q['count'],k),dtype=t,buffer=old,offset=v.get('byteOffset',0)+q.get('byteOffset',0),strides=(v.get('byteStride',k*t.itemsize),t.itemsize)).copy()
def append(i,v):
 v=np.ascontiguousarray(v)
 while len(blob)%4:blob.append(0)
 ac=copy.deepcopy(d['accessors'][i]);bv=copy.deepcopy(d['bufferViews'][ac['bufferView']]);bv['byteOffset']=len(blob);bv['byteLength']=v.nbytes;bv.pop('byteStride',None);ac['count']=len(v);ac['bufferView']=len(d['bufferViews']);d['bufferViews'].append(bv);ac.pop('byteOffset',None)
 if 'min' in ac:ac['min']=v.min(0).tolist()
 if 'max' in ac:ac['max']=v.max(0).tolist()
 d['accessors'].append(ac);blob.extend(v.tobytes());return len(d['accessors'])-1
pr=d['meshes'][0]['primitives'][0];A=pr['attributes'];P=a(A['POSITION']);J=a(A['JOINTS_0']);W=a(A['WEIGHTS_0']);F=a(pr['indices']).reshape(-1,3)
names=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];tail,mid,tip=map(names.index,['tail','tail.mid','tail.tip']);ids=[tail,mid,tip]
Q,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);FW=inv[F];EE=np.unique(np.sort(np.concatenate([FW[:,[0,1]],FW[:,[1,2]],FW[:,[2,0]]]),axis=1),axis=0);le=np.linalg.norm(Q[EE[:,1]]-Q[EE[:,0]],axis=1);graph=csr_matrix((np.r_[le,le],(np.r_[EE[:,0],EE[:,1]],np.r_[EE[:,1],EE[:,0]])),shape=(len(Q),len(Q)))
seed=np.where((Q[:,0]>.2)&(Q[:,1]>.265)&(Q[:,2]<-.07))[0];assert len(seed)>10
D=dijkstra(graph,directed=False,indices=seed,min_only=True)[inv]
def sm(lo,hi,v):
 x=np.clip((v-lo)/(hi-lo),0,1);return x*x*(3-2*x)
# Raised-tail tip cap is near D=0; true knuckle near D=.09;
# actual coil-to-upright transition is D=.20-.28. D>.32 is body coil
# traversing around to the front, never part of the distal tail skeleton.
steer=1-sm(.178,.285,D);tip_frac=1-sm(.048,.145,D)
if len(sys.argv)>3:
 lo,hi,tlo,thi=map(float,sys.argv[3:7]);steer=1-sm(lo,hi,D);tip_frac=1-sm(tlo,thi,D)
J2=J.copy();W2=W.copy();changed=[];lost=0.;non_family_drift=0.
for r in range(len(P)):
 dic={int(j):float(w) for j,w in zip(J[r],W[r]) if w>0};parent_total=sum(dic.get(k,0) for k in ids);distal=sum(dic.get(k,0) for k in [mid,tip])
 if (D[r]>=.32 and distal<=1e-7) or (D[r]>=.32 and parent_total<=0):continue
 if D[r]<.32 and parent_total<=1e-7:continue
 p_dist=parent_total*float(steer[r]);p_tip=p_dist*float(tip_frac[r])
 outw={k:v for k,v in dic.items() if k not in ids}
 for k,v in [(tail,parent_total-p_dist),(mid,p_dist-p_tip),(tip,p_tip)]:
  if v>1e-7:outw[k]=v
 if all(abs(outw.get(k,0)-dic.get(k,0))<1e-7 for k in set(outw)|set(dic)):continue
 vals=sorted(outw.items(),key=lambda kv:(-kv[1],kv[0]))
 lost=max(lost,sum(v for k,v in vals[4:]))
 if len(vals)>4:
  # Preserve every significant non-tail influence, drop only negligible tails.
  vals=vals[:4]
 total=sum(v for k,v in vals);jj=np.zeros(4,dtype=J.dtype);ww=np.zeros(4,dtype=W.dtype)
 for i,(k,v) in enumerate(vals):jj[i]=k;ww[i]=v/total
 for k,v in dic.items():
  if k not in ids:non_family_drift=max(non_family_drift,abs(float(ww[jj==k].sum())-v))
 J2[r]=jj;W2[r]=ww;changed.append(r)
assert lost<.01
A['JOINTS_0']=append(A['JOINTS_0'],J2);A['WEIGHTS_0']=append(A['WEIGHTS_0'],W2)
while len(blob)%4:blob.append(0)
d['buffers'][0]['byteLength']=len(blob);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*(-len(j)%4);z=struct.pack('<4sII',b'glTF',2,12+8+len(j)+8+len(blob))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(blob),0x004e4942)+blob;out.write_bytes(z)
print('Changed rows',len(changed),'welded',len(np.unique(inv[changed])),'bounds',P[changed].min(0),P[changed].max(0),'distant distal rows',sum((D>.32)&(np.sum(W*np.isin(J,[mid,tip]),axis=1)>0)), 'dropped',lost,'max nonfamily drift',non_family_drift,'SHA',hashlib.sha1(b'blob %d\0'%len(z)+z).hexdigest())
