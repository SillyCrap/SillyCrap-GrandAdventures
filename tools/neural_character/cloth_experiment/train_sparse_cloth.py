"""Offline neural upsampling of Larry's actual existing native scarf solver.
Teacher: 540 real 60Hz frames, 42 cage points, 44 original transport bone poses.
Two training trajectories only; complete third trajectory held out. A sparse
subset of *solved* points supplies current deformation, not a newly solved
coarse simulation. Original rig, mesh and full solver are untouched.
"""
import numpy as np,json,time,os
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
src=Path(os.environ.get('CLOTH_TEACHER_NPZ','../character-neural/cloth_teacher_states.npz'))
d=np.load(src);cage=d['cage_rest'];targets=d['targets'];actual=d['output_current'];prev=d['input_previous'];before=d['input_current'];held=d['heldout']>0;train=~held
w=d['cage_weight'];pinned=np.flatnonzero(w<=1e-6);dynamic=np.flatnonzero(w>1e-6)
edges=d['edges'].reshape(-1,2);lengths=d['edge_rest_lengths'];restv=d['rest_vertices'];ids=d['bone_ids'];weights=d['weights'];bind=d['bind_rest'];pose=d['transport_pose'];tris=d['indices'].reshape(-1,3)
rng=np.random.default_rng(710)
res=actual-targets
scale=float((bind[:42,3,:]*cage).sum()/(cage*cage).sum())
# Reproduce existing transport frame construction exactly, then validate
# against original native transport state. All remaining bones are original
# rig rigid pose (not neural predicted).
def unit(v):return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def cage_frames(points):
 out=[]
 for i in range(42):
  base=(i//21)*21;y=(i-base)//3;row=base+y*3;col=i-row
  x=unit(points[...,row+2,:]-points[...,row,:])
  down=points[...,base+min(y+1,6)*3+col,:]-points[...,base+max(y-1,0)*3+col,:]
  up=unit(-down-(-down*x).sum(-1,keepdims=True)*x);z=unit(np.cross(x,up))
  out.append(np.stack([x,up,z],axis=-1))
 return np.stack(out,-3)
rest_frame=cage_frames(cage)
def transport(c,truth):
 B=cage_frames(c)@rest_frame.transpose(0,2,1)
 q=np.copy(truth);q[:,:42,:3,:]=B.transpose(0,1,3,2);q[:,:42,3,:]=c*scale
 return q
def affine(t):
 a=np.broadcast_to(np.eye(4,dtype=np.float32),(*t.shape[:-2],4,4)).copy();a[...,:3,:3]=t[...,:3,:].swapaxes(-2,-1);a[...,:3,3]=t[...,3,:];return a
def mesh(c,t):
 tr=affine(transport(c,t))@np.linalg.inv(affine(bind))[None]
 v=np.concatenate([restv,np.ones((len(restv),1),np.float32)],axis=1)[None,:,None,:,None]
 out=((tr[:,ids]@v)[...,:3,0]*weights[None,:,:,None]).sum(2)
 return out
native_delta=np.abs(transport(actual,pose)-pose)
print('native exact transport max',native_delta.max(),'scale',scale,'dynamic',len(dynamic),'pinned',len(pinned),flush=True)
assert native_delta.max()<.00008, 'native transport mismatch'
# Deterministic farthest-point coverage among two ribbon charts. First
# select one actively moving endpoint on each ribbon.
motion_std=np.linalg.norm(res[train].std(0),axis=-1)
order=[max([i for i in dynamic if i<21],key=lambda i:motion_std[i]),max([i for i in dynamic if i>=21],key=lambda i:motion_std[i])]
dist=np.linalg.norm(cage[:,None,:]-cage[None,:,:],axis=-1)
for k in range(2,len(dynamic)):
 remaining=[i for i in dynamic if i not in order]
 score=lambda i: float(dist[i,order].min())*(.5+.5*motion_std[i]/max(1e-7,motion_std.max()))
 order.append(max(remaining,key=score))
true_mesh=mesh(actual[held],pose[held])
def metrics(pr):
 e=np.linalg.norm(pr[held]-actual[held],axis=-1)
 v=mesh(pr[held],pose[held]);ve=np.linalg.norm(v-true_mesh,axis=-1)
 edge_ratio=np.linalg.norm(pr[held][:,edges[:,0]]-pr[held][:,edges[:,1]],axis=-1)/lengths
 # User wants no broken physics. Report strain only, no gameplay activation.
 vel=np.linalg.norm(np.diff(pr[held],axis=0)-np.diff(actual[held],axis=0),axis=-1)
 return {'cage_mean_mm':float(e.mean()*1000),'cage_p95_mm':float(np.percentile(e,95)*1000),'cage_max_mm':float(e.max()*1000),'mesh_mean_mm':float(ve.mean()*1000),'mesh_p95_mm':float(np.percentile(ve,95)*1000),'mesh_max_mm':float(ve.max()*1000),'per_frame_delta_error_mm':float(vel.mean()*1000),'all_edge_ratio_max':float(edge_ratio.max()),'all_edge_ratio_p99':float(np.percentile(edge_ratio,99))}
def interpolate(selected):
 known=np.array(sorted(set(selected)|set(pinned)),np.int32)
 # IDW positional residuals, anchored zero where actual native target
 # is known. Same sparse solved particles for baseline and neural.
 dd=dist[:,known];inv=1/np.maximum(dd,.005)**2;inv/=inv.sum(1,keepdims=True)
 r=np.einsum('ij,tjc->tic',inv,res[:,known]);p=targets+r;p[:,known]=actual[:,known];return p,known
def clamp(pr,known):
 # Safety envelope only; do not pretend this replaces native collision
 # or the detailed structural strain solver. Known points stay exact.
 r=pr-targets;l=np.linalg.norm(r,axis=-1,keepdims=True)
 pr=targets+r*np.minimum(1,.30/np.maximum(l,1e-9));pr[:,known]=actual[:,known];return pr
results={};preds={};selecteds={}
for n in (24,16,12,8,4):
 selected=np.array(order[:min(n,len(order))],np.int32);baseline,known=interpolate(selected)
 # View-independent geometry and actual sparse per-step solver states.
 # Rig target cage is cheap deterministic skinning, not full simulated output.
 phi=d['phase']*2*np.pi;speed=before[:,selected]-prev[:,selected]
 feature=np.concatenate([(targets-cage[None]).reshape(len(actual),-1),(res[:,selected]).reshape(len(actual),-1),speed.reshape(len(actual),-1),np.stack([np.sin(phi),np.cos(phi),d['action']],-1)],axis=-1).astype(np.float32)
 y=(actual-baseline).reshape(len(actual),-1).astype(np.float32)
 mu=feature[train].mean(0);sigma=np.maximum(feature[train].std(0),.006);x=(feature-mu)/sigma
 yscale=np.maximum(y[train].std(0),.004);yn=y/yscale
 mask=np.ones(42*3,np.float32);mask.reshape(42,3)[known]=0
 sizes=[x.shape[1],64,64,126]
 W=[(rng.normal(size=(l,r))*np.sqrt(2/l)).astype(np.float32) for l,r in zip(sizes,sizes[1:])];B=[np.zeros(r,np.float32) for r in sizes[1:]]
 par=[q for pair in zip(W,B) for q in pair];mom=[np.zeros_like(q) for q in par];sq=[np.zeros_like(q) for q in par]
 def forward(a,cache=False):
  z=[a]
  for i,(ww,b) in enumerate(zip(W,B)):
   h=z[-1]@ww+b
   z.append(np.maximum(h,0) if i<2 else h)
  return z if cache else z[-1]
 ix=np.flatnonzero(train)
 # Small network, only training data, fixed training steps. No tuning
 # based on the held-out third trajectory.
 for it in range(1,1801):
  j=rng.choice(ix,96,replace=True);z=forward(x[j],True);err=(z[-1]-yn[j])*mask;grad=2*err/err.size;gd=[]
  for q in reversed(range(3)):
   gd[0:0]=[z[q].T@grad+.00015*W[q],grad.sum(0)]
   if q:grad=(grad@W[q].T)*(z[q]>0)
  lr=.0009*(.3+.7*(1+np.cos(np.pi*it/1800))/2)
  for p,m,v,g in zip(par,mom,sq,gd):m*=.9;m+=.1*g;v*=.999;v+=.001*g*g;p-=lr*(m/(1-.9**it))/(np.sqrt(v/(1-.999**it))+1e-8)
 pr=clamp(baseline+(forward(x)*yscale*mask).reshape(actual.shape),known)
 mb=metrics(baseline);mn=metrics(pr)
 results[str(n)]={'solved_nodes':len(selected),'native_pinned_nodes':len(pinned),'baseline':mb,'neural':mn,'learned_parameters':sum(v.size for v in par),'selected_nodes':selected.tolist()}
 preds[n]=pr[held];selecteds[n]=selected
 print(n,'baseline mm',mb['mesh_mean_mm'],'neural mm',mn['mesh_mean_mm'],'p95',mn['mesh_p95_mm'],'max edge',mn['all_edge_ratio_max'],flush=True)
 np.savez_compressed(f'cloth_weights_{n}.npz',**{f'W{i}':W[i] for i in range(3)},**{f'B{i}':B[i] for i in range(3)},mean=mu,std=sigma,yscale=yscale,mask=mask,selected=selected,known=known,rest=cage,weights_idw=dist[:,known])
report={'teacher_source':str(src),'native_frames':540,'train_frames':360,'heldout_frames':180,'precise_native_transport_max_delta':float(native_delta.max()),'source_vertices':len(restv),'full_solver_particles':42,'scope':'Neural upsampling from subsampled genuine solved cage nodes; no replacement solver, no independent rollout or collision certification.','results':results}
Path('cloth_sparse_metrics.json').write_text(json.dumps(report,indent=2))
np.savez_compressed('cloth_sparse_heldout_geometry.npz',actual=actual[held],**{f'pred_{n}':p for n,p in preds.items()})
# Generate a real geometry comparison with the original skinned triangles.
# Simple deterministic CPU painter: no generated illustrative image;
# geometry is exactly the original cloth transport mesh at heldout poses.
Fnt=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',19)
Small=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',15)
# Pick two heldout high-deformation phases, independent of prediction quality.
velnorm=np.linalg.norm(actual[held]-targets[held],axis=-1).max(1);frames=[int(np.argmax(velnorm[:90])),int(90+np.argmax(velnorm[90:]))]
# Face view: Godot original scarf extends along +Z, side/quarter view shows
# drape, with same camera and scale for every reconstruction.
def draw_mesh(image,xyz,x,y,W,H):
 eye=np.array([1.0,.25,1.20]);eye/=np.linalg.norm(eye);right=np.cross(np.array([0,1,0]),eye);right/=np.linalg.norm(right);up=np.cross(eye,right)
 cen=np.array([0,-.05,.48]);proj=(xyz-cen)@np.stack([right,up,eye],1);px=proj[:,:2]*150+np.array([x+W/2,y+H/2]);px[:,1]=2*(y+H/2)-px[:,1]
 z=proj[tris,2].mean(1);pts=xyz[tris];n=unit(np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0]));l=np.maximum(0,n@np.array([.45,.8,.40]));base=np.array([154,48,49]);dr=ImageDraw.Draw(image)
 for k in np.argsort(z):
  col=tuple(np.clip(base*(.52+.48*l[k]),0,255).astype(int));dr.polygon([tuple(v) for v in px[tris[k]]],fill=col)
cols=[('Actual native 42 particles',actual[held]),('Neural 16 solved nodes',preds[16]),('Neural 8 solved nodes',preds[8]),('Neural 4 solved nodes',preds[4])]
W,H=288,260;im=Image.new('RGB',(W*4,2*H+125),(22,30,42));dr=ImageDraw.Draw(im)
dr.text((16,13),'Larry scarf • sparse neural deformation from real cloth solver data',font=Fnt,fill='white')
for k,(label,arr) in enumerate(cols):
 dr.text((k*W+8,51),label,font=Small,fill='white')
 if k: 
  n=[42,16,8,4][k];err=results[str(n)]['neural']['mesh_mean_mm'];dr.text((k*W+8,74),f'average held-out mesh error {err:.1f} mm',font=Small,fill=(170,221,235))
 mm=mesh(arr[frames],pose[held][frames])
 for j in range(2):draw_mesh(im,mm[j],k*W,98+j*H,W,H)
dr.text((16,2*H+96),'Actual original 1488 scarf vertices. Held-out native motion; sparse solved nodes supplied, not a new physics solver.',font=Small,fill='white')
im.save('Larry_Sparse_Neural_Cloth.png')
