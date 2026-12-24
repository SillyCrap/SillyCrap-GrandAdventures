import numpy as np
from PIL import Image
import matplotlib;matplotlib.use('Agg')
import matplotlib.pyplot as plt
D=np.load('narrator_daughter_rig/source_data.npz');P=np.load('narrator_daughter_rig/posed_face_positions.npy');F=D['F'];UV=D['UV'];T=np.asarray(Image.open('new-cast-source/narrator-daughter/native/narrator_daughter_original_albedo.png').convert('RGB'))/255.
x0,x1=-.12,.12;y0,y1=1.47,1.68;W=1000;H=875;depth=np.full((H,W),-1e10);uv_img=np.zeros((H,W,2),float);tri_img=np.full((H,W),-1,int);bary=np.zeros((H,W,3));ti=np.flatnonzero((P[F][:,:,0].min(1)<x1)&(P[F][:,:,0].max(1)>x0)&(P[F][:,:,1].min(1)<y1)&(P[F][:,:,1].max(1)>y0)&(P[F][:,:,2].max(1)>.06))
for j in ti:
 f=F[j];a=P[f].astype(float);uv=UV[f]
 px=(a[:,0]-x0)/(x1-x0)*(W-1);py=(a[:,1]-y0)/(y1-y0)*(H-1)
 xa,xb=max(0,int(np.floor(px.min()))),min(W-1,int(np.ceil(px.max())));ya,yb=max(0,int(np.floor(py.min()))),min(H-1,int(np.ceil(py.max())))
 if xa>xb or ya>yb:continue
 xx,yy=np.meshgrid(np.arange(xa,xb+1),np.arange(ya,yb+1));u=np.stack([xx-px[0],yy-py[0]],axis=-1);mat=np.array([[px[1]-px[0],px[2]-px[0]],[py[1]-py[0],py[2]-py[0]]]);det=np.linalg.det(mat)
 if abs(det)<1e-10:continue
 q=u@np.linalg.inv(mat).T;q=np.concatenate([1-q.sum(-1,keepdims=True),q],-1);z=q@a[:,2]
 sub=depth[ya:yb+1,xa:xb+1];m=(q.min(-1)>-1e-6)&(z>sub)&(z>.05)
 sub[m]=z[m];uv_img[ya:yb+1,xa:xb+1][m]=q[m]@uv;tri_img[ya:yb+1,xa:xb+1][m]=j;bary[ya:yb+1,xa:xb+1][m]=q[m]
tx=np.clip((uv_img[:,:,0]*(T.shape[1]-1)).astype(int),0,T.shape[1]-1);ty=np.clip((uv_img[:,:,1]*(T.shape[0]-1)).astype(int),0,T.shape[0]-1);img=T[ty,tx];img[tri_img<0]=0
np.savez_compressed('narrator_daughter_rig/face_surface_posed.npz',depth=depth,uv=uv_img,tri=tri_img,bary=bary,img=img,ext=[x0,x1,y0,y1])
fig,ax=plt.subplots(figsize=(12,11));ax.imshow(img,origin='lower',extent=[x0,x1,y0,y1],interpolation='nearest');ax.set_xticks(np.arange(-.12,.121,.01));ax.set_yticks(np.arange(1.47,1.681,.01));ax.grid(alpha=.35);fig.savefig('narrator_daughter_rig/face_raster_posed.png',dpi=130,bbox_inches='tight')
