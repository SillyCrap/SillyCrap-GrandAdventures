#!/usr/bin/env python3
"""Local sleeve and robe skin correction only, preserving every authored GLB channel.
Usage: python refine_ralph_contact_seams.py INPUT.glb OUTPUT.glb.
"""
import sys, hashlib
from pathlib import Path
raw=Path(sys.argv[1]).read_bytes()
assert hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()=='cd1b56c228d35cd92b73e5c559e1fbc654cb6f90', 'Expected exact Ralph second-pass source'
from repair_biped_rigs import *
from scipy.sparse import coo_matrix,diags
from scipy.sparse.linalg import spsolve
r=Rig(pathlib.Path(sys.argv[1]))
for k in range(4):np.add.at(r.w,(np.arange(len(r.p)),r.read(r.attr['JOINTS_1'])[:,k]),r.read(r.attr['WEIGHTS_1'])[:,k])
p,inv=np.unique(np.round(r.p,5),axis=0,return_inverse=True)
idx=r.read(r.doc['meshes'][0]['primitives'][0]['indices']).reshape(-1,3)
ed=np.unique(np.sort(np.vstack([inv[idx[:,[0,1]]],inv[idx[:,[1,2]]],inv[idx[:,[2,0]]]]),axis=1),axis=0);ed=ed[ed[:,0]!=ed[:,1]]
a,b=ed.T
length=np.linalg.norm(p[a]-p[b],axis=1)
w=np.zeros((len(p),len(r.names)));np.add.at(w,inv,r.w);w/=np.bincount(inv)[:,None]
desc=[]
for j,n in enumerate(r.names):
 node=r.joints[j]; stack=[node];subs=[]
 while stack:
  i=stack.pop();subs.append(i);stack.extend(r.doc["nodes"][i].get("children",[]))
 desc.append([i for i,q in enumerate(r.joints) if q in subs])
def stress(w,j):
 influence=w[:,desc[j]].sum(axis=1);pivot=r.g[j][:3,3];offset=p-pivot
 ratios=[]
 for axis in np.eye(3):
  for angle in [-25,25]:
   if r.names[j]=="gesture_tip.L":angle=angle/25*12
   delta=Rotation.from_rotvec(axis*np.deg2rad(angle)).apply(offset)-offset
   pos=p+delta*influence[:,None]
   ratios.append(np.linalg.norm(pos[a]-pos[b],axis=1)/length)
 return np.max(np.array(ratios),axis=0)
orig=w.copy()
base=np.array([stress(orig,j) for j in range(len(r.names))])
x,y,z=p.T
# Mitigate only chest/robe contact or lower sleeve. Exclude actual pocket hand depth,
# raised hand, head, and feet. Region feathering centered at measured hot spots.
target_j=[r.names.index(k) for k in ['upperarm.R','thigh.L','spine','chest']]
region=(band(-.17,-.06,.28,.34,x)*band(.23,.27,.54,.61,y))
hot=np.zeros(len(p))
bad=np.max(base[target_j],axis=0)>1.48
hot[ed[bad].ravel()]=1
ww=np.clip(.022/np.maximum(length,.003),.12,5)**1.3
off=coo_matrix((np.r_[ww,ww],(np.r_[a,b],np.r_[b,a])),shape=(len(p),len(p))).tocsr()
avg=diags(1/np.maximum(np.asarray(off.sum(1)).ravel(),1e-9))@off
for _ in range(3):hot=np.maximum(hot,(avg@hot)*.88)
region*=hot
def truncate(v):
 k=np.argsort(-v,axis=1,kind='stable')[:,:8];o=np.zeros_like(v);np.put_along_axis(o,k,np.take_along_axis(v,k,axis=1),axis=1);return o/o.sum(1,keepdims=True)


v=orig.copy()
for t in range(19):
 vv=truncate(v);vv[region<=0]=orig[region<=0]
 rat=np.array([stress(vv,j) for j in range(len(r.names))])
 severity=np.maximum(np.max(rat[target_j],axis=0)-1.43,0)
 severity*=np.minimum(region[a],region[b])
 diff=(v[b]-v[a])*np.clip(severity*.5,0,.20)[:,None]
 d=np.zeros_like(v);cnt=np.zeros(len(p))
 np.add.at(d,a,diff);np.add.at(d,b,-diff)
 np.add.at(cnt,a,(severity>0));np.add.at(cnt,b,(severity>0))
 v+=d/np.maximum(cnt,1)[:,None]
# Only rows changed by actual pair adjustments are rewritten; preserve original
# 8-weight ordering and bit values for all other rows, including gesture/cigar.
affected=(np.max(abs(v-orig),axis=1)>1e-7)[inv]
k=np.argsort(-v,axis=1,kind='stable')[:,:8][inv]
val=np.take_along_axis(v[inv],k,axis=1);val/=val.sum(1,keepdims=True)
for i in range(2):
 oldk=r.read(r.attr['JOINTS_'+str(i)]);oldw=r.read(r.attr['WEIGHTS_'+str(i)])
 oldk[affected]=k[affected,i*4:i*4+4];oldw[affected]=val[affected,i*4:i*4+4]
 r.attr['JOINTS_'+str(i)]=r.append(oldk,'VEC4',5121)
 r.attr['WEIGHTS_'+str(i)]=r.append(oldw,'VEC4',5126)
r.doc['buffers'][0]['byteLength']=len(r.bin)
s=json.dumps(r.doc,separators=(',',':'),ensure_ascii=False).encode('utf8');s+=b' '*(-len(s)%4);r.bin+=b'\0'*(-len(r.bin)%4)
pathlib.Path(sys.argv[2]).write_bytes(struct.pack('<III',0x46546C67,2,28+len(s)+len(r.bin))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(r.bin),0x004E4942)+r.bin)
print("changed",int(affected.sum()),"unchanged",int((~affected).sum()),"max delta",np.max(abs(v-orig)))
vv=truncate(v);vv[~((np.max(abs(v-orig),axis=1)>1e-7))]=orig[~((np.max(abs(v-orig),axis=1)>1e-7))]
rat=np.array([stress(vv,j) for j in range(len(r.names))])
assert not (((rat>1.6)&(base<=1.6))).any()
for j,n in enumerate(r.names):print(n,int((base[j]>1.6).sum()),int((rat[j]>1.6).sum()),round(float(base[j].max()),4),round(float(rat[j].max()),4))
