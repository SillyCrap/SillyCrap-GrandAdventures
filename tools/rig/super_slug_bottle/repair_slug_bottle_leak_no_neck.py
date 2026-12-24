#!/usr/bin/env python3
"""Recover true body-side milk-bottle weight leakage from original Super Slug."""
import sys,struct,json,hashlib,copy
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix,diags
from scipy.sparse.csgraph import connected_components,dijkstra
src,dst=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='4fbaa0e8b628ee629f59f57d7820b9cf52b9cf03'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);buf=bytearray(raw[n+28:]);p=d['meshes'][0]['primitives'][0];a=p['attributes']
def get(i):
 q=d['accessors'][i];v=d['bufferViews'][q['bufferView']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[q['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[q['type']]
 return np.ndarray((q['count'],k),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+q.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
P=get(a['POSITION']);F=get(p['indices']).reshape(-1,3);J=np.c_[get(a['JOINTS_0']),get(a['JOINTS_1'])];W=np.c_[get(a['WEIGHTS_0']),get(a['WEIGHTS_1'])]
N=[d['nodes'][i]['name'] for i in d['skins'][0]['joints']];assert len(N)==42 and N[27]=='bottle'
A=np.zeros((len(P),len(N)),dtype=np.float64);np.add.at(A,(np.arange(len(P))[:,None],J),W);before=A.copy()
Q,inv=np.unique(P.round(6),axis=0,return_inverse=True);wf=inv[F];E=np.unique(np.sort(np.concatenate([wf[:,[0,1]],wf[:,[1,2]],wf[:,[2,0]]]),axis=1),axis=0);D=np.linalg.norm(Q[E[:,0]]-Q[E[:,1]],axis=1);E=E[D>1e-7];D=D[D>1e-7]
M=np.zeros((len(Q),len(N)));np.add.at(M,inv,A);M/=np.bincount(inv)[:,None]
bottle=M[:,27];strong=bottle>.8;es=E[strong[E[:,0]]&strong[E[:,1]]];_,labels=connected_components(coo_matrix((np.ones(len(es)),(es[:,0],es[:,1])),shape=(len(Q),len(Q))).tocsr(),directed=False)
lb,ct=np.unique(labels[strong],return_counts=True);assert sorted(ct.tolist())==[516,2172]
body=np.flatnonzero(labels==lb[np.argmin(ct)]);real=np.flatnonzero(labels==lb[np.argmax(ct)])
graph=coo_matrix((D,(E[:,0],E[:,1])),shape=(len(Q),len(Q))).tocsr()
db=dijkstra(graph,directed=False,indices=body,min_only=True);dr=dijkstra(graph,directed=False,indices=real,min_only=True)
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
margin,radius,iterations,amount=map(float,sys.argv[3:]) if len(sys.argv)>3 else (.018,.10,45,1.)
# Geodesically isolate the wrong body island from the true bottle+grip island.
# The physically wrong seed lies on the upper shoulder, well under the milk bottle.
t=smooth(0.,margin,dr-db)*(1-smooth(radius*.55,radius,db))
t*=smooth(-.355,-.32,Q[:,0])*(1-smooth(.68,.72,Q[:,1]))
t[real]=0.;t[body]=1.
t*=amount
# Reconstruct missing body-side distribution from neighbouring original anatomical
# authority. Exclude distal milk-hand joints from the body patch rather than
# moving bottle/hand/cap geometry. Original non-target weights remain unchanged.
allowed=[2,3,8,21,22,23]
prior=M[:,allowed].copy();den=prior.sum(1);prior=np.divide(prior,den[:,None],out=np.zeros_like(prior),where=den[:,None]>1e-8)
support=(den>.05)
# Weighted geodesic diffusion; confidence declines where imported bottle weight dwarfs true body weights.
qmask=t;confidence=np.clip(den*4.,.025,4.)*(1-bottle)**2
q0=prior.copy();neutral=np.zeros_like(prior);neutral[:,allowed.index(8)]=.40;neutral[:,allowed.index(21)]=.35;neutral[:,allowed.index(3)]=.25
q0[~support]=neutral[~support]
G=coo_matrix((np.r_[1/D,1/D],(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),shape=(len(Q),len(Q))).tocsr();G=diags(1/np.maximum(np.asarray(G.sum(1)).ravel(),1e-6))@G
S=q0.copy()
for _ in range(int(iterations)):
 temp=(confidence[:,None]*q0+G@S)/(confidence[:,None]+1)
 S=S*(1-qmask[:,None])+temp*qmask[:,None]
transfer=A[:,27]*t[inv];A[:,27]-=transfer;A[:,allowed]+=transfer[:,None]*S[inv]
changed=np.any(abs(A-before)>1e-7,axis=1);ix=np.argsort(-A[changed],axis=1,kind='stable')[:,:8];vals=np.take_along_axis(A[changed],ix,axis=1);vals/=vals.sum(1,keepdims=True)
print('changed rows',changed.sum(),'welded',len(np.unique(inv[changed])),'bounds',P[changed].min(0),P[changed].max(0),'body seed restored',len(body),'real bottle seed untouched',len(real),'max transfer',transfer.max())
JJ=J.copy();WW=W.copy();JJ[changed]=ix;WW[changed]=vals
for name,arr in [('JOINTS_0',JJ[:,:4]),('WEIGHTS_0',WW[:,:4]),('JOINTS_1',JJ[:,4:]),('WEIGHTS_1',WW[:,4:])]:
 ac=d['accessors'][a[name]];v=d['bufferViews'][ac['bufferView']];off=v.get('byteOffset',0)+ac.get('byteOffset',0)
 assert v.get('byteStride',arr.dtype.itemsize*4)==arr.dtype.itemsize*4
 buf[off:off+arr.nbytes]=arr.copy().tobytes()
# Keep exact JSON source unchanged, only skin buffers changed.
result=raw[:n+28]+buf;assert len(result)==len(raw)
dst.write_bytes(result);print('sha',hashlib.sha1(b'blob %d\0'%len(result)+result).hexdigest())
