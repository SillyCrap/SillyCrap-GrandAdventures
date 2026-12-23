#!/usr/bin/env python3
"""Anatomical edits to Belton and Ralph's existing GLB rigs.
Preserves mesh positions, normals, UV, triangle indices, materials/images, all
original animation tracks and original inverse binds. Uses feathered surface
masks inspected in front/side bind projections. Left/right follows existing
rig (L = negative X). New bones use bind-world aligned axes.
"""
import argparse,json,struct, pathlib,io
from PIL import Image
import numpy as np
from scipy.spatial.transform import Rotation
from repaint_belton_boxer_skin import make as prior_boxer_paint

def smooth(a,b,t):
 v=np.clip((t-a)/(b-a),0,1)
 return v*v*(3-2*v)

def fall(a,b,t): return 1-smooth(a,b,t)

def band(a,b,c,d,t): return smooth(a,b,t)*fall(c,d,t)

class Rig:
 def __init__(self, src):
  f=src.read_bytes(); l,typ=struct.unpack_from('<II',f,12)
  assert typ==0x4E4F534A
  self.doc=json.loads(f[20:20+l]); self.bin=bytearray(f[28+l:])
  self.skin=self.doc['skins'][0]; self.joints=self.skin['joints']
  self.names=[self.doc['nodes'][i]['name'] for i in self.joints]
  self.orig_n=len(self.names)
  self.attr=self.doc['meshes'][0]['primitives'][0]['attributes']
  self.p=self.read(self.attr['POSITION'])
  oldw=self.read(self.attr['WEIGHTS_0']); oldj=self.read(self.attr['JOINTS_0'])
  self.w=np.zeros((len(self.p),self.orig_n),dtype=np.float64)
  for k in range(4): np.add.at(self.w,(np.arange(len(self.p)),oldj[:,k]),oldw[:,k])
  self.orig_w=self.w.copy(); self.orig_p=self.p.copy()
  self.ib=self.read(self.skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
  self.g=list(np.linalg.inv(self.ib))
  self.x,self.y,self.z=self.p.T
  self.newrot={}
  self.changed=np.zeros(len(self.p),dtype=bool)
 def read(self,i):
  a=self.doc['accessors'][i];v=self.doc['bufferViews'][a['bufferView']]
  typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  dt={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}[a['componentType']]
  assert not v.get('byteStride')
  return np.frombuffer(self.bin,dtype=dt,offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=a['count']*typ).reshape(a['count'],typ).copy()
 def append(self,a,typ,ct, bounds=False):
  self.bin += b'\0'*(-len(self.bin)%4)
  view=len(self.doc['bufferViews'])
  self.doc['bufferViews'].append({'buffer':0,'byteOffset':len(self.bin),'byteLength':a.nbytes})
  self.bin += a.tobytes()
  ac={'bufferView':view,'componentType':ct,'count':len(a),'type':typ}
  if bounds:ac.update(min=np.min(a,axis=0).astype(float).tolist(),max=np.max(a,axis=0).astype(float).tolist())
  self.doc['accessors'].append(ac)
  return len(self.doc['accessors'])-1
 def add(self,name,parent,pivot):
  i=self.names.index(parent); parent_node=self.joints[i]
  g=np.eye(4);g[:3,3]=pivot
  local=np.linalg.inv(self.g[i]) @ g
  # Parent rest scale is ~1; remove sub-micron decomposition noise.
  rot=Rotation.from_matrix(local[:3,:3]).as_quat()
  nd={'name':name,'translation':local[:3,3].tolist(),'rotation':rot.tolist()}
  node=len(self.doc['nodes']);self.doc['nodes'].append(nd)
  self.doc['nodes'][parent_node].setdefault('children',[]).append(node)
  self.joints.append(node);self.names.append(name);self.g.append(g)
  self.w=np.pad(self.w,((0,0),(0,1)))
  self.newrot[name]=rot
 def paint(self,name,mask):
  m=np.clip(mask,0,1); self.changed|=m>1e-6
  self.w*=1-m[:,None]; self.w[:,self.names.index(name)]+=m
 def transfer(self,name,parent,mask):
  m=np.clip(mask,0,1);i=self.names.index(parent);k=self.names.index(name)
  credit=self.w[:,i]*m;self.changed|=credit>1e-6
  self.w[:,i]-=credit;self.w[:,k]+=credit
 def clip(self,name,clip, axis, degrees):
  a=next((v for v in self.doc['animations'] if v['name']==clip),None)
  if a is None:return
  # Preserve existing authored animation channels; only append a new bone channel.
  duration=max(float(self.read(s['input'])[-1,0]) for s in a['samplers'])
  ts=np.array([[0.],[duration*.25],[duration*.50],[duration*.75],[duration]],dtype='<f4')
  base=Rotation.from_quat(self.newrot[name]);v=np.asarray(axis,dtype=float)
  values=[(base*Rotation.from_rotvec(v*np.deg2rad(d))).as_quat() for d in degrees]
  q=np.array(values,dtype='<f4')
  ii=self.append(ts,'SCALAR',5126,True);oo=self.append(q,'VEC4',5126)
  a['samplers'].append({'input':ii,'output':oo,'interpolation':'LINEAR'})
  a['channels'].append({'sampler':len(a['samplers'])-1,'target':{'node':self.joints[self.names.index(name)],'path':'rotation'}})
 def finish(self,out):
  # Ensure duplicated UV-seam positions receive the same corrected normalized
  # weights. Preserve untouched regions exactly, not global smoothing.
  _,inv=np.unique(np.round(self.p,6),axis=0,return_inverse=True)
  sums=np.zeros((int(inv.max())+1,len(self.names)));counts=np.bincount(inv)
  np.add.at(sums,inv,self.w)
  touched=np.bincount(inv,weights=self.changed)>0
  sm=touched[inv]; self.w[sm]=sums[inv[sm]]/counts[inv[sm],None]
  k=np.argsort(-self.w,axis=1,kind='stable')[:,:4]; w=np.take_along_axis(self.w,k,axis=1)
  w=w/w.sum(1,keepdims=True)
  # Unchanged vertices retain their exact original 4 influences, even their order.
  oldk=self.read(self.attr['JOINTS_0']);oldw=self.read(self.attr['WEIGHTS_0'])
  k[~sm]=oldk[~sm];w[~sm]=oldw[~sm]
  self.attr['JOINTS_0']=self.append(k.astype('u1'),'VEC4',5121)
  self.attr['WEIGHTS_0']=self.append(w.astype('<f4'),'VEC4',5126)
  ib=np.concatenate((self.ib,np.array([np.linalg.inv(g) for g in self.g[self.orig_n:]]))).transpose(0,2,1).reshape(-1,16).astype('<f4')
  self.skin['inverseBindMatrices']=self.append(ib,'MAT4',5126)
  self.doc['buffers'][0]['byteLength']=len(self.bin)
  assert np.isfinite(w).all() and np.max(abs(w.sum(1)-1))<1e-5
  assert np.all(k<len(self.names)) and (w>=0).all()
  xyz=np.c_[self.p,np.ones(len(self.p))]
  G=np.array(self.g);bind=ib.reshape(-1,4,4).transpose(0,2,1)
  transforms=G @ bind
  result=np.zeros((len(self.p),4))
  for col in range(4):result+=np.einsum('nij,nj->ni',transforms[k[:,col]],xyz)*w[:,col,None]
  err=np.linalg.norm(result[:,:3]-self.p,axis=1).max()
  assert err<1e-5
  s=json.dumps(self.doc,separators=(',',':'),ensure_ascii=False).encode('utf8');s+=b' '*(-len(s)%4)
  self.bin+=b'\0'*(-len(self.bin)%4)
  out.write_bytes(struct.pack('<III',0x46546C67,2,28+len(s)+len(self.bin))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(self.bin),0x004E4942)+self.bin)
  print(out.name,'bones',self.orig_n,'->',len(self.names),'corrected',int(sm.sum()),'bind max error',err)
  dense=np.zeros_like(self.w)
  for c in range(4):np.add.at(dense,(np.arange(len(w)),k[:,c]),w[:,c])
  for name in self.names[self.orig_n:]:
   col=dense[:,self.names.index(name)]
   print(' ',name,'nonzero',int((col>.01).sum()),'dominant',int((col>.5).sum()))
   assert (col>.1).sum()>=8

def belton(r):
 x,y,z=r.x,r.y,r.z
 # Start from the already-authored anatomically painted 17-bone runtime
 # result, using its original welded-surface solver on the source GLB.
 k=r.read(r.attr['JOINTS_0']);w=r.read(r.attr['WEIGHTS_0'])
 v=np.c_[np.arange(len(r.p)),r.p,np.stack((k,w),axis=2).reshape(len(r.p),8)]
 i=r.read(r.doc['meshes'][0]['primitives'][0]['indices']).reshape(-1,3)
 top,ws=prior_boxer_paint(v,i,4.0)
 r.w[:]=0
 for c in range(4): np.add.at(r.w,(np.arange(len(r.p)),top[:,c]),ws[:,c])
 r.changed|=np.max(abs(r.w-r.orig_w),axis=1)>.00001
 # Front jaw and cheeks were attached to forearm.R, causing the mouth to
 # follow punches. Reassign face/neck transition to head, preserve collar.
 # The existing boxer repaint already anchors the muzzle. Preserve its
 # smoothed neck boundary; only fully isolated upper head is pinned.
 r.paint('head',smooth(.76,.86,y))
 r.add('jaw','head',(0,.712,.322))
 r.transfer('jaw','head',band(.606,.651,.715,.75,y)*smooth(.285,.40,z)*fall(.13,.20,abs(x)))
 for sign,side in [(-1,'L'),(1,'R')]:
  r.add('ear.'+side,'head',(sign*.135,.828,.263))
  r.transfer('ear.'+side,'head',smooth(.115,.18,sign*x)*band(.775,.804,.865,.904,y)*band(.14,.20,.32,.40,z))
  # Existing wrist ends are clenched hooves (not human fingers).
  pivot=(-.023,.475,.362) if sign<0 else (.272,.478,.313)
  r.add('front_hoof.'+side,'forearm.'+side,pivot)
  mask=smooth(.344,.411,z)*fall(.496,.548,y)*fall(.075,.118,x)*smooth(.355,.378,y) if sign<0 else smooth(.276,.346,z)*fall(.500,.554,y)*smooth(.202,.241,x)*smooth(.350,.378,y)
  r.transfer('front_hoof.'+side,'forearm.'+side,mask)
  # Existing foot bones have near-zero coverage: bind planted hooves with
  # exact per-side lower-leg masks, and isolate the distal hoof.
  r.paint('foot.'+side,smooth(.025,.08,sign*x)*fall(.065,.145,y))
  r.add('rear_hoof.'+side,'foot.'+side,(sign*(.205 if sign<0 else .147),.043,-.125))
  r.transfer('rear_hoof.'+side,'foot.'+side,fall(.037,.072,y))
 r.add('tail.mid','tail',(-.12,.33,-.31))
 r.transfer('tail.mid','tail',smooth(.24,.36,-z))
 r.add('tail.tip','tail.mid',(-.24,.42,-.43))
 r.transfer('tail.tip','tail.mid',smooth(.38,.46,-z))
 # Animation-ready controls demonstrate restrained boxing/ear motion without
 # corrupting the existing body, boxing accessory, or special/idle channels.
 for side,sg in [('L',-1),('R',1)]:
  r.clip('ear.'+side,'fidget',[0,0,1],[0,sg*8,0,-sg*5,0])
  r.clip('front_hoof.'+side,'special',[1,0,0],[0,-6,4,0,0])
  r.clip('rear_hoof.'+side,'walk',[1,0,0],[0,3,0,-3,0])
 r.clip('jaw','act',[1,0,0],[0,5,9,4,0])
 r.clip('tail.mid','idle',[0,1,0],[0,5,0,-5,0])
 r.clip('tail.tip','idle',[0,1,0],[0,8,0,-8,0])

def ralph(r):
 x,y,z=r.x,r.y,r.z
 # Correct mouth/chin region accidentally tied to raised forearm.
 r.paint('head',smooth(.62,.74,y)*smooth(.085,.14,z)*fall(.205,.25,abs(x)))
 r.add('jaw','head',(0,.744,.107))
 r.transfer('jaw','head',band(.625,.685,.744,.795,y)*smooth(.115,.175,z)*fall(.14,.205,abs(x)))
 r.add('wrist.L','forearm.L',(-.30,.658,.105))
 r.paint('wrist.L',smooth(.235,.282,-x)*smooth(.61,.677,y)*smooth(.035,.095,z))
 r.add('gesture_finger.L','wrist.L',(-.312,.770,.172))
 r.transfer('gesture_finger.L','wrist.L',smooth(.748,.79,y)*band(.27,.30,.35,.38,-x))
 r.add('wrist.R','forearm.R',(.228,.439,.049))
 # The right paw is inside the pocket. Weight only the exposed patch; robe
 # folds remain on the forearm/body instead of peeling off with the wrist.
 view=r.doc['bufferViews'][r.doc['images'][0]['bufferView']]
 im=np.asarray(Image.open(io.BytesIO(r.bin[view['byteOffset']:view['byteOffset']+view['byteLength']])).convert('RGB'))
 uv=r.read(r.attr['TEXCOORD_0']);u=(uv[:,0]*(im.shape[1]-1)).astype(int)%im.shape[1];v=(uv[:,1]*(im.shape[0]-1)).astype(int)%im.shape[0]
 rgb=im[v,u]/255.;sat=(rgb.max(1)-rgb.min(1))/np.maximum(.02,rgb.max(1))
 gold_skin=smooth(.22,.43,sat)*smooth(.06,.24,rgb[:,0]-rgb[:,2])
 patch=band(.14,.19,.28,.32,x)*band(.33,.365,.455,.48,y)*band(.015,.03,.085,.11,z)
 r.paint('wrist.R',gold_skin*patch*.9)
 for sign,side in [(-1,'L'),(1,'R')]:
  # The foot was previously almost unweighted and partly root-bound.
  r.paint('foot.'+side,smooth(.05,.1,sign*x)*fall(.102,.18,y))
  r.add('webbed_toes.'+side,'foot.'+side,(sign*.22,.039,-.096 if sign<0 else .09))
  r.transfer('webbed_toes.'+side,'foot.'+side,smooth(.18,.25,sign*x)*fall(.06,.12,y))
  r.clip('webbed_toes.'+side,'walk',[0,0,1],[0,sign*6,0,sign*-3,0])
  r.clip('webbed_toes.'+side,'run',[0,0,1],[0,sign*9,0,sign*-5,0])
 r.clip('jaw','laugh',[1,0,0],[0,8,13,5,0])
 r.clip('jaw','act',[1,0,0],[0,6,0,4,0])
 r.clip('wrist.L','special',[1,0,0],[0,-8,3,-4,0])
 r.clip('gesture_finger.L','special',[0,0,1],[0,7,-4,4,0])

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=pathlib.Path);p.add_argument('dest',type=pathlib.Path);args=p.parse_args()
 args.dest.mkdir(exist_ok=True,parents=True)
 for name,fn in [('belton',belton),('ralph',ralph)]:
  r=Rig(args.source/(name+'.glb'));fn(r);r.finish(args.dest/(name+'.glb'))
