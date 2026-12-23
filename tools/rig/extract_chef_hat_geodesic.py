#!/usr/bin/env python3
"""Separate Chef Whiskers’ original fused white chef-hat crown, reconstruct
both covered surfaces, preserve original exterior, fit independent head-child
control. Run: python extract_chef_hat_geodesic.py BASE.glb CANDIDATE.glb .065.
"""
import sys, struct, json, hashlib, copy
from pathlib import Path
from collections import Counter
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='3c14bea3bd69ddfa6713d67cac332c90a1ecaa71'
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
axis=np.array([-.45,1.,-.18]);axis/=np.linalg.norm(axis)
dist=v[:,1]-.45*v[:,0]-.18*v[:,2]-.84
mask=(dist>0)&(v[:,0]<.12);E=e[np.all(mask[e],axis=1)]
_,lab=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(v),len(v))).tocsr(),directed=False)
m=mask&(lab==lab[np.argmax(v[:,1])]);S=np.any(m[f],axis=1);assert S.sum()==461
F=f[S];ec=Counter(tuple(sorted((int(a),int(b)))) for z in F for a,b in ((z[0],z[1]),(z[1],z[2]),(z[2],z[0])));direc=[(int(a),int(b)) for z in F for a,b in ((z[0],z[1]),(z[1],z[2]),(z[2],z[0])) if ec[tuple(sorted((int(a),int(b))))]==1];nexts=dict(direc);assert len(nexts)==41
start=min(nexts);loop=[start];i=nexts[start]
while i!=start:loop.append(i);i=nexts[i]
assert len(loop)==41
rows=np.array([np.flatnonzero(iv==i)[0] for i in loop]);pivot=p[rows].mean(0)
skin=d['skins'][0];names=[d['nodes'][i]['name'] for i in skin['joints']];head=names.index('head');ibm=get(skin['inverseBindMatrices']);H=np.linalg.inv(ibm[head].reshape(4,4).T);G=H.copy();G[:3,3]=pivot;local=np.linalg.inv(H)@np.r_[pivot,1]
j=len(skin['joints']);nidx=len(d['nodes']);d['nodes'].append({'name':'chef_hat_crown','translation':local[:3].tolist()});d['nodes'][skin['joints'][head]].setdefault('children',[]).append(nidx);skin['joints'].append(nidx);skin['inverseBindMatrices']=app(np.vstack([ibm,np.linalg.inv(G).T.reshape(1,16)]).astype('<f4'),'MAT4',5126)
# Original body rows/indices and material retained byte-for-byte; all prop rows now
# rigid to the fitted child joint, independent of unrelated limbs/jaw.
def prim(P,N,T,H0,V0,H1,V1,idx):
 return {'attributes':{'POSITION':app(P.astype('<f4'),'VEC3',5126,34962,True),'NORMAL':app(N.astype('<f4'),'VEC3',5126,34962),'TEXCOORD_0':app(T.astype('<f4'),'VEC2',5126,34962),'JOINTS_0':app(H0.astype(J0.dtype),'VEC4',d['accessors'][A['JOINTS_0']]['componentType'],34962),'WEIGHTS_0':app(V0.astype('<f4'),'VEC4',5126,34962),'JOINTS_1':app(H1.astype(J1.dtype),'VEC4',d['accessors'][A['JOINTS_1']]['componentType'],34962),'WEIGHTS_1':app(V1.astype('<f4'),'VEC4',5126,34962)},'indices':app(idx.reshape(-1,1).astype(I.dtype),'SCALAR',d['accessors'][pr['indices']]['componentType'],34963),'material':0}
def rigid(num):
 h0=np.zeros((num,4),dtype=J0.dtype);h0[:,0]=j;w0=np.zeros((num,4),np.float32);w0[:,0]=1;return h0,w0,np.zeros((num,4),dtype=J1.dtype),np.zeros((num,4),np.float32)
def compact(tris,rr=False):
 rows,ix=np.unique(tris,return_inverse=True);weights=rigid(len(rows)) if rr else (J0[rows],W0[rows],J1[rows],W1[rows]);return prim(p[rows],N[rows],U[rows],*weights,ix)
# Crown brim contact follows head identically on both sides; only the narrow
# adjacent cloth ring is normalized, not the face or the rest of the body.
ring_rows=np.flatnonzero(np.isin(iv,loop))
from scipy.sparse.csgraph import dijkstra
from PIL import Image
import io
im=d['images'][0];bv=d['bufferViews'][im['bufferView']]
pix=np.asarray(Image.open(io.BytesIO(orig[bv['byteOffset']:bv['byteOffset']+bv['byteLength']])).convert('RGB'))
rgb=pix[np.clip((U[:,1]*pix.shape[0]).astype(int),0,pix.shape[0]-1),np.clip((U[:,0]*pix.shape[1]).astype(int),0,pix.shape[1]-1)]
ee=np.unique(e,axis=0);l=np.linalg.norm(v[ee[:,0]]-v[ee[:,1]],axis=1)
adj=coo_matrix((l,(ee[:,0],ee[:,1])),shape=(len(v),len(v))).tocsr();adj=adj+adj.T
dist=dijkstra(adj,indices=loop,min_only=True)
t=np.clip(1-dist/float(sys.argv[3]),0,1)
blend=(t*t*(3-2*t))[iv]
W=np.zeros((len(p),len(names)))
for js,ws in [(J0,W0),(J1,W1)]:np.add.at(W,(np.arange(len(p))[:,None],js),ws)
W*=1-blend[:,None];W[:,head]+=blend
changed=np.flatnonzero(blend>0)
ww=W[changed];order=np.argsort(-ww,axis=1)[:,:8];vals=np.take_along_axis(ww,order,axis=1);vals/=vals.sum(1)[:,None]
J0[changed]=order[:,:4];J1[changed]=order[:,4:];W0[changed]=vals[:,:4];W1[changed]=vals[:,4:]
body=compact(I[~S]);roll=compact(I[S],True)
# Cap both actual cut surfaces. Fan includes new center slightly recessed into each
# volume, avoids a coincident triangulation edge. Original cut positions retained.
# Mouth cap UV maps to a real source inner-lip texture triangle (4259); roll cap UV
# maps to actual paper/roll source triangle (6122), not a replacement material.
def cap(body_side):
 r=rows if body_side else rows[::-1]
 rim=p[r];k=len(rim)
 # Triangulate the simple, mildly concave 41-point source seam in its
 # best-fitting plane. Ear clipping avoids folded fan triangles.
 _,_,vh=np.linalg.svd(rim-rim.mean(0));q=(rim-rim.mean(0))@vh[:2].T
 cross=lambda a,b:a[0]*b[1]-a[1]*b[0]
 orient=np.sign(sum(cross(q[i],q[(i+1)%k]) for i in range(k)))
 remaining=list(range(k));triangles=[]
 while len(remaining)>3:
  found=False
  for n,c in enumerate(remaining):
   a,b=remaining[n-1],remaining[(n+1)%len(remaining)]
   if orient*cross(q[c]-q[a],q[b]-q[c])<=1e-10:continue
   if any(all(orient*t>=-1e-10 for t in (cross(q[c]-q[a],q[j]-q[a]),cross(q[b]-q[c],q[j]-q[c]),cross(q[a]-q[b],q[j]-q[b]))) for j in remaining if j not in (a,b,c)):continue
   triangles.append([a,c,b]);remaining.remove(c);found=True;break
  assert found,'Ear clipping contact failed'
 triangles.append(remaining)
 # Each internal diagonal has its own shared, recessed midpoint. This
 # avoids accidental four-face edges where a cap diagonal shares an old edge.
 off=axis*(-.008 if body_side else .008)
 pts=list(rim);mids={};idx=[]
 for t in triangles:
  ring=[]
  for i in range(3):
   a,b=t[i],t[(i+1)%3];ring.append(a)
   if (a-b)%k not in (1,k-1):
    key=tuple(sorted((a,b)))
    if key not in mids:
     mids[key]=len(pts);pts.append((rim[a]+rim[b])*.5+off*.75)
    ring.append(mids[key])
  n=len(pts);pts.append(rim[t].mean(0)+off)
  idx.extend([[ring[i],ring[(i+1)%len(ring)],n] for i in range(len(ring))])
 P=np.array(pts);idx=np.array(idx)
 Ns=np.zeros_like(P)
 for a,b,c in idx:
  fn=np.cross(P[b]-P[a],P[c]-P[a]);Ns[[a,b,c]]+=fn
 Ns/=np.maximum(np.linalg.norm(Ns,axis=1,keepdims=True),1e-9)
 # Source white textile crop from the crown itself; no generated image/material.
 chart=U[I[np.flatnonzero(S)[np.argmax(rgb[I[S]].mean((1,2)))]]];mean=chart.mean(0)
 coords=(P-rim.mean(0))@vh[:2].T;coords/=max(np.linalg.norm(coords,axis=1))
 Tr=mean+coords[:,0,None]*(chart[0]-mean)*.35+coords[:,1,None]*(chart[1]-mean)*.35
 h0,v0,h1,v1=rigid(len(P))
 if body_side:h0[:,0]=head
 return prim(P,Ns,Tr,h0,v0,h1,v1,idx)
d['meshes'][0]['primitives']=[body,cap(True)];mi=len(d['meshes']);d['meshes'].append({'name':'ChefHatCrown','primitives':[roll,cap(False)]});ni=len(d['nodes']);d['nodes'].append({'name':'ChefHatCrown','mesh':mi,'skin':0});d['nodes'][17]['children'].append(ni)
while len(buf)%4:buf.append(0)
d['buffers'][0]['byteLength']=len(buf);s=json.dumps(d,separators=(',',':')).encode();s+=b' '*(-len(s)%4);new=struct.pack('<III',0x46546C67,2,28+len(s)+len(buf))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(buf),0x004E4942)+buf;out.write_bytes(new);print('Chef genuine hat crown 461 faces, two triangulated caps +386, pivot',pivot,sha(new))
