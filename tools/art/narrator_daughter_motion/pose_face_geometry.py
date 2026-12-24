import numpy as np,json
from scipy.spatial.transform import Rotation
P='narrator_daughter_rig/';D=np.load(P+'source_data.npz');A=np.load(P+'fitted_weights.npz');M=np.load(P+'motion_frames_acting.npz');B=json.load(open(P+'bones.json'));names=[b['name']for b in B];n=len(B);p=M['parents'];IB=np.linalg.inv(M['G0'])
q=M['idle_q'][0];T=M['idle_tr'][0];G=np.tile(np.eye(4),(n,1,1));G[:,:3,:3]=Rotation.from_quat(q).as_matrix();G[:,:3,3]=T
for i,pa in enumerate(p):
 if pa>=0:G[i]=G[pa]@G[i]
G=G@IB
def skin(v,j,w):
 return np.sum((np.einsum('vkij,vj->vki',G[j,:3,:3],v)+G[j,:3,3])*w[:,:,None],axis=1)
def headspace(sv):
 H=np.linalg.inv(G[names.index('head')]);return sv@H[:3,:3].T+H[:3,3]
v=D['V'].astype(float);sv=headspace(skin(v,A['ids'],A['w']));np.save(P+'posed_face_positions.npy',sv[D['raw']])
L=np.load(P+'eyelids.npz');lv=L['pos']+L['closed_pos'];q=headspace(skin(lv,L['joints'],L['weights']));np.save(P+'posed_lid_closed.npy',q)
