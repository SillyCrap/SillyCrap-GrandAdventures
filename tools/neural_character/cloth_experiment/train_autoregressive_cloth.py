"""Test an autonomous, physics-guided learned scarf state update.
Actual third motion trajectory hidden from training. At rollout only first
native solver state is supplied, then actual original rig targets & actor
motion; no subsequent native solved particles are fed. Offline proof only.
"""
from pathlib import Path
import numpy as np,json
exec(compile(Path('train_sparse_cloth.py').read_text().split('results={};preds={};selecteds={}')[0],'cloth_shared.py','exec'))
rng=np.random.default_rng(5016)
frame=affine(d['source_transform']);inv=np.linalg.inv(frame)
carry=np.broadcast_to(np.eye(4,dtype=np.float32),(len(frame),4,4)).copy()
carry[1:]=inv[1:]@frame[:-1]
carry[d['tick']==0]=np.eye(4)
carry[:,:3,3]/=scale
fixed=w<=0
def transform(T,p):return np.einsum('...ij,...kj->...ki',T[:,:3,:3],p)+T[:,None,:3,3]
def cliplen(v,maxlen):return v*np.minimum(1,maxlen/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-8))
def inputs(indices,cur,previous):
 indices=np.asarray(indices,dtype=np.int32)
 T=carry[indices];C=transform(T,cur);P=transform(T,previous);tar=targets[indices]
 vel=cliplen(C-P,.057)*.901;gravity=np.einsum('tij,j->ti',inv[indices,:3,:3],np.array([0,-6.2,0],np.float32))/scale
 force=gravity[:,None,:]+(tar-C)*(7+2*w[None,:,None]);base=C+vel+force/3600
 base[:,fixed]=tar[:,fixed];C[:,fixed]=tar[:,fixed]
 phase=d['phase'][indices]*2*np.pi;time=indices/60.
 aux=np.stack([np.sin(phase),np.cos(phase),d['action'][indices],np.sin(time*9),np.cos(time*9),np.sin(time*11),np.cos(time*11)],-1)
 x=np.concatenate([(C-tar).reshape(len(indices),-1),(C-P).reshape(len(indices),-1),(tar-cage).reshape(len(indices),-1),T[:,:3,:].reshape(len(indices),-1),aux],axis=1).astype(np.float32)
 return x,base,C
# Current and prior training states recorded before each actual 60Hz tick.
# Next previous state recorded before next tick is inside current coordinates.
ix=np.flatnonzero(train&(d['tick']>0)&(d['tick']<179))
x,base,c=inputs(ix,before[ix],prev[ix]);y=np.concatenate([(actual[ix]-base).reshape(len(ix),-1),(prev[ix+1]-c).reshape(len(ix),-1)],axis=-1).astype(np.float32)
mu=x.mean(0);sig=np.maximum(x.std(0),.004);scale_y=np.maximum(y.std(0),.002)
sizes=[x.shape[1],128,128,252]
W=[(rng.normal(size=(l,r))*np.sqrt(2/l)).astype(np.float32) for l,r in zip(sizes,sizes[1:])];B=[np.zeros(r,np.float32) for r in sizes[1:]]
pars=[q for pair in zip(W,B) for q in pair];m=[np.zeros_like(q) for q in pars];v=[np.zeros_like(q) for q in pars]
def f(x,cache=False):
 z=[(x-mu)/sig]
 for j,(ww,b) in enumerate(zip(W,B)):
  q=z[-1]@ww+b;z.append(np.maximum(q,0) if j<2 else q)
 return z if cache else z[-1]*scale_y
mask=np.ones(252,np.float32);mask.reshape(2,42,3)[:,fixed,:]=0
for step in range(1,3501):
 j=rng.choice(ix,96,replace=True)
 # train noise robustness to modest recurrence errors. Perturb same
 # current and previous state jointly plus small differential variation.
 noise=rng.normal(0,.0025,(len(j),42,3)).astype(np.float32);noise[:,fixed]=0
 diff=rng.normal(0,.0009,noise.shape).astype(np.float32);diff[:,fixed]=0
 xx,bb,cc=inputs(j,before[j]+noise,prev[j]+noise+diff)
 yy=np.concatenate([(actual[j]-bb).reshape(len(j),-1),(prev[j+1]-cc).reshape(len(j),-1)],axis=-1)/scale_y
 z=f(xx,True);err=(z[-1]-yy)*mask;dg=2*err/err.size;gr=[]
 for k in reversed(range(3)):
  gr[0:0]=[z[k].T@dg+.00015*W[k],dg.sum(0)]
  if k:dg=(dg@W[k].T)*(z[k]>0)
 lr=.0009*(.25+.75*(1+np.cos(np.pi*step/3500))/2)
 for q,mm,vv,g in zip(pars,m,v,gr):
  mm*=.9;mm+=.1*g;vv*=.999;vv+=.001*g*g;q-=lr*(mm/(1-.9**step))/(np.sqrt(vv/(1-.999**step))+1e-8)
 if step%500==0:print('training',step,float(np.mean(err*err)),flush=True)
def project(q,i,passes=12):
 # Conservative envelope, no actual native solved state supplied.
 a=q.copy();movable=(~fixed).astype(np.float32);tar=targets[i];chest=pose[i,42];rr=chest[:3,:].T;oo=chest[3]/scale;ri=np.linalg.inv(rr)
 for _ in range(passes):
  for j,(s,t) in enumerate(edges):
   wa=movable[s];wb=movable[t];ws=wa+wb
   if not ws:continue
   dd=a[t]-a[s];l=np.linalg.norm(dd)
   if l>1.27*lengths[j]:
    c=dd*(l-1.27*lengths[j])/max(l,1e-8);a[s]+=c*wa/ws;a[t]-=c*wb/ws
  a=tar+cliplen(a-tar,.3);local=(a-oo)@ri.T
  for cen,rad in [(np.array([0,-.22,.358]),np.array([.229,.314,.209])),(np.array([0,-.015,.387]),np.array([.149,.196,.161]))]:
   tmp=(local-cen)/rad;mask_=np.linalg.norm(tmp,axis=-1)<1;tmp[:,2]=np.maximum(tmp[:,2],.25);local[mask_]=cen+unit(tmp[mask_])*rad
  a=local@rr.T+oo;a[fixed]=tar[fixed]
 return a
np.savez_compressed("cloth_autoregressive_weights.npz",**{f" W{i}".strip():q for i,q in enumerate(W)},**{f"B{i}":q for i,q in enumerate(B)},mu=mu,std=sig,yscale=scale_y)
test=np.flatnonzero(held);start=test[0];pred=np.empty_like(actual[held]);pred[0]=actual[start];prevstate=prev[start+1].copy();curstate=pred[0].copy()
teacher_forced=np.empty_like(pred);teacher_forced[0]=pred[0]
for j,i in enumerate(test[1:],1):
 xx,b,c=inputs([i],before[i:i+1],prev[i:i+1]);r=f(xx)[0];teacher_forced[j]=project(b[0]+r[:126].reshape(42,3),i)
 xx,b,c=inputs([i],curstate[None],prevstate[None]);r=f(xx)[0]
 new=project(b[0]+r[:126].reshape(42,3),i)
 newprev=c[0]+r[126:].reshape(42,3);newprev[fixed]=targets[i,fixed]
 # Prevent learned previous-state error from injecting unbounded velocity.
 newprev=new-cliplen(new-newprev,.057)
 curstate=new;prevstate=newprev;pred[j]=new
def met(pr):
 e=np.linalg.norm(pr-actual[held],axis=-1);v=mesh(pr,pose[held]);ve=np.linalg.norm(v-true_mesh,axis=-1);strain=np.linalg.norm(pr[:,edges[:,0]]-pr[:,edges[:,1]],axis=-1)/lengths
 return {'cage_mean_mm':float(e.mean()*1000),'mesh_mean_mm':float(ve.mean()*1000),'mesh_p95_mm':float(np.percentile(ve,95)*1000),'mesh_max_mm':float(ve.max()*1000),'last_60_mean_mesh_error_mm':float(ve[-60:].mean()*1000),'edge_ratio_max':float(strain.max())}
report={'training_frames':int(len(ix)),'heldout_frames':len(test),'scope':'Full neural autoregressive state update + geometric envelope. One native initialization only. Rig targets and motion supplied. 3-second held-out rollout; not production simulation, unknown-seed/wind/contact not verified.','one_step_teacher_forced':met(teacher_forced),'autoregressive':met(pred),'parameters':sum(q.size for q in pars)}
Path('cloth_autoregressive_metrics.json').write_text(json.dumps(report,indent=2));np.savez_compressed('cloth_autoregressive_heldout.npz',actual=actual[held],pred=pred,teacher_forced=teacher_forced)
np.savez_compressed('cloth_autoregressive_weights.npz',**{f'W{i}':q for i,q in enumerate(W)},**{f'B{i}':q for i,q in enumerate(B)},mu=mu,std=sig,yscale=scale_y)
print(json.dumps(report,indent=2),flush=True)
