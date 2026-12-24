import numpy as np,json
from scipy.spatial.transform import Rotation
P='narrator_daughter_rig/';D=np.load(P+'source_data.npz');M=np.load(P+'motion_frames_acting.npz');A=np.load(P+'fitted_weights.npz');v=D['V'].astype(float);ids=A['ids'];w=A['w'];n=len(M['parents']);p=M['parents'];IB=np.linalg.inv(M['G0']);pairs=[np.where((ids==i)&(w>1e-8))for i in range(n)]
x,y,z=v.T
feet=[np.flatnonzero((s*x>.10)&(y<.026)) for s in [1,-1]]
def skin(Q,T):
 G=np.tile(np.eye(4),(n,1,1));G[:,:3,:3]=Rotation.from_quat(Q).as_matrix();G[:,:3,3]=T
 for i,pa in enumerate(p):
  if pa>=0:G[i]=G[pa]@G[i]
 G=G@IB;out=np.zeros_like(v)
 for i,(r,c) in enumerate(pairs):out[r]+=(v[r]@G[i,:3,:3].T+G[i,:3,3])*w[r,c,None]
 return out
t=M['walk_t'];q=M['walk_q'];tr=M['walk_tr'];speed=.71/(.58*1.10);rows=[];runs=[[],[]]
for j,(tt,Q,T) in enumerate(zip(t,q,tr)):
 out=skin(Q,T);r={'t':float(tt),'phase':tt/1.1,'feet':[]}
 for k,ix in enumerate(feet):
  phase=(tt/1.1+[0,.5][k])%1.;foot=out[ix];r['feet'].append({'stance':bool(phase<=.58),'phase':float(phase),'y':float(foot[:,1].min()),'world_z':float(foot[:,2].mean()+speed*tt),'x':float(foot[:,0].mean())})
 rows.append(r)
for k,side in enumerate(['L','R']):
 groups=[];now=[]
 for r in rows:
  s=r['feet'][k]
  if s['stance'] and (not now or s['phase']>=now[-1]['phase']):now.append(s)
  else:
   if now:groups.append(now);now=[]
   if s['stance']:now=[s]
 if now:groups.append(now)
 for g in groups:
  if len(g)<3:continue
  print(side,'stance samples',len(g),'ground gap',max(abs(r['y'])for r in g),'world longitudinal residual drift',max(r['world_z']for r in g)-min(r['world_z']for r in g),'lateral drift',max(r['x']for r in g)-min(r['x']for r in g),flush=True)
print('cycle',t[-1],'effective speed',speed,'cycle displacement',speed*t[-1],flush=True)
json.dump({'speed':speed,'cycle_displacement':speed*t[-1],'rows':rows},open(P+'acting_plant_metrics.json','w'),indent=2)
