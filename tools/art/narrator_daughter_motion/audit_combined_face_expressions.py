import numpy as np,json
from scipy.spatial.transform import Rotation
P='narrator_daughter_rig/';D=np.load(P+'source_data.npz');A=np.load(P+'fitted_weights.npz');M=np.load(P+'motion_frames_acting.npz');F=np.load(P+'face_expression.npz');v=D['V'].astype(float);edges=D['edges'];delta=np.stack([F['smile'],F['alert'],F['quip']]);mask=np.any(np.linalg.norm(delta,axis=2)>0,axis=0);e=edges[mask[edges].any(1)];ix,rem=np.unique(e,return_inverse=True);rem=rem.reshape(-1,2);verts=v[ix];j=A['ids'][ix];w=A['w'][ix];de=delta[:,ix];L=np.maximum(np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1),1e-8);p=M['parents'];N=len(p);IB=np.linalg.inv(M['G0'])
keys={'idle':([0,.5,1.1,1.5,2.3,3.2],[[0,0],[0,0],[.35,0],[.35,0],[0,0],[0,0]]),'walk':([0,1.1],[[0,0],[0,0]]),'salute':([0,.35,.74,1.24,1.88,2.1],[[0,0],[0,0],[.8,0],[1,0],[0,0],[0,0]]),'shadow_react':([0,.12,.42,.92,1.35],[[0,0],[0,.3],[0,1],[0,1],[0,.7]])}
rows=[]
for role,(mt,mv) in keys.items():
 q=M[role+'_q'];t=M[role+'_tr'];times=M[role+'_t'];mv=np.array(mv)
 for k in range(len(q)):
  G=np.tile(np.eye(4),(N,1,1));G[:,:3,:3]=Rotation.from_quat(q[k]).as_matrix();G[:,:3,3]=t[k]
  for i,pa in enumerate(p):
   if pa>=0:G[i]=G[pa]@G[i]
  G=G@IB
  def skin(x):return np.sum((np.einsum('vkij,vj->vki',G[j,:3,:3],x)+G[j,:3,3])*w[:,:,None],axis=1)
  old=skin(verts);oldr=np.linalg.norm(old[rem[:,0]]-old[rem[:,1]],axis=1)/L
  vals=[np.interp(times[k],mt,mv[:,i])for i in range(2)]
  for mode,qv in [('smile_full',0.),('alert_full',0.)]:
   dv=verts+(1. if mode=='smile_full' else vals[0])*de[0]+(1. if mode=='alert_full' else vals[1])*de[1]+qv*de[2]
   # Isolated quip intended independent; worst combination check includes authored face values.
   sv=skin(dv);r=np.linalg.norm(sv[rem[:,0]]-sv[rem[:,1]],axis=1)/L
   rows.append(dict(role=role,t=float(times[k]),mode=mode,peak=float(r.max()),severe=int(np.sum(r>1.6)),new_severe=int(np.sum((r>1.6)&(oldr<=1.6))),physical=int(np.sum((r>1.6)&((r-1)*L>.01)))))
for mode in ['smile_full','alert_full']:
 q=[a for a in rows if a['mode']==mode];print(mode,len(q),'actual source pose samples',max(a['peak']for a in q),'severe',sum(a['severe']for a in q),'new',sum(a['new_severe']for a in q),'physical',sum(a['physical']for a in q),flush=True)
json.dump(rows,open(P+'face_combined_expression_pose_audit.json','w'),indent=2)
