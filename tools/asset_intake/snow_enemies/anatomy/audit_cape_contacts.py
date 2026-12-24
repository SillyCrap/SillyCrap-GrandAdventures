import numpy as np,json
from scipy.spatial.transform import Rotation
from scipy.spatial import cKDTree
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');A=np.load('general_tpose_rebind/heavy_local_polished.npz');O=np.load('general_tpose_rebind/arm_local_polished.npz');v=D['v'];n=list(D['names']);parents=D['parents'];idx={x:i for i,x in enumerate(n)};B=D['rest'];BI=np.linalg.inv(B);N=len(n)
F=json.load(open('general_tpose_rebind/heavy_native/heavy_bake_cloth_supported.json'));order=[F['names'].index(k) for k in n];frames=F['frames'];q=np.array([x['q'] for x in frames])[:,order];tr=np.array([x['tr'] for x in frames])[:,order];oq=np.array([x['old_q'] for x in frames])[:,order];ot=np.array([x['old_tr'] for x in frames])[:,order]
ids=O['ids'];w=O['w'];cape=[i for i,k in enumerate(n) if k.startswith('cape_')];exclude=[i for i,k in enumerate(n) if k.startswith(('tail','staff','upper_arm','forearm','hand','finger_','claw_','grip_','plume','ear_'))]
def ws(group):return np.sum(np.where(np.isin(ids,group),w,0),axis=1)
cw=ws(cape);ex=ws(exclude);body=(cw<.025)&(ex<.03)&(v[:,1]>.16)&(v[:,1]<1.24)&(abs(v[:,0])<.5)
mask=(cw>.70)&(v[:,2]<-.13)&(v[:,1]<1.1);xx=np.flatnonzero(mask);_,first=np.unique(np.round(v[xx]/.018).astype(int),axis=0,return_index=True);samples=xx[first]
# Restrict to actual cloth well outside original contact, not fused collar boundary. Native Queen source solver uses all source samples; this independent test measures actual geometry.
def matrices(q,t):
 m=np.tile(np.eye(4),(N,1,1));m[:,:3,:3]=Rotation.from_quat(q).as_matrix();m[:,:3,3]=t
 for i,p in enumerate(parents):
  if p>=0:m[i]=m[p]@m[i]
 return m
def skin(m,i,w,sel):
 m=m@BI;j=i[sel];p=v[sel];ww=w[sel];return np.sum((np.einsum('vkij,vj->vki',m[j,:3,:3],p)+m[j,:3,3])*ww[:,:,None],axis=1)
bd=np.flatnonzero(body);_,fi=np.unique(np.round(v[bd]/.009).astype(int),axis=0,return_index=True);bd=bd[fi]
def pen(M,ids,w):
 bodyp=skin(M,ids,w,bd);cp=skin(M,ids,w,samples);C=M[idx['chest']];bodyp=(bodyp-C[:3,3])@C[:3,:3];cp=(cp-C[:3,3])@C[:3,:3]
 kd=cKDTree(bodyp[:,:2]);near=kd.query_ball_point(cp[:,:2],.027);z=np.array([np.quantile(bodyp[j,2],.12) if len(j)>3 else np.inf for j in near]);return cp[:,2]-z
m=[]
for f in range(0,len(frames),3):
 old=pen(matrices(oq[f],ot[f]),O['ids'],O['w']);new=pen(matrices(q[f],tr[f]),A['ids'],A['w']);valid=np.isfinite(old)&np.isfinite(new);newly=valid&(old<-.008)&(new>.015);more=valid&(new>old+.025)&(new>.015)
 row={'f':f,'old_pen':int(np.sum(old>.015)),'new_pen':int(np.sum(new>.015)),'new_crossings':int(np.sum(newly)),'new_worse':int(np.sum(more)),'max_new_delta':float(np.max((new[more]-old[more]),initial=0))};print(row,flush=True);m.append(row)
json.dump(m,open('general_tpose_rebind/heavy_cape_contact_metrics.json','w'),indent=2)
