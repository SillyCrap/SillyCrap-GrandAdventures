#!/usr/bin/env python3
"""Refine the authored boxer's gloves/paws and seated police badger.

Original silhouette, position/index/UV/material/texture data and legacy
joint rests/animation channels are untouched. New articulation is painted
on the actual mesh anatomy, including distinct staggered gloves, seat-paws
and ears, not a generic human hand skeleton.
"""
import argparse, io, hashlib
from pathlib import Path
import numpy as np
from PIL import Image
from repair_biped_rigs import Rig, smooth, fall, band
from repair_gomez_rig import smooth_surface, prune_hierarchical

EXPECTED={"bear":"8ded4ddebf648ee8ca8b6f21274a6aca62d2892a","badger":"476cf2a64e6147a87be8a01172cf1c415c937892"}

def source_id(path):
 data=path.read_bytes();return hashlib.sha1(("blob %d\0"%len(data)).encode()+data).hexdigest()

def color(r):
 view=r.doc['bufferViews'][r.doc['images'][0]['bufferView']]
 im=np.asarray(Image.open(io.BytesIO(r.bin[view['byteOffset']:view['byteOffset']+view['byteLength']])).convert('RGB'))
 uv=r.read(r.attr['TEXCOORD_0']);u=(uv[:,0]*(im.shape[1]-1)).astype(int)%im.shape[1];v=(uv[:,1]*(im.shape[0]-1)).astype(int)%im.shape[0]
 return im[v,u]/255.

def local_smooth(r,strength=2.1):
 # Only smooth the changed mask and weld mates. Preserve all unaffected
 # original legacy weights and use the source's original surface topology.
 marked=r.changed.copy()
 _,inv=np.unique(np.round(r.p,5),axis=0,return_inverse=True)
 selected=np.bincount(inv,weights=marked)>0
 selected=selected[inv]
 smooth_surface(r,strength)
 r.w[~selected,:r.orig_n]=r.orig_w[~selected]
 r.w[~selected,r.orig_n:]=0
 r.changed=selected
 prune_hierarchical(r)
 # The four-influence step can adjust weak legacy weights; undo off-mask.
 r.w[~selected,:r.orig_n]=r.orig_w[~selected]
 r.w[~selected,r.orig_n:]=0

def bear(r):
 x,y,z=r.x,r.y,r.z;rgb=color(r)
 red=smooth(.065,.23,rgb[:,0]-rgb[:,1])*smooth(.07,.24,rgb[:,0]-rgb[:,2])
 # Bear's two glove cuffs are not mirrored: the right guard sits higher.
 for side,pivot,mask in [
  ('L',(-.224,.593,.137),smooth(.10,.18,-x)*band(.49,.55,.704,.75,y)*smooth(.08,.155,z)),
  ('R',(.268,.677,.105),smooth(.14,.20,x)*band(.57,.61,.79,.82,y)*smooth(.065,.14,z))]:
  n='glove.'+side
  r.add(n,'forearm.'+side,pivot)
  r.paint(n,mask*np.maximum(red*.96,.25*smooth(.17,.24,z)))
  # No human finger chain under a sealed boxing glove.
  r.clip(n,'special',[1,0,0],[0,-5,3,-2,0])
  r.clip(n,'act',[1,0,0],[0,0,3,0,0])
 for sign,side in [(-1,'L'),(1,'R')]:
  # The old foot bones were mostly empty. Respect the actual wide, planted
  # bare paws and ankle wraps, rather than lifting the whole shin as a foot.
  r.paint('foot.'+side,smooth(.07,.12,sign*x)*fall(.071,.134,y))
  tip=(sign*(.235 if sign<0 else .222),.032,-.072)
  r.add('toe_pad.'+side,'foot.'+side,tip)
  distal=np.maximum(smooth(-.089,-.023,z),smooth(.245,.305,sign*x))
  r.transfer('toe_pad.'+side,'foot.'+side,distal*fall(.035,.068,y)*smooth(.10,.15,sign*x))
  r.clip('toe_pad.'+side,'walk',[1,0,0],[0,3,0,-2,0])
  r.clip('toe_pad.'+side,'run',[1,0,0],[0,4,0,-2,0])
  # Head fur/hair and towel stay on legacy controls; the two visible round
  # ear shells alone receive small independent motion.
  r.add('ear.'+side,'head',(sign*.119,.877,.065))
  e=smooth(.093,.123,sign*x)*band(.827,.861,.927,.967,y)*band(-.15,-.09,.13,.17,z)
  r.paint('ear.'+side,e*.92)
  r.clip('ear.'+side,'fidget',[0,0,1],[0,sign*6,0,sign*-4,0])
 r.add('jaw','head',(0,.766,.142))
 r.transfer('jaw','head',band(.675,.71,.758,.79,y)*smooth(.145,.205,z)*fall(.095,.14,abs(x)))
 r.clip('jaw','act',[1,0,0],[0,4,6,2,0])

def badger(r):
 x,y,z=r.x,r.y,r.z;rgb=color(r)
 # The seated police officer's sculpted face is largely chest-weighted.
 # Respect the collar and jacket while pinning skull, muzzle and cheeks.
 skull=smooth(.63,.72,y)*fall(.165,.22,abs(x))*smooth(-.045,.06,z)
 muzzle=band(.56,.618,.83,.89,y)*smooth(.15,.23,z)*fall(.125,.18,abs(x))
 r.paint('head',np.maximum(skull,muzzle))
 r.add('jaw','head',(0,.668,.223))
 r.transfer('jaw','head',band(.585,.616,.667,.695,y)*smooth(.2,.275,z)*fall(.09,.14,abs(x)))
 r.clip('jaw','act',[1,0,0],[0,4,7,3,0])
 for sign,side in [(-1,'L'),(1,'R')]:
  r.add('ear.'+side,'head',(sign*.129,.818,.085))
  # Small white ears beside the hat, not the hat brim or tassel.
  e=smooth(.108,.145,sign*x)*band(.774,.815,.88,.91,y)*band(-.08,-.025,.16,.22,z)*smooth(.32,.58,rgb.min(axis=1))
  r.paint('ear.'+side,e*.95)
  r.clip('ear.'+side,'fidget',[0,0,1],[0,sign*6,0,sign*-4,0])
  # Paw and claw group beyond the tan seated sleeve cuff. New pivots
  # face the actual steering-hold posture; no change to old forearm rests.
  r.add('wrist.'+side,'forearm.'+side,(sign*.217,.402,.29))
  grip=smooth(.265,.327,z)*band(.275,.319,.446,.495,y)*smooth(.112,.16,sign*x)
  r.paint('wrist.'+side,grip)
  r.add('paw_digits.'+side,'wrist.'+side,(sign*.221,.391,.351))
  r.transfer('paw_digits.'+side,'wrist.'+side,smooth(.339,.376,z)*band(.293,.329,.437,.474,y))
  r.clip('wrist.'+side,'act',[1,0,0],[0,sign*4,0,sign*-3,0])
  r.clip('paw_digits.'+side,'special',[1,0,0],[0,3,5,1,0])
  # Feet point forward because the actual body is seated. Distal claw pads
  # move independently rather than introducing a standing pose.
  r.paint('foot.'+side,smooth(.09,.13,sign*x)*fall(.102,.156,y)*smooth(.15,.205,z))
  r.add('toe_pad.'+side,'foot.'+side,(sign*.190,.068,.254))
  r.transfer('toe_pad.'+side,'foot.'+side,smooth(.242,.30,z)*fall(.105,.145,y))
  r.clip('toe_pad.'+side,'fidget',[1,0,0],[0,2,0,-2,0])

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('dest',type=Path);args=p.parse_args()
 args.dest.mkdir(exist_ok=True,parents=True)
 for name,fn in [('bear',bear),('badger',badger)]:
  source=args.source/(name+'.glb');assert source_id(source)==EXPECTED[name],f"Unexpected source: {source}"
  rig=Rig(source);fn(rig);local_smooth(rig);rig.finish(args.dest/(name+'.glb'))
