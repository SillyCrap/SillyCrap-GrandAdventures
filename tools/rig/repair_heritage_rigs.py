#!/usr/bin/env python3
"""Preserve Granny Ram's cane/chime and Ja-Wu's pipe, wicker hat and tail.
Source anatomy patches, reproducing Granny's earlier runtime cane/apron
correction before adding genuine fitted wrist/hoof, jaw and ear controls.
"""
import argparse
from pathlib import Path
import numpy as np
from repair_biped_rigs import Rig,smooth,fall,band
from repair_guardian_rigs import local_smooth,color,source_id

EXPECTED={"ram":"6f199f25a5b354d396894f7030060a18bd4ff136","jui_herder":"5647226b8a9dc7c5d8812c32b039f6f284c4e3e4"}

def granny(r):
 x,y,z=r.x,r.y,r.z;rgb=color(r)
 # Keep the established apron reduction exactly in the original envelope.
 apron=.24*fall(.090,.145,z)*fall(.100,.220,abs(x))*fall(.380,.485,y)
 arm=[r.names.index('upperarm.R'),r.names.index('forearm.R')]
 total=r.w[:,arm].sum(1);remaining=1-total
 good=(apron>.0001)&(total>.00001)&(remaining>.00001)
 for b in range(r.orig_n):
  r.w[good,b]*=(1-apron[good]) if b in arm else (1+total[good]*apron[good]/remaining[good])
 r.changed|=good
 # Actual left/right hoof centers are strongly asymmetric, and the generic
 # old foot bones were effectively empty. Child of each shin at the visible
 # hoof seat, not a set of fictitious human toes.
 for side,pivot,mask in [
  ('L',(-.024,.051,-.103),band(-.108,-.078,.025,.067,x)*fall(.082,.137,y)*fall(.018,.084,z)),
  ('R',(.282,.058,-.067),smooth(.21,.248,x)*fall(.087,.15,y)*fall(.035,.085,z))]:
  r.add('hoof.'+side,'shin.'+side,pivot)
  r.paint('hoof.'+side,mask)
  r.clip('hoof.'+side,'walk',[1,0,0],[0,3,0,-2,0])
  r.clip('hoof.'+side,'run',[1,0,0],[0,4,0,-3,0])
 # Horns, spectacles, head and cheek stay one coherent cranial volume.
 r.paint('head',smooth(.765,.86,y)*band(-.25,-.20,.245,.305,x))
 pink=smooth(.042,.12,rgb[:,0]-rgb[:,1])*smooth(.02,.105,rgb[:,0]-rgb[:,2])
 for sign,side in [(-1,'L'),(1,'R')]:
  pivot=(sign*.145,.861,.153)
  r.add('ear.'+side,'head',pivot)
  mask=smooth(.11,.174,sign*x)*band(.782,.817,.883,.92,y)*band(.03,.075,.23,.29,z)*pink
  r.transfer('ear.'+side,'head',mask)
  r.clip('ear.'+side,'fidget',[0,0,1],[0,sign*5,0,sign*-3,0])
 r.add('jaw','head',(.018,.716,.226))
 r.transfer('jaw','head',band(.642,.671,.712,.746,y)*smooth(.22,.28,z)*fall(.11,.15,abs(x)))
 r.clip('jaw','act',[1,0,0],[0,4,5,2,0])
 # Cane shaft is rigid in the hand, never driven by the feet. Preserve the
 # exact old shaft envelope and strengthen it to a single coherent grip.
 r.add('hand_cane.R','forearm.R',(.183,.486,.164))
 shaft=(x>=.128)&(x<=.202)&(y<=.42)&(z>=.164)&(z<=.243)
 grip=band(.112,.151,.241,.284,x)*band(.388,.437,.523,.555,y)*smooth(.117,.181,z)
 r.paint('hand_cane.R',np.maximum(grip,shaft.astype(float)))
 # Chime handle is held in the left hand; the dangling assembly gets a
 # restrained separate pivot at its actual upper suspension knot.
 r.add('hand_chime.L','forearm.L',(-.245,.562,.082))
 hold=smooth(.19,.232,-x)*band(.488,.534,.622,.658,y)*smooth(.04,.105,z)
 chime=smooth(.267,.314,-x)*band(.09,.135,.62,.67,y)*smooth(.13,.185,z)
 r.paint('hand_chime.L',np.maximum(hold,chime))
 r.add('chime.hang','hand_chime.L',(-.347,.601,.235))
 r.transfer('chime.hang','hand_chime.L',smooth(.285,.324,-x)*fall(.53,.595,y)*smooth(.15,.20,z))
 r.clip('chime.hang','walk',[0,0,1],[0,4,0,-4,0])
 r.clip('chime.hang','act',[1,0,0],[0,3,5,2,0])
 r.clip('hand_chime.L','act',[1,0,0],[0,1,3,0,0])
 # Carry cane and grip together without adding extra movement beyond the
 # current forearm clip; the grip is ready for authored wrist animation.
 local_smooth(r)
 # Rigid shaft overrides any smoothing on all welded UV mates.
 _,inv=np.unique(np.round(r.p,6),axis=0,return_inverse=True)
 lock=(np.bincount(inv,weights=shaft)>0)[inv]
 r.w[lock]=0;r.w[lock,r.names.index('hand_cane.R')]=1.;r.changed|=lock

def herder(r):
 x,y,z=r.x,r.y,r.z;rgb=color(r)
 # Hat brim sits over both ears and is kept on the head.
 pink=smooth(.028,.10,rgb[:,0]-rgb[:,1])*smooth(.04,.14,rgb[:,0]-rgb[:,2])
 for side,pivot,mask in [
  ('L',(-.159,.748,.112),smooth(.12,.17,-x)*band(.678,.718,.776,.81,y)*band(.02,.055,.125,.18,z)),
  ('R',(.227,.746,.132),smooth(.15,.22,x)*band(.661,.71,.777,.81,y)*band(.04,.085,.205,.245,z))]:
  r.add('ear.'+side,'head',pivot)
  r.paint('ear.'+side,mask*pink*.87)
  r.clip('ear.'+side,'fidget',[0,0,1],[0,5,0,-4,0])
 r.add('jaw','head',(.045,.652,.156))
 r.transfer('jaw','head',band(.545,.584,.646,.678,y)*smooth(.145,.22,z)*band(-.08,-.035,.13,.18,x))
 r.clip('jaw','act',[1,0,0],[0,3,4,1,0])
 # Real left curled palm and finger group; pipe-side hand is an undivided
 # prop grip, not fake freely waving fingers around the mouthpiece.
 r.add('wrist.L','forearm.L',(-.180,.456,.142))
 r.paint('wrist.L',band(-.25,-.21,-.085,-.045,x)*band(.375,.414,.497,.53,y)*smooth(.12,.178,z))
 r.add('paw_digits.L','wrist.L',(-.109,.452,.227))
 r.transfer('paw_digits.L','wrist.L',smooth(.197,.249,z)*fall(.50,.54,y))
 r.clip('wrist.L','act',[1,0,0],[0,4,0,-3,0])
 r.clip('paw_digits.L','special',[1,0,0],[0,4,6,2,0])
 r.add('pipe_grip.R','forearm.R',(.280,.491,.12))
 # Exposed curled fingers/pipe's outer grip region follows legacy forearm;
 # any inner lip end is kept with its original head/prop bind.
 r.transfer('pipe_grip.R','forearm.R',smooth(.245,.303,x)*band(.402,.449,.579,.61,y)*smooth(.065,.120,z))
 # Authored asymmetric toe ends on the two bare feet.
 for side,pivot,mask in [
  ('L',(-.143,.029,.068),smooth(.061,.125,z)*fall(.038,.075,y)*smooth(.06,.10,-x)),
  ('R',(.208,.028,.014),np.maximum(smooth(.015,.065,z),smooth(.227,.274,x))*fall(.036,.067,y)*smooth(.095,.13,x))]:
  r.add('toe_pad.'+side,'foot.'+side,pivot)
  r.transfer('toe_pad.'+side,'foot.'+side,mask)
  r.clip('toe_pad.'+side,'walk',[1,0,0],[0,3,0,-3,0])
 # Actual left-biased curved hairy tail base, middle and upturned tip.
 r.paint('tail',smooth(.18,.25,-x)*smooth(.105,.17,-z)*fall(.315,.35,y))
 r.add('tail.mid','tail',(-.178,.137,-.181))
 r.transfer('tail.mid','tail',smooth(.13,.245,-x)*smooth(.08,.165,-z)*fall(.33,.39,y))
 r.add('tail.tip','tail.mid',(-.307,.155,-.204))
 r.transfer('tail.tip','tail.mid',smooth(.28,.36,-x)*smooth(.15,.218,-z)*smooth(.10,.20,y))
 r.clip('tail.mid','idle',[0,1,0],[0,6,0,-6,0])
 r.clip('tail.tip','idle',[0,1,0],[0,8,0,-8,0])
 local_smooth(r)

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('dest',type=Path);args=p.parse_args()
 args.dest.mkdir(exist_ok=True,parents=True)
 for name,fn in [('ram',granny),('jui_herder',herder)]:
  src=args.source/(name+'.glb');assert source_id(src)==EXPECTED[name],f"Unexpected source: {src}"
  rig=Rig(src);fn(rig);rig.finish(args.dest/(name+'.glb'))
