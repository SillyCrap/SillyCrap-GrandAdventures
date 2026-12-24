"""Dense sampled glTF skin-strain and pose seam parity, native arrays."""
import math,sys,pathlib,json,numpy as np
from scipy.spatial.transform import Rotation as R,Slerp
p=pathlib.Path(sys.argv[1]);base=pathlib.Path(sys.argv[2]);d=json.loads(p.read_text())
B=[]
for b in d['buffers']:
 path=p.parent/b['uri']
 if not path.exists():path=base/b['uri']
 B.append(path.read_bytes())
def get(a):
 a=d['accessors'][a];v=d['bufferViews'][a['bufferView']];dim={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]
 return np.frombuffer(B[v['buffer']],dtype=dt,offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*dim).reshape(-1,dim)
pr=d['meshes'][0]['primitives'][0];attr=pr['attributes'];v=get(attr['POSITION']);I=get(pr['indices']).reshape(-1,3)
j=np.concatenate([get(attr[k]) for k in ('JOINTS_0','JOINTS_1')],axis=1)
w=np.concatenate([get(attr[k]) for k in ('WEIGHTS_0','WEIGHTS_1')],axis=1)
assert (w.sum(1)-1).max()<.003
skin=d['skins'][0];bind=get(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).copy()
nodes=d['nodes'];parent={j:i for i,n in enumerate(nodes) for j in n.get('children',[])}
def local(n,i,q,t,s):
 q=q.get(i,n.get('rotation',[0,0,0,1]));t=t.get(i,n.get('translation',[0,0,0]));s=s.get(i,n.get('scale',[1,1,1]))
 m=np.eye(4);m[:3,:3]=R.from_quat(q).as_matrix()@np.diag(s);m[:3,3]=t;return m
def pose(q={},t={},s={}):
 G={}
 def m(i):
  if i not in G:G[i]=(m(parent[i]) if i in parent else np.eye(4))@local(nodes[i],i,q,t,s)
  return G[i]
 M=np.array([m(i) for i in skin['joints']])@bind
 # Native arrays and linear skin using eight exported influences.
 out=np.zeros_like(v,dtype=np.float64)
 for k in range(j.shape[1]):
  A=M[j[:,k]]
  out+=(np.einsum('nij,nj->ni',A[:,:3,:3],v)+A[:,:3,3])*w[:,k,None]
 return out
neutral=pose();print('neutral deviation',np.linalg.norm(neutral-v,axis=1).max(),flush=True)
edges=np.concatenate([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]);L=np.linalg.norm(neutral[edges[:,0]]-neutral[edges[:,1]],axis=1);good=L>=.002
edges=edges[good];L=L[good]
for a in d['animations']:
 channels=[]
 for ch in a['channels']:
  sa=a['samplers'][ch['sampler']];tim=get(sa['input']).ravel();val=get(sa['output']);kind=ch['target']['path'];i=ch['target']['node']
  interp=Slerp(tim,R.from_quat(val)) if kind=='rotation' else None
  channels.append((i,tim,val,kind,interp))
 n=21;frames=[];first=None
 for t in np.linspace(max(c[1][0] for c in channels),min(c[1][-1] for c in channels),n):
  vals={'rotation':{},'translation':{},'scale':{}}
  for i,tim,val,kind,interp in channels:
   vals[kind][i]=interp(t).as_quat() if interp else np.array([np.interp(t,tim,val[:,k]) for k in range(val.shape[1])])
  p=pose(vals['rotation'],vals['translation'],vals['scale'])
  if first is None:first=p.copy()
  r=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1)/L
  badhi=r>1.6;badlo=r<.6;bad=badhi|badlo; badpoints=neutral[edges[(bad)].ravel()]
  frame=dict(t=float(t),max_ratio=float(r.max()),min_ratio=float(r.min()),over=int(badhi.sum()),under=int(badlo.sum()),motion=float(np.linalg.norm(p-neutral,axis=1).max()))
  if len(badpoints):frame['bad_min']=badpoints.min(0).tolist();frame['bad_max']=badpoints.max(0).tolist()
  frames.append(frame);print(a['name'],frame,flush=True)
 print('LOOP_CLOSURE',float(np.linalg.norm(p-first,axis=1).max()),a['name'],flush=True)
 print('SUMMARY',a['name'],'samples',n,'edges',len(edges),'stretch',sum(f['over'] for f in frames),'collapse',sum(f['under'] for f in frames),'max_ratio',max(f['max_ratio'] for f in frames),'min_ratio',min(f['min_ratio'] for f in frames),'motion',max(f['motion'] for f in frames),flush=True)
