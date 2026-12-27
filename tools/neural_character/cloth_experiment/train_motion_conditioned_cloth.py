"""Entirely motion-conditioned learned scarf shape, no solved points supplied.
Original native 60Hz solver is teacher only. Input known rig target geometry,
source movement history and animation phase/action (not current/previous
native cloth states). Hold out the whole third trajectory, no rollout drift.
This is a limited visual surrogate, not a proven physical cloth simulation.
"""
from pathlib import Path
import json,numpy as np
exec(compile(Path('train_sparse_cloth.py').read_text().split('results={};preds={};selecteds={}')[0],'cloth_shared.py','exec'))
# Reuse exact geometric envelope function (no teacher solved positions).
code=Path('train_autoregressive_cloth.py').read_text()
fixed=w<=0;exec(compile(code[code.index('def project(q,i,passes=12):'):code.index('np.savez_compressed("cloth_autoregressive_weights.npz"')],'cloth_projection.py','exec'))
rng=np.random.default_rng(9418);frame=affine(d['source_transform']);fi=np.linalg.inv(frame);steps=d['tick'].astype(int);i=np.arange(len(frame));base=i-steps
ft=[(targets-cage[None]).reshape(len(i),-1)]
# Motion history is actual rig targets and relative actor/source pose only;
# never any output_current/input_previous cloth samples.
for lag in (1,2,4,8,16,32,48):
 j=np.maximum(i-lag,base)
 r=fi@frame[j]
 ft.append(r[:,:3,:].reshape(len(i),-1))
 ft.append((targets[j]-targets).reshape(len(i),-1))
phi=d['phase']*2*np.pi
ft.append(np.stack([np.sin(phi),np.cos(phi),d['action'],np.minimum(steps/60,1.),np.sin(i/60*9),np.cos(i/60*9),np.sin(i/60*11),np.cos(i/60*11)],-1))
X=np.concatenate(ft,-1).astype(np.float32);Y=(actual-targets).reshape(len(i),-1).astype(np.float32);ix=np.flatnonzero(train)
mu=X[train].mean(0);sig=np.maximum(X[train].std(0),.008);ys=np.maximum(Y[train].std(0),.006)
x=(X-mu)/sig;y=Y/ys
# Dense fixed 128-wide MLP with weight decay and random feature perturbation
# to avoid memorizing the two trajectories too aggressively.
sizes=[x.shape[1],96,96,126]
W=[(rng.normal(size=(a,b))*np.sqrt(2/a)).astype(np.float32) for a,b in zip(sizes,sizes[1:])];B=[np.zeros(b,np.float32) for b in sizes[1:]];p=[q for pair in zip(W,B) for q in pair];m=[np.zeros_like(q) for q in p];v=[np.zeros_like(q) for q in p]
mask=np.ones(126,np.float32);mask.reshape(42,3)[fixed]=0
def forward(x,cache=False):
 z=[x]
 for k,(ww,b) in enumerate(zip(W,B)):
  q=z[-1]@ww+b;z.append(np.maximum(q,0) if k<2 else q)
 return z if cache else z[-1]*ys
for step in range(1,2401):
 j=rng.choice(ix,96,replace=True);xx=x[j]+rng.normal(0,.06,x[j].shape).astype(np.float32);z=forward(xx,True)
 err=(z[-1]-y[j])*mask;g=2*err/err.size;gd=[]
 for k in reversed(range(3)):
  gd[0:0]=[z[k].T@g+.0005*W[k],g.sum(0)]
  if k:g=(g@W[k].T)*(z[k]>0)
 lr=.00065*(.25+.75*(1+np.cos(np.pi*step/2400))/2)
 for a,b,c,dg in zip(p,m,v,gd):
  b*=.9;b+=.1*dg;c*=.999;c+=.001*dg*dg;a-=lr*(b/(1-.9**step))/(np.sqrt(c/(1-.999**step))+1e-8)
 if step%400==0:print('train',step,float(np.mean(err*err)),flush=True)
test=np.flatnonzero(held);pr=targets[held]+(forward(x[held])*mask).reshape(-1,42,3)
def cliplen(v,maxlen):return v*np.minimum(1,maxlen/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-8))
for j,k in enumerate(test):pr[j]=project(pr[j],k,passes=14)
def met(a):
 e=np.linalg.norm(a-actual[held],axis=-1);v=mesh(a,pose[held]);ve=np.linalg.norm(v-true_mesh,axis=-1);rat=np.linalg.norm(a[:,edges[:,0]]-a[:,edges[:,1]],axis=-1)/lengths
 return {'cage_mean_mm':float(e.mean()*1000),'mesh_mean_mm':float(ve.mean()*1000),'mesh_p95_mm':float(np.percentile(ve,95)*1000),'mesh_max_mm':float(ve.max()*1000),'last_60_mean_mesh_error_mm':float(ve[-60:].mean()*1000),'edge_ratio_max':float(rat.max())}
report={'train_frames':int(train.sum()),'heldout_frames':int(held.sum()),'features':sizes[0],'parameters':sum(q.size for q in p),'scope':'Direct motion history and animated rig target geometry, no solved cloth points supplied at inference. Entire heldout 3s trajectory. Visual surrogate only, wind/contact/new movement not demonstrated.','rigid_target_baseline':met(targets[held]),'learned_motion':met(pr)}
Path('cloth_motion_conditioned_metrics.json').write_text(json.dumps(report,indent=2));np.savez_compressed('cloth_motion_conditioned_heldout.npz',actual=actual[held],pred=pr)
np.savez_compressed('cloth_motion_conditioned_weights.npz',**{f'W{i}':q for i,q in enumerate(W)},**{f'B{i}':q for i,q in enumerate(B)},mu=mu,std=sig,ys=ys)
print(json.dumps(report,indent=2),flush=True)
