#!/usr/bin/env python3
"""Carl's right gold ear tag: select actual connected gold triangles only,
retain the original six welded attachment vertices and original skin shares
there. Add one head-child control and transfer a smooth, outward-moving part
of original head influence into it, preserving all old parent deformation
when its own rotation is neutral. No invented geometry, texture or ear cut.
Usage: python extract_carl_ear_tag.py source.glb candidate.glb
"""
import sys,struct,json,hashlib,copy
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial.transform import Rotation
from pathlib import Path
source,out=map(Path,sys.argv[1:]);raw=source.read_bytes()
sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='7c02d23f1048c0cb62d31c8440a344c548db22ab'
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
XYZ,inv=np.unique(np.round(P,6),axis=0,return_inverse=True);wf=inv[F];C=P[F].mean(1)
# Exact visual gold tag bounds; the nearby ear skin is a smaller separate
# component under this threshold, reject it by welded face connectivity.
mask=(C[:,1]<.77)&(C[:,1]>.69)&(C[:,0]>.19)&(C[:,2]>.2)
ids=np.flatnonzero(mask);m=wf[mask];e=np.concatenate((m[:,[0,1]],m[:,[1,2]],m[:,[2,0]]))
nc,labels=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(len(XYZ),len(XYZ))),directed=False);fc=labels[m[:,0]]
com=np.argmax(np.bincount(fc));select=np.zeros(len(F),bool);select[ids[fc==com]]=True
assert select.sum()==32
rows=np.unique(F[select]);shared=np.intersect1d(np.unique(wf[select]),np.unique(wf[~select]));assert len(shared)==6
assert np.all(J[rows]==[4,3,2,7]);assert np.max(abs(W[rows]-W[rows[0]]))<2e-6
skin=d['skins'][0];assert skin['joints'][4]==0 and len(skin['joints'])==18
new_joint_id=len(skin['joints']);node_id=len(d['nodes'])
ib=get(skin['inverseBindMatrices']).reshape((-1,4,4)).transpose(0,2,1).astype(float)
head=np.linalg.inv(ib[4]);pivot=XYZ[shared].mean(0).astype(float)
local=ib[4]@np.r_[pivot,1.]
d['nodes'].append({'name':'carl_ear_tag_swing','translation':local[:3].tolist()});d['nodes'][0]['children'].append(node_id);skin['joints'].append(node_id)
child_bind=head.copy();child_bind[:3,3]=pivot
new_ib=np.concatenate((ib,np.linalg.inv(child_bind)[None])).transpose(0,2,1).reshape(-1,16).astype('<f4')
skin['inverseBindMatrices']=clone(skin['inverseBindMatrices'],new_ib)
# At the six welded contacts exactly retain *all* source bone authority.
# Away from the contact transfer only head influence to its new child.
# 8-weight skin on tag only leaves all three other blended drivers present.
t=np.clip((.760-P[rows,1])/(.760-.724),0,1);t=t*t*(3-2*t);t[np.isin(inv[rows],shared)]=0
old_w=W[rows].copy();rw=old_w.copy();rw[:,0]*=1-t
j2=np.zeros_like(J[rows]);j2[:,0]=new_joint_id;w2=np.zeros_like(rw);w2[:,0]=old_w[:,0]*t
assert np.max(np.abs(rw.sum(1)+w2.sum(1)-old_w.sum(1)))<2e-7
assert np.array_equal(rw[np.isin(inv[rows],shared)],old_w[np.isin(inv[rows],shared)])
# No arbitrary triangulation or cap surgery into the ear. This is an
# articulated attached tag, not a freely detachable cosmetic; hidden contact
# need not be rendered and we preserve the original closed assembled surface.
def piece(choose,is_tag):
 f=F[choose];use,remap=np.unique(f,return_inverse=True);remap=remap.astype(F.dtype).reshape(-1,1)
 assert np.array_equal(use[remap.reshape(-1,3)],f)
 a={}
 for key,i in attr.items():
  arr=get(i)[use]
  if is_tag and key=='WEIGHTS_0':arr=rw
  a[key]=clone(i,arr)
 if is_tag:
  a['JOINTS_1']=clone(attr['JOINTS_0'],j2);a['WEIGHTS_1']=clone(attr['WEIGHTS_0'],w2)
 result=copy.deepcopy(p);result['attributes']=a;result['indices']=clone(p['indices'],remap);return result
d['meshes'][0]['primitives']=[piece(~select,False)]
mi=len(d['meshes']);d['meshes'].append({'name':'CarlGoldEarTag','primitives':[piece(select,True)]})
ni=len(d['nodes']);d['nodes'].append({'name':'CarlGoldEarTag','mesh':mi,'skin':0});d['nodes'][15]['children'].append(ni)
# Small bidirectional pendulum about a mesh-X axis; starts and ends neutral.
# Use existing clip durations, preserving every prior channel and all binary.
axis=ib[4,:3,:3]@np.array([1.,0.,0.]);axis/=np.linalg.norm(axis)
angles={'idle':6,'sit':3,'crouch':6,'air':12,'act':14,'fidget':10,'special':15,'walk':11,'run':15}
for anim in d['animations']:
 s=anim['samplers'][0];times=get(s['input']).ravel();start=float(times[0]);end=float(times[-1]);assert end>start
 time=np.linspace(start,end,17,dtype='<f4').reshape(-1,1)
 phase=np.linspace(0,np.pi*4,17);deg=angles[anim['name']]*np.sin(phase)
 rots=Rotation.from_rotvec(np.deg2rad(deg)[:,None]*axis[None]).as_quat().astype('<f4')
 it=append({'componentType':5126,'count':17,'type':'SCALAR','min':[],'max':[]},time)
 iq=append({'componentType':5126,'count':17,'type':'VEC4'},rots)
 si=len(anim['samplers']);anim['samplers'].append({'input':it,'output':iq,'interpolation':'LINEAR'});anim['channels'].append({'sampler':si,'target':{'node':node_id,'path':'rotation'}})
# Quantified local tag-only stress at signed extreme axes, not an invitation to
# force actual ear that far. Compare original posed edges with exact skin.
f=F[select];er=np.unique(np.sort(np.concatenate((f[:,[0,1]],f[:,[1,2]],f[:,[2,0]])),axis=1),axis=0);local_index=np.full(len(P),-1,int);local_index[rows]=np.arange(len(rows));er=local_index[er]
q=P[rows]-pivot;l=np.linalg.norm(q[er[:,0]]-q[er[:,1]],axis=1);keep=l>.008;l=l[keep];er=er[keep];worst=1.
for ax in np.eye(3):
 for deg in [-25,25]:
  deformed=q + w2[:,0,None]*(Rotation.from_rotvec(np.deg2rad(deg)*ax).apply(q)-q)
  ratios=np.linalg.norm(deformed[er[:,0]]-deformed[er[:,1]],axis=1)/l
  worst=max(worst,float(ratios.max()));assert not np.any(ratios>1.6)
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);assert data[:len(old)]==old
js=json.dumps(d,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
result=struct.pack('<4sII',b'glTF',2,len(js)+len(data)+28)+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(data),b'BIN\0')+data
out.write_bytes(result)
print('tag original faces',select.sum(),'source rows',len(rows),'welded seam',len(shared),'moved rows',int(np.count_nonzero(t)),'pivot',pivot,'worst ±25 stress',worst,'sha',sha(result))
