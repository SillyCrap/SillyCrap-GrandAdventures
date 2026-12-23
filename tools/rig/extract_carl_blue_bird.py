#!/usr/bin/env python3
"""Extract authentic Carl blue bird with its original mount intact, fitted bob, look and tail controls. Nest remains fused to the original scalp."""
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
assert sha(raw)=='3351e4c02644c11aa7c5feb6d5498e7d87bac337'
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
roi=(C[:,1]>.884)&(C[:,2]>.285)&(C[:,2]<.47)&(C[:,0]>-.055)&(C[:,0]<.115)
blue=roi&(B>R*1.15)&(B>G*1.04)&(B>.24);hardblue=roi&(B>R*1.35)&(B>G*1.12)&(B>.28)
head=roi&(C[:,1]>.942)&(C[:,0]>.008)&(C[:,2]>.375);tail=roi&(C[:,1]>.932)&(C[:,2]<.347);breast=roi&(C[:,1]>.906)&(C[:,0]>.015)&(C[:,0]<.10)&(C[:,2]>.400)&(C[:,2]<.452)
seed=blue|head|tail|breast;pos=np.where(seed,3.,.1);neg=np.where(seed,.15,3.);pos[hardblue|head|tail]=100;neg[hardblue|head|tail]=0;neg[~roi]=10000;pos[~roi]=0
adj=[];cost=[]
for (a,b),faces in ef.items():
 for i in faces:
  for j in faces:
   if i<j:
    adj.append((i,j));dist=np.linalg.norm(XYZ[b]-XYZ[a]);cost.append(max(.2,min(3,dist/.009))*(.25+.75*np.exp(-np.linalg.norm(color[i]-color[j])/.28)))
adj=np.array(adj);cost=np.array(cost);count=len(F);src=count;sink=count+1;e0=np.concatenate((adj[:,0],adj[:,1],np.full(count,src),np.arange(count)));e1=np.concatenate((adj[:,1],adj[:,0],np.arange(count),np.full(count,sink)))
cap=np.rint(1024*np.concatenate((cost*15,cost*15,pos,neg))).astype(np.int64);g=coo_matrix((cap,(e0,e1)),shape=(count+2,count+2)).tocsr();fl=maximum_flow(g,src,sink).flow;res=g-fl;res.data=np.where(res.data>0,res.data,0);res.eliminate_zeros();reach=breadth_first_order(res,src,directed=True,return_predecessors=False);selected=np.zeros(count+2,bool);selected[reach]=True
sel=biggest(selected[:count]);sel|=~biggest(~sel);assert sel.sum()==358
bd=[e for e,fs in ef.items() if any(sel[i] for i in fs) and any(not sel[i] for i in fs)];shared=np.unique(bd);assert len(shared)==46 and set(Counter(x for e in bd for x in e).values())=={2}
E=np.array(bd);_,l=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(XYZ),len(XYZ))),directed=False);assert sorted(Counter(l[shared]).values())==[3,3,40]
skin=d['skins'][0];assert len(skin['joints'])==26
names=[d['nodes'][i]['name'] for i in skin['joints']]
ib=get(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
pivot=XYZ[shared].mean(0).astype(float);headpivot=np.array([.054,.944,.405]);tailpivot=np.array([.022,.928,.349])
new_nodes=[];new_ib=[]
def add_control(parent,name,p,worldaxis):
 node_id=len(d['nodes']);parent_node=skin['joints'][parent];inv=ib[parent] if parent<26 else new_ib[parent-26]
 local=inv@np.r_[p,1.]
 d['nodes'].append({'name':name,'translation':local[:3].tolist()});d['nodes'][parent_node].setdefault('children',[]).append(node_id);skin['joints'].append(node_id)
 bind=np.linalg.inv(inv);bind[:3,3]=p;new_ib.append(np.linalg.inv(bind));axis=inv[:3,:3]@np.array(worldaxis);axis/=np.linalg.norm(axis)
 new_nodes.append((node_id,parent,axis,name))
for parent,name in [(2,'carl_bird_chest_bob'),(3,'carl_bird_neck_bob'),(4,'carl_bird_head_bob')]:add_control(parent,name,pivot,[1,0,0])
add_control(28,'carl_bird_look',headpivot,[0,1,0]);add_control(28,'carl_bird_tail_flick',tailpivot,[1,0,0])
skin['inverseBindMatrices']=clone(skin['inverseBindMatrices'],np.concatenate((ib,np.asarray(new_ib))).transpose(0,2,1).reshape(-1,16).astype('<f4'))
J=np.concatenate([get(attr[k]) for k in ['JOINTS_0','JOINTS_1']],axis=1);W=np.concatenate([get(attr[k]) for k in ['WEIGHTS_0','WEIGHTS_1']],axis=1)
full=np.zeros((len(P),31));np.add.at(full,(np.arange(len(P))[:,None],J),W);before=full.copy();rows=np.unique(F[sel]);assert len(rows)==498
edges=np.unique(np.sort(np.concatenate((wf[sel][:,[0,1]],wf[sel][:,[1,2]],wf[sel][:,[2,0]])),axis=1),axis=0);length=np.linalg.norm(XYZ[edges[:,0]]-XYZ[edges[:,1]],axis=1)
dist=dijkstra(coo_matrix((length,(edges[:,0],edges[:,1])),shape=(len(XYZ),len(XYZ))).tocsr(),directed=False,indices=shared,min_only=True)
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
t=.6*smooth(0,.05,dist[inv[rows]]);t[np.isin(inv[rows],shared)]=0
for i,par in enumerate([2,3,4]):
 move=full[rows,par]*t;full[rows,par]-=move;full[rows,26+i]=move
Q=P[rows];x,y,z=Q.T
# Top of actual bird head and distal blue-feather fan; no wing guess or nest
# movement. Only the dominant existing head-bob authority is partitioned.
look=.55*smooth(.932,.965,y)*smooth(.375,.405,z)
flick=.55*(1-smooth(.325,.355,z))*smooth(.919,.947,y)
for control,t2 in [(29,look),(30,flick)]:
 t2[np.isin(inv[rows],shared)]=0;move=full[rows,28]*t2;full[rows,28]-=move;full[rows,control]=move
assert np.max(abs(full.sum(1)-before.sum(1)))<1e-7
for u in shared:
 q=np.flatnonzero(inv==u);assert np.max(full[q].max(0)-full[q].min(0))<1e-7
assert np.max((full[rows]>1e-8).sum(1))<=8
def piece(choose,bird):
 f=F[choose];use,remap=np.unique(f,return_inverse=True);remap=remap.astype(F.dtype).reshape(-1,1);a={}
 for key,i in attr.items():
  x=get(i)[use]
  if bird and key in ['WEIGHTS_0','JOINTS_0','WEIGHTS_1','JOINTS_1']:continue
  a[key]=clone(i,x)
 if bird:
  ws=full[use];js=np.argsort(-ws,axis=1,kind='stable')[:,:8];ww=np.take_along_axis(ws,js,axis=1).astype(W.dtype);js=js.astype(J.dtype)
  for i in range(2):
   a[f'JOINTS_{i}']=clone(attr['JOINTS_0'],js[:,i*4:i*4+4].copy());a[f'WEIGHTS_{i}']=clone(attr['WEIGHTS_0'],ww[:,i*4:i*4+4].copy())
 result=copy.deepcopy(p);result['attributes']=a;result['indices']=clone(p['indices'],remap);return result
d['meshes'][0]['primitives']=[piece(~sel,False)]
mi=len(d['meshes']);d['meshes'].append({'name':'CarlBlueBird','primitives':[piece(sel,True)]});ni=len(d['nodes']);d['nodes'].append({'name':'CarlBlueBird','mesh':mi,'skin':0});d['nodes'][15]['children'].append(ni)
angles={'idle':5,'sit':3,'crouch':4,'air':6,'act':7,'fidget':8,'special':8,'walk':6,'run':8}
for anim in d['animations']:
 times=get(anim['samplers'][0]['input']).ravel();start,end=float(times[0]),float(times[-1]);time=np.linspace(start,end,17,dtype='<f4').reshape(-1,1);phase=np.linspace(0,np.pi*4,17)
 it=append({'componentType':5126,'count':17,'type':'SCALAR','min':[],'max':[]},time)
 for node_id,parent,axis,name in new_nodes:
  if name.endswith('look'):deg=angles[anim['name']]*.8*np.sin(phase)
  elif name.endswith('flick'):deg=angles[anim['name']]*(.5-.5*np.cos(phase))
  else:deg=angles[anim['name']]*np.sin(phase)*.7
  rots=Rotation.from_rotvec(np.deg2rad(deg)[:,None]*axis[None]).as_quat().astype('<f4')
  iq=append({'componentType':5126,'count':17,'type':'VEC4'},rots);si=len(anim['samplers']);anim['samplers'].append({'input':it,'output':iq,'interpolation':'LINEAR'});anim['channels'].append({'sampler':si,'target':{'node':node_id,'path':'rotation'}})
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('bird faces',sel.sum(),'raw rows',len(rows),'contacts',len(shared),'pivots',pivot,headpivot,tailpivot,'weighted rows',[(name,int(np.count_nonzero(full[rows,26+i]>.000001)),float(full[rows,26+i].max()),axis.tolist()) for i,(_,_,axis,name) in enumerate(new_nodes)],'sha',sha(result))
