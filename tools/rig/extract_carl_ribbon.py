#!/usr/bin/env python3
"""Extract Carl's actual award badge/tails from the original mesh.
Whole disconnected welded shell, no surgery to cow skin, source triangle
attributes unchanged except intentional tail skin. One fitted independent
head-child pivot with modest outward, cyclic flutter in all nine original clips.
Usage: python extract_carl_ribbon.py original.glb candidate.glb
"""
import sys,struct,json,hashlib,copy
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial.transform import Rotation
from pathlib import Path
source,out=map(Path,sys.argv[1:]);raw=source.read_bytes()
def sha(raw):return hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()
assert sha(raw)=='eceb80ecd96eb4df57497e0fd2ddb76b61c6ac16'
n,typ=struct.unpack_from('<II',raw,12);assert typ==0x4e4f534a
d=json.loads(raw[20:20+n]);data=bytearray(raw[n+28:]);assert len(data)==struct.unpack_from('<I',raw,n+20)[0]
old=bytes(data)
p=d['meshes'][0]['primitives'][0];attr=p['attributes']
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]
 assert 'byteStride' not in v and 'sparse' not in a
 return np.frombuffer(old,dtype=dt,offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*k).reshape(-1,k)
def append(a,arr,target=None):
 a=copy.deepcopy(a)
 while len(data)%4:data.append(0)
 start=len(data);buf=arr.tobytes();data.extend(buf)
 a.pop('byteOffset',None);a['bufferView']=len(d['bufferViews']);a['count']=len(arr)
 for k,f in [('min',np.min),('max',np.max)]:
  if k in a:a[k]=f(arr,axis=0).tolist()
 v={'buffer':0,'byteOffset':start,'byteLength':len(buf)}
 if target is not None:v['target']=target
 d['bufferViews'].append(v);i=len(d['accessors']);d['accessors'].append(a);return i
def clone(i,arr):return append(d['accessors'][i],arr,d['bufferViews'][d['accessors'][i]['bufferView']].get('target'))
P,J,W=map(get,[attr['POSITION'],attr['JOINTS_0'],attr['WEIGHTS_0']]);F=get(p['indices']).reshape(-1,3)
XYZ,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);wf=inv[F]
E=np.concatenate((wf[:,[0,1]],wf[:,[1,2]],wf[:,[2,0]]))
nc,L=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(XYZ),len(XYZ))),directed=False)
tc=np.bincount(L[wf[:,0]]);assert set(tc)=={7643,300}
mask=tc[L[wf[:,0]]]==300;rows=np.unique(F[mask]);assert len(rows)==484 and len(np.unique(inv[rows]))==152
assert np.all(J[rows,0]==4) and np.all(W[rows,0]==1.) and np.all(W[rows,1:]==0.)
skin=d['skins'][0];assert skin['joints'][4]==0 and len(skin['joints'])==17
new_joint_id=len(skin['joints']);node_id=len(d['nodes'])
ib=get(skin['inverseBindMatrices']).reshape((-1,4,4)).transpose(0,2,1).astype(float)
head=np.linalg.inv(ib[4]);pivot=np.array([-.155,.666,.414])
local=ib[4]@np.r_[pivot,1.]
node={'name':'carl_ribbon_flutter','translation':local[:3].tolist()}
d['nodes'].append(node);d['nodes'][0]['children'].append(node_id);skin['joints'].append(node_id)
child_bind=head.copy();child_bind[:3,3]=pivot
new_ib=np.concatenate((ib,np.linalg.inv(child_bind)[None])).transpose(0,2,1).reshape(-1,16).astype('<f4')
skin['inverseBindMatrices']=clone(skin['inverseBindMatrices'],new_ib)
# Real ribbon tails below the rosette fade toward new free-tail pivot.
t=np.clip((.666-P[rows,1])/(.666-.63),0,1)
t=t*t*(3-2*t)
print("tail counts",np.count_nonzero(t>.99), np.count_nonzero(t<.01), np.count_nonzero(t));assert np.count_nonzero(t>.99)>=24 and np.count_nonzero(t<.01)>=180
rj=J[rows].copy();rw=W[rows].copy()
rj[:,0]=4;rj[:,1]=new_joint_id;rw[:,0]=1-t;rw[:,1]=t
# Exact author source triangles. No organic triangles or normals edited.
def piece(choose,is_ribbon):
 f=F[choose];use,remap=np.unique(f,return_inverse=True);remap=remap.astype(F.dtype).reshape(-1,1)
 assert np.array_equal(use[remap.reshape(-1,3)],f)
 a={}
 for key,i in attr.items():
  arr=get(i)[use]
  if is_ribbon and key=='JOINTS_0':arr=rj
  if is_ribbon and key=='WEIGHTS_0':arr=rw
  a[key]=clone(i,arr)
 result=copy.deepcopy(p);result['attributes']=a;result['indices']=clone(p['indices'],remap);return result
d['meshes'][0]['primitives']=[piece(~mask,False)]
mi=len(d['meshes']);d['meshes'].append({'name':'CarlChampionRibbon','primitives':[piece(mask,True)]})
ni=len(d['nodes']);d['nodes'].append({'name':'CarlChampionRibbon','mesh':mi,'skin':0});d['nodes'][15]['children'].append(ni)
# Preserve all old channels and samplers; add bounded one-direction outward
# oscillation about mesh Z directed outward from the left cheek, not through it.
axis=ib[4,:3,:3]@np.array([0,0,-1.]);axis/=np.linalg.norm(axis)
angles={'idle':5,'sit':3,'crouch':5,'air':10,'act':11,'fidget':8,'special':12,'walk':9,'run':12}
for anim in d['animations']:
 s=anim['samplers'][0];times=get(s['input']).ravel();start=float(times[0]);end=float(times[-1]);assert end>start
 # begin at rest as original clips do, return exactly to rest at loop seam
 time=np.linspace(start,end,17,dtype='<f4').reshape(-1,1)
 phase=np.linspace(0,np.pi*4,17);deg=angles[anim['name']]*(.5-.5*np.cos(phase))
 rots=Rotation.from_rotvec(np.deg2rad(deg)[:,None]*axis[None]).as_quat().astype('<f4')
 assert np.all(np.isfinite(rots))
 it=append({'componentType':5126,'count':17,'type':'SCALAR','min':[],'max':[]},time)
 iq=append({'componentType':5126,'count':17,'type':'VEC4'},rots)
 si=len(anim['samplers']);anim['samplers'].append({'input':it,'output':iq,'interpolation':'LINEAR'});anim['channels'].append({'sampler':si,'target':{'node':node_id,'path':'rotation'}})
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data)
assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('Exact triangles 7643+300; original binary prefix, all source channels kept; shell tail weighted rows:',int(np.count_nonzero(t)), 'source bone count 18; sha',sha(result))
