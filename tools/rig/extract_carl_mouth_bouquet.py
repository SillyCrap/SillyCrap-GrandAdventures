#!/usr/bin/env python3
"""Extract Carl's original flower-and-stem geometry with semantic UV seeds,
welded edge min-cut and six real attachment contours. Preserve all source
positions, normals, UVs, materials, weights at the stem contacts and original
authored animations. Two synchronized head/jaw-child sway controls preserve
each original inherited parent transform when their own movement is neutral.
Only perform the audited exact source extraction; no invented petals or lips.
Usage: python extract_carl_mouth_bouquet.py source.glb candidate.glb
"""
import sys,struct,json,hashlib,copy
from io import BytesIO
from pathlib import Path
from collections import Counter
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components,maximum_flow,breadth_first_order,dijkstra
from scipy.spatial.transform import Rotation
source,out=map(Path,sys.argv[1:]);raw=source.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='08ce0a93ef4c92b13246120aa7645aeaf9b206f7'
n,typ=struct.unpack_from('<II',raw,12);assert typ==0x4e4f534a
d=json.loads(raw[20:20+n]);data=bytearray(raw[n+28:]);assert len(data)==struct.unpack_from('<I',raw,n+20)[0];old=bytes(data)
p=d['meshes'][0]['primitives'][0];attr=p['attributes']
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]
 assert 'sparse' not in a
 return np.ndarray((a['count'],k),dtype=dt,buffer=old,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*np.dtype(dt).itemsize),np.dtype(dt).itemsize))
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
P,UV,J,W=map(get,[attr['POSITION'],attr['TEXCOORD_0'],attr['JOINTS_0'],attr['WEIGHTS_0']]);F=get(p['indices']).reshape(-1,3);C=P[F].mean(1)
XYZ,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);wf=inv[F];count=len(F)
# UV samples distinguish stems, gold centers and pink lips. White petals
# cannot be classified by color alone; fill their enclosed edge components.
v=d['bufferViews'][d['images'][0]['bufferView']];img=np.asarray(Image.open(BytesIO(old[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB'));uv=UV[F].mean(1);xy=np.clip((uv*np.array([img.shape[1],img.shape[0]])).astype(int),0,[img.shape[1]-1,img.shape[0]-1]);color=img[xy[:,1],xy[:,0]].astype(float)/255.
R,G,B=color.T;roi=(C[:,2]>.485)&(C[:,1]>.49)&(C[:,1]<.665)&(abs(C[:,0])<.215)
green=roi&(G>R*.94)&(G>B*1.18)&(G-R>-.055);yellow=roi&(R>.63)&(G>.50)&(G>R*.65)&(B<.38)
edgeface={}
for i,f in enumerate(wf):
 for a,b in zip(f,np.roll(f,-1)):
  e=tuple(sorted((int(a),int(b))));edgeface.setdefault(e,[]).append(i)
pairs=np.array([(i,j) for faces in edgeface.values() for i in faces for j in faces if i<j],int)
def comps(mask):
 pairs2=pairs[mask[pairs[:,0]]&mask[pairs[:,1]]];_,l=connected_components(coo_matrix((np.ones(len(pairs2)),(pairs2[:,0],pairs2[:,1])),shape=(count,count)),directed=False);return l
def fill(mask):
 l=comps(~mask);main=np.argmax(np.bincount(l[~mask]));return mask|(l!=main)&(~mask)
seed=fill(green|yellow)
stronggreen=roi&(G>R*1.08)&(G>B*1.28)&(G-R>.045);strongflower=roi&(G>R*.65)&(R>.63)&(G>.50)&(B<.42)
pink=roi&(R>G*1.22)&(R>B*1.15)&(R>.48)
area=.5*np.linalg.norm(np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]),axis=1);coarse=roi&(area>2.8e-4)&~stronggreen&~strongflower
coarse&=~((np.abs(C[:,0]-.045)>.075)&(C[:,2]>.55))
adj=[];cost=[]
for (a,b),faces in edgeface.items():
 for i in faces:
  for j in faces:
   if i<j:
    adj.append((i,j));dist=np.linalg.norm(XYZ[b]-XYZ[a])
    cost.append(max(.2,min(3.,dist/.009))*(.35+.65*np.exp(-np.linalg.norm(color[i]-color[j])/.23)))
adj=np.array(adj,int);cost=np.array(cost)
pos=np.where(seed,2.4,.3);neg=np.where(seed,.3,2.7)
pos[stronggreen|strongflower]=15;neg[stronggreen|strongflower]=0
neg[pink|coarse]=20;pos[pink|coarse]=0;neg[~roi]=10000;pos[~roi]=0
# Keep the green stem-root triangle 5524 attached at its physical grip: the
# adjacent edge was already a severely stretched source jaw edge; cutting
# there duplicates it. The next reviewed boundary leaves both triangles on
# the fixed side and preserves the other foliage silhouette.
neg[5524]=10000;pos[5524]=0
src=count;sink=count+1;e0=np.concatenate((adj[:,0],adj[:,1],np.full(count,src),np.arange(count)));e1=np.concatenate((adj[:,1],adj[:,0],np.arange(count),np.full(count,sink)))
# Exact reviewed smooth cut: minimize texture-discontinuous short edge
# contours, fill residual isolated petal fragments, reject a lip-colored cut.
cap=np.rint(1024*np.concatenate((cost*25,cost*25,pos,neg))).astype(np.int64)
graph=coo_matrix((cap,(e0,e1)),shape=(count+2,count+2)).tocsr();flow=maximum_flow(graph,src,sink).flow
residual=graph-flow;residual.data=np.where(residual.data>0,residual.data,0);residual.eliminate_zeros()
reach=breadth_first_order(residual,src,directed=True,return_predecessors=False);sel=np.zeros(count+2,bool);sel[reach]=True;sel=fill(sel[:count])
assert sel.sum()==1943 and len(np.unique(comps(sel)[sel]))==1
rows=np.unique(F[sel]);shared=np.intersect1d(np.unique(wf[sel]),np.unique(wf[~sel]))
bd=[edge for edge,faces in edgeface.items() if any(sel[i] for i in faces) and any(not sel[i] for i in faces)]
assert len(rows)==3007 and len(shared)==60 and Counter(Counter(x for edge in bd for x in edge).values())=={2:60}
# Six physically connected contours in the original held-stem geometry.
bd=np.asarray(bd);_,l=connected_components(coo_matrix((np.ones(len(bd)),(bd[:,0],bd[:,1])),shape=(len(XYZ),len(XYZ))),directed=False)
assert sorted(Counter(l[shared]).values())==[3,3,3,4,6,41]
skin=d['skins'][0];assert len(skin['joints'])==19
names=[d['nodes'][i]['name'] for i in skin['joints']]
assert names[4]=='head' and names[14]=='carl_jaw'
full=np.zeros((len(P),19));np.add.at(full,(np.arange(len(P))[:,None],J),W)
for u in shared:
 q=np.flatnonzero(inv==u);assert np.max(full[q].max(0)-full[q].min(0))==0
assert set(np.flatnonzero(np.max(full[rows],axis=0)>.000001))<={3,4,14}
# Geodesic taper from the actual stem grip; all contact rows retain exact
# original weights, including duplicates, and all neck authority is retained.
edges=np.unique(np.sort(np.concatenate((wf[sel][:,[0,1]],wf[sel][:,[1,2]],wf[sel][:,[2,0]])),axis=1),axis=0)
length=np.linalg.norm(XYZ[edges[:,0]]-XYZ[edges[:,1]],axis=1)
mesh_graph=coo_matrix((length,(edges[:,0],edges[:,1])),shape=(len(XYZ),len(XYZ))).tocsr()
dist=dijkstra(mesh_graph,directed=False,indices=shared,min_only=True)
t=np.clip(dist[inv[rows]]/.10,0,1);t=.5*t*t*(3-2*t);t[np.isin(inv[rows],shared)]=0.
pivot=XYZ[shared].mean(0).astype(float);ib=get(skin['inverseBindMatrices']).reshape((-1,4,4)).transpose(0,2,1).astype(float)
new_nodes=[];new_ib=[]
for parent,name in [(4,'carl_bouquet_head_sway'),(14,'carl_bouquet_jaw_sway')]:
 node_id=len(d['nodes']);parent_node=skin['joints'][parent];parent_world=np.linalg.inv(ib[parent])
 local=ib[parent]@np.r_[pivot,1.];d['nodes'].append({'name':name,'translation':local[:3].tolist()});d['nodes'][parent_node].setdefault('children',[]).append(node_id);skin['joints'].append(node_id)
 child_bind=parent_world.copy();child_bind[:3,3]=pivot;new_ib.append(np.linalg.inv(child_bind));new_nodes.append((node_id,parent))
skin['inverseBindMatrices']=clone(skin['inverseBindMatrices'],np.concatenate((ib,np.asarray(new_ib))).transpose(0,2,1).reshape(-1,16).astype('<f4'))
old_w=W[rows].copy();rw=old_w.copy();j2=np.zeros_like(J[rows]);w2=np.zeros_like(rw)
for k,parent in enumerate([4,14]):
 mask=J[rows]==parent;move=(rw*mask)*t[:,None];rw-=move;w2[:,k]=move.sum(1);j2[:,k]=19+k
assert np.max(abs(rw.sum(1)+w2.sum(1)-old_w.sum(1)))<3e-7
assert np.array_equal(rw[np.isin(inv[rows],shared)],old_w[np.isin(inv[rows],shared)])
def piece(choose,bouquet):
 f=F[choose];use,remap=np.unique(f,return_inverse=True);remap=remap.astype(F.dtype).reshape(-1,1);assert np.array_equal(use[remap.reshape(-1,3)],f)
 a={}
 for key,i in attr.items():
  x=get(i)[use]
  if bouquet and key=='WEIGHTS_0':x=rw
  a[key]=clone(i,x)
 if bouquet:a.update(JOINTS_1=clone(attr['JOINTS_0'],j2),WEIGHTS_1=clone(attr['WEIGHTS_0'],w2))
 result=copy.deepcopy(p);result['attributes']=a;result['indices']=clone(p['indices'],remap);return result
d['meshes'][0]['primitives']=[piece(~sel,False)]
mi=len(d['meshes']);d['meshes'].append({'name':'CarlMouthBouquet','primitives':[piece(sel,True)]});ni=len(d['nodes']);d['nodes'].append({'name':'CarlMouthBouquet','mesh':mi,'skin':0});d['nodes'][15]['children'].append(ni)
# Sway outward from face rather than inward. Both separate controls share
# the same physical pivot and axis but retain their existing parent systems.
angles={'idle':5,'sit':3,'crouch':5,'air':9,'act':10,'fidget':7,'special':11,'walk':8,'run':11}
for anim in d['animations']:
 times=get(anim['samplers'][0]['input']).ravel();start,end=float(times[0]),float(times[-1])
 time=np.linspace(start,end,17,dtype='<f4').reshape(-1,1);phase=np.linspace(0,np.pi*4,17);deg=-angles[anim['name']]*(.5-.5*np.cos(phase))
 it=append({'componentType':5126,'count':17,'type':'SCALAR','min':[],'max':[]},time)
 for node_id,parent in new_nodes:
  axis=ib[parent,:3,:3]@np.array([1.,0.,0.]);axis/=np.linalg.norm(axis);rots=Rotation.from_rotvec(np.deg2rad(deg)[:,None]*axis[None]).as_quat().astype('<f4')
  iq=append({'componentType':5126,'count':17,'type':'VEC4'},rots);si=len(anim['samplers']);anim['samplers'].append({'input':it,'output':iq,'interpolation':'LINEAR'});anim['channels'].append({'sampler':si,'target':{'node':node_id,'path':'rotation'}})
# Conservative new joint and paired signed XYZ sweep, same original cutoff.
f=F[sel];er=np.unique(np.sort(np.concatenate((f[:,[0,1]],f[:,[1,2]],f[:,[2,0]])),axis=1),axis=0);ri=np.full(len(P),-1,int);ri[rows]=np.arange(len(rows));er=ri[er]
q=P[rows]-pivot;l=np.linalg.norm(q[er[:,0]]-q[er[:,1]],axis=1);keep=l>.008*float(np.ptp(P,axis=0).max());er,l=er[keep],l[keep]
peaks=[]
for w in [w2[:,0],w2[:,1],w2[:,:2].sum(1)]:
 peak=1.
 for axis in np.eye(3):
  for deg in [-25,25]:
   delta=Rotation.from_rotvec(np.deg2rad(deg)*axis).apply(q)-q;new=q+w[:,None]*delta
   ratios=np.linalg.norm(new[er[:,0]]-new[er[:,1]],axis=1)/l
   peak=max(peak,float(ratios.max()));assert not np.any(ratios>1.6)
 peaks.append(peak)
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('actual bouquet faces',sel.sum(),'raw rows',len(rows),'fixed grip',len(shared),'moving rows',np.count_nonzero(t),'pivot',pivot,'new head, jaw and combined stress',peaks,'sha',sha(result))
