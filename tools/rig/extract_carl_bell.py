#!/usr/bin/env python3
"""Extract original Carl bell and clapper, retaining fixed grip contours and all pre-existing rig authorities."""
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
assert sha(raw)=='ca1a0f1abc14945eabe060b46d1ee571e2794f49'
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
v=d['bufferViews'][d['images'][0]['bufferView']];img=np.asarray(Image.open(BytesIO(old[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB'));uv=UV[F].mean(1);xy=np.clip((uv*np.array([img.shape[1],img.shape[0]])).astype(int),0,[img.shape[1]-1,img.shape[0]-1]);color=img[xy[:,1],xy[:,0]].astype(float)/255.
R,G,B=color.T
ef={}
for i,f in enumerate(wf):
 for a,b in zip(f,np.roll(f,-1)):ef.setdefault(tuple(sorted((int(a),int(b)))),[]).append(i)
pairs=np.array([(i,j) for fs in ef.values() for i in fs for j in fs if i<j])
def comps(sel):
 a=pairs[sel[pairs[:,0]]&sel[pairs[:,1]]];_,l=connected_components(coo_matrix((np.ones(len(a)),(a[:,0],a[:,1])),shape=(len(F),len(F))),directed=False);return l
def biggest(mask):
 l=comps(mask);return l==Counter(l[mask]).most_common(1)[0][0]
roi=(C[:,1]<.458)&(C[:,1]>.30)&(C[:,2]>.275)&(abs(C[:,0]-.06)<.10)
gold=roi&(R>G*1.06)&(G>B*1.34)&(R<.75)&(G>R*.61)
bell=biggest(gold);bell|=~biggest(~bell)
clapper=biggest(bell&(np.linalg.norm(C[:,[0,2]]-[.066,.35],axis=1)<.025)&(C[:,1]<.36))
assert bell.sum()==263 and clapper.sum()==34 and (clapper&~bell).sum()==0
def boundary(sel):
 edges=[e for e,fs in ef.items() if any(sel[i] for i in fs) and any(not sel[i] for i in fs)]
 assert set(Counter(x for e in edges for x in e).values())=={2}
 return np.unique(edges)
hinge=boundary(bell);clap_hinge=boundary(clapper)
assert len(hinge)==11 and len(clap_hinge)==6
skin=d['skins'][0];assert len(skin['joints'])==21
ib=get(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
names=[d['nodes'][i]['name'] for i in skin['joints']]
pivot=XYZ[hinge].mean(0).astype(float);cpivot=XYZ[clap_hinge].mean(0).astype(float)
parents=[2,3,5,7];new_nodes=[];new_ib=[]
def add_control(parent,name,p):
 node_id=len(d['nodes']);parent_node=skin['joints'][parent]
 inv=ib[parent] if parent<21 else new_ib[parent-21]
 local=inv@np.r_[p,1.]
 d['nodes'].append({'name':name,'translation':local[:3].tolist()})
 d['nodes'][parent_node].setdefault('children',[]).append(node_id);skin['joints'].append(node_id)
 bind=np.linalg.inv(inv);bind[:3,3]=p;new_ib.append(np.linalg.inv(bind));axis=inv[:3,:3]@np.array([1.,0.,0.]);axis/=np.linalg.norm(axis)
 new_nodes.append((node_id,parent,axis,name))
for parent,name in zip(parents,['carl_bell_chest_swing','carl_bell_neck_swing','carl_bell_left_swing','carl_bell_right_swing']):add_control(parent,name,pivot)
add_control(24,'carl_bell_clapper_swing',cpivot)
skin['inverseBindMatrices']=clone(skin['inverseBindMatrices'],np.concatenate((ib,np.asarray(new_ib))).transpose(0,2,1).reshape(-1,16).astype('<f4'))
def distance(mask,contacts):
 f=wf[mask];edges=np.unique(np.sort(np.concatenate((f[:,[0,1]],f[:,[1,2]],f[:,[2,0]])),axis=1),axis=0)
 lengths=np.linalg.norm(XYZ[edges[:,0]]-XYZ[edges[:,1]],axis=1)
 return dijkstra(coo_matrix((lengths,(edges[:,0],edges[:,1])),shape=(len(XYZ),len(XYZ))).tocsr(),directed=False,indices=contacts,min_only=True)
bd=distance(bell,hinge);cd=distance(clapper,clap_hinge)
# Preserve each inherited original authority: parent-specific identical rest
# pivot controls, no transfer across original neck/leg binding systems.
# Small arc is deliberately constrained outward from the chest.
full=np.zeros((len(P),26));np.add.at(full,(np.arange(len(P))[:,None],J),W)
brows=np.unique(F[bell]);t=np.clip(bd[inv[brows]]/.055,0,1);t=.5*t*t*(3.-2.*t);t[np.isin(inv[brows],hinge)]=0
for k,parent in enumerate(parents):
 move=full[brows,parent]*t;full[brows,parent]-=move;full[brows,21+k]=move
crows=np.unique(F[clapper]);t2=np.clip(cd[inv[crows]]/.025,0,1);t2=.5*t2*t2*(3-2*t2);t2[np.isin(inv[crows],clap_hinge)]=0
move=full[crows,24]*t2;full[crows,24]-=move;full[crows,25]=move
assert np.max(abs(full.sum(1)-W.sum(1)))<3e-7
for u in np.r_[hinge,clap_hinge]:
 q=np.flatnonzero(inv==u);assert np.max(full[q].max(0)-full[q].min(0))<2e-6
def piece(choose,articulate):
 f=F[choose];use,remap=np.unique(f,return_inverse=True);remap=remap.astype(F.dtype).reshape(-1,1);a={}
 for key,i in attr.items():
  x=get(i)[use]
  if articulate and key in ['WEIGHTS_0','JOINTS_0']:continue
  a[key]=clone(i,x)
 if articulate:
  ws=full[use];assert np.max((ws>0).sum(1))<=8
  js=np.argsort(-ws,axis=1,kind='stable')[:,:8];ww=np.take_along_axis(ws,js,axis=1).astype(W.dtype);js=js.astype(J.dtype)
  for i in range(2):
   a[f'JOINTS_{i}']=clone(attr['JOINTS_0'],js[:,i*4:i*4+4].copy());a[f'WEIGHTS_{i}']=clone(attr['WEIGHTS_0'],ww[:,i*4:i*4+4].copy())
 result=copy.deepcopy(p);result['attributes']=a;result['indices']=clone(p['indices'],remap);return result
d['meshes'][0]['primitives']=[piece(~bell,False)]
for name,mask in [('CarlCollarBell',bell&~clapper),('CarlBellClapper',clapper)]:
 mi=len(d['meshes']);d['meshes'].append({'name':name,'primitives':[piece(mask,True)]});ni=len(d['nodes']);d['nodes'].append({'name':name,'mesh':mi,'skin':0});d['nodes'][15]['children'].append(ni)
angles={'idle':3,'sit':2,'crouch':3,'air':6,'act':7,'fidget':5,'special':8,'walk':6,'run':8}
for anim in d['animations']:
 times=get(anim['samplers'][0]['input']).ravel();start,end=float(times[0]),float(times[-1]);time=np.linspace(start,end,17,dtype='<f4').reshape(-1,1);phase=np.linspace(0,np.pi*4,17)
 it=append({'componentType':5126,'count':17,'type':'SCALAR','min':[],'max':[]},time)
 for node_id,parent,axis,name in new_nodes:
  if parent==24:deg=angles[anim['name']]*.6*np.sin(phase)
  else:deg=angles[anim['name']]*(.5-.5*np.cos(phase))
  rots=Rotation.from_rotvec(np.deg2rad(deg)[:,None]*axis[None]).as_quat().astype('<f4')
  iq=append({'componentType':5126,'count':17,'type':'VEC4'},rots);si=len(anim['samplers']);anim['samplers'].append({'input':it,'output':iq,'interpolation':'LINEAR'});anim['channels'].append({'sampler':si,'target':{'node':node_id,'path':'rotation'}})
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('bell',int((bell&~clapper).sum()),'clapper',int(clapper.sum()),'raw rows',len(brows),len(crows),'fixed grip',len(hinge),len(clap_hinge),'pivots',pivot,cpivot,'controls axes',[(n,a.tolist()) for _,_,a,n in new_nodes],'sha',sha(result))
