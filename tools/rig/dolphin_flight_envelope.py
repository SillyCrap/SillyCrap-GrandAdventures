"""Compare source-preserving new tracks against the old animated hull."""
import sys,json,struct
import numpy as np
from pathlib import Path
from scipy.spatial.transform import Rotation,Slerp
def read_file(p):
 b=Path(p).read_bytes();jl=struct.unpack_from('<I',b,12)[0];return json.loads(b[20:20+jl]),b[28+jl:]
def load(p):
 d,b=read_file(p)
 def rd(i):
  a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];n={'VEC3':3,'VEC2':2,'SCALAR':1,'VEC4':4,'MAT4':16}[a['type']]
  return np.frombuffer(b,dtype={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']],count=a['count']*n,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).copy().reshape(-1,n)
 a=d['meshes'][0]['primitives'][0]['attributes'];p=rd(a['POSITION']);joints=rd(a['JOINTS_0']);weights=rd(a['WEIGHTS_0']);skin=d['skins'][0];ib=rd(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
 base=[];parents={}
 for i,n in enumerate(d['nodes']):
  for c in n.get('children',[]):parents[c]=i
  if 'matrix' in n:
   m=np.array(n['matrix']).reshape(4,4).T
   scale=np.linalg.norm(m[:3,:3],axis=0);q=Rotation.from_matrix(m[:3,:3]/scale).as_quat();t=m[:3,3]
  else:
   t=np.array(n.get('translation',[0,0,0]));q=np.array(n.get('rotation',[0,0,0,1]));scale=np.array(n.get('scale',[1,1,1]))
  base.append([t,q,scale])
 fly=next(a for a in d['animations'] if a.get('name')=='fly');channels=[]
 for c in fly['channels']:
  s=fly['samplers'][c['sampler']];ts=rd(s['input']).reshape(-1);v=rd(s['output']);path=c['target']['path'];channels.append((c['target']['node'],path,ts,v))
 def pose(t):
  trs=[[a.copy() for a in v] for v in base]
  for n,path,ts,v in channels:
   if len(ts)==1:val=v[0]
   elif path=='rotation':val=Slerp(ts,Rotation.from_quat(v))(np.clip(t,ts[0],ts[-1])).as_quat()
   else:val=np.array([np.interp(t,ts,v[:,k]) for k in range(v.shape[1])])
   trs[n][{'translation':0,'rotation':1,'scale':2}[path]]=val
  glob={}
  def g(i):
   if i in glob:return glob[i]
   t,q,s=trs[i];m=np.eye(4);m[:3,:3]=Rotation.from_quat(q).as_matrix()*s;m[:3,3]=t
   glob[i]=g(parents[i])@m if i in parents else m;return glob[i]
  mat=np.array([g(n) for n in skin['joints']])@ib
  pts=np.column_stack([p,np.ones(len(p))]);out=np.zeros_like(pts)
  for k in range(4):out+=np.einsum('nij,nj->ni',mat[joints[:,k]],pts)*weights[:,k,None]
  return out[:,:3]
 return p,pose,max(ch[2][-1] for ch in channels)
if len(sys.argv)<3 or len(sys.argv)%2!=1:
 raise SystemExit("usage: flight_envelope.py ORIGINAL.glb AUGMENTED.glb [ORIGINAL.glb AUGMENTED.glb ...]")
for old,new in zip(sys.argv[1::2],sys.argv[2::2]):
 n=Path(old).name
 p,a,t=load(old);q,b,tb=load(new);assert np.array_equal(p,q)
 extent=np.zeros(6);max_delta=0;detail=None
 for fr in np.linspace(0,t,41):
  aa=a(fr);bb=b(fr);dist=np.linalg.norm(bb-aa,axis=1)
  if dist.max()>max_delta:max_delta=dist.max();detail=(fr,p[dist.argmax()].tolist(),aa[dist.argmax()].tolist(),bb[dist.argmax()].tolist())
  diff=np.r_[aa.min(0)-bb.min(0),bb.max(0)-aa.max(0)]
  extent=np.maximum(extent,diff)
 print(n,'max vertex motion delta model',round(max_delta,4),'scaled20 m',round(max_delta*20,3),'expanded axis meters @20x',np.round(extent*20,3),'worst',detail)
