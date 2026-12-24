import numpy as np,json,sys,pathlib
from scipy.spatial.transform import Rotation
from scipy.spatial import cKDTree
P=pathlib.Path('narrator_daughter_rig');D=np.load(P/'source_data.npz');A=np.load(P/'fitted_weights.npz');M=np.load(P/sys.argv[1]);B=json.load(open(P/'bones.json'));names=[x['name']for x in B];I={x:i for i,x in enumerate(names)};n=len(names);v=D['V'].astype(float);ids=A['ids'];w=A['w'];p=M['parents'];IB=np.linalg.inv(M['G0']);pairs=[np.where((ids==i)&(w>1e-8))for i in range(n)]
x,y,z=v.T;arm=[]
for side in ['L','R']:
 a=[j for j,k in enumerate(names) if k.endswith('.'+side) and k.startswith(('forearm','hand','finger','thumb'))]
 share=np.sum(w*np.isin(ids,a),axis=1)
 arm.append(np.flatnonzero((share>.7)&(abs(x)>.46)))
staff_share=np.sum(w*(ids==I['staff']),axis=1);staff=np.flatnonzero((staff_share>.98)&(x>.23)&(y>.55)&(y<.9)&(z<-.03))
def matrices(Q,T):
 G=np.tile(np.eye(4),(n,1,1));G[:,:3,:3]=Rotation.from_quat(Q).as_matrix();G[:,:3,3]=T
 for i,pa in enumerate(p):
  if pa>=0:G[i]=G[pa]@G[i]
 return G@IB
def skin(G):
 out=np.zeros_like(v)
 for i,(r,c) in enumerate(pairs):out[r]+=(v[r]@G[i,:3,:3].T+G[i,:3,3])*w[r,c,None]
 return out
# Source shaft actual lower protrusion is approximately circular section radius .022-.028m.
# Compare each arm vertex in the staff's rigid source frame to actual measured lower-axis radius. 
rows=[]
for role in ['idle','walk','salute','shadow_react']:
 for k,(Q,T) in enumerate(zip(M[role+'_q'],M[role+'_tr'])):
  G=matrices(Q,T);sv=skin(G);inv=np.linalg.inv(G[I['staff']]);tree=cKDTree(sv[staff]);metrics=[]
  for i,a in enumerate(arm):
   q=sv[a]@inv[:3,:3].T+inv[:3,3]
   yy=q[:,1];cx=.43-.64*(yy-.57);cz=-.077
   rad=np.sqrt((q[:,0]-cx)**2+(q[:,2]-cz)**2);eligible=(yy>.58)&(yy<.88)
   # conservative lower-shaft radius: only actual exposed lower shaft, avoid fused hip attachments.
   penetrations=np.sum(eligible&(rad<.019))
   dist=tree.query(sv[a],k=1)[0]
   metrics.append({'side':['L','R'][i],'inside_exposed_staff':int(penetrations),'min_source_vertex_distance':float(dist.min()),'min_staff_axis_radius':float(rad[eligible].min()) if eligible.any() else None})
  rows.append({'clip':role,'time':float(M[role+'_t'][k]),'arms':metrics})
for role in ['idle','walk','salute','shadow_react']:
 for side in ['L','R']:
  q=[x for a in rows if a['clip']==role for x in a['arms']if x['side']==side]
  print(role,side,'max inside shaft',max(x['inside_exposed_staff']for x in q),'min source distance',min(x['min_source_vertex_distance']for x in q),flush=True)
json.dump(rows,open(P/('arm_clearance_'+sys.argv[1].replace('.npz','')+'.json'),'w'),indent=2)
