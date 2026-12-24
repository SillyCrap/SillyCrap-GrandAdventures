"""Localized source skin correction: preserve exact authored mesh, UV, material, bones, prop and animation data.
Usage python refine.py casey_current.glb candidate.glb
"""
import sys,struct,json,hashlib
from pathlib import Path
from collections import defaultdict
import numpy as np
from scipy.sparse import coo_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.spatial.transform import Rotation
from audit import *
assert hashlib.sha1(b'blob %d\0'%len(raw)+raw).hexdigest()=='17dec5125a47b3e39b7048b27d417a560d09cc87'
p,n,f,w,rawedges,rl=get_surface(0,0);orig=w.copy();N=len(p)
e=rawedges[rl>.008];L=rl[rl>.008];u,v=e.T
primary=['casey_withers','casey_upper_neck','casey_mane','casey_mane_back','casey_forelock','head','neck']
adj_names=['chest','casey_withers','neck','casey_upper_neck','head','casey_mane','casey_mane_back','casey_forelock']
shoulders=['frontupper.L','frontupper.R','forescapula.L','forescapula.R','foreelbow.L','foreelbow.R','frontlower.L','frontlower.R']
others=['chest','casey_lumbar','hips','casey_ear.L','casey_ear.R','casey_lock_0_0','casey_lock_1_0','casey_lock_2_0']
keys=[];ds=[];af=[]
for bone in primary+shoulders+others:
 pivot=R[ns.index(bone),:3,3];aff=np.zeros(len(ns));aff[affected(bone)]=1
 for axis in range(3):
  for angle in [25,-25]:
   r=Rotation.from_rotvec(np.eye(3)[axis]*np.deg2rad(angle)).as_matrix();ds.append((p-pivot)@r.T+pivot-p);af.append(aff);keys.append((bone,axis,angle))
ds=np.asarray(ds,dtype=np.float32);af=np.asarray(af,dtype=np.float32)
def ratios(weights,edges=e,Ls=L):
 u,v=edges.T
 scores=(weights@af.T).astype(np.float32).T
 return np.linalg.norm(p[u][None]+ds[:,u]*scores[:,u,None]-p[v][None]-ds[:,v]*scores[:,v,None],axis=2)/Ls[None]
rb=ratios(w);basecounts=(rb>1.6).sum(1);basemax=rb.max(1)
print('baseline',len(keys),sum(basecounts),max(basemax),'primary',sum(basecounts[:42]),max(basemax[:42]),flush=True)
# Group only already coincident and weight-equal native UV corners. Never
# weld separate hair, body or accessories merely on spatial proximity.
_,ix=np.unique(np.round(p,5),axis=0,return_inverse=True)
groups=defaultdict(list)
for i,k in enumerate(ix):groups[k].append(i)
union=np.arange(N)
def lead(i):
 while union[i]!=i:i=union[i]
 return i
for gr in groups.values():
 for a in gr:
  for b in gr:
   if a>=b or n[a]@n[b]<.89 or np.max(abs(w[a]-w[b]))>1e-7:continue
   union[lead(b)]=lead(a)
gg,gi=np.unique([lead(i) for i in range(N)],return_inverse=True);K=len(gg)
gw=w[gg].copy();gp=p[gg].copy();ge=np.unique(np.sort(gi[rawedges],axis=1),axis=0);ge=ge[ge[:,0]!=ge[:,1]]
gl=np.maximum(np.linalg.norm(gp[ge[:,0]]-gp[ge[:,1]],axis=1),.001)
a,b=ge.T
G=coo_matrix((np.r_[gl,gl],(np.r_[a,b],np.r_[b,a])),shape=(K,K)).tocsr()
M=coo_matrix((np.r_[1/gl,1/gl],(np.r_[a,b],np.r_[b,a])),shape=(K,K)).tocsr()
M=diags(1/np.maximum(np.asarray(M.sum(1)).ravel(),1e-8))@M
# Freeze all material boundary touched by the separate source bottle-cap coat
# patches; previous repaired cap attachment must remain byte-exact.
protected=np.zeros(K,bool)
# Any same-normal coincident source corners with different original skin
# authority may belong to separate overlapping coat/hair/bridle shells.
# Preserve both sides exactly rather than force a seam weld or introduce
# gaps from different diffusion neighborhoods. Identical authority corners
# are already grouped and remain welded.
for gr in groups.values():
 for aa in gr:
  for bb in gr:
   if aa>=bb or n[aa]@n[bb]<=.95 or np.max(abs(orig[aa]-orig[bb]))<=1e-7:continue
   protected[gi[aa]]=True;protected[gi[bb]]=True
print('protected ambiguous coincident groups',protected.sum(),flush=True)

for pi in [1,2,3]:
 pp,nn,ff,ww,_,_=get_surface(0,pi)
 for vv in pp:
  near=np.linalg.norm(gp-vv,axis=1)<.00003
  protected|=near
# Active groups should be limited to real same shell, target vicinity.
xx,yy,zz=gp.T
regions=[('lower', np.array([ns.index(q) for q in adj_names+shoulders[:4]]),(yy>.475)&(yy<.625)&(zz>.185)&(zz<.35)&(abs(xx)<.15),np.flatnonzero(np.any(rb[:6]>1.6,axis=0))),
         ('upper',np.array([ns.index(q) for q in adj_names]),(yy>.635)&(yy<.9)&(zz>.045)&(zz<.53)&(abs(xx)<.14),np.flatnonzero(np.any(rb[6:42]>1.6,axis=0)))]
def encode(Q,original,freeze):
 result=Q.copy()
 # preserve frozen controls and normalize only the allowed pool; no >8 slots.
 for i in np.flatnonzero(np.max(abs(Q-original),axis=1)>1e-8):
  fixed=np.flatnonzero(original[i,freeze]>1e-8);nfixed=len(fixed)
  free=np.flatnonzero(result[i]>1e-8);free=np.array([j for j in free if j not in freeze])
  if nfixed+len(free)>8:
   drop=free[np.argsort(result[i,free])[:nfixed+len(free)-8]];result[i,drop]=0
   fr=np.array([j for j in free if j not in drop]);result[i,fr]*=Q[i,free].sum()/max(result[i,fr].sum(),1e-10)
 return result
for name,ad,valid,seeds_i in regions:
 freeze=np.array([i for i in range(len(ns)) if i not in ad]);Q0=gw.copy();pool=Q0[:,ad].sum(1)
 valid&=~protected;valid&=pool>.55
 # No smoothing in any independent free lock or accessory, ear, tail,
 # actual foreleg distal controls. Non-adjustable authority remains exact.
 valid&=np.max(Q0[:,freeze],axis=1)<.40
 seeds=np.unique(gi[e[seeds_i]]);seeds=seeds[valid[seeds]]
 if not len(seeds):continue
 dist=dijkstra(G,indices=seeds,min_only=True)
 base=Q0[:,ad]/np.maximum(pool[:,None],1e-8)
 current=w.copy();rr=ratios(current);counts0=(rr>1.6).sum(1);max0=rr.max(1)
 best=((sum(counts0[:42]),max(max0[:42]),sum(counts0),max0.sum()),Q0.copy(),current.copy(),(0,0,0),counts0,max0)
 for radius in [.024,.038,.052,.072,.095]:
  taper=np.clip(1-dist/radius,0,1);taper=taper*taper*(3-2*taper);taper*=valid
  active=taper>0
  ek=np.any(active[gi[e]],axis=1);ep=e[ek];ll=L[ek]
  outside_max=rr[:,~ek].max(1);outside_count=(rr[:,~ek]>1.6).sum(1)
  for strength in [.55,.9]:
   q=base.copy()
   for step in range(1,13):
    nb=M@q
    # In the lower shoulder web keep opposite anatomical authority unchanged
    # or reduced, never propagate it farther into the other side.
    if name=='lower':
     for j,bn in enumerate([ns[i] for i in ad]):
      if bn.endswith('.L'):nb[xx>.027,j]=np.minimum(nb[xx>.027,j],base[xx>.027,j])
      if bn.endswith('.R'):nb[xx<-.027,j]=np.minimum(nb[xx<-.027,j],base[xx<-.027,j])
    q=q*(1-strength*taper[:,None])+nb*(strength*taper[:,None]);q/=np.maximum(q.sum(1)[:,None],1e-8)
    if step not in [2,4,8,12]:continue
    cand=Q0.copy();cand[:,ad]=q*pool[:,None];cand[~active]=Q0[~active];cand=encode(cand,Q0,freeze)
    cw=cand[gi];# preserve original non-affected rows exactly
    rz=ratios(cw,ep,ll);mx=np.maximum(rz.max(1),outside_max);ct=(rz>1.6).sum(1)+outside_count
    # Every traditional stress and new shoulder/cross-side stress retains
    # its original maximum to .03 tolerance and no new severe count.
    if np.any(ct>counts0) or np.any(mx>max0+.03):continue
    score=(sum(ct[:42]),max(mx[:42]),sum(ct),mx.sum())
    if score<best[0]:best=(score,cand.copy(),cw.copy(),(radius,strength,step),ct,mx)
 print(name,'settings',best[3],'primary count',sum(counts0[:42]),'->',sum(best[4][:42]),'all',sum(counts0),'->',sum(best[4]),'changed',np.sum(np.max(abs(best[2]-current),axis=1)>1e-7),flush=True)
 gw=best[1];w=best[2]
# Final actual right shoulder collar seam still has an opposite-side
# foreupper.L influence (source bleed). Transfer only this measured residual
# into anatomically adjacent torso axis to restore continuity. Preserve
# left/right source geometry, never mirror coat/gear or force bindings.
rr=ratios(w);bad=np.flatnonzero(np.any(rr[:42]>1.6,axis=0))
if len(bad):
 original_w=w.copy();before_ct=(rr>1.6).sum(1);before_m=rr.max(1)
 for gi0 in np.unique(gi[e[bad]]):
  if protected[gi0] or gp[gi0,0]<.035 or gp[gi0,1]>.625:continue
  rows=np.flatnonzero(gi==gi0);left=ns.index('frontupper.L');right=ns.index('frontupper.R')
  if np.max(w[rows,left])<.005:continue
  local=w.copy();best=(sum(before_ct[:42]),max(before_m[:42]),sum(before_ct),local.copy(),before_ct,before_m)
  for target in ['neck','casey_upper_neck','casey_withers']:
   t=ns.index(target)
   for amount in [.30,.55,.8,1.0]:
    for right_amount in [0,.025,.045,.06]:
     q=local.copy();move=q[rows,left]*amount;q[rows,left]-=move;q[rows,t]+=move
     move=np.minimum(q[rows,right],right_amount);q[rows,right]-=move;q[rows,t]+=move
     if np.any((q[rows]>1e-8).sum(1)>8):continue
     rz=ratios(q);ct=(rz>1.6).sum(1);mx=rz.max(1)
     if np.any(ct>before_ct) or np.any(mx>before_m+.012):continue
     score=(sum(ct[:42]),max(mx[:42]),sum(ct))
     if score<best[:3]:best=(*score,q.copy(),ct,mx)
  w=best[3];before_ct=best[4];before_m=best[5]
 print('targeted actual collar residual',sum((rr[:42]>1.6).sum(1)),'->',sum(before_ct[:42]),'peak',max(before_m[:42]),flush=True)

# Source integrity: unmodified rows retain exact original slot payload;
# changed rows use original actual 77 controls, normalized up to eight.
changed=np.max(abs(w-orig),axis=1)>1e-7
print('total changed',changed.sum(),'max weight shift',np.max(abs(w-orig)),flush=True)
if not changed.any():raise SystemExit('no safe candidate improvement')
pr=g['meshes'][0]['primitives'][0];at=pr['attributes'];j0=np.concatenate([read(at['JOINTS_0']),read(at['JOINTS_1'])],axis=1);w0=np.concatenate([read(at['WEIGHTS_0']),read(at['WEIGHTS_1'])],axis=1);top=np.argsort(-w[changed],axis=1,kind='stable')[:,:8];val=np.take_along_axis(w[changed],top,axis=1);assert np.max((w[changed]>1e-8).sum(1))<=8
j0[changed]=top;w0[changed]=val/val.sum(1)[:,None];assert max(abs(w0.sum(1)-1))<2e-5
bb=bytearray(buf)
def add(v,comp):
 v=np.ascontiguousarray(v.astype('<u2' if comp==5123 else '<f4'));bb.extend(b'\0'*(-len(bb)%4));o=len(bb);bb.extend(v.tobytes());vi=len(B);B.append(dict(buffer=0,byteOffset=o,byteLength=v.nbytes,target=34962));i=len(A);A.append(dict(bufferView=vi,byteOffset=0,componentType=comp,count=len(v),type='VEC4'));return i
for i in range(2):
 at[f'JOINTS_{i}']=add(j0[:,i*4:i*4+4],5123);at[f'WEIGHTS_{i}']=add(w0[:,i*4:i*4+4],5126)
g['buffers'][0]['byteLength']=len(bb);js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4);bb.extend(b'\0'*(-len(bb)%4))
result=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(bb))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(bb),b'BIN\0')+bb
Path(sys.argv[2]).write_bytes(result)
final=ratios(w);print('final',sum((final>1.6).sum(1)),max(final.max(1)),'primary',sum((final[:42]>1.6).sum(1)),final[:42].max(),flush=True)
np.savez_compressed('skin_audit.npz',keys=np.array(keys,dtype=str),basecounts=basecounts,basepeak=basemax,newcounts=(final>1.6).sum(1),newpeak=final.max(1),change=changed)
