#!/usr/bin/env python3
"""Honey-carrying cat: protect the sculpted pot and grips as a shared hold.
Keep original thief posture, hat, red vest, tongue and tail; no replacement prop mesh.
"""
import argparse,io
from pathlib import Path
import numpy as np
from PIL import Image
from repair_biped_rigs import Rig,smooth,fall,band
from repair_gomez_rig import smooth_surface
from repair_chef_rig import finish_eight
from scipy.sparse import coo_matrix,diags
from scipy.sparse.linalg import spsolve

def repair(r):
 x,y,z=r.x,r.y,r.z
 view=r.doc['bufferViews'][r.doc['images'][0]['bufferView']]
 im=np.asarray(Image.open(io.BytesIO(r.bin[view['byteOffset']:view['byteOffset']+view['byteLength']])).convert('RGB'))
 uv=r.read(r.attr['TEXCOORD_0']);u=(uv[:,0]*(im.shape[1]-1)).astype(int)%im.shape[1];v=(uv[:,1]*(im.shape[0]-1)).astype(int)%im.shape[0]
 rgb=im[v,u]/255.
 orange=smooth(.04,.145,rgb[:,0]-rgb[:,1])*smooth(.06,.18,rgb[:,1]-rgb[:,2])*smooth(.40,.61,rgb[:,0])
 sat=(rgb.max(1)-rgb.min(1))/np.maximum(.02,rgb.max(1))
 white=fall(.18,.38,sat)*smooth(.35,.65,rgb.mean(1))
 pink=smooth(.03,.13,rgb[:,0]-rgb[:,1])*smooth(.01,.08,rgb[:,0]-rgb[:,2])
 # Face/pink tongue no longer follows the jar-carrying elbow.
 r.paint('head',smooth(.585,.695,y)*fall(.16,.24,x)*smooth(.045,.13,z))
 r.paint('head',smooth(.66,.77,y)*fall(.16,.23,x))
 # Existing face and arm baseline only: stabilize the formerly noisy border
 # before assigning rigid pot/grip controls. Do not blur the new hold.
 smooth_surface(r,2.0)
 r.add('jaw','head',(-.019,.649,.119))
 r.transfer('jaw','head',band(.575,.605,.655,.705,y)*smooth(.105,.19,z)*fall(.09,.155,abs(x+.01)))
 r.add('tongue','jaw',(-.06,.617,.207))
 r.transfer('tongue','jaw',band(-.14,-.09,-.015,.045,x)*band(.52,.56,.627,.665,y)*smooth(.18,.243,z)*pink)
 for side,sign,pivot in [('L',-1,(-.127,.755,.05)),('R',1,(.112,.749,.055))]:
  r.add('ear.'+side,'head',pivot)
  r.transfer('ear.'+side,'head',smooth(.09,.145,sign*x)*band(.72,.76,.855,.91,y)*band(-.035,.015,.145,.21,z)*pink)
 # Jar is part of the scan, not a separate surface. Mask the measured
 # rounded jar volume, including its white label/text and gold drips, and
 # preserve it as a rigid chest-following hold shared by both paws.
 r.add('honey_hold','chest',(.110,.389,.291))
 geo=band(-.075,-.025,.235,.295,x)*band(.17,.235,.535,.596,y)*smooth(.15,.235,z)
 rim=band(-.065,-.015,.23,.30,x)*band(.46,.50,.58,.625,y)*smooth(.18,.24,z)*orange
 drip=band(-.04,.005,.23,.26,x)*band(.16,.195,.30,.34,y)*smooth(.16,.23,z)*orange
 jar=np.maximum.reduce([geo,rim,drip])
 r.paint('honey_hold',jar)
 # Each externally visible white paw holds the same rigid pot. Independent
 # finger controls are restricted to the side grip patches, not label/drips.
 for side,pivot,mask in [
  ('L',(-.043,.419,.257),band(-.16,-.10,-.025,.025,x)*band(.325,.365,.475,.525,y)*smooth(.15,.23,z)*white),
  ('R',(.244,.408,.277),band(.19,.235,.28,.31,x)*band(.32,.36,.47,.53,y)*smooth(.17,.23,z)*white)]:
  r.add('grip.'+side,'honey_hold',pivot)
  r.paint('grip.'+side,mask*.88)
 # Rigid front core includes black HONEY label (not a chroma-only mask).
 core=band(-.035,-.012,.202,.23,x)*band(.211,.24,.52,.555,y)*smooth(.235,.29,z)
 r.paint('honey_hold',core)
 # Real long tail and asymmetric feet.
 for sign,side in [(-1,'L'),(1,'R')]:
  foot_mask=smooth(.04,.09,sign*x)*fall(.045,.125,y) if sign<0 else smooth(.04,.09,x)*np.maximum(fall(.045,.12,y),smooth(.095,.16,z)*fall(.145,.195,y))
  r.paint('foot.'+side,foot_mask)
  r.add('toe_pad.'+side,'foot.'+side,(-.183,.073,-.166) if sign<0 else (.181,.105,.121))
  toe_mask=smooth(.13,.195,-z)*fall(.075,.13,y) if sign<0 else smooth(.11,.173,z)*band(.035,.065,.145,.18,y)
  r.transfer('toe_pad.'+side,'foot.'+side,toe_mask)
 r.add('tail.mid','tail',(-.185,.30,-.273))
 r.transfer('tail.mid','tail',smooth(.09,.17,-x)*smooth(.17,.26,-z))
 r.add('tail.tip','tail.mid',(-.232,.43,-.36))
 r.transfer('tail.tip','tail.mid',smooth(.23,.32,-z)*smooth(.27,.42,y))
 # Pot hold is intentionally static relative to chest until
 # a purpose-authored prop/hand pose; only the grips flex slightly.
 r.clip('jaw','act',[1,0,0],[0,5,8,4,0])
 r.clip('tongue','act',[1,0,0],[0,4,-3,2,0])
 for side,sign in [('L',-1),('R',1)]:
  r.clip('ear.'+side,'fidget',[0,0,1],[0,sign*7,0,sign*-4,0])
  r.clip('grip.'+side,'special',[1,0,0],[0,3,-2,2,0])
 r.clip('tail.mid','idle',[0,1,0],[0,4,0,-4,0])
 r.clip('tail.tip','idle',[0,1,0],[0,6,0,-6,0])
 smooth_rigid_hold(r)

def smooth_rigid_hold(r):
 # The pot and paws are welded into the chest/arm sculpt. Constrain the
 # front label/drips as a rigid core and diffuse transitions along real
 # mesh edges (never through empty space). Suppress old shoulder weights
 # only where forearms meet this carried prop, not at visible elbow bends.
 p,inv=np.unique(np.round(r.p,5),axis=0,return_inverse=True);n=len(p)
 ids=r.read(r.doc['meshes'][0]['primitives'][0]['indices']).reshape(-1,3)
 ed=np.unique(np.sort(np.vstack([inv[ids[:,[0,1]]],inv[ids[:,[1,2]]],inv[ids[:,[2,0]]]]),axis=1),axis=0);ed=ed[ed[:,0]!=ed[:,1]]
 a,b=ed.T;length=np.linalg.norm(p[a]-p[b],axis=1)
 ww=np.clip(.022/np.maximum(length,.003),.12,5)**1.3
 off=coo_matrix((-np.r_[ww,ww],(np.r_[a,b],np.r_[b,a])),shape=(n,n)).tocsr();lap=off+diags(-np.asarray(off.sum(axis=1)).ravel())
 cnt=np.bincount(inv);target=np.zeros((n,len(r.names)));np.add.at(target,inv,r.w);target/=cnt[:,None]
 x,y,z=p.T
 core=band(-.035,-.012,.202,.23,x)*band(.211,.24,.52,.555,y)*smooth(.235,.29,z)
 hi=r.names.index('honey_hold');fixed=core>.999
 target[fixed]=0;target[fixed,hi]=1
 diag=.7+2*target.max(1)**4;diag[fixed]=10000
 local=[r.names.index(k) for k in ["tongue","ear.L","ear.R","jaw","grip.L","grip.R"]]
 diag+=35.*target[:,local].max(1)**2;diag[fixed]=10000
 diag+=220.*target[:,r.names.index("tongue")]**2;diag[fixed]=10000
 arm=[r.names.index(k) for k in ['upperarm.L','forearm.L','upperarm.R','forearm.R']]
 carryzone=band(.25,.33,.54,.62,y)*smooth(.10,.24,z)
 cut=np.minimum(target[:,arm]*carryzone[:,None]*1.4,target[:,arm])
 target[:,arm]-=cut;target[:,hi]+=cut.sum(1)
 solved=np.maximum(0,spsolve(lap*20.+diags(diag),target*diag[:,None]));solved/=np.maximum(1e-9,solved.sum(1))[:,None]
 solved[fixed]=0;solved[fixed,hi]=1
 r.w=solved[inv];r.changed[:]=True
 print("  rigid label-and-pot vertices",int(np.count_nonzero(fixed[inv])));assert np.count_nonzero(fixed[inv])>500

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('dest',type=Path);a=p.parse_args();a.dest.mkdir(exist_ok=True,parents=True)
 r=Rig(a.source/'cat_honey.glb');repair(r);finish_eight(r,a.dest/'cat_honey.glb')
