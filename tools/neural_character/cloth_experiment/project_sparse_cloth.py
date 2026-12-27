"""Constraint envelope for experimental sparse cloth reconstruction.
Uses native teacher cage rest lengths and the same two chest collision
ellipsoids. Projection is not a full cloth solver or rollout certification.
"""
import json,numpy as np
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
exec(compile(Path('train_sparse_cloth.py').read_text().split('results={};preds={};selecteds={}')[0],'cloth_shared.py','exec'))
raw=np.load('cloth_sparse_heldout_geometry.npz');report=json.loads(Path('cloth_sparse_metrics.json').read_text())
# Original transport chest transform is rig-driven and known independent
# of cloth simulation. Pose_n / pose_c, and pinned coordinates are retained.
chest=pose[held,42];R=chest[:,:3,:].transpose(0,2,1);o=chest[:,3,:]/scale
Rinv=np.linalg.inv(R)
def collision(q,known):
 p=np.einsum('tij,tkj->tki',Rinv,q-o[:,None,:])
 for center,rad in [(np.array([0,-.22,.358]),np.array([.229,.314,.209])),(np.array([0,-.015,.387]),np.array([.149,.196,.161]))]:
  a=(p-center)/rad;l=np.linalg.norm(a,axis=-1);mask=l<1
  a[...,2]=np.maximum(a[...,2],.25)
  fixed=center+unit(a)*rad;p=np.where(mask[...,None],fixed,p)
 q=np.einsum('tij,tkj->tki',R,p)+o[:,None];q[:,known]=raw['actual'][:,known];return q
def envelope(q,known,passes=40):
 q=q.copy();movable=np.ones(42,np.float32);movable[known]=0
 # Keep the supplied actual sparse sample points and pinned rig nodes.
 for k in range(passes):
  for i,(a,b) in enumerate(edges):
   wa=movable[a];wb=movable[b];ws=wa+wb
   if ws==0:continue
   delta=q[:,b]-q[:,a];l=np.linalg.norm(delta,axis=-1,keepdims=True);over=np.maximum(l-1.27*lengths[i],0)
   fix=delta/np.maximum(l,1e-7)*over
   q[:,a]+=fix*(wa/ws);q[:,b]-=fix*(wb/ws)
  r=q-targets[held];l=np.linalg.norm(r,axis=-1,keepdims=True);q=targets[held]+r*np.minimum(1,.30/np.maximum(l,1e-9))
  q=collision(q,known)
 return q.astype(np.float32)
def eval_held(p):
 e=np.linalg.norm(p-actual[held],axis=-1);v=mesh(p,pose[held]);ve=np.linalg.norm(v-true_mesh,axis=-1)
 ra=np.linalg.norm(p[:,edges[:,0]]-p[:,edges[:,1]],axis=-1)/lengths
 vel=np.linalg.norm(np.diff(p,axis=0)-np.diff(actual[held],axis=0),axis=-1)
 return {'cage_mean_mm':float(e.mean()*1000),'cage_p95_mm':float(np.percentile(e,95)*1000),'cage_max_mm':float(e.max()*1000),'mesh_mean_mm':float(ve.mean()*1000),'mesh_p95_mm':float(np.percentile(ve,95)*1000),'mesh_max_mm':float(ve.max()*1000),'per_frame_delta_error_mm':float(vel.mean()*1000),'all_edge_ratio_max':float(ra.max()),'all_edge_ratio_p99':float(np.percentile(ra,99))}
teacher_ratio=np.linalg.norm(actual[held][:,edges[:,0]]-actual[held][:,edges[:,1]],axis=-1)/lengths
projected={}
for n in (24,16,12,8,4):
 known=np.array(sorted(set(report['results'][str(n)]['selected_nodes'])|set(pinned)))
 q=envelope(raw[f'pred_{n}'],known)
 projected[n]=q
 report['results'][str(n)]['neural_constraint_envelope']=eval_held(q)
 print(n,report['results'][str(n)]['neural_constraint_envelope'],flush=True)
report['native_teacher_all_edge_ratio_max']=float(teacher_ratio.max());report['native_teacher_all_edge_ratio_p99']=float(np.percentile(teacher_ratio,99))
report['projection_note']='40 lightweight envelope passes, fixed true sparse/pinned points, original chest ellipsoid exclusion, strain limit and cap; not a replacement physics solver/certification, coarse solver still not implemented.'
Path('cloth_sparse_metrics_projected.json').write_text(json.dumps(report,indent=2));np.savez_compressed('cloth_sparse_heldout_projected.npz',actual=actual[held],**{f'pred_{n}':p for n,p in projected.items()})
# Real native and predicted cloth geometry, shown in bright flat lighting
# with identical camera/framing. Two withheld times with large movement.
Fnt=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',20);Small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',16)
velnorm=np.linalg.norm(actual[held]-targets[held],axis=-1).max(1);frames=[int(np.argmax(velnorm[:90])),int(90+np.argmax(velnorm[90:]))]
def draw(im,xyz,x,y,W,H):
 eye=unit(np.array([1.0,.22,1.2]));right=unit(np.cross(np.array([0,1,0]),eye));up=np.cross(eye,right)
 cen=np.array([0,-.05,.48]);pr=(xyz-cen)@np.stack([right,up,eye],1);px=pr[:,:2]*350+np.array([x+W/2,y+H/2]);px[:,1]=2*(y+H/2)-px[:,1]
 z=pr[tris,2].mean(1);pts=xyz[tris];n=unit(np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0]));l=np.abs(n@unit(np.array([.45,.8,.40])));base=np.array([192,70,72]);dr=ImageDraw.Draw(im)
 for k in np.argsort(z):
  col=tuple(np.clip(base*(.68+.38*l[k]),0,255).astype(int));dr.polygon([tuple(v) for v in px[tris[k]]],fill=col)
cols=[('Native 42 points',actual[held]),('Neural from 16 solved',projected[16]),('Neural from 8 solved',projected[8]),('Neural from 4 solved',projected[4])]
W,H=320,260;im=Image.new('RGB',(W*4,2*H+135),(23,32,45));dr=ImageDraw.Draw(im)
dr.text((16,13),'Actual Larry scarf • neural deformation with geometric safety envelope',font=Fnt,fill='white')
for k,(label,arr) in enumerate(cols):
 dr.text((k*W+10,51),label,font=Small,fill='white')
 if k:
  n=[42,16,8,4][k];err=report['results'][str(n)]['neural_constraint_envelope']['mesh_mean_mm'];dr.text((k*W+10,74),f'{err:.1f} mm mean held-out mesh error',font=Small,fill=(170,221,235))
 mm=mesh(arr[frames],pose[held][frames])
 for j in range(2):draw(im,mm[j],k*W,98+j*H,W,H)
dr.text((16,2*H+96),'All originals use the same 1488 vertices. Sparse solved cloth inputs and rig anchors are supplied; physics stays native.',font=Small,fill='white')
im.save('Larry_Sparse_Neural_Cloth_Projected.png')
