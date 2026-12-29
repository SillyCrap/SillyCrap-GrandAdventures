from pathlib import Path
import json,re,sys,numpy as np
from scipy.spatial.transform import Rotation
p=Path(sys.argv[1] if len(sys.argv)>1 else '.').resolve()/'assets/models/dimension_capture/beasts/phantom_blizzard_fox'
g=p/'rig/phantom_blizzard_fox_rig.gltf';d=json.loads(g.read_text())
raw=[(g.parent/b['uri']).read_bytes() for b in d['buffers']]
def arr(i):
 a=d['accessors'][i];b=d['bufferViews'][a['bufferView']];n={'VEC4':4,'VEC3':3,'VEC2':2,'SCALAR':1,'MAT4':16}[a['type']];dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]
 start=b.get('byteOffset',0)+a.get('byteOffset',0)
 return np.frombuffer(raw[b['buffer']],dtype=dt,count=a['count']*n,offset=start).reshape(-1,n)
a=d['meshes'][0]['primitives'][0]['attributes'];v=arr(a['POSITION']).astype(float);j=np.concatenate([arr(a['JOINTS_0']),arr(a['JOINTS_1'])],axis=1);w=np.concatenate([arr(a['WEIGHTS_0']),arr(a['WEIGHTS_1'])],axis=1)
idx=arr(d['meshes'][0]['primitives'][0]['indices']).reshape(-1,3);edges=np.concatenate([idx[:,[0,1]],idx[:,[1,2]],idx[:,[2,0]]])
lens=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
skin=d['skins'][0];ids=skin['joints'];names=[d['nodes'][i]['name'] for i in ids];by={n:i for i,n in enumerate(names)}
parent={ci:i for i,n in enumerate(d['nodes']) for ci in n.get('children',[])}
IB=arr(skin['inverseBindMatrices']).astype(float).reshape(-1,4,4).transpose(0,2,1)
tres=(p/'motion_review/huli_jing_phantom_combat_motion_review.tres').read_text()
resid=re.search(r'&"Huli Jing — Right Phantom Plume Sweep Study": SubResource\("([^"]+)"\)',tres)[1]
sec=tres.split('[sub_resource type="Animation" id="'+resid+'"]')[1].split('[sub_resource',1)[0].split('[resource]',1)[0]
track={}
for n in range(135):
 typ=re.search(rf'^tracks/{n}/type = "([^"]+)"',sec,re.M)[1]
 name=re.search(rf'^tracks/{n}/path = NodePath\("[^"]+:([^"]+)"\)',sec,re.M)[1]
 keys=re.search(rf'^tracks/{n}/keys = PackedFloat32Array\(([^\n]+)\)',sec,re.M)[1]
 val=np.fromstring(keys,sep=',').reshape(-1,6 if typ=='rotation_3d' else 5)
 track[(name,typ)]=val
def pose(t):
 L={}
 for n in names:
  def value(typ):
   vals=track[n,typ];k=np.argmin(abs(vals[:,0]-t));return vals[k,2:]
  m=np.eye(4);m[:3,:3]=Rotation.from_quat(value('rotation_3d')).as_matrix()@np.diag(value('scale_3d'));m[:3,3]=value('position_3d');L[ids[by[n]]]=m
 G={}
 def get(i):
  if i not in G:
   q=L[i];par=parent.get(i)
   G[i]=get(par)@q if par in L else q
  return G[i]
 S=np.stack([get(i) for i in ids])@IB
 out=np.zeros_like(v)
 for k in range(8):
  M=S[j[:,k]];out+=(np.einsum('nij,nj->ni',M[:,:3,:3],v)+M[:,:3,3])*w[:,k,None]
 return out
for t in [.57,.76,.94]:
 p=pose(t);ratio=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1)/np.maximum(lens,1e-9);ok=lens>=.002;inds=np.flatnonzero(ok);worst=inds[np.argsort(ratio[ok])[:8]]
 print('OFFLINE EXACT SOURCE DIAGNOSTIC',t,'min',ratio[ok].min(),'max',ratio[ok].max(),'compressed',np.sum(ratio[ok]<.6))
 for k in worst:
  a,b=edges[k]
  print('edge',round(float(lens[k]),6),'ratio',round(float(ratio[k]),5),'source',v[a],v[b])
  for i in (a,b):print([(names[j[i,k]],round(float(w[i,k]),3)) for k in np.argsort(w[i])[::-1] if w[i,k]>.015])
