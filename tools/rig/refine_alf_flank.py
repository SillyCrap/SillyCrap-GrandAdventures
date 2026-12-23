"""Repair measured flank attachment jumps, not anatomy or grip. Exact preimage required."""
import struct,json,hashlib,sys
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.spatial.transform import Rotation
source,out=map(Path,sys.argv[1:3]);raw=source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="5978122a1dde904447f51b7a5330bfd710273763"
ln=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+ln]);buf=bytearray(raw[28+ln:]);A=g['accessors'];B=g['bufferViews']
def read(i):
 a=A[i];b=B[a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];t=np.dtype({5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]);return np.ndarray((a['count'],k),dtype=t,buffer=buf,offset=b.get('byteOffset',0)+a.get('byteOffset',0),strides=(b.get('byteStride',k*t.itemsize),t.itemsize))
skin=g['skins'][0];ns=[g['nodes'][n]['name'] for n in skin['joints']];assert len(ns)==22
rest=np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
parent={c:i for i,n in enumerate(g['nodes']) for c in n.get('children',[])}
def affected(b):
 i=ns.index(b);aa=[]
 for k,n in enumerate(skin['joints']):
  while n in parent and n!=skin['joints'][i]:n=parent[n]
  if n==skin['joints'][i]:aa.append(k)
 return aa
pr=g['meshes'][0]['primitives'][0];at=pr['attributes'];p,j,w=map(read,[at['POSITION'],at['JOINTS_0'],at['WEIGHTS_0']]);tri=read(pr['indices']).reshape(-1,3);N=len(p)
weights=np.zeros((N,len(ns)))
for k in range(4):np.add.at(weights,(np.arange(N),j[:,k]),w[:,k])
orig=weights.copy()
rawedges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),1),axis=0);edge_len=np.linalg.norm(p[rawedges[:,0]]-p[rawedges[:,1]],axis=1)
e=rawedges[edge_len>.008];el=edge_len[edge_len>.008];u,v=e.T
# Stress all original and newly fitted controls to preserve previously repaired controls.
deltas=[];af=[];keys=[]
for bone in ns[1:]:
 for axis in range(3):
  for angle in [25,-25]:
   R=Rotation.from_rotvec(np.eye(3)[axis]*np.deg2rad(angle)).as_matrix();pivot=rest[ns.index(bone),:3,3]
   deltas.append((p-pivot)@R.T+pivot-p);a=np.zeros(len(ns));a[affected(bone)]=1;af.append(a);keys.append((bone,axis,angle))
deltas=np.array(deltas,dtype=np.float32);af=np.array(af)
def metrics(candidate):
 ds=candidate@af.T;pos=p[None,:,:]+deltas*ds.T[:,:,None];ratios=np.linalg.norm(pos[:,u]-pos[:,v],axis=2)/el[None,:]
 return ratios.max(1),(ratios>1.6).sum(1),ratios
basemax,basecounts,baserat=metrics(orig)
# Only same-weight duplicate UV corners are joined.
gp,gi=np.unique(np.column_stack((np.round(p,6),np.round(orig,6))),axis=0,return_inverse=True);K=len(gp);gw=gp[:,3:];gp=gp[:,:3]
ge=np.unique(np.sort(gi[rawedges],axis=1),axis=0);ge=ge[ge[:,0]!=ge[:,1]];gl=np.maximum(np.linalg.norm(gp[ge[:,0]]-gp[ge[:,1]],axis=1),.001);r,c=ge.T
G=coo_matrix((np.r_[gl,gl],(np.r_[r,c],np.r_[c,r])),shape=(K,K)).tocsr()
M=coo_matrix((np.r_[1/gl,1/gl],(np.r_[r,c],np.r_[c,r])),shape=(K,K)).tocsr();M=diags(1/np.maximum(np.asarray(M.sum(1)).ravel(),1e-8))@M
x,y,z=gp.T
# Measured rear edge of left front leg, opposite front leg leakage onto rear torso.
domain=(y>.265)&(y<.41)&(z>-.18)&(z<.025)&(abs(x)<.20)
sel=[i for i,k in enumerate(keys) if k[0] in ['frontupper.L','frontupper.R','chest','backupper.L','backupper.R']]
seed=np.unique(gi[e[np.max(baserat[sel],axis=0)>1.65]]);seed=seed[domain[seed]]
dist=dijkstra(G,indices=seed,min_only=True)
best=None
for radius in [.035,.05,.07,.09]:
 for strength in [.15,.25,.4,.55,.7]:
  m=domain*np.clip(1-dist/radius,0,1)*strength
  nw=gw.copy()
  for _ in range(3):nw=(nw*(1-m[:,None])+m[:,None]*(M@nw))
  cand=nw[gi];top=np.argsort(-cand,axis=1,kind='stable')[:,:4];tw=np.take_along_axis(cand,top,axis=1);tw/=np.maximum(tw.sum(1)[:,None],1e-9)
  cc=np.zeros_like(orig);np.put_along_axis(cc,top,tw,axis=1);cc[m[gi]==0]=orig[m[gi]==0]
  mx,ct,_=metrics(cc);score=(ct[sel].sum(),mx[sel].sum())
  if np.any(mx>basemax+.012) or np.any(ct>basecounts):continue
  if best is None or score<best[0]:best=(score,cc,mx,ct,radius,strength)
if best is None:raise RuntimeError('No safe candidate')
_,cc,mx,ct,radius,strength=best
change=np.max(abs(cc-orig),axis=1)>1e-6
print('domain',sum(change),'chosen',radius,strength,'total severe',basecounts.sum(),ct.sum())
for i,key in enumerate(keys):
 if abs(mx[i]-basemax[i])>.02 or ct[i]!=basecounts[i]:print(key,round(basemax[i],3),round(mx[i],3),basecounts[i],ct[i])
top=np.argsort(-cc[change],axis=1,kind='stable')[:,:4];tw=np.take_along_axis(cc[change],top,axis=1);j[change]=top;w[change]=tw
assert np.max(abs(w.sum(1)-1))<2e-5
out.write_bytes(raw[:28+ln]+buf)
