#!/usr/bin/env python3
"""Restore isolated actual hat brim's rigid head ownership, and only anatomically
unambiguous distal wing authority. Preserve authentic source art, all binds, other
gear and existing pose/worker behavior. Usage: python script baseline.glb out.glb.
"""
import sys, json,struct,hashlib,numpy as np
from scipy.spatial.transform import Rotation
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from pathlib import Path
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=='e6083ac6755f5b674d35109b981b19802da4a8bb'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);data=bytearray(raw[28+n:]);pr=d['meshes'][0]['primitives'][0]
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];k={'VEC3':3,'VEC4':4,'MAT4':16,'SCALAR':1}[a['type']];return np.frombuffer(data,dtype={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*k).reshape(-1,k)
p,j,w=map(read,[pr['attributes'][k] for k in ['POSITION','JOINTS_0','WEIGHTS_0']]);skin=d['skins'][0];names=[d['nodes'][i]['name'] for i in skin['joints']]
G=np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));parent={c:i for i,n in enumerate(d['nodes']) for c in n.get('children',[])}
W=np.zeros((len(p),len(names)));np.add.at(W,(np.arange(len(p))[:,None],j),w)
tri=read(pr['indices']).reshape(-1,3);e=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0);l=np.linalg.norm(p[e[:,1]]-p[e[:,0]],axis=1);e=e[l>.008];l=l[l>.008]
def desc(i):
 out=[]
 for k,x in enumerate(skin['joints']):
  while x is not None:
   if x==skin['joints'][i]:out.append(k);break
   x=parent.get(x)
 return out
D=[desc(i) for i in range(len(names))]
def stress(v,i):
 q=p-G[i,:3,3];ww=v[:,D[i]].sum(1);ds=[]
 for axis in np.eye(3):
  for deg in [-25,25]:
   delta=Rotation.from_rotvec(axis*np.deg2rad(deg)).apply(q)-q;new=p+delta*ww[:,None];ds.append(np.linalg.norm(new[e[:,0]]-new[e[:,1]],axis=1)/l)
 return np.array(ds)
# Exact original position connectivity: identify the separate brim by measured
# source vertex inside its ring. It is a disconnected shell with 113 welded
# vertices, 418 source rows, all previously head or wing influence only.
q,iv=np.unique(np.round(p,6),axis=0,return_inverse=True)
e0=np.unique(np.sort(iv[np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]])],axis=1),axis=0)
mat=coo_matrix((np.ones(len(e0)),(e0[:,0],e0[:,1])),shape=(len(q),len(q)));component_count,c=connected_components(mat,directed=False)
at=np.array([.19342136,.7954145,-.04224172]);selected=np.argmin(np.linalg.norm(p-at,axis=1));brim=c[iv]==c[iv[selected]]
assert brim.sum()==418 and len(np.unique(iv[brim]))==113
head=names.index('Head');wr,wt=names.index('Wing_R'),names.index('WingTip_R')
assert np.max(np.abs(W[brim][:,[head,wr,wt]].sum(1)-1.))<1e-6
candidate=W.copy();candidate[brim]=0;candidate[brim,head]=1
base=np.stack([stress(W,i) for i in range(len(names))])
s=np.stack([stress(candidate,i) for i in range(len(names))])
# Brim is disconnected: changing rigid ownership must not introduce
# any severe edge outside, including head deformation.
assert not np.any((s>1.6)&(base<=1.6))
assert np.all(s.max(2)<=base.max(2)+.00002)
print('rigid brim',brim.sum(),'changed',np.count_nonzero(np.max(abs(candidate-W),axis=1)>1e-7),'head',np.sum(base[head]>1.6),np.sum(s[head]>1.6),'right wing',np.sum(base[wr]>1.6),np.sum(s[wr]>1.6))
# Distal wing membrane beyond the hat and basket, only where original wing
# authority is already present. Transfer the non-anatomical residual head
# authority toward the existing own wing mix; protect Thorax and all tools.
x,y,z=p.T
for side,sgn in [('R',1),('L',-1)]:
 wi=names.index('Wing_'+side);ti=names.index('WingTip_'+side);amount=candidate[:,wi]+candidate[:,ti]
 if side=='R':mask=(x>.30)&(y>.68)&(z>-.115)&(z<.025)&(amount>.35)&(candidate[:,head]>.001)&(~brim)
 else:mask=(x<-.24)&(y>.64)&(z<-.13)&(z>-.26)&(amount>.35)&(candidate[:,head]>.001)&(~brim)
 # Taper movement at geometric mask boundary, so no abrupt cutoff.
 print(side,'eligible wing rows',mask.sum())
 best=None;previous=candidate.copy();baseline=np.stack([stress(previous,i) for i in range(len(names))])
 for fact in [.25,.5,.75,1.0]:
  for taper in [.015,.035,.06]:
   sig=np.clip((x*sgn-(.30 if side=='R' else .24))/taper,0,1)
   fac=fact*sig*mask
   test=previous.copy();transfer=test[:,head]*fac
   test[:,head]-=transfer
   test[:,wi]+=np.divide(previous[:,wi],amount,out=np.zeros_like(amount),where=amount>0.)*transfer
   test[:,ti]+=np.divide(previous[:,ti],amount,out=np.zeros_like(amount),where=amount>0.)*transfer
   ts=np.stack([stress(test,i) for i in range(len(names))])
   if np.any((ts>1.6)&(baseline<=1.6)) or np.any(ts.max(2)>baseline.max(2)+.015):continue
   score=((ts>1.6).sum(),float(ts[wi].max()),float(ts[ti].max()))
   if best is None or score<best[0]:best=(score,test,fact,taper)
 if best:candidate=best[1];print('selected',side,best[0],best[2:])
 else:print('distal candidate rejected; retaining original',side)
s=np.stack([stress(candidate,i) for i in range(len(names))])
assert not np.any((s>1.6)&(base<=1.6)) and np.all(s.max(2)<=base.max(2)+.015)
changed=np.max(abs(candidate-W),axis=1)>1e-7
assert np.max(np.count_nonzero(candidate>1e-8,axis=1))<=4
assert np.max(abs(candidate.sum(1)-1))<1e-6
idx=np.argsort(-candidate,axis=1,kind='stable')[:,:4];val=np.take_along_axis(candidate,idx,axis=1)
j[changed]=idx[changed];w[changed]=val[changed]
original=np.frombuffer(raw[28+n:],np.uint8)
changed_bytes=np.flatnonzero(original!=np.frombuffer(data,np.uint8))
allowed=np.zeros(len(data),bool)
for key in ('JOINTS_0','WEIGHTS_0'):
 ac=d['accessors'][pr['attributes'][key]];bv=d['bufferViews'][ac['bufferView']]
 start=bv.get('byteOffset',0)+ac.get('byteOffset',0)
 allowed[start:start+bv['byteLength']]=True
assert np.all(allowed[changed_bytes])
print('changed bytes only original skin arrays',len(changed_bytes))
out.write_bytes(raw[:28+n]+bytes(data))
print('FINAL',int(changed.sum()),'rows; high edges',int((base>1.6).sum()),int((s>1.6).sum()))
for i in [head,names.index('Wing_L'),wr,names.index('WingTip_L'),wt]:print(names[i],base[i].max(),s[i].max(),(base[i]>1.6).sum(),(s[i]>1.6).sum())
