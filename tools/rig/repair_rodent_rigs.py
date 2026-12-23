#!/usr/bin/env python3
"""Adult and child rat joint paint — preserve hat, oversized ears, hands and long sculpted tail."""
import argparse,io
from pathlib import Path
import numpy as np
from PIL import Image
from repair_biped_rigs import Rig,smooth,fall,band
from repair_gomez_rig import smooth_surface

def prune_siblings(r):
 # Keep two sibling controls for a strongly weighted ancestor when the
 # articulation is straddling a joint, preventing a hard parent/child
 # switch merely because a fourth weak original influence exists.
 parent={c:i for i,n in enumerate(r.doc['nodes']) for c in n.get('children',[])}
 groups=[]
 for n in r.joints:
  k=n
  while k not in r.joints[:r.orig_n]:k=parent[k]
  groups.append(r.joints.index(k))
 groups=np.array(groups);out=np.zeros_like(r.w)
 for row,v in enumerate(r.w):
  agg=np.bincount(groups,weights=v,minlength=r.orig_n);order=np.argsort(-agg)
  gsel=[int(i) for i in order[:4] if agg[i]>.025]
  dom=gsel[0];siblings=np.argsort(-v*(groups==dom))
  reserve=v[siblings[1]]>.055 and groups[siblings[1]]==dom and agg[dom]>.45
  if reserve and len(gsel)==4:gsel.pop()
  sel=[int(np.argmax(v*(groups==g))) for g in gsel]
  if reserve and len(sel)<4:sel.append(int(siblings[1]))
  for i in np.argsort(-v):
   if len(sel)>=4:break
   if i not in sel and int(groups[i]) in gsel and v[i]>.015:sel.append(int(i))
  for g in gsel:
   members=[i for i in sel if groups[i]==g]
   total=v[members].sum()
   if total:out[row,members]=v[members]*agg[g]/total
  out[row]/=max(out[row].sum(),1e-9)
 r.w=out

def pink_mask(r):
 view=r.doc['bufferViews'][r.doc['images'][0]['bufferView']]
 im=np.asarray(Image.open(io.BytesIO(r.bin[view['byteOffset']:view['byteOffset']+view['byteLength']])).convert('RGB'))
 uv=r.read(r.attr['TEXCOORD_0']);u=(uv[:,0]*(im.shape[1]-1)).astype(int)%im.shape[1];v=(uv[:,1]*(im.shape[0]-1)).astype(int)%im.shape[0]
 rgb=im[v,u]/255.
 return smooth(.02,.15,rgb[:,0]-rgb[:,1])*smooth(.015,.11,rgb[:,0]-rgb[:,2])

def rat(r,kid):
 x,y,z=r.x,r.y,r.z
 pink=pink_mask(r)
 if kid:
  jaw_pivot=(.035,.65,.147)
  jawmask=band(.522,.56,.635,.694,y)*smooth(.12,.215,z)*fall(.105,.195,abs(x))
 else:
  jaw_pivot=(.025,.70,.143)
  jawmask=band(.60,.638,.716,.765,y)*smooth(.14,.23,z)*fall(.095,.17,abs(x))
 r.add('jaw','head',jaw_pivot)
 r.transfer('jaw','head',jawmask)
 # The ears are pink exposed cartilage, not the fedora or propeller hat.
 for sign,side in [(-1,'L'),(1,'R')]:
  pivot=(sign*.151,.757,-.037) if kid else (sign*.135,.825,.01)
  r.add('ear.'+side,'head',pivot)
  width=smooth(.13,.205,sign*x) if kid else smooth(.11,.165,sign*x)
  height=band(.68,.74,.95,1.0,y) if kid else band(.81,.85,.97,1.0,y)
  r.transfer('ear.'+side,'head',width*height*pink)
 # Distinct adult and child wrists: the adult hangs one hand by his coat
 # and curls one high, while the child's two palms reach forward.
 if kid:
  arms=[
   ('L',(-.093,.469,.208),(-.085,.485,.302),band(-.27,-.15,.025,.085,x)*band(.37,.42,.59,.64,y)*smooth(.16,.255,z)*pink,smooth(.25,.32,z)),
   ('R',(.124,.470,.232),(.156,.485,.311),band(-.025,.055,.245,.30,x)*band(.35,.41,.59,.64,y)*smooth(.155,.25,z)*pink,smooth(.25,.32,z))]
 else:
  arms=[
   ('L',(-.205,.389,.012),(-.246,.335,.021),smooth(.17,.22,-x)*band(.265,.30,.38,.42,y)*band(-.09,-.045,.065,.11,z)*pink,fall(.31,.35,y)),
   ('R',(.231,.48,.125),(.281,.55,.221),smooth(.18,.245,x)*band(.44,.49,.61,.66,y)*smooth(.075,.17,z)*pink,smooth(.51,.58,y))]
 for side,pivot,tip,mask,dm in arms:
  r.add('wrist.'+side,'forearm.'+side,pivot)
  r.transfer('wrist.'+side,'forearm.'+side,mask)
  r.add('paw_digits.'+side,'wrist.'+side,tip)
  r.transfer('paw_digits.'+side,'wrist.'+side,dm)
 # Old generic solver assigned the ground-hugging pink tail tip to root;
 # constrain correction to the tail region far behind either foot.
 tail_patch=smooth(.08,.175,-z)*fall(.09,.20,y)*np.maximum(smooth(.045,.11,-x),smooth(.18,.26,-z))
 r.paint('tail',tail_patch)
 r.add('tail.mid','tail',(-.065,.13,-.198) if kid else (-.055,.13,-.22))
 r.transfer('tail.mid','tail',smooth(.095,.17,-z)*fall(.16,.31,y))
 r.add('tail.tip','tail.mid',(-.225,.028,-.275) if kid else (-.215,.027,-.305))
 r.transfer('tail.tip','tail.mid',smooth(.14,.245,-x)*fall(.035,.12,y))
 # Existing foot bone owns bare pink paws; toes flex instead of pulling
 # shorts, boot cuffs, or the floor tail.
 for sign,side in [(-1,'L'),(1,'R')]:
  r.add('toe_pad.'+side,'foot.'+side,(sign*(.15 if not kid else .17),.025,.095))
  r.transfer('toe_pad.'+side,'foot.'+side,smooth(.035,.12,z)*fall(.035,.07,y)*smooth(.05,.09,sign*x))
  r.clip('ear.'+side,'fidget',[0,0,1],[0,sign*7,0,sign*-4,0])
  r.clip('wrist.'+side,'act',[1,0,0],[0,sign*5,sign*-3,0,0])
  r.clip('paw_digits.'+side,'special',[1,0,0],[0,6,10,4,0])
 r.clip('jaw','act',[1,0,0],[0,5,8,4,0])
 r.clip('tail.mid','idle',[0,1,0],[0,4,0,-4,0])
 r.clip('tail.tip','idle',[0,1,0],[0,7,0,-7,0])

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('dest',type=Path);a=p.parse_args();a.dest.mkdir(exist_ok=True,parents=True)
 for name,kid in [('rat',False),('ratkid',True)]:
  r=Rig(a.source/(name+'.glb'));rat(r,kid);smooth_surface(r,2.5);prune_siblings(r);r.finish(a.dest/(name+'.glb'))
