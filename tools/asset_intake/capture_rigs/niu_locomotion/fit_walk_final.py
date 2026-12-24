import numpy as np, json, pathlib
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation
D=np.load('niu_locomotion_fit.npz');v=D['v'].astype(float);ids=D['ids'];weights=D['vals'].astype(float);weights/=weights.sum(1,keepdims=True)
rest=D['rest'];parents=D['parents'];names=list(D['names']);nb=len(names);edge=D['edges']
feet=[D[f'foot{i}'] for i in range(4)];footnames=list(D['footnames'])
# Three real geometric contact markers per paw: actual low-pad centroid,
# far forward toe region and outer side. These are not bone-head predictions.
groups=[]
for foot in feet:
 p=v[foot]
 groups.extend([foot,foot[p[:,1]<=np.quantile(p[:,1],.33)],foot[p[:,0]<=np.quantile(p[:,0],.33)]])
centers=np.stack([v[g].mean(0) for g in groups])
mom=np.zeros((len(groups),nb,3));mass=np.zeros((len(groups),nb))
for i,g in enumerate(groups):
 for k in range(8):
  np.add.at(mass[i],ids[g,k],weights[g,k]/len(g))
  for j in range(3):np.add.at(mom[i,:,j],ids[g,k],weights[g,k]*v[g,j]/len(g))
rest_inv=np.linalg.inv(rest);local=np.stack([rest[i] if p<0 else rest_inv[p]@rest[i] for i,p in enumerate(parents)])
# Each individual limb chain receives directional rotations and a paw roll.
# Chest/spine/hips curve a little; root translation carries deliberate travel.
active=[n for n in names if any(k in n for k in ['scapula.','fore_upper.','fore_lower.','fore_paw.','hip.','hind_upper.','hind_lower.','hind_paw.'])]+['pelvis','spine','chest']
act=[names.index(n) for n in active];na=len(act);N=3+3*na
def transforms(x):
 R=np.tile(np.eye(3),(nb,1,1));R[act]=Rotation.from_rotvec(x[3:].reshape(-1,3)).as_matrix()
 localpose=local.copy();localpose[:,:3,:3]=local[:,:3,:3]@R
 localpose[0,:3,3]+=x[:3]
 globalpose=localpose.copy()
 for i,p in enumerate(parents):
  if p>=0:globalpose[i]=globalpose[p]@localpose[i]
 return globalpose@rest_inv,R
def markers(x):
 M,_=transforms(x)
 return np.einsum('bij,mbj->mi',M[:,:3,:3],mom)+np.einsum('bi,mb->mi',M[:,:3,3],mass)
def skin(x):
 M,_=transforms(x)
 return np.einsum('vkj,vk->vj',np.einsum('vkij,vj->vki',M[ids,:3,:3],v)+M[ids,:3,3],weights)
ground=-.70
offsets=np.array([ground-v[g,2].min() for g in feet])
ready=centers.copy()
for i in range(4):ready[i*3:i*3+3,2]+=offsets[i]
print('CONTACT REST',centers[::3]);print('READY TARGET',ready[::3])
# Fit full xyz on main markers; auxiliary markers preserve approximate sole
# orientation while allowing a real planted paw to roll. Regularization favors
# lower joint angles and meaningful shoulder/hip movement over extreme twists.
markerweights=np.tile(np.array([1.,.30,.30]),4)[:,None]*65
lower=np.full(N,-.65);upper=np.full(N,.65);lower[:3]=[-.10,-.50,-.20];upper[:3]=[.10,.22,.10]
for k,n in enumerate(active):
 if n in ['pelvis','spine','chest']:lower[3+3*k:6+3*k]=-.28;upper[3+3*k:6+3*k]=.28
 if 'paw.' in n:lower[3+3*k:6+3*k]=-.85;upper[3+3*k:6+3*k]=.85
reg=np.full(N,.70);reg[:3]=[1.8,1.8,1.8]
oldfit=json.load(open('niu_walk_fit.json'));refined=json.load(open('niu_walk_fit_strain.json'))
base=np.linalg.norm(v[edge[:,0]]-v[edge[:,1]],axis=1);valid=base>.002
def pose_x(f):
 q=np.array([f['pose']['quat_xyzw'][n] for n in active]);r=Rotation.from_quat(q).as_rotvec().ravel()
 return np.concatenate([rest[0,:3,:3]@f['pose']['root_location'],r])
peak=np.zeros(len(edge))
for f in [oldfit['ready']]+oldfit['walk']:
 sv=skin(pose_x(f));rr=np.linalg.norm(sv[edge[:,0]]-sv[edge[:,1]],axis=1)/np.maximum(base,1e-9);peak=np.maximum(peak,rr)
selected=np.flatnonzero((peak>1.23)&valid);selected=selected[np.argsort(peak[selected])[-700:]]
newpeak=np.zeros(len(edge));poses=[pose_x(refined['ready'])]+[pose_x(f) for f in refined['walk']];samples=poses+[.5*(a+b) for a,b in zip(poses,poses[1:])]+[poses[0]*t for t in [.25,.5,.75]]
for p in samples:
 sv=skin(p);rr=np.linalg.norm(sv[edge[:,0]]-sv[edge[:,1]],axis=1)/np.maximum(base,1e-9);newpeak=np.maximum(newpeak,rr)
selected=np.unique(np.concatenate([selected,np.flatnonzero((newpeak>1.35)&valid)]))
hot_vertices,hot_idx=np.unique(edge[selected],return_inverse=True);hot_idx=hot_idx.reshape(-1,2)
hotv=v[hot_vertices];hoti=ids[hot_vertices];hotw=weights[hot_vertices];hotbase=base[selected]
print('STRAIN CONSTRAINT EDGES',len(selected),'vertices',len(hotv),flush=True)
def hotspot_penalty(x):
 M,_=transforms(x)
 out=np.einsum('vkj,vk->vj',np.einsum('vkij,vj->vki',M[hoti,:3,:3],hotv)+M[hoti,:3,3],hotw)
 ratio=np.linalg.norm(out[hot_idx[:,0]]-out[hot_idx[:,1]],axis=1)/hotbase
 return np.maximum(ratio-1.27,0)*4.2
def solve(target,start,root_goal=None,prior=None,steps=85):
 def fun(x):
  q=(markers(x)-target)*markerweights
  cost=[q.ravel(),reg*x,hotspot_penalty(x)]
  if root_goal is not None:cost.append((x[:3]-root_goal)*9)
  if prior is not None:cost.append((x-prior)*.18)
  return np.concatenate(cost)
 return least_squares(fun,np.clip(start,lower+1e-9,upper-1e-9),bounds=(lower,upper),max_nfev=steps,ftol=2e-7,xtol=2e-7,gtol=2e-7).x
zero=np.zeros(N)
x0=solve(ready,pose_x(refined['ready']),root_goal=np.array(refined['ready']['metrics']['root_xyz']),steps=80)
def report(label,x,t):
 p=markers(x);err=np.linalg.norm(p[::3]-t[::3],axis=1)
 sv=skin(x);base=np.linalg.norm(v[edge[:,0]]-v[edge[:,1]],axis=1);good=base>.002
 ratio=np.linalg.norm(sv[edge[:,0]]-sv[edge[:,1]],axis=1)[good]/base[good]
 mins=[float(sv[g,2].min()) for g in feet]
 print(label,'root',np.round(x[:3],3),'contact errors',np.round(err,4),'minz',np.round(mins,4),'strain',round(float(ratio.max()),3),int((ratio>1.6).sum()),flush=True)
 return {'max_edge_ratio':float(ratio.max()),'severe_edges':int((ratio>1.6).sum()),'p99':float(np.quantile(ratio,.99)),'marker_errors':err.tolist(),'marker_xyz':p[::3].tolist(),'paw_min_z':mins,'root_xyz':x[:3].tolist(),'max_motion':float(np.linalg.norm(sv-v,axis=1).max())}
ready_metrics=report('READY',x0,ready)
# Sequential stepping: hind R, fore R, hind L, fore L. Only one paw
# swings at a time; the other three remain at their actual fixed world targets.
stride=.12;lift=.045
order=[2,0,3,1]
def target(t):
 z=ready.copy();support=[True]*4
 for order_i,foot in enumerate(order):
  p=(t-order_i*.25)/.25
  f=np.clip(p,0,1);s=f*f*(3-2*f)
  z[foot*3:foot*3+3,1]-=stride*s
  if 0<p<1:
   z[foot*3:foot*3+3,2]+=lift*4*f*(1-f)
   support[foot]=False
 return z,support
frames=[]
prev=x0
for f in range(1,50,4):
 t=(f-1)/48;goal=x0[:3]+np.array([.008*np.sin(4*np.pi*t),-stride*t,.006*np.sin(8*np.pi*t)])
 target_pos,support=target(t)
 x=x0 if f==1 else solve(target_pos,pose_x(refined['walk'][(f-1)//4]),root_goal=goal,prior=prev,steps=55)
 metrics=report('WALK '+str(f),x,target_pos)
 frames.append((f,x,metrics,support,target_pos[::3].tolist()))
 prev=x
def pose(x):
 M,R=transforms(x);q=Rotation.from_matrix(R).as_quat()
 loc=np.linalg.solve(rest[0,:3,:3],x[:3])
 return {'root_location':loc.tolist(),'quat_xyzw':{n:q[i].tolist() for i,n in enumerate(names)}}
out={'ground_z':ground,'stride':stride,'lift':lift,'footnames':footnames,'contact_vertex_indices':[g.tolist() for g in feet],
 'ready':{'pose':pose(x0),'metrics':ready_metrics,'targets':ready[::3].tolist()},
 'walk':[{'frame':f,'pose':pose(x),'metrics':m,'support':s,'targets':t} for f,x,m,s,t in frames]}
pathlib.Path('niu_walk_fit_final.json').write_text(json.dumps(out,indent=2))
print('FIT_RESULT max contact error',max(max(f['metrics']['marker_errors']) for f in out['walk']),'max severe',max(f['metrics']['severe_edges'] for f in out['walk']),flush=True)
