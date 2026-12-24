import numpy as np
from PIL import Image
P='narrator_daughter_rig/';F=np.load(P+'face_surface_posed.npz');A=np.load(P+'eyelids.npz');src=F['img'];sd=F['depth'];ext=F['ext'];H,W=sd.shape;V=np.load(P+'posed_lid_closed.npy');faces=A['tri'];UV=A['uv'];atlas=np.asarray(Image.open(P+'source_eyelid_atlas.png'))/255.;depth=np.full((H,W),-1e10);alpha=np.zeros((H,W))
for face in faces:
 a=V[face].astype(float);uv=UV[face];px=(a[:,0]-ext[0])/(ext[1]-ext[0])*(W-1);py=(a[:,1]-ext[2])/(ext[3]-ext[2])*(H-1)
 xa,xb=max(0,int(np.floor(px.min()))),min(W-1,int(np.ceil(px.max())));ya,yb=max(0,int(np.floor(py.min()))),min(H-1,int(np.ceil(py.max())))
 if xa>xb or ya>yb:continue
 xx,yy=np.meshgrid(np.arange(xa,xb+1),np.arange(ya,yb+1));u=np.stack([xx-px[0],yy-py[0]],-1);m=np.array([[px[1]-px[0],px[2]-px[0]],[py[1]-py[0],py[2]-py[0]]])
 if abs(np.linalg.det(m))<1e-10:continue
 q=u@np.linalg.inv(m).T;q=np.concatenate([1-q.sum(-1,keepdims=True),q],-1);zz=q@a[:,2];uvp=q@uv;tx=np.clip((uvp[:,:,0]*(atlas.shape[1]-1)).astype(int),0,atlas.shape[1]-1);ty=np.clip((uvp[:,:,1]*(atlas.shape[0]-1)).astype(int),0,atlas.shape[0]-1);aa=atlas[ty,tx,3];sub=depth[ya:yb+1,xa:xb+1];w=(q.min(-1)>-1e-6)&(zz>sub)&(aa>.001);sub[w]=zz[w];alpha[ya:yb+1,xa:xb+1][w]=aa[w]
x,y=np.meshgrid(np.linspace(ext[0],ext[1],W),np.linspace(ext[2],ext[3],H));eye=(abs(x)>.025)&(abs(x)<.085)&(y>1.626)&(y<1.646)
dark=(src.mean(2)<.30)&eye
bad=dark&((alpha<.85)|(depth<sd+.0001))
print('old lash dark source pixels',dark.sum(),'uncovered',bad.sum(),'depth fail',np.sum(dark&(depth<sd+.0001)),'alpha fail',np.sum(dark&(alpha<.85)))
for s in [1,-1]:
 idx=np.where(bad&(s*x>0));print(s,'range',([float(x[idx].min()),float(x[idx].max()),float(y[idx].min()),float(y[idx].max())]if idx[0].size else []))
img=np.array(src);img[bad]=[1,0,0];Image.fromarray(np.uint8(img[::-1]*255+.5)).save(P+'lid_coverage_posed.png')
