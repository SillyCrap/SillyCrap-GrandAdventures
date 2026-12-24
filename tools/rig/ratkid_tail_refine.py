"""Actual source Ratkid curled-tail authority repair; exact original source
position/topology and existing three tail controls. The old z-only floor
mask left the genuine curled distal segment world-root anchored and in
wrong tail-base weights. Use a verified connected source tail shell and
geodesic distance along its actual curve, not broad body smoothing.
Usage: python ratkid_tail_refine.py ratkid_current.glb candidate.glb"""
import sys,hashlib,struct,json
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components,dijkstra
from scipy.spatial.transform import Rotation
from itertools import product
import types
# Local self-contained source decoder; no dependency on other rig tooling.
a=types.SimpleNamespace()
import struct,json,sys,numpy as np
from pathlib import Path
from scipy.spatial.transform import Rotation
src=Path(sys.argv[1]);raw=src.read_bytes();ln=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+ln]);buf=raw[28+ln:];A=g['accessors'];B=g['bufferViews']
def read(i):
 a=A[i];v=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*t.itemsize),t.itemsize)).copy()
skin=g['skins'][0];ns=[g['nodes'][n]['name'] for n in skin['joints']];R=np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));parent={c:i for i,n in enumerate(g['nodes']) for c in n.get('children',[])}
def affected(bone):
 r=[]
 for k,n in enumerate(skin['joints']):
  target=skin['joints'][ns.index(bone)]
  while n in parent and n!=target:n=parent[n]
  if n==target:r.append(k)
 return r
def weights(at,N):
 w=np.zeros((N,len(ns)))
 for slot in [0,1]:
  if f'JOINTS_{slot}' not in at:continue
  j=read(at[f'JOINTS_{slot}']);v=read(at[f'WEIGHTS_{slot}'])
  for k in range(4):np.add.at(w,(np.arange(N),j[:,k]),v[:,k])
 return w
def get_surface(mi,pi):
 pr=g['meshes'][mi]['primitives'][pi];at=pr['attributes'];p=read(at['POSITION']);n=read(at['NORMAL']);f=read(pr['indices']).reshape(-1,3);w=weights(at,len(p));edges=np.unique(np.sort(np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),1),axis=0);l=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1);return p,n,f,w,edges,l

a.raw=raw; a.g=g; a.ns=ns; a.R=R; a.A=A; a.B=B; a.get_surface=get_surface; a.affected=affected
assert hashlib.sha1(b"blob %d\0"%len(a.raw)+a.raw).hexdigest()=="0f16fb09b3c2b093c670a4bd6e7f59895ed3a0d7"
p,n,f,w,_,_=a.get_surface(0,0);q,iv=np.unique(np.round(p,6),axis=0,return_inverse=True);W=np.zeros((len(q),len(a.ns)));np.add.at(W,iv,w);W/=np.bincount(iv)[:,None];assert np.max(abs(W[iv]-w))<1e-7
names=a.ns;tg=np.array([names.index(k)for k in ('tail','tail.mid','tail.tip')]);root=names.index('root');tail=W[:,tg].sum(1)
e=np.unique(np.sort(np.vstack([iv[f[:,[0,1]]],iv[f[:,[1,2]]],iv[f[:,[2,0]]]]),axis=1),axis=0);l=np.linalg.norm(q[e[:,0]]-q[e[:,1]],axis=1);all_edges=e.copy()
m=(q[:,1]<.15)&(tail>.1);ee=e[m[e].all(1)];rr,cc=ee.T;ll=np.linalg.norm(q[rr]-q[cc],axis=1);G=coo_matrix((np.r_[ll,ll],(np.r_[rr,cc],np.r_[cc,rr])),shape=(len(q),len(q))).tocsr();_,labels=connected_components(G,directed=False)
ix=m&(labels==np.bincount(labels[m]).argmax());assert ix.sum()==73
seed=np.flatnonzero(ix&(q[:,1]>.11));di=dijkstra(G,indices=seed,min_only=True)
assert np.all(np.isfinite(di[ix]))
# Only actual distal source shell. The selected floor component contains
# root and original tail controls alone; separate overlapping feet and
# diaper below belong to a distinct component and stay untouched.
floor=ix&(q[:,1]<.085);assert floor.sum()==64
frozen=np.array([i for i in range(len(names))if i not in np.r_[tg,root]])
assert np.max(W[floor][:,frozen])<1e-7
e=e[l>.002];l=l[l>.002];u,v=e.T
keys=[];D=[];A=[]
for bi,b in enumerate(names):
 aff=np.zeros(len(names));aff[a.affected(b)]=1
 for ai,axis in enumerate(np.vstack([np.eye(3),a.R[bi,:3,:3].T])):
  for ang in [-25,25]:
   mat=Rotation.from_rotvec(axis/np.linalg.norm(axis)*np.deg2rad(ang)).as_matrix();pivot=a.R[bi,:3,3]
   D.append((q-pivot)@mat.T+pivot-q);A.append(aff);keys.append((b,ai,ang))
D=np.asarray(D,dtype=np.float32);A=np.asarray(A,dtype=np.float32)
def evaluate(ws):
 score=(ws@A.T).astype(np.float32).T;pose=q[None,:,:]+D*score[:,:,None];return np.linalg.norm(pose[:,u]-pose[:,v],axis=2)/l[None]
base=evaluate(W);bm=base.max(1);bc=(base>1.6).sum(1);bi=[i for i,k in enumerate(keys)if k[0]in ('hips','tail','tail.mid','tail.tip')]
print('original whole screen',len(keys),bc.sum(),bm.max(),'tail/hips',bc[bi].sum(),bm[bi].max(),flush=True)
affected=ix[e].any(1);ue,ve=e[affected].T;le=l[affected];out_m=base[:,~affected].max(1);out_c=(base[:,~affected]>1.6).sum(1)
print('physical affected edges',affected.sum(),'out of',len(e),flush=True)
def partial(ws):
 su=(ws[ue]@A.T).astype(np.float32).T;sv=(ws[ve]@A.T).astype(np.float32).T
 R=np.linalg.norm(q[ue][None]-q[ve][None]+D[:,ue]*su[:,:,None]-D[:,ve]*sv[:,:,None],axis=-1)/le[None]
 return np.maximum(out_m,R.max(1)),out_c+(R>1.6).sum(1)
def sm(x,lo,hi):t=np.clip((x-lo)/(hi-lo),0,1);return t*t*(3-2*t)
best=None
for start in [.14,.18,.20,.22,.24]:
 for end in [.34,.38,.42,.46]:
  for blend_start in [.035,.08,.12]:
   for proximal in [0.,.35,.7,1.]:
    Z=W.copy()
    # Restore physical chain total all along actual isolated distal tail.
    # Proximal selection is a verified connected shell; preserve outside
    # and test no new pose strain at tail/body attachment.
    restore=np.where(floor,1.,np.where(ix,proximal*sm(di,0,.11),0.))
    transferred=W[:,root]*restore;Z[:,root]-=transferred
    pool=tail+transferred
    original=W[:,tg]/np.maximum(tail[:,None],1e-8)
    tip=sm(di,start,end);desired=np.stack([np.zeros(len(q)),1-tip,tip],1)
    blend=sm(di,blend_start,end);blend*=ix
    fraction=original*(1-blend[:,None])+desired*blend[:,None];fraction/=np.maximum(fraction.sum(1)[:,None],1e-8)
    Z[:,tg]=np.where(ix[:,None],fraction*pool[:,None],W[:,tg])
    assert np.max(abs(Z[:,frozen]-W[:,frozen]))<1e-8
    assert np.max(abs(Z.sum(1)-1))<1e-6
    # Quantize for old four-slot payload; no discard of other authority.
    assert np.max((Z>1e-8).sum(1))<=4
    cm,cc=partial(Z)
    if np.any(cc>bc) or np.any(cm>bm+.025):continue
    score=(cc[bi].sum(),max(cm[bi]),cc.sum(),cm.sum())
    if best is None or score<best[0]:best=(score,Z.copy(),(start,end,blend_start,proximal),cm,cc)
if best is None:raise SystemExit('No safe actual physical tail candidate')
score,Z,settings,cm,cc=best;changed=np.max(abs(Z-W),axis=1)>1e-7
print('settings',settings,'changed unique',changed.sum(),'raw',changed[iv].sum(),'tail/hips',bc[bi].sum(),'->',cc[bi].sum(),'max',max(bm[bi]),'->',max(cm[bi]),'all',bc.sum(),'->',cc.sum(),'peak increase',np.max(cm-bm),'root floor',W[floor,root].mean(),'->',Z[floor,root].mean(),flush=True)
for label in ['hips','tail','tail.mid','tail.tip','spine','chest','head','jaw','upperarm.L','upperarm.R','thigh.L','thigh.R']:
 ids=[i for i,k in enumerate(keys)if k[0]==label];print(label,'peak',bm[ids].max(),cm[ids].max(),'severe',bc[ids].sum(),cc[ids].sum(),flush=True)
# Exact append-free source update of only four-slot native skin rows.
raw=bytearray(a.raw);pr=a.g['meshes'][0]['primitives'][0];at=pr['attributes'];offset=28+struct.unpack_from('<I',raw,12)[0]
def writable(i):
 u=a.A[i];v=a.B[u['bufferView']];dt=np.dtype({5126:'<f4',5123:'<u2',5121:'u1'}[u['componentType']]);return np.ndarray((u['count'],4),dtype=dt,buffer=raw,offset=offset+v.get('byteOffset',0)+u.get('byteOffset',0),strides=(v.get('byteStride',4*dt.itemsize),dt.itemsize))
j=writable(at['JOINTS_0']);weights=writable(at['WEIGHTS_0']);rr=changed[iv]
top=np.argsort(-Z[iv][rr],axis=1,kind='stable')[:,:4];vals=np.take_along_axis(Z[iv][rr],top,axis=1);j[rr]=top;weights[rr]=vals/vals.sum(1)[:,None]
Path(sys.argv[2]).write_bytes(raw)
np.savez_compressed('ratkid_tail_audit.npz',keys=np.array(keys,dtype=str),old_count=bc,new_count=cc,old_peak=bm,new_peak=cm,changed=changed,tail_shell=ix,floor=floor)
