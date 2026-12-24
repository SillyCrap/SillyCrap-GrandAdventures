"""Local weight-continuity repair for larger periodic motion on verified Xianhe.
Only motion variant weights/joints are added; existing first rig untouched.
Geometry and the original texture remain byte-identical references.
"""
import sys, pathlib, json, numpy as np
from scipy.spatial.transform import Rotation as R,Slerp
from scipy.sparse import coo_matrix
p=pathlib.Path(sys.argv[1]);base=pathlib.Path(sys.argv[2]);d=json.loads(p.read_text())
B=[]
for b in d['buffers']:
 path=p.parent/b['uri']
 if not path.exists():path=base/b['uri']
 B.append(path.read_bytes())
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dim={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]
 return np.frombuffer(B[v['buffer']],dtype=dt,offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*dim).reshape(-1,dim)
pr=d['meshes'][0]['primitives'][0];attr=pr['attributes'];V=get(attr['POSITION']);I=get(pr['indices']).reshape(-1,3)
J=np.concatenate([get(attr[k]) for k in ('JOINTS_0','JOINTS_1')],axis=1)
W=np.concatenate([get(attr[k]) for k in ('WEIGHTS_0','WEIGHTS_1')],axis=1)
skin=d['skins'][0];bind=get(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).copy()
nodes=d['nodes'];parent={j:i for i,n in enumerate(nodes) for j in n.get('children',[])}
# Identical spatial vertex rows have identical intended skin. Weld only
# the weighting domain, never source geometry, normals, UV or indices.
keys,first,inv=np.unique(np.round(V*1e6).astype(np.int32),axis=0,return_inverse=True,return_index=True)
v=V[first].astype(np.float64);N=len(v);K=len(skin['joints'])
cnt=np.bincount(inv,minlength=N);WW=np.zeros((N,K),np.float32)
for k in range(J.shape[1]):np.add.at(WW,(inv,J[:,k]),W[:,k]/cnt[inv])
WW/=WW.sum(1,keepdims=True)
initial=WW.copy();changed=np.zeros(N,bool)
e=np.concatenate([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]);edges=np.unique(np.sort(inv[e],axis=1),axis=0);edges=edges[edges[:,0]!=edges[:,1]]
L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);mask=L>=.002;E=edges[mask];L0=L[mask]
row=np.r_[edges[:,0],edges[:,1]];col=np.r_[edges[:,1],edges[:,0]]
EW=np.tile(1/np.maximum(.0025,L),2);den=np.bincount(row,weights=EW,minlength=N)
A=coo_matrix((EW/den[row],(row,col)),shape=(N,N)).tocsr().astype(np.float32)
def matrix(q={},t={},s={}):
 G={}
 def m(i):
  if i not in G:
   n=nodes[i];M=np.eye(4);M[:3,:3]=R.from_quat(q.get(i,n.get('rotation',[0,0,0,1]))).as_matrix()@np.diag(s.get(i,n.get('scale',[1,1,1])));M[:3,3]=t.get(i,n.get('translation',[0,0,0]))
   G[i]=(m(parent[i]) if i in parent else np.eye(4))@M
  return G[i]
 return np.array([m(i) for i in skin['joints']])@bind
def top8(w):
 j=np.argpartition(w,-8,axis=1)[:,-8:];vals=np.take_along_axis(w,j,1);vals/=vals.sum(1,keepdims=True)
 return j,vals
def pose(M,j,w):
 out=np.zeros_like(v,dtype=np.float64)
 for k in range(j.shape[1]):
  S=M[j[:,k]]
  out+=(np.einsum('nij,nj->ni',S[:,:3,:3],v)+S[:,:3,3])*w[:,k,None]
 return out
mat=[]
for a in d['animations'][-2:]:
 channels=[]
 for ch in a['channels']:
  sa=a['samplers'][ch['sampler']];tim=get(sa['input']).ravel();val=get(sa['output']);kind=ch['target']['path'];i=ch['target']['node']
  interp=Slerp(tim,R.from_quat(val)) if kind=='rotation' else None
  channels.append((i,tim,val,kind,interp))
 for t in np.linspace(0,min(c[1][-1] for c in channels),21):
  vals={'rotation':{},'translation':{},'scale':{}}
  for i,tim,val,kind,interp in channels:vals[kind][i]=interp(t).as_quat() if interp else np.array([np.interp(t,tim,val[:,k]) for k in range(val.shape[1])])
  mat.append(matrix(vals['rotation'],vals['translation'],vals['scale']))
neutral=pose(matrix(),*top8(WW));L0=np.linalg.norm(neutral[E[:,0]]-neutral[E[:,1]],axis=1)
def assess(w,threshold=(.6,1.6)):
 j,ws=top8(w);bad=np.zeros(N,bool);counts=[0,0];worst=[100,0];motions=[]
 for M in mat:
  p=pose(M,j,ws);r=np.linalg.norm(p[E[:,0]]-p[E[:,1]],axis=1)/L0
  over=r>threshold[1];under=r<threshold[0]
  bad[E[(over|under)].ravel()]=True
  counts[0]+=int((r>1.6).sum());counts[1]+=int((r<.6).sum())
  worst=[min(worst[0],float(r.min())),max(worst[1],float(r.max()))];motions.append(float(np.linalg.norm(p-neutral,axis=1).max()))
 return bad,counts,worst,max(motions)
for i in range(7):
 bad,counts,worst,motion=assess(WW,(.72,1.42))
 print('PASS',i,'SEVERE',counts,'WORST',worst,'MOTION',motion,'NEAR',bad.sum(),flush=True)
 if sum(counts)==0 and i>0:break
 region=bad.copy()
 for hop in range(5+i):
  region |= A@region.astype(np.float32)>0
 changed|=region
 prev=WW.copy()
 for it in range(10+i*2):
  q=A@WW
  # Preserve source exterior and continuously blend local weights toward
  # adjacency; no global normalization changes beyond target neighborhood.
  WW[region]=.12*prev[region]+.20*WW[region]+.68*q[region]
  WW[region]/=WW[region].sum(1,keepdims=True)
 if not region.any():break
print('CHANGED_WELDED',int(changed.sum()),'RAW_ROWS',int(changed[inv].sum()),flush=True)
bad,counts,worst,motion=assess(WW)
if sum(counts):raise SystemExit('still severe; no export')
# Preserve original bytes for every untouched vertex, only replace affected
# raw rows by the normalized top-eight welded weights.
j=J.copy();w=W.copy();rows=np.flatnonzero(changed[inv]);j2,w2=top8(WW[inv[rows]])
sort=np.argsort(-w2,axis=1);j2=np.take_along_axis(j2,sort,1);w2=np.take_along_axis(w2,sort,1)
j[rows]=j2.astype(j.dtype);w[rows]=w2.astype(w.dtype)
# glTF separate standard bufferViews, no runtime reconstruction. Original
# four rig buffers remain referenced exactly; modified skin attributes use
# new native buffers so original sibling rig remains untouched.
for suffix,arr,keys in [('joints',j,['JOINTS_0','JOINTS_1']),('weights_0',w[:,:4],['WEIGHTS_0']),('weights_1',w[:,4:],['WEIGHTS_1'])]:
 fn=p.stem+'_'+suffix+'.bin';raw=bytearray();bi=len(d['buffers'])
 for k,key in enumerate(keys):
  piece=np.ascontiguousarray(arr[:,k*4:(k+1)*4] if suffix=='joints' else arr)
  while len(raw)%4:raw.append(0)
  off=len(raw);raw.extend(piece.tobytes());vi=len(d['bufferViews']);d['bufferViews'].append(dict(buffer=bi,byteOffset=off,byteLength=piece.nbytes,target=34962))
  old=d['accessors'][attr[key]];new=dict(old,bufferView=vi);new.pop('byteOffset',None);attr[key]=len(d['accessors']);d['accessors'].append(new)
 d['buffers'].append(dict(uri=fn,byteLength=len(raw)));(p.parent/fn).write_bytes(raw)
p.write_text(json.dumps(d,indent=2));print('REFINED',counts,worst,motion,flush=True)
