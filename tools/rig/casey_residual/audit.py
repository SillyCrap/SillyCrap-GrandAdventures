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
def metrics(p,w,e,l):
 keys=[];ds=[];af=[]
 for bone in ['casey_withers','casey_upper_neck','casey_mane','casey_mane_back','casey_forelock','head','neck']:
  pivot=R[ns.index(bone),:3,3];aff=np.zeros(len(ns));aff[affected(bone)]=1
  for axis in range(3):
   for angle in [25,-25]:
    r=Rotation.from_rotvec(np.eye(3)[axis]*np.deg2rad(angle)).as_matrix()
    ds.append((p-pivot)@r.T+pivot-p);af.append(aff);keys.append((bone,axis,angle))
 ds=np.array(ds);af=np.array(af);scores=w@af.T;pose=p[None,:,:]+ds*scores.T[:,:,None];u,v=e.T
 rat=np.linalg.norm(pose[:,u]-pose[:,v],axis=-1)/l[None,:]
 return keys,ds,af,rat
if __name__=="__main__":
 print('exact nodes, skins, clips',len(g['nodes']),len(ns),len(g['animations']))
 for mi,pi in [(0,0),(0,1),(0,2),(0,3),(2,0)]:
  p,n,f,w,e,l=get_surface(mi,pi);keep=l>.008;e=e[keep];l=l[keep]
  if not len(e):continue
  keys,ds,af,rat=metrics(p,w,e,l);print('surface',mi,pi,'verts',len(p),'total severe',np.sum(rat>1.6),'max',rat.max())
  for k,rr in zip(keys,rat):
   if rr.max()>1.6:
    order=np.argsort(rr)[-3:][::-1];print(k,'peak',rr.max(),'severe',sum(rr>1.6),':')
    for i in order[:min(3,sum(rr>1.6))]:
     u,v=e[i];print('edge',u,v,'len',round(l[i],4),'p',p[[u,v]].round(4).tolist(),'weights',[[[ns[j],round(w[z,j],3)] for j in np.flatnonzero(w[z]>1e-6)] for z in [u,v]])
