"""Belton authentic left lower-belt/abdomen-to-thigh/jiggle skin transition.
Uses exact native source clip matrices plus signed joint probes. Local existing
weight reallocation only; all original geometry, clips, bare fists, armor,
central jiggle core, tail, and PBR sources unchanged.
Usage: python refine_belton_left_belly_seam.py source.glb native_clip_poses.json candidate.glb
"""
import sys,json,struct,hashlib
from pathlib import Path
from scipy.spatial.transform import Rotation
import numpy as np
source,poses,dest=map(Path,sys.argv[1:]);raw=source.read_bytes();sha=lambda b:hashlib.sha1(b'blob %d\0'%len(b)+b).hexdigest()
assert sha(raw)=='35d3c89be0456192376bf32ca0902ee164f07c7a'
n=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+n]);bin=raw[28+n:];buf=bytearray(bin)
def read(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];typ={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]);return np.ndarray((a['count'],typ),dtype=dt,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',typ*dt.itemsize),dt.itemsize))
pr=g['meshes'][0]['primitives'][0];a=pr['attributes'];P=read(a['POSITION']);J=np.c_[read(a['JOINTS_0']),read(a['JOINTS_1'])];W=np.c_[read(a['WEIGHTS_0']),read(a['WEIGHTS_1'])];T=read(pr['indices']).reshape(-1,3);skin=g['skins'][0];N=[g['nodes'][i]['name'] for i in skin['joints']];M=np.zeros((len(P),len(N)));np.add.at(M,(np.repeat(np.arange(len(P)),8),J.ravel()),W.ravel())
# preserve coincident UV split weights exactly where shared source skin agrees
_,first,iv=np.unique(np.c_[np.round(P,6),np.round(M,6)],axis=0,return_index=True,return_inverse=True);p=P[first];w=M[first].copy();x,y,z=p.T
edges=np.unique(np.sort(iv[T][:,[0,1,1,2,2,0]].reshape(-1,2),axis=1),axis=0);L=np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1);edges=edges[L>.008];L=L[L>.008]
# Exact source hotspots at left lower belt/abdomen seam. No wrist, hoof, face or central jiggle changes.
regions=[];allowed=[]
# Actual high-strain connection at the left lower belly side of the belt,
# not the central jiggle core. Source native air/run peak nearly 11x.
A=[N.index(k) for k in ['hips','spine','chest','thigh.L','jiggle']]
region=(x>-.16)&(x<-.025)&(y>.355)&(y<.455)&(z>.10)&(z<.225)&(w[:,A].sum(1)>.85)
# Include the outer high-jiggle seam points, keep true lower/central soft-body core.
regions=[region,np.zeros_like(region)];allowed=[A,A]
active=regions[0]|regions[1];assert not (regions[0]&regions[1]).any()
sel=np.r_[np.flatnonzero(active)]
e_mask=active[edges[:,0]]|active[edges[:,1]]
e=edges[e_mask];el=L[e_mask];ea,eb=e.T
verts=np.unique(e);rem=np.full(len(p),-1);rem[verts]=np.arange(len(verts));qa,qb=rem[ea],rem[eb];pv=p[verts];wv=w[verts];hp=np.c_[pv,np.ones(len(pv))]
# Real native animation matrices captured from all eight exact source clips.
sets=json.loads(poses.read_text());keys=list(sets);mats=[np.array([sets[q][nm] for nm in N],dtype=np.float32) for q in keys]
# Conservative original mesh-space and local signed 25 degree probes for
# each distinct joint that could be affected; 8 actual bones, plus head/jiggle
# and thighs/hips/spine, ensure no hidden regression in neighboring joints.
rest=np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1));parent={c:i for i,n in enumerate(g['nodes']) for c in n.get('children',[])}
def desc(b):
 ds=[]
 for j,node in enumerate(skin['joints']):
  while node in parent and node!=skin['joints'][b]:node=parent[node]
  if node==skin['joints'][b]:ds.append(j)
 return ds
for bone in range(1,len(N)):
 R=rest[bone,:3,:3];axis=np.concatenate([np.eye(3),R.T/np.linalg.norm(R,axis=0)[:,None]])
 ds=desc(bone);pos=rest[bone,:3,3]
 for ax in axis:
  for angle in [-25,25]:
   r=Rotation.from_rotvec(ax*np.deg2rad(angle)).as_matrix();t=pos-r@pos
   m=np.tile(np.c_[np.eye(3),np.zeros(3)],(len(N),1,1));m[ds]=np.c_[r,t];mats.append(m.astype(np.float32))
tr=np.einsum('pkij,vj->pvki',np.array(mats,dtype=np.float32),hp.astype(np.float32))
basepose=np.einsum('pvki,vk->pvi',tr,wv.astype(np.float32));orig=np.linalg.norm(basepose[:,qa]-basepose[:,qb],axis=2)/el
# Local smoothing targeted at worse actual and projected states. Each
# accepted proposal is evaluated over all real/synthetic samples; reject
# newly severe affected edges or pose-specific worsening above the source.
print('active welded',active.sum(),'edges',len(e),'poses',len(mats),'actual',len(keys),'original actual severe',int((orig[:len(keys)]>1.6).sum()),'max',orig[:len(keys)].max())
v=w.copy();best=None
for alpha in [.18,.35,.55]:
 v=w.copy()
 for it in range(56):
  candpos=np.einsum('pvki,vk->pvi',tr,v[verts].astype(np.float32));s=np.linalg.norm(candpos[:,qa]-candpos[:,qb],axis=2)/el
  # emphasize authentic lower-belt strain from real native clip; conservative
  # synthetic gates remain hard constraints below.
  hot=np.maximum(s.max(0)-1.30,0)
  for side in range(2):
   region=regions[side];A=allowed[side];mass=w[:,A].sum(1)
   if not region.any():continue
   mask=region[ea]&region[eb]&(hot>0)
   aa,bb=ea[mask],eb[mask];ss=np.clip(hot[mask]*alpha,0,.25)
   frac=np.divide(v[:,A],mass[:,None],out=np.zeros_like(v[:,A]),where=mass[:,None]>1e-9)
   diff=(frac[bb]-frac[aa])*ss[:,None]
   delta=np.zeros_like(frac);count=np.zeros(len(p));np.add.at(delta,aa,diff);np.add.at(delta,bb,-diff);np.add.at(count,aa,1);np.add.at(count,bb,1)
   v[:,A]=(frac+delta/np.maximum(count,1)[:,None])*mass[:,None]
  if it not in [7,15,23,31,39,47,55]:continue
  proposal=v.copy()
  if abs(proposal-w).max()>.48:continue
  # guarantee original topological boundaries and no newly severe edge
  # across any evaluated exact/synthetic state; damp localized offending
  # source vertices only, preserving strongest valid correction.
  for rr in range(18):
   cpos=np.einsum('pvki,vk->pvi',tr,proposal[verts].astype(np.float32));cur=np.linalg.norm(cpos[:,qa]-cpos[:,qb],axis=2)/el
   bad=np.any((cur>1.599)&(orig<=1.6),axis=0)
   bad|=np.any(cur>np.maximum(orig.max(1)[:,None]+.018,1.598),axis=0)
   if not bad.any():break
   idx=np.unique(e[bad]);proposal[idx]=(proposal[idx]+w[idx])*.5
  cpos=np.einsum('pvki,vk->pvi',tr,proposal[verts].astype(np.float32));cur=np.linalg.norm(cpos[:,qa]-cpos[:,qb],axis=2)/el
  bad=np.any((cur>1.6)&(orig<=1.6)) or np.any(cur.max(1)>orig.max(1)+.025) or np.any((cur>1.6).sum(1)>(orig>1.6).sum(1))
  if bad:continue
  score=(int((cur[:len(keys)]>1.6).sum()),float(cur[:len(keys)].max()),int((cur[len(keys):]>1.6).sum()))
  if best is None or score<best[0]:best=(score,proposal.copy(),cur.copy());print('best',alpha,it,score,flush=True)
assert best is not None
score,v,s=best
for clip in sorted(set(q.split(':')[0] for q in keys)):
 mask=np.array([q.startswith(clip+':') for q in keys]);o=orig[:len(keys)][mask];c=s[:len(keys)][mask]
 print(clip,'affected edges',int((o>1.6).sum()),'->',int((c>1.6).sum()),'peak',o.max(),'->',c.max())
print('synthetic affected',int((orig[len(keys):]>1.6).sum()),int((s[len(keys):]>1.6).sum()),'max',orig[len(keys):].max(),s[len(keys):].max())
changed=(np.max(abs(v-w),axis=1)>1e-7)[iv];candidate=v[iv];candidate[~changed]=M[~changed]
# Preserve all non-target bone authorities exactly, any changed row still
# fits the original eight-influence native capacity.
assert np.max(np.abs(candidate.sum(1)-M.sum(1)))<2e-6
assert np.max(np.count_nonzero(candidate>1e-8,axis=1))<=8
top=np.argsort(-candidate,axis=1,kind='stable')[:,:8];val=np.take_along_axis(candidate,top,axis=1);top[~changed]=J[~changed];val[~changed]=W[~changed]
for key,arr in [('JOINTS_0',top[:,:4]),('WEIGHTS_0',val[:,:4]),('JOINTS_1',top[:,4:]),('WEIGHTS_1',val[:,4:])]:read(a[key])[:]=arr
final=raw[:28+n]+bytes(buf);dest.write_bytes(final);print('changed rows',changed.sum(),'max change',abs(candidate-M).max(),'FINAL',sha(final))
