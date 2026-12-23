#!/usr/bin/env python3
"""Constrained original-skin correction of playable or regular Walter.
Only anatomical local ankle/upper torso leakage is repaired. Original new
beak, tongue, scarf, flipper tip, toe skin rows carrying nonzero authority, binds,
clips and art cannot be modified. No global remeshing.
Requires NumPy and SciPy; execute OPENBLAS_NUM_THREADS=1 python ... SOURCE DEST.
"""
import numpy as np,sys,hashlib
import numpy as np,struct,json,sys
from scipy.spatial.transform import Rotation
from itertools import product
from pathlib import Path
def model(path):
    raw=bytearray(Path(path).read_bytes());n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);b=28+n
    def read(i):
        a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]
        assert not v.get('byteStride')
        return np.frombuffer(raw,dtype=dt,offset=b+v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*typ).reshape(-1,typ)
    pr=d['meshes'][0]['primitives'][0];a=pr['attributes'];P,J,V=map(read,[a['POSITION'],a['JOINTS_0'],a['WEIGHTS_0']]);s=d['skins'][0];names=[d['nodes'][n]['name'] for n in s['joints']];G=np.linalg.inv(read(s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));parents={c:i for i,n in enumerate(d['nodes']) for c in n.get('children',[])}; N=len(names)
    W=np.zeros((len(P),N));np.add.at(W,(np.arange(len(P))[:,None],J),V)
    descendants=[]
    for joint in s['joints']:
        desc=[]
        for i,n in enumerate(s['joints']):
            while n is not None:
                if n==joint:desc.append(i);break
                n=parents.get(n)
        descendants.append(desc)
    p,inv=np.unique(np.round(P,6),axis=0,return_inverse=True); w=np.zeros((len(p),N));np.add.at(w,inv,W);w/=np.bincount(inv)[:,None]
    print('weld',len(P),len(p),'diff',np.max(np.abs(w[inv]-W)))
    t=inv[read(pr['indices']).reshape(-1,3)]
    E=np.unique(np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),axis=1),axis=0)
    l=np.linalg.norm(p[E[:,0]]-p[E[:,1]],axis=1)
    E=E[l>.004];l=l[l>.004]
    return raw,d,read,P,J,V,p,inv,w,descendants,G,E,l,names
def stress(mod,verbose=False):
    raw,d,read,P,J,V,p,inv,w,desc,G,E,l,names=mod
    scores=[]
    for i,name in enumerate(names):
        strength=w[:,desc[i]].sum(1);axes=np.array([[Rotation.from_rotvec(axis*np.deg2rad(theta)).as_matrix()-np.eye(3) for axis,theta in product(np.vstack([np.eye(3),g[:3,:3].T]),[-25,25])] for g in [G[i]]])[0]
        D=np.einsum('aij,nj->nai',axes,p-G[i,:3,3])
        pos=p[:,None,:]+strength[:,None,None]*D
        r=np.linalg.norm(pos[E[:,0]]-pos[E[:,1]],axis=-1)/l[:,None];r=r.max(axis=1);scores.append(r)
        print(name,'pivot',G[i,:3,3].round(3),'peak',round(r.max(),3),'high',sum(r>1.6))
        if verbose:
            for k in np.argsort(-r)[:3]:
                if r[k]<=1.6:break
                a,b=E[k]; print(' ',round(r[k],3),p[a],p[b],[(names[x],round(w[a,x],3),round(w[b,x],3)) for x in range(len(names)) if max(w[a,x],w[b,x])>.01])
    return np.asarray(scores)

from scipy.spatial.transform import Rotation
from itertools import product
from pathlib import Path
def refine(src,dest):
 source=Path(src).read_bytes(); sha=hashlib.sha1(("blob %d\0"%len(source)).encode()+source).hexdigest()
 assert sha in {"ae956898d90fe6d56f9b37798afec9d8bbd2d88e","a32ff7b49e245334b5369208ffb65c683cda4bbf"}, f"wrong original source {sha}"
 m=model(src);raw,d,read,P,J,V,p,inv,W,desc,G,E,l,names=m
 names={n:i for i,n in enumerate(names)};N=len(names); x,y,z=p.T
 before=stress(m);out=W.copy();mat=np.zeros((N,N))
 for i,ds in enumerate(desc):mat[ds,i]=1
 axes=np.array([[Rotation.from_rotvec(axis*np.deg2rad(theta)).as_matrix()-np.eye(3) for axis,theta in product(np.vstack([np.eye(3),g[:3,:3].T]),[-25,25])] for g in G])
 D=np.einsum('baij,nbj->nbai',axes,p[:,None,:]-G[None,:,:3,3])
 A=(W@mat)[...,None,None]*D
 neighbors=[[] for _ in p]
 for a,b in E:neighbors[a].append(b);neighbors[b].append(a)
 protect=W[:,16:].sum(1)>1e-8
 # Skull and jaw intentionally not touched; the external tongue is already
 # closed by live translation, and must not be smoothed onto the cheek.
 valid=(~protect)&(((y>.30)&(y<.576)&(abs(x)<.22))|((y>.055)&(y<.145)&(abs(x)>.05)&(abs(x)<.27)&(z<.08)))
 focus=[names[k] for k in ['spine','chest','head','upperarm.L','upperarm.R','thigh.L','thigh.R','shin.L','shin.R','foot.L','foot.R','tail']]
 hot=set(E[np.where((before[focus]>1.48).any(0))[0]].ravel().tolist())
 for _ in range(2):hot|={b for a in list(hot) for b in neighbors[a]}
 region=sorted(i for i in hot if valid[i]);print('region',len(region),flush=True)
 baseline=(W@mat)[...,None,None]*D
 def norm4(ws):
  k=np.argsort(-ws,axis=1,kind='stable')[:,:4];v=np.take_along_axis(ws,k,axis=1);out=np.zeros_like(ws);np.put_along_axis(out,k,v/v.sum(axis=1,keepdims=True),axis=1);return out
 def improve(i,detail):
  v=out[i]; ns=np.array(neighbors[i],int);ll=np.linalg.norm(p[i]-p[ns],axis=1)
  if len(ns)==0:return False
  cand=[v];side='L' if x[i]<0 else 'R'
  if y[i]<.145:
   source=[names['tail']];dest=[names['shin.'+side],names['thigh.'+side],names['foot.'+side]]
   anatomically_bad=source
  else:
   source=[names['thigh.'+side]];dest=[names['spine'],names['chest']]
   if z[i]>.13 and abs(x[i])<.15:source.append(names['upperarm.'+side])
   if y[i]>.49:source.append(names['tail'])
   anatomically_bad=source
  for dst in dest:
   for a in [.15,.3,.55,.8,1]:
    w=v.copy();w[source]*=1-a;w[dst]+=v[source].sum()*a;cand.append(w)
  for neighbor in ns:
   if not protect[neighbor]:
    for a in [.25,.5,1]:cand.append(v*(1-a)+out[neighbor]*a)
  mean=np.mean(out[ns[~protect[ns]]],axis=0) if np.any(~protect[ns]) else v
  for a in [.25,.5,1]:cand.append(v*(1-a)+mean*a)
  if detail:
   eligible=np.flatnonzero(v>.001)
   for src in eligible:
    for dst in eligible:
     if src==dst:continue
     for a in [.015,.035,.06]:
      if v[src]<a:continue
      w=v.copy();w[src]-=a;w[dst]+=a;cand.append(w)
  cs=np.asarray(cand);cs=cs[cs[:,16:].sum(1)<1e-9];cs=np.unique(norm4(cs).round(8),axis=0)
  V=(cs@mat)[...,None,None]*D[i][None]
  ed=p[i]-p[ns]
  ratios=np.linalg.norm((V[:,None]-A[ns][None])+ed[None,:,None,None],axis=-1)/ll[None,:,None,None]
  edge_orig=np.linalg.norm((baseline[i]-baseline[ns])+ed[:,None,None],axis=-1)/ll[:,None,None]
  # Strong penalty for a newly severe edge in any specific pose. Score
  # per pose before maximizing; don't trade a sharp seam to another limb.
  newly=(ratios>1.6)&(edge_orig[None]<=1.6)
  oldrat=np.linalg.norm((A[i]-A[ns])+ed[:,None,None],axis=-1)/ll[:,None,None]
  obj=np.sum(np.maximum(ratios-1.35,0)**2,axis=(1,2,3))
  obj+=20*np.sum(np.maximum(ratios-1.55,0)**2,axis=(1,2,3))
  obj+=100*np.sum(newly,axis=(1,2,3))
  obj+=.55*np.sum((cs-W[i])**2,axis=1)+.5*cs[:,anatomically_bad].sum(1)**2
  old=np.argmin(np.linalg.norm(cs-v,axis=1));best=np.argmin(obj)
  if obj[best]+1e-8<obj[old] and not np.allclose(cs[best],v):
   out[i]=cs[best];A[i]=V[best];return True
  return False
 rng=np.random.default_rng(32)
 for it in range(8):
  num=sum(improve(i,it>=4) for i in rng.permutation(region))
  print('pass',it,num,flush=True)
  if not num:break
 changed=(np.max(abs(out-W),axis=1)>1e-6)[inv]
 jcopy=J.copy();wcopy=V.copy();idx=np.argsort(-out[inv],axis=1,kind='stable')[:,:4];vals=np.take_along_axis(out[inv],idx,axis=1);vals/=vals.sum(1,keepdims=True)
 J[changed]=idx[changed];V[changed]=vals[changed]
 assert np.array_equal(J[~changed],jcopy[~changed]) and np.array_equal(V[~changed],wcopy[~changed])
 assert np.array_equal(J[protect[inv]],jcopy[protect[inv]]) and np.array_equal(V[protect[inv]],wcopy[protect[inv]])
 Path(dest).write_bytes(raw)
 after=stress(model(dest)); print('RAW_ROWS',changed.sum(),'TOTAL HIGH',int((before>1.6).sum()),int((after>1.6).sum()))
 print('RESULT',[(n,int((a>1.6).sum()),int((b>1.6).sum()),round(a.max(),3),round(b.max(),3))for n,a,b in zip(names,before,after)],flush=True)
 assert np.all(after.max(1)<=before.max(1)+.00001)
 assert np.all((after>1.6).sum(1)<=(before>1.6).sum(1))
if __name__=='__main__':refine(*sys.argv[1:])
