import numpy as np,json,pathlib
from scipy.spatial.transform import Rotation
D=np.load('general_rig_structural/claws_first_candidate/general_anatomy_data_final.npz');v=D['v'];ids=D['ids'];w=D['w'];names=list(D['names']);parents=D['parents'];B=D['rest'];edges=D['edges'];L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1);idx={n:i for i,n in enumerate(names)}
def align(a,b):
 a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);cross=np.cross(a,b);angle=np.arctan2(np.linalg.norm(cross),a@b)
 if np.linalg.norm(cross)<1.e-8:return np.eye(3)
 return Rotation.from_rotvec(cross/np.linalg.norm(cross)*angle).as_matrix()
BI=np.linalg.inv(B)
def build(deg,blend):
 N=B.copy()
 for side,s in [('L',1.),('R',-1.)]:
  u,f,h=[idx[n+'.'+side] for n in ['upper_arm','forearm','hand']];armvec=np.array([s*np.cos(np.deg2rad(deg)),-np.sin(np.deg2rad(deg)),0.])
  # Actual upper arm and forearm lengths are preserved. Anatomically aligned extension, slight elbow flex (10 deg more forward).
  x=B[f,:3,3]-B[u,:3,3];y=B[h,:3,3]-B[f,:3,3]
  x1=armvec*np.linalg.norm(x); y1=(armvec*np.cos(np.deg2rad(10))+np.array([0,0,np.sin(np.deg2rad(10))]))*np.linalg.norm(y)
  x1=align(x,x1)
  # blend actual source pose toward neutral using rotation interpolation.
  ux=Rotation.from_matrix(x1).as_rotvec();U=Rotation.from_rotvec(ux*blend).as_matrix();N[u,:3,:3]=U@B[u,:3,:3];N[f,:3,3]=N[u,:3,3]+U@x
  y1=align(y,y1);fy=Rotation.from_matrix(y1).as_rotvec();V=Rotation.from_rotvec(fy*blend).as_matrix();N[f,:3,:3]=V@B[f,:3,:3];N[h,:3,3]=N[f,:3,3]+V@y
  # Keep heavy pole vertically supported by actual grip; wrist rotates to natural open palm L and original gripping R.
  H=V if side=='L' else Rotation.from_rotvec(fy*blend*.18).as_matrix();N[h,:3,:3]=H@B[h,:3,:3]
  for k,pa in enumerate(parents):
   if k not in [u,f,h] and pa>=0:
    chain=pa
    while chain>=0 and chain not in [u,f,h]:chain=parents[chain]
    if chain>=0:N[k]=N[pa]@BI[pa]@B[k]
  # Actual shoulder armor pivot partially follows shoulder abduction; cape still unchanged.
  pa=idx['pauldron.'+side]
  N[pa,:3,:3]=Rotation.from_rotvec(ux*blend*.38).as_matrix()@B[pa,:3,:3]
 # Solve weighted inverse bind geometry so authored source fighting pose reconstitutes original p exactly.
 X=B@np.linalg.inv(N)
 M=np.sum(X[ids]*w[:,:,None,None],axis=1);A=M[:,:3,:3];t=M[:,:3,3]
 P=np.linalg.solve(A,(v-t)[...,None])[...,0]
 # Matrix is invertible; exact rebind parities.
 recon=np.einsum('vij,vj->vi',A,P)+t
 ratio=np.linalg.norm(P[edges[:,0]]-P[edges[:,1]],axis=1)/L
 det=np.linalg.det(A)
 ret={'angle':deg,'blend':blend,'reconstruction_error':float(np.max(np.abs(recon-v))),'neutral_peak':float(ratio.max()),'severe':int(np.sum(ratio>1.6)),'over_1cm':int(np.sum((ratio>1.6)&((ratio-1)*L>.01))),'compression':int(np.sum(ratio<.50)),'min_determinant':float(det.min()),'max_displacement':float(np.linalg.norm(P-v,axis=1).max())}
 return N,P,ret,ratio
for d in [10,20,30,40]:
 for blend in [1.,.8,.6]:
  N,P,m,r=build(d,blend);print(m,flush=True)
  if d==20 and blend==1:
   np.savez_compressed('general_tpose_rebind/neutral_trial.npz',N=N,P=P,ratio=r)
   h=np.flatnonzero(r>1.6);print('hot points',len(h),'top',[(names[ids[edges[i,0],w[edges[i,0]].argmax()]],names[ids[edges[i,1],w[edges[i,1]].argmax()]],v[edges[i]].mean(0).round(3).tolist(),round(float(r[i]),2)) for i in h[np.argsort(r[h])[-20:]]],flush=True)
