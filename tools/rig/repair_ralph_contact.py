#!/usr/bin/env python3
"""Second-pass Ralph: actual raised finger distal control, rigid cigar tip.
The scan is one welded component. Keep folded fingers and pocket hand intact;
do not manufacture separate anatomy beyond the visible raised finger.
"""
import argparse,json,struct
from pathlib import Path
import numpy as np
from repair_biped_rigs import Rig,smooth,fall,band
from scipy.sparse import coo_matrix,diags
from scipy.sparse.linalg import spsolve

def repair(r):
 assert r.names[-1]=='webbed_toes.R' and 'gesture_finger.L' in r.names
 x,y,z=r.x,r.y,r.z
 # Visible raised finger, measured shaft and distal tip. Ensure shaft
 # follows existing proximal finger instead of flexing as a wrist.
 finger='gesture_finger.L'
 shaft=band(-.38,-.344,-.275,-.25,x)*smooth(.738,.779,y)*smooth(.165,.192,z)
 r.transfer(finger,'wrist.L',shaft)
 # Actual separate digit silhouette extends .76 to .845 m vertically.
 # The existing joint remains intact; a tiny distal joint can bend tip
 # without pulling the palm/other sculpted fingers.
 r.add('gesture_tip.L',finger,(-.296,.804,.213))
 distal=band(-.35,-.325,-.27,-.25,x)*smooth(.793,.822,y)*smooth(.18,.202,z)
 r.transfer('gesture_tip.L',finger,distal)
 # Brown cigar is welded into the head at its mouth end. Lock its
 # geometrically isolated forward end to head, with smooth neck-side
 # transition (not a separate floating accessory or jaw-driven cigar).
 cigar=band(.155,.183,.239,.26,x)*band(.71,.735,.79,.815,y)*smooth(.208,.241,z)
 r.paint('head',cigar)
 smooth_robes(r)
 # Guard isolated cigar core after neighboring sleeve smoothing.
 r.paint('head',cigar)
 # The expressive gesture already has a proximal animation; preserve
 # it verbatim and layer a small independent distal wiggle.
 r.clip('gesture_tip.L','special',[0,0,1],[0,4,-4,2,0])


def smooth_robes(r):
 # The original late generic arm weights leak onto the rear hem and
 # distort the actual pocket/raised cuff. Repair on connected surface
 # only, preserving the sculpture and retaining a constrained pocket
 # hand. Eight weights remove top-four truncation spikes in this seam.
 p,inv=np.unique(np.round(r.p,5),axis=0,return_inverse=True);n=len(p);x,y,z=p.T
 idx=r.read(r.doc['meshes'][0]['primitives'][0]['indices']).reshape(-1,3)
 ed=np.unique(np.sort(np.vstack([inv[idx[:,[0,1]]],inv[idx[:,[1,2]]],inv[idx[:,[2,0]]]]),axis=1),axis=0);ed=ed[ed[:,0]!=ed[:,1]]
 a,b=ed.T;length=np.linalg.norm(p[a]-p[b],axis=1);ww=np.clip(.022/np.maximum(length,.003),.12,5)**1.3
 off=coo_matrix((-np.r_[ww,ww],(np.r_[a,b],np.r_[b,a])),shape=(n,n)).tocsr();lap=off+diags(-np.asarray(off.sum(1)).ravel())
 cnt=np.bincount(inv);orig=np.zeros((n,len(r.names)));np.add.at(orig,inv,r.w);orig/=cnt[:,None]
 right=[r.names.index(k) for k in ['upperarm.R','forearm.R','wrist.R']]
 target=orig.copy()
 hem=fall(.30,.37,y)*np.maximum(fall(-.07,.04,z),fall(.26,.34,y))
 cut=target[:,right]*hem[:,None];sub=cut.sum(1);target[:,right]-=cut
 rem=target.copy();rem[:,right]=0;rem/=np.maximum(rem.sum(1,keepdims=True),1e-9);target+=rem*sub[:,None]
 left=band(-.4,-.35,-.24,-.18,x)*band(.53,.59,.71,.75,y)
 region=np.maximum.reduce([band(-.02,.06,.38,.40,x)*band(.18,.23,.75,.80,y),hem,left])
 wr=r.names.index('wrist.R')
 diag=.6+4.*target.max(1)**3+np.power(1-region,3)*300+25.*target[:,wr]**3
 solved=np.maximum(0,spsolve(lap*45+diags(diag),target*diag[:,None]));solved/=np.maximum(solved.sum(1,keepdims=True),1e-9)
 blend=np.clip(region*2,0,1)[inv]
 r.w=solved[inv]*blend[:,None]+r.w*(1-blend[:,None]);r.changed|=blend>1e-7

def finish_contact(r,out):
 # Local edits only: preserve all legacy 4 influence entries and their
 # order on unaffected mesh vertices; add zero-filled second set there.
 _,inv=np.unique(np.round(r.p,6),axis=0,return_inverse=True)
 sums=np.zeros((int(inv.max())+1,len(r.names)));cnt=np.bincount(inv)
 np.add.at(sums,inv,r.w);affected=(np.bincount(inv,weights=r.changed)>0)[inv]
 r.w[affected]=sums[inv[affected]]/cnt[inv[affected],None]
 k=np.argsort(-r.w,axis=1,kind='stable')[:,:8];w=np.take_along_axis(r.w,k,axis=1);w/=w.sum(1,keepdims=True)
 k[~affected,:4]=r.read(r.attr['JOINTS_0'])[~affected];w[~affected,:4]=r.read(r.attr['WEIGHTS_0'])[~affected]
 k[~affected,4:]=0;w[~affected,4:]=0
 for i in range(2):
  r.attr['JOINTS_'+str(i)]=r.append(k[:,i*4:(i+1)*4].astype('u1'),'VEC4',5121)
  r.attr['WEIGHTS_'+str(i)]=r.append(w[:,i*4:(i+1)*4].astype('<f4'),'VEC4',5126)
 ib=np.concatenate((r.ib,np.array([np.linalg.inv(g) for g in r.g[r.orig_n:]]))).transpose(0,2,1).reshape(-1,16).astype('<f4')
 r.skin['inverseBindMatrices']=r.append(ib,'MAT4',5126)
 r.doc['buffers'][0]['byteLength']=len(r.bin)
 assert np.isfinite(w).all() and np.max(abs(w.sum(1)-1))<1e-5 and (w>=0).all()
 xyz=np.c_[r.p,np.ones(len(r.p))];G=np.array(r.g);bind=ib.reshape(-1,4,4).transpose(0,2,1);matrices=G@bind
 result=np.zeros((len(r.p),4))
 for c in range(8):result+=np.einsum('nij,nj->ni',matrices[k[:,c]],xyz)*w[:,c,None]
 err=np.linalg.norm(result[:,:3]-r.p,axis=1).max();assert err<1e-5
 s=json.dumps(r.doc,separators=(',',':'),ensure_ascii=False).encode('utf8');s+=b' '*(-len(s)%4);r.bin+=b'\0'*(-len(r.bin)%4)
 out.write_bytes(struct.pack('<III',0x46546C67,2,28+len(s)+len(r.bin))+struct.pack('<II',len(s),0x4E4F534A)+s+struct.pack('<II',len(r.bin),0x004E4942)+r.bin)
 print('Ralph 21 -> 22 joints; corrected',int(affected.sum()),'vertices; kept',int((~affected).sum()),'exact; error',err)

if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('dest',type=Path);a=p.parse_args()
 r=Rig(a.source);repair(r);finish_contact(r,a.dest)
