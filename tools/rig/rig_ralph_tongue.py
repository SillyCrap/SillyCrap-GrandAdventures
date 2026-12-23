#!/usr/bin/env python3
"""Add a real independent tongue articulation to Ralph's existing sculpted
pink inner-mouth mound without cutting the continuous oral floor. The as-authored
tongue was assigned mainly to head, so the new head child inherits precisely the
same authored transforms at its rest pose; smooth radial/forward anchor falloff
preserves the fused root. Transfer only the existing head weight into an extra
skin influence, preserving every original non-head joint and all source art.
"""
import sys,json,struct,hashlib,copy,io
from pathlib import Path
from collections import defaultdict
import numpy as np
from PIL import Image
src,out=map(Path,sys.argv[1:3]);raw=src.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(raw)+raw).hexdigest()=="ea71803e1054d3ff46ffd700fb164cdb3309d14b"
nl=struct.unpack_from('<I',raw,12)[0];d=json.loads(raw[20:20+nl]);oldbin=raw[28+nl:];blob=bytearray(oldbin)
pr=d['meshes'][0]['primitives'][0]
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]);k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],k),dtype=dt,buffer=oldbin,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*dt.itemsize),dt.itemsize)).copy()
def append(srcidx,val):
 while len(blob)%4:blob.append(0)
 orig=copy.deepcopy(d['accessors'][srcidx]);cfg=copy.deepcopy(d['bufferViews'][orig['bufferView']]);cfg['byteOffset']=len(blob);cfg['byteLength']=val.nbytes;cfg.pop('byteStride',None);orig['bufferView']=len(d['bufferViews']);d['bufferViews'].append(cfg)
 orig['count']=len(val);orig.pop('byteOffset',None)
 if 'min' in orig:orig['min']=val.min(axis=0).tolist()
 if 'max' in orig:orig['max']=val.max(axis=0).tolist()
 d['accessors'].append(orig);blob.extend(val.tobytes());return len(d['accessors'])-1
attrs={k:read(i) for k,i in pr['attributes'].items()};P=attrs['POSITION'];F=read(pr['indices']).reshape(-1,3);Q,iv=np.unique(np.round(P,6),axis=0,return_inverse=True);N=attrs['NORMAL'];uv=attrs['TEXCOORD_0'];c=P[F].mean(1);n=N[F].mean(1)
view=d['bufferViews'][d['images'][0]['bufferView']];o=view.get('byteOffset',0);tex=np.array(Image.open(io.BytesIO(oldbin[o:o+view['byteLength']])).convert('RGB'))
u=uv[F].mean(1);C=tex[np.clip((u[:,1]*tex.shape[0]).astype(int),0,tex.shape[0]-1),np.clip((u[:,0]*tex.shape[1]).astype(int),0,tex.shape[1]-1)].astype(float);r,g,b=C.T;x,y,z=c.T
# Warm pink, upward-facing actual interior faces, not golden lip or dark palate.
m=(x>-.055)&(x<.125)&(y>.764)&(y<.814)&(z>.033)&(z<.189)&(r>100)&(r>g*1.25)&(b>g*.77)&(n[:,1]>.25)
# Surveyed central tongue mound: select neighboring support faces only where
# orally pink and inside the measured root envelope.
seed=np.unique(iv[F[m]])
qx,qy,qz=Q.T
def smooth(a):
 a=np.clip(a,0,1);return a*a*(3-2*a)
# Frog tongue rooted anteriorly near lower lip. Taper to zero before lip.
radius=np.sqrt(((qx-.033)/.105)**2+((qy-.793)/.039)**2)
weight=smooth((1-radius)/.55)*smooth((.187-qz)/.047)*smooth((qz-.025)/.045)
# Only source vertices on confirmed pink faces and their shared vertices are eligible.
eligible=np.isin(np.arange(len(Q)),seed);weight*=eligible
# Smooth along the actual welded surface, anchored zero outside selected oral floor.
edges=np.unique(np.sort(iv[F[:,[0,1,1,2,2,0]]].reshape(-1,2),axis=1),axis=0)
adj=defaultdict(list)
for a,b in edges:
 if a!=b:adj[a].append(b);adj[b].append(a)
for _ in range(2):
 new=weight.copy()
 for a in seed:
  ns=adj[a]
  if ns:new[a]=.72*weight[a]+.28*np.mean(weight[ns])
 weight=new
weight[weight<.015]=0
# Keep a modest motion envelope; full control still affects the actual mound.
weight*=.36
skin=d['skins'][0];names=[d['nodes'][j]['name'] for j in skin['joints']];head=names.index('head');oldibm=read(skin['inverseBindMatrices']);ib=oldibm.reshape(-1,4,4).transpose(0,2,1);newb=len(names);pivot=np.array([.033,.773,.167])
parent=np.linalg.inv(ib[head]);local=(ib[head]@np.r_[pivot,1])[:3];newnode=len(d['nodes']);d['nodes'].append({'name':'tongue.base','translation':local.tolist()});d['nodes'][skin['joints'][head]].setdefault('children',[]).append(newnode);skin['joints'].append(newnode)
rest=parent.copy();rest[:3,3]=pivot;skin['inverseBindMatrices']=append(skin['inverseBindMatrices'],np.concatenate([oldibm,np.linalg.inv(rest).astype(np.float32).T.reshape(1,16)]))
j=np.concatenate([attrs['JOINTS_0'],attrs['JOINTS_1']],axis=1);w=np.concatenate([attrs['WEIGHTS_0'],attrs['WEIGHTS_1']],axis=1)
# Source already uses eight influences. Keep each meaningful original influence;
# merge duplicate/zero or smallest numerical residual into the dominant joint.
# An exact-source and native authored-motion tolerance gates this operation.
changed=[];lost=[];transfers=np.zeros(len(P))
for i in np.flatnonzero(weight[iv]>.0):
 h=np.flatnonzero(j[i]==head)
 if not len(h):continue
 slot=int(np.argmin(w[i]));keep=int(np.argmax(w[i]))
 # Prefer a zero duplicate slot, otherwise replace only insignificant residual.
 if w[i,slot]>.002:continue
 delta=float(np.sum(w[i,h])*weight[iv[i]])
 if delta<=0:continue
 lost.append(float(w[i,slot]));w[i,keep]+=w[i,slot];w[i,slot]=0
 h=np.flatnonzero(j[i]==head);w[i,h]*=1-weight[iv[i]]
 j[i,slot]=newb;w[i,slot]=delta
 # Roundoff from duplicate head at removed slot is folded into dominant weight.
 w[i,keep]+=1-w[i].sum()
 changed.append(i);transfers[i]=delta
for suffix,idx in [('0',slice(0,4)),('1',slice(4,8))]:
 pr['attributes']['WEIGHTS_'+suffix]=append(pr['attributes']['WEIGHTS_'+suffix],np.ascontiguousarray(w[:,idx]))
 pr['attributes']['JOINTS_'+suffix]=append(pr['attributes']['JOINTS_'+suffix],np.ascontiguousarray(j[:,idx]))
print('largest displaced numerical residual',max(lost),'sum',sum(lost))
affected=transfers>.0
assert affected.sum()>20 and max(transfers)>.25
print('pink surveyed faces',m.sum(),'weighted raw rows',affected.sum(),'welded points',len(np.unique(iv[affected])),'peak transfer',max(transfers),'bounds',P[affected].min(0),P[affected].max(0))
d['buffers'][0]['byteLength']=len(blob);js=json.dumps(d,separators=(',',':')).encode();js+=b' '*((-len(js))%4);blob+=b'\0'*((-len(blob))%4)
out.write_bytes(b'glTF'+struct.pack('<II',2,12+8+len(js)+8+len(blob))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(blob),0x004e4942)+blob)
