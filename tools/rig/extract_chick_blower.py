#!/usr/bin/env python3
"""Extract actual Cheeks squad/Baby original curled party blower from welded
beak. Preserve all exterior triangle geometry and normals, repair two oral UV faces, reconstruct hidden cavity
at 6-edge mouth contact and the inserted blue plug. Fit original 21-joint
blower pivot (no added joints), keep old source tracks and add act-only puff
movement. Usage: python extract_chick_blower.py prior.glb candidate.glb.
"""
import sys,struct,json,hashlib,copy,io
from pathlib import Path
from collections import Counter
import numpy as np
from scipy.spatial.transform import Rotation
from PIL import Image
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
sha=lambda a:hashlib.sha1(b'blob %d\0'%len(a)+a).hexdigest()
assert sha(raw)=='9274ab8b6477b3d494bfd661b0574645d5901be9'
n=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+n]);old=raw[28+n:];data=bytearray(old)
pr=copy.deepcopy(d['meshes'][0]['primitives'][0]);attrs=pr['attributes']
def get(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]
 assert 'sparse' not in a and 'byteStride' not in v
 return np.frombuffer(old,dtype=dt,count=a['count']*k,offset=a.get('byteOffset',0)+v.get('byteOffset',0)).reshape(-1,k)
def append(a,arr,target=None):
 a=copy.deepcopy(a)
 while len(data)%4:data.append(0)
 start=len(data);buf=arr.tobytes();data.extend(buf);a.pop('byteOffset',None);a['bufferView']=len(d['bufferViews']);a['count']=len(arr)
 for k,f in [('min',np.min),('max',np.max)]:
  if k in a:a[k]=f(arr,axis=0).tolist()
 v={'buffer':0,'byteOffset':start,'byteLength':len(buf)}
 if target is not None:v['target']=target
 d['bufferViews'].append(v);i=len(d['accessors']);d['accessors'].append(a);return i
def clone(i,arr):return append(d['accessors'][i],np.ascontiguousarray(arr),d['bufferViews'][d['accessors'][i]['bufferView']].get('target'))
A={k:get(i) for k,i in attrs.items()};P=A['POSITION'];F=get(pr['indices']).reshape(-1,3);C=P[F].mean(1);Q,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);fw=iv[F]
im=d['images'][0];b=d['bufferViews'][im['bufferView']];img=Image.open(io.BytesIO(old[b.get('byteOffset',0):b.get('byteOffset',0)+b['byteLength']])).convert('RGB');pix=np.asarray(img);U=A['TEXCOORD_0'];rgb=pix[np.clip((U[:,1]*img.height).astype(int),0,img.height-1),np.clip((U[:,0]*img.width).astype(int),0,img.width-1)]
cf=rgb[F].mean(1);part=((C[:,2]>.25)|((C[:,2]>.15)&(cf[:,2]-cf[:,0]>0)))&(C[:,1]>.48)&(C[:,1]<.76)
part|=((C[:,2]>.05)&(C[:,1]>.57)&(C[:,1]<.66)&(C[:,0]<-.025)&(C[:,0]>-.15)&(cf[:,2]-cf[:,0]>35))
def edges(fs):return Counter(tuple(sorted(e)) for e in fs[:,[0,1,1,2,2,0]].reshape(-1,2) if e[0]!=e[1])
seam=set(edges(fw[part]))&set(edges(fw[~part]));sv=sorted(set(i for e in seam for i in e))
assert len(F)==5995 and part.sum()==92 and len(seam)==len(sv)==6 and set(Counter(i for e in seam for i in e).values())=={2}
assert Counter(edges(fw[part]).values())=={2:135,1:6}
skin=d['skins'][0];names=[d['nodes'][i]['name'] for i in skin['joints']];head=names.index('head');blower=names.index('chick_party_blower');node=skin['joints'][blower];assert len(names)==21
# The old free-end binder was placed off center to give a little lean; use the
# actual six-vertex nasal/oral contact centroid as pivot now that it is rigid.
ib=get(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)
pivot=Q[sv].mean(0);bind=np.linalg.inv(ib[blower]);bind[:3,3]=pivot
d['nodes'][node]['translation']=(ib[head]@np.r_[pivot,1.])[:3].tolist()
ib[blower]=np.linalg.inv(bind);skin['inverseBindMatrices']=clone(skin['inverseBindMatrices'],ib.transpose(0,2,1).reshape(-1,16).astype('<f4'))
# Sample authentic dark cavity and blue tip colors from original mouth texture,
# keeping the original albedo, normal and roughness maps. Only hidden new cap
# UVs use this narrow region of their corresponding atlas.
def samplepatch(desired,mask):
 rows=np.flatnonzero(mask);cent=rgb[rows].astype(float);dist=np.linalg.norm(cent-desired,axis=1)
 return U[rows[np.argmin(dist)]]
blue=samplepatch(np.array([66,139,174]),(P[:,2]>.16)&(P[:,2]<.32)&(P[:,1]>.56)&(P[:,1]<.67)&(P[:,0]<-.035))
red=samplepatch(np.array([132,21,22]),(P[:,2]>.05)&(P[:,2]<.17)&(P[:,1]>.58)&(P[:,1]<.67)&(P[:,0]<-.045))
print('pivot',pivot,'cap source red/blue UV',red,blue)
def ring_order(mask):
 directed=[]
 for f in fw[mask]:
  for a,b in zip(f,np.roll(f,-1)):
   if tuple(sorted((a,b))) in seam:directed.append((int(b),int(a)))
 D=dict(directed);assert len(D)==6
 seq=[min(D)]
 for _ in range(5):seq.append(D[seq[-1]])
 assert D[seq[-1]]==seq[0] and len(set(seq))==6
 return seq
# High-confidence inner mouth seam plus one local graph ring only. Existing
# inappropriate chest and wing influences fade to head at the actual junction.
weld_edges=edges(fw[~part]);adj=set()
for a,b in weld_edges:
 if a in sv and b not in sv:adj.add(b)
 if b in sv and a not in sv:adj.add(a)
# A one-ring correction is tapered at the mouth and leaves surrounding facial
# skin outside the actual mouth cavity intact.
def make(mask,is_body):
 rows=np.unique(F[mask]);remap=np.full(len(P),-1,dtype=np.int64);remap[rows]=np.arange(len(rows));f=remap[F[mask]]
 val={k:a[rows].copy() for k,a in A.items()};j=val['JOINTS_0'];w=val['WEIGHTS_0']
 if is_body:
  seamrows=np.isin(iv[rows],sv);adjrows=np.isin(iv[rows],list(adj))
  # Preserve skin everywhere outside the seam and the immediate ring.
  a=np.zeros((len(rows),len(names)));np.add.at(a,(np.arange(len(rows))[:,None],j),w)
  fader=np.where(seamrows,1.,np.where(adjrows,.35,0.));local=np.linalg.norm(val['POSITION']-np.array([-.0913763,.5872901,.17379422]),axis=1)<.000001;assert np.any(local);fader[local]=.60;local2=np.linalg.norm(val['POSITION']-np.array([-.09283898,.5852697,.16356188]),axis=1)<.000001;assert np.any(local2);fader[local2]=.50
  a*=1-fader[:,None];a[:,head]+=fader
  # Prop control must never deform the remaining mouth.
  leak=a[:,blower]>1e-8;a[:,head]+=a[:,blower];a[:,blower]=0
  for i in np.flatnonzero((fader>0)|leak):
   inds=np.argsort(-a[i])[:4];j[i]=inds;w[i]=a[i,inds]/a[i,inds].sum()
  print('body localized seam rows',np.sum(seamrows),'neighbor rows',np.sum(adjrows),'blower leaks',np.sum(leak))
 else:j[:]=[blower,0,0,0];w[:]=[1,0,0,0]
 seq=ring_order(mask);cr=np.array([np.flatnonzero(iv[rows]==i)[0] for i in seq])
 ring=val['POSITION'][cr];center=ring.mean(0);cross=np.sum(np.cross(ring-center,np.roll(ring,-1,axis=0)-center),0);normal=cross/np.linalg.norm(cross)
 # Convex projected hexagon, fan around a slightly recessed mouth center.
 # For blower add a tapered rear insertion into the beak cavity so the original
 # rigid blue prop remains held during its bounded act motion.
 if is_body:
  capP=np.vstack((ring,center+np.array([0,0,-.008])))
  capF=np.array([[i,(i+1)%6,6] for i in range(6)])
 else:
  insert=center+(ring-center)*.65+np.array([0,0,-.021])
  capP=np.vstack((ring,insert,center+np.array([0,0,-.021])))
  capF=np.array([[i,(i+1)%6,6+(i+1)%6] for i in range(6)]+[[i,6+(i+1)%6,6+i] for i in range(6)]+[[6+i,6+(i+1)%6,12] for i in range(6)])
 # Newly created hidden surfaces only; normals follow actual source border.
 # Use projected tiny atlas patch from the original mouth material.
 _,_,basis=np.linalg.svd(ring-center,full_matrices=False);u2=(capP-center)@basis[:2].T
 u2=u2/max(np.abs(u2).max(),1e-8)*.003+(red if is_body else blue)
 norm=np.zeros_like(capP)
 for t in capF:
  a,b,c=capP[t];nor=np.cross(b-a,c-a);norm[t]+=nor
 norm/=np.maximum(np.linalg.norm(norm,axis=1)[:,None],1e-9)
 length=len(capP)
 add={'POSITION':capP,'NORMAL':norm,'TEXCOORD_0':u2,'JOINTS_0':np.tile([head if is_body else blower,0,0,0],(length,1)),'WEIGHTS_0':np.tile([1,0,0,0],(length,1))}
 for k in val:val[k]=np.concatenate([val[k],add[k].astype(val[k].dtype)])
 f=np.concatenate([f,capF+len(rows)]).astype(F.dtype)
 if is_body:
  # Two original inner-mouth triangles carried blue baked prop color. Keep
  # their exterior geometry/normals and all adjacent UVs, reproject only these
  # six face corners to the real original dark cavity texture patch.
  for idf in (1675,2253):
   k=int(np.flatnonzero(np.flatnonzero(mask)==idf)[0]);oldrows=f[k].copy();newrows=np.arange(len(val['POSITION']),len(val['POSITION'])+3);f[k]=newrows
   for key,a in list(val.items()):
    dupe=a[oldrows].copy()
    if key=='TEXCOORD_0':dupe[:]=red+np.array([[-.002,-.002],[.002,-.002],[0,.002]])
    val[key]=np.concatenate([a,dupe])
 f=f.reshape(-1,1)
 prim=copy.deepcopy(pr)
 prim['attributes']={k:clone(attrs[k],a) for k,a in val.items()};prim['indices']=clone(pr['indices'],f);return prim
d['meshes'][0]['primitives']=[make(~part,True)]
mi=len(d['meshes']);d['meshes'].append({'name':'ChickOriginalPartyBlower','primitives':[make(part,False)]})
bnode=next(i for i,n in enumerate(d['nodes']) if n.get('mesh')==0 and 'skin'in n);d['nodes'].append({'mesh':mi,'name':'ChickOriginalPartyBlower','skin':0});i=len(d['nodes'])-1
par=next((n for n in d['nodes'] if bnode in n.get('children',[])),None)
if par is not None:par['children'].append(i)
else:d['scenes'][d['scene']]['nodes'].append(i)
# Existing stock four clips preserved; pattern localized to actual act puff.
anim=next(a for a in d['animations'] if a['name']=='act');s=anim['samplers'][0];t=get(s['input']).ravel();times=np.linspace(t[0],t[-1],17,dtype='<f4').reshape(-1,1)
axis=ib[head,:3,:3]@np.array([1.,0.,0.]);axis/=np.linalg.norm(axis)
phase=np.linspace(0,4*np.pi,17);angle=deg=np.deg2rad(7.)*(.5-.5*np.cos(phase));rots=Rotation.from_rotvec(angle[:,None]*axis).as_quat().astype('<f4')
it=append({'componentType':5126,'count':17,'type':'SCALAR','min':[],'max':[]},times);iq=append({'componentType':5126,'count':17,'type':'VEC4'},rots)
si=len(anim['samplers']);anim['samplers'].append({'input':it,'output':iq,'interpolation':'LINEAR'});anim['channels'].append({'sampler':si,'target':{'node':node,'path':'rotation'}})
while len(data)%4:data.append(0)
d['buffers'][0]['byteLength']=len(data);j=json.dumps(d,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(j)+len(data))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(data),0x004e4942)+data)
print('exact 5995 original exterior triangles; independent 92-triangle prop; 24 actual hidden closure triangles, 21 controls with existing blower now fitted; source',sha(out.read_bytes()))
