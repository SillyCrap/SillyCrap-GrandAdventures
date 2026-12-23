#!/usr/bin/env python3
"""Anatomically painted Gomez source mesh.
The sculpted ears, hat, hands and tail are preserved.
"""
import argparse
from pathlib import Path
import numpy as np
from repair_biped_rigs import Rig,smooth,fall,band
from repaint_belton_boxer_skin import guide
from scipy.sparse import coo_matrix,diags
from scipy.sparse.linalg import spsolve

def smooth_surface(r,strength):
 # Diffuse anatomical masks along the welded, connected surface, not in
 # Euclidean space across nearby limbs. Rigid regions remain constrained;
 # joints gain stable transitions and UV seam vertices agree.
 p,inv=np.unique(np.round(r.p,5),axis=0,return_inverse=True);n=len(p)
 idx=r.read(r.doc['meshes'][0]['primitives'][0]['indices']).reshape(-1,3)
 edges=np.sort(np.vstack([inv[idx[:,[0,1]]],inv[idx[:,[1,2]]],inv[idx[:,[2,0]]]]),axis=1)
 edges=np.unique(edges[edges[:,0]!=edges[:,1]],axis=0)
 count=np.bincount(inv);target=np.zeros((n,len(r.names)))
 np.add.at(target,inv,r.w);target/=count[:,None]
 a,b=edges.T;length=np.linalg.norm(p[a]-p[b],axis=1)
 weights=np.clip(.022/np.maximum(length,.003),.12,5)**1.3
 off=coo_matrix((-np.r_[weights,weights],(np.r_[a,b],np.r_[b,a])),shape=(n,n)).tocsr()
 lap=off+diags(-np.asarray(off.sum(axis=1)).ravel())
 affected=np.bincount(inv,weights=r.changed)>0
 diag=.7+2.*target.max(1)**4
 diag[~affected]=5.
 # Hard anatomical target interiors stay close to their authored value;
 # broad transition zones smooth over welded connected surface.
 solved=np.maximum(0,spsolve(lap*strength+diags(diag),target*diag[:,None]))
 solved/=np.maximum(1e-9,solved.sum(1))[:,None]
 r.w=solved[inv]
 r.changed|=np.max(abs(r.w[:,:r.orig_n]-r.orig_w),axis=1)>1e-6

def prune_hierarchical(r):
 # Keep the combined legacy-parent influence continuous after reducing to
 # four GPU weights. Transfer discarded sibling contributions to a kept
 # sibling instead of accidentally throwing away shoulder/head ownership.
 parent={c:i for i,n in enumerate(r.doc['nodes']) for c in n.get('children',[])}
 groups=[]
 for n in r.joints:
  k=n
  while k not in r.joints[:r.orig_n]: k=parent[k]
  groups.append(r.joints.index(k))
 groups=np.array(groups);out=np.zeros_like(r.w)
 for row,v in enumerate(r.w):
  agg=np.bincount(groups,weights=v,minlength=r.orig_n)
  order=np.argsort(-agg)
  gsel=[int(i) for i in order[:4] if agg[i]>.025]
  sel=[int(np.argmax(v*(groups==g))) for g in gsel]
  for i in np.argsort(-v):
   if len(sel)>=4:break
   if i not in sel and int(groups[i]) in gsel and v[i]>.015:sel.append(int(i))
  if not sel:sel=[int(v.argmax())]
  for g in gsel:
   group=[i for i in sel if groups[i]==g]
   if not group:continue
   total=v[group].sum()
   if total>0:out[row,group]=v[group]*agg[g]/total
  out[row]/=max(out[row].sum(),1e-9)
 r.w=out

def gomez(r):
 x,y,z=r.x,r.y,r.z
 # Gomez's lower muzzle and cheeks were partially weighted to the right
 # forearm; correct head without drawing the nearby raised paw upward.
 r.paint('head',smooth(.605,.68,y)*smooth(.12,.20,z)*fall(.20,.27,x))
 r.paint('head',smooth(.71,.80,y))
 r.add('jaw','head',(.068,.676,.132))
 r.transfer('jaw','head',band(.592,.625,.675,.72,y)*smooth(.135,.204,z)*band(-.13,-.06,.16,.23,x))
 # Ears protrude above the brim on either side; do not weight the hat.
 for side,sg,pivot in [('L',-1,(-.047,.825,.032)),('R',1,(.213,.824,.025))]:
  r.add('ear.'+side,'head',pivot)
  mask=smooth(.045,.085,-x) if sg<0 else smooth(.185,.222,x)
  r.transfer('ear.'+side,'head',mask*band(.81,.85,.945,.98,y)*band(-.10,-.05,.12,.18,z))
 # Staggered exposed paws instead of one wrist approximation; move weight
 # only from their existing forearms, keeping the coat cuffs attached.
 for side,pivot,tip,mask,digit in [
  ('L',(-.096,.475,.196),(-.027,.461,.264),smooth(.105,.20,z)*fall(.035,.095,x)*band(.38,.42,.53,.57,y),smooth(.218,.265,z)*smooth(-.135,-.055,x)),
  ('R',(.223,.455,.135),(.293,.503,.216),smooth(.16,.232,x)*smooth(.095,.16,z)*band(.36,.41,.57,.61,y),smooth(.252,.305,x)*smooth(.12,.20,z))]:
  r.add('wrist.'+side,'forearm.'+side,pivot)
  r.transfer('wrist.'+side,'forearm.'+side,mask)
  r.add('paw_digits.'+side,'wrist.'+side,tip)
  r.transfer('paw_digits.'+side,'wrist.'+side,digit)
 # Fix foot assigned to root/shin; separate distal paws (not human fingers).
 for sg,side in [(-1,'L'),(1,'R')]:
  r.paint('foot.'+side,smooth(.04,.10,sg*x)*fall(.06,.135,y))
  r.add('toe_pad.'+side,'foot.'+side,(sg*(.12 if sg<0 else .22),.045,.081 if sg<0 else -.032))
  mask=smooth(.072,.114,z) if sg<0 else smooth(.18,.23,x)
  r.transfer('toe_pad.'+side,'foot.'+side,mask*fall(.04,.07,y))
 # Large back-curled tail: retain prior tail weight while interpolating ends.
 r.add('tail.mid','tail',(-.214,.257,-.203))
 r.transfer('tail.mid','tail',smooth(.145,.245,-x)*smooth(.085,.165,-z))
 r.add('tail.tip','tail.mid',(-.315,.358,-.250))
 r.transfer('tail.tip','tail.mid',smooth(.245,.32,-x)*smooth(.25,.36,y))
 for side,sg in [('L',-1),('R',1)]:
  r.clip('ear.'+side,'fidget',[0,0,1],[0,sg*10,0,sg*-5,0])
  r.clip('wrist.'+side,'act',[1,0,0],[0,sg*5,sg*-5,0,0])
  r.clip('paw_digits.'+side,'special',[1,0,0],[0,7,12,6,0])
 r.clip('jaw','act',[1,0,0],[0,6,10,4,0])
 r.clip('tail.mid','idle',[0,1,0],[0,6,0,-6,0])
 r.clip('tail.tip','idle',[0,1,0],[0,10,0,-10,0])

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('dest',type=Path);a=p.parse_args();a.dest.mkdir(exist_ok=True,parents=True)
 r=Rig(a.source/'gomez.glb');gomez(r);smooth_surface(r,2.5);prune_hierarchical(r);r.finish(a.dest/'gomez.glb')
