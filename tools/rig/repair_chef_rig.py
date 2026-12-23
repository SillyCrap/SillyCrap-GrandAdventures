#!/usr/bin/env python3
"""Chef Whiskers: actual asymmetric elbow pivots, source clip rebase,
and eight-influence skin. Preserve original scan geometry and role gear."""
import argparse,json,struct
from pathlib import Path
import numpy as np
from repair_biped_rigs import Rig,smooth,fall,band
from repair_gomez_rig import smooth_surface
from repaint_belton_boxer_skin import guide
from scipy.sparse import coo_matrix,diags
from scipy.sparse.linalg import spsolve

def move_elbow(r,name,pivot):
 # Chef was built from a severely short generic forearm. Shift its actual
 # pivot into the visible elbow, preserve rotations and translate the
 # existing translation paths by the same local-space delta.
 i=r.names.index(name);node=r.joints[i]
 parent=next(k for k,v in enumerate(r.doc['nodes']) if node in v.get('children',[]))
 inv=np.linalg.inv(r.g[r.joints.index(parent)])
 before=r.g[i].copy();after=before.copy();after[:3,3]=pivot
 delta=(inv@after)[:3,3]-(inv@before)[:3,3]
 n=r.doc['nodes'][node];n['translation']=(np.asarray(n['translation'])+delta).tolist()
 r.g[i]=after;r.ib[i]=np.linalg.inv(after)
 for anim in r.doc['animations']:
  for ch in anim['channels']:
   if ch['target']['node']!=node or ch['target']['path']!='translation':continue
   sampler=anim['samplers'][ch['sampler']]
   assert sampler.get('interpolation','LINEAR')!='CUBICSPLINE'
   values=(r.read(sampler['output'])+delta).astype('<f4')
   sampler['output']=r.append(values,'VEC3',5126)
 print('  relocated',name,'local delta',delta.round(5))

def chef_base_arms(r):
 # Same connected-surface strategy as the proven Belton boxer repaint,
 # but guides and landmarks belong to the asymmetric Chef sculpt.
 p,inv=np.unique(np.round(r.p,5),axis=0,return_inverse=True);n=len(p)
 x,y,z=p.T
 left=np.array([[-.16,.61,.008],[-.17,.55,.07],[-.155,.493,.116],[-.118,.465,.19],[-.05,.445,.27]])
 right=np.array([[.15,.62,0],[.24,.55,.06],[.272,.505,.115],[.266,.678,.153],[.285,.767,.199],[.3,.855,.16]])
 l,phase_l=guide(p,left);rr,phase_r=guide(p,right)
 head=smooth(.60,.72,y)*fall(.175,.24,x)
 tail=smooth(.13,.245,-x)*smooth(.08,.18,-z)
 belly=fall(.07,.15,abs(x))*fall(.37,.44,y)
 low=smooth(.32,.40,y)
 l0=l*fall(.04,.10,x)*low*(1-head)*(1-tail)*(1-belly)
 r0=rr*smooth(.09,.18,x)*low*(1-head)*(1-tail)
 pins=np.column_stack((
   smooth(.145,.225,z)*band(.35,.40,.52,.57,y)*fall(.025,.085,x)*smooth(.10,.22,l),
   smooth(.215,.262,x)*smooth(.66,.76,y)*smooth(.02,.09,z)))
 x0=np.stack((l0,r0),axis=1)
 zero=np.maximum.reduce([head,tail,belly,1-np.maximum(l,rr)])
 diag=.2+9.0*zero**2+8.0*pins.max(1)**2
 target=(.2*x0+8.0*pins**2)/diag[:,None]
 ids=r.read(r.doc['meshes'][0]['primitives'][0]['indices']).reshape(-1,3)
 ed=np.sort(np.vstack([inv[ids[:,[0,1]]],inv[ids[:,[1,2]]],inv[ids[:,[2,0]]]]),axis=1)
 ed=np.unique(ed[ed[:,0]!=ed[:,1]],axis=0)
 a,b=ed.T;length=np.linalg.norm(p[a]-p[b],axis=1)
 weights=np.clip(.022/np.maximum(length,.003),.12,5)**1.3
 off=coo_matrix((-np.r_[weights,weights],(np.r_[a,b],np.r_[b,a])),shape=(n,n)).tocsr()
 lap=off+diags(-np.asarray(off.sum(axis=1)).ravel())
 pa=np.clip(spsolve(lap*4.0+diags(diag),target*diag[:,None]),0,1)
 pa/=np.maximum(1.,pa.sum(1))[:,None]
 # Explicit far-tail and head guard: arm influence tends continuously to
 # zero rather than diffusing into the dangling tail and facial fur.
 pa*=((1-tail)*(1-head*.96))[:,None]
 phase=np.stack((smooth(1.0,2.6,phase_l),smooth(1.0,2.8,phase_r)),axis=1)
 distal=pa*phase
 distal=np.clip(spsolve(lap*2.6+diags(diag),distal*diag[:,None]),0,pa)
 arm=np.column_stack((pa[:,0]-distal[:,0],distal[:,0],pa[:,1]-distal[:,1],distal[:,1]))[inv]
 arm_ids=[r.names.index(k) for k in ['upperarm.L','forearm.L','upperarm.R','forearm.R']]
 weight=r.w.copy();old=weight[:,arm_ids].sum(1);weight[:,arm_ids]=0
 rem=weight.sum(1);fallback=np.zeros_like(weight)
 x,y,z=r.x,r.y,r.z
 h=(smooth(.59,.73,y)*fall(.18,.24,x))
 t=smooth(.13,.245,-x)*smooth(.08,.18,-z)*(1-h)
 chest=smooth(.335,.535,y)*(1-h-t)
 fallback[:,r.names.index('head')]=h;fallback[:,r.names.index('tail')]=t
 fallback[:,r.names.index('chest')]=chest;fallback[:,r.names.index('hips')]=1-h-t-chest
 core=weight/(rem[:,None]+1e-9)
 ratio=smooth(.05,.35,rem)[:,None]
 core=core*ratio+(1-ratio)*fallback
 weight=core*np.maximum(0,1-arm.sum(1))[:,None];weight[:,arm_ids]=arm
 outer=np.maximum(old,arm.sum(1))>.0001
 r.w[outer]=weight[outer];r.changed|=outer

def smooth_new_groups(r,strength=2.0):
 # Smooth sibling ratios within each existing joint's influence; do not
 # diffuse old parent groups into another body part after anatomical paint.
 p,inv=np.unique(np.round(r.p,5),axis=0,return_inverse=True);n=len(p)
 idx=r.read(r.doc['meshes'][0]['primitives'][0]['indices']).reshape(-1,3)
 ed=np.sort(np.vstack([inv[idx[:,[0,1]]],inv[idx[:,[1,2]]],inv[idx[:,[2,0]]]]),axis=1)
 ed=np.unique(ed[ed[:,0]!=ed[:,1]],axis=0);a,b=ed.T
 length=np.linalg.norm(p[a]-p[b],axis=1);ww=np.clip(.022/np.maximum(length,.003),.12,5)**1.3
 off=coo_matrix((-np.r_[ww,ww],(np.r_[a,b],np.r_[b,a])),shape=(n,n)).tocsr()
 lap=off+diags(-np.asarray(off.sum(axis=1)).ravel())
 cnt=np.bincount(inv);target=np.zeros((n,len(r.names)));np.add.at(target,inv,r.w);target/=cnt[:,None]
 parents={c:i for i,nd in enumerate(r.doc['nodes']) for c in nd.get('children',[])}
 groups=[]
 for nd in r.joints:
  k=nd
  while k not in r.joints[:r.orig_n]:k=parents[k]
  groups.append(r.joints.index(k))
 for group in set(groups):
  ids=[i for i,k in enumerate(groups) if k==group]
  if len(ids)<2:continue
  total=target[:,ids].sum(1)
  ratio=target[:,ids]/np.maximum(total[:,None],1e-9)
  diag=.2+6*total
  solved=np.maximum(0,spsolve(lap*strength+diags(diag),ratio*diag[:,None]))
  solved/=np.maximum(1e-9,solved.sum(1))[:,None]
  # Preserve the original total at each mesh vertex.
  own=r.w[:,ids].sum(1)
  r.w[:,ids]=solved[inv]*own[:,None]
  r.changed|=own>1e-7

def chef(r):
 x,y,z=r.x,r.y,r.z
 move_elbow(r,'forearm.L',(-.155,.493,.116))
 move_elbow(r,'forearm.R',(.272,.505,.115))
 # Repaint the original arm groups with a welded connected-surface guide.
 chef_base_arms(r)
 smooth_surface(r,15.0)
 left_mask=band(-.25,-.17,.045,.10,x)*band(.34,.405,.525,.58,y)*smooth(.10,.17,z)
 r.add('jaw','head',(-.01,.675,.147))
 r.transfer('jaw','head',band(.59,.625,.675,.724,y)*smooth(.17,.235,z)*fall(.105,.16,abs(x)))
 # White teeth/muzzle stay on jaw. The pink exposed tongue has its own
 # short hinge; no invented extra mesh geometry.
 r.add('tongue','jaw',(-.043,.656,.239))
 tongue_mask=band(-.13,-.07,.015,.045,x)*band(.53,.565,.645,.677,y)*smooth(.23,.285,z)
 r.transfer('tongue','jaw',tongue_mask)
 # Ears are asymmetrically under/beside the chef hat. Use only the far
 # ear tips clear of brim and waving paw.
 r.add('ear.L','head',(-.112,.776,.118))
 r.transfer('ear.L','head',band(-.22,-.16,-.08,-.025,x)*band(.73,.775,.836,.88,y)*band(.02,.08,.16,.22,z))
 r.add('ear.R','head',(.119,.782,.097))
 r.transfer('ear.R','head',band(.07,.12,.18,.23,x)*band(.75,.79,.87,.91,y)*band(.015,.06,.16,.21,z))
 # Lower left offered paw and the right waving paw have dissimilar
 # wrists. The waving paw begins above the upper cuff.
 for side,pivot,tip,mask,digit in [
  ('L',(-.118,.465,.19),(-.050,.446,.252),left_mask*smooth(.16,.22,z),smooth(.222,.275,z)),
  ('R',(.266,.678,.153),(.285,.767,.199),smooth(.206,.27,x)*smooth(.615,.72,y)*smooth(.07,.14,z),smooth(.72,.80,y))]:
  r.add('wrist.'+side,'forearm.'+side,pivot)
  r.transfer('wrist.'+side,'forearm.'+side,mask)
  r.add('paw_digits.'+side,'wrist.'+side,tip)
  r.transfer('paw_digits.'+side,'wrist.'+side,digit)
 for sg,side in [(-1,'L'),(1,'R')]:
  r.paint('foot.'+side,smooth(.04,.09,sg*x)*fall(.055,.14,y))
  r.add('toe_pad.'+side,'foot.'+side,(-.13,.037,.058) if sg<0 else (.176,.037,.002))
  toe_mask=smooth(.035,.095,z) if sg<0 else smooth(.15,.215,x)
  r.transfer('toe_pad.'+side,'foot.'+side,toe_mask*fall(.045,.075,y))
 r.add('tail.mid','tail',(-.21,.31,-.22))
 r.transfer('tail.mid','tail',smooth(.13,.235,-x)*smooth(.09,.19,-z))
 r.add('tail.tip','tail.mid',(-.30,.47,-.27))
 r.transfer('tail.tip','tail.mid',smooth(.23,.31,-x)*smooth(.32,.44,y))
 for side,sg in [('L',-1),('R',1)]:
  r.clip('ear.'+side,'fidget',[0,0,1],[0,sg*9,0,sg*-5,0])
  r.clip('paw_digits.'+side,'special',[1,0,0],[0,6,10,4,0])
 r.clip('wrist.R','act',[0,0,1],[0,8,-7,5,0])
 r.clip('jaw','act',[1,0,0],[0,6,11,4,0])
 r.clip('tongue','act',[1,0,0],[0,4,-4,3,0])
 r.clip('tail.mid','idle',[0,1,0],[0,7,0,-7,0])
 r.clip('tail.tip','idle',[0,1,0],[0,11,0,-11,0])

def finish_eight(r,out):
 # The textured fur scan joins dense lip/finger/ear surfaces and needs more
 # than four widely separated influences in transition regions. Godot's
 # native glTF importer supports two JOINTS/WEIGHTS sets (eight total).
 _,inv=np.unique(np.round(r.p,6),axis=0,return_inverse=True)
 sums=np.zeros((int(inv.max())+1,len(r.names)));counts=np.bincount(inv)
 np.add.at(sums,inv,r.w)
 w_dense=sums[inv]/counts[inv,None]
 k=np.argsort(-w_dense,axis=1,kind='stable')[:,:8]
 w=np.take_along_axis(w_dense,k,axis=1);w=w/w.sum(1,keepdims=True)
 for i in range(2):
  r.attr['JOINTS_'+str(i)]=r.append(k[:,i*4:(i+1)*4].astype('u1'),'VEC4',5121)
  r.attr['WEIGHTS_'+str(i)]=r.append(w[:,i*4:(i+1)*4].astype('<f4'),'VEC4',5126)
 ib=np.concatenate((r.ib,np.array([np.linalg.inv(g) for g in r.g[r.orig_n:]]))).transpose(0,2,1).reshape(-1,16).astype('<f4')
 r.skin['inverseBindMatrices']=r.append(ib,'MAT4',5126)
 r.doc['buffers'][0]['byteLength']=len(r.bin)
 assert np.isfinite(w).all() and np.max(abs(w.sum(1)-1))<1e-5 and (w>=0).all()
 xyz=np.c_[r.p,np.ones(len(r.p))]
 G=np.array(r.g);bind=ib.reshape(-1,4,4).transpose(0,2,1);matrices=G@bind
 result=np.zeros((len(r.p),4))
 for c in range(8):result+=np.einsum('nij,nj->ni',matrices[k[:,c]],xyz)*w[:,c,None]
 err=np.linalg.norm(result[:,:3]-r.p,axis=1).max()
 assert err<1e-5
 s=json.dumps(r.doc,separators=(',',':'),ensure_ascii=False).encode('utf8');s+=b' '*(-len(s)%4)
 r.bin+=b'\0'*(-len(r.bin)%4)
 out.write_bytes(struct.pack('<III',0x46546C67,2,28+len(s)+len(r.bin))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(r.bin),0x004E4942)+r.bin)
 dense=np.zeros_like(r.w)
 for c in range(8):np.add.at(dense,(np.arange(len(w)),k[:,c]),w[:,c])
 print('Chef',r.orig_n,'->',len(r.names),'bones, eight normalized influences, bind max error',err)
 for name in r.names[r.orig_n:]:
  col=dense[:,r.names.index(name)]
  print(name,'meaningfully weighted',int((col>.1).sum()),'max',round(float(col.max()),3))
  assert (col>.1).sum()>=8

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('dest',type=Path);a=p.parse_args();a.dest.mkdir(exist_ok=True,parents=True)
 r=Rig(a.source/'cat_frantic.glb');chef(r);smooth_new_groups(r,2.0);finish_eight(r,a.dest/'cat_frantic.glb')
