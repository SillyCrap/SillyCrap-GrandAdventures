"""Identify visible original upper incisor triangles in native source front
view using exact original source projection/depth. This is a pin mask, no
texture repaint or geometry replacement."""
import sys,numpy as np
from PIL import Image
sys.argv=['audit.py','jaw_trial.glb'];import audit as a
p,n,f,w,_,_=a.get_surface(0,0);jw=w[:,a.ns.index("casey_playable_jaw")]
W,H=760,680;c=np.array([0,.68,2.2]);t=np.array([-.035,.62,.51]);view=(t-c)/np.linalg.norm(t-c);right=np.cross(view,[0,1,0]);right/=np.linalg.norm(right);up=np.cross(right,view);xy=np.c_[(p-t)@right*1700+380,340-(p-t)@up*1700];z=(p-c)@view
depth=np.full((H,W),np.inf);face=np.full((H,W),-1,dtype=int)
for i,tr in enumerate(f):
 q=xy[tr];lo=np.maximum(np.floor(q.min(0)).astype(int),[0,0]);hi=np.minimum(np.ceil(q.max(0)).astype(int),[W-1,H-1])
 if np.any(lo>hi) or lo[0]>465 or hi[0]<260 or lo[1]>440 or hi[1]<290:continue
 X,Y=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5);ax,ay=q[0];bx,by=q[1];cx,cy=q[2];den=(by-cy)*(ax-cx)+(cx-bx)*(ay-cy)
 if abs(den)<1e-8:continue
 U=((by-cy)*(X-cx)+(cx-bx)*(Y-cy))/den;V=((cy-ay)*(X-cx)+(ax-cx)*(Y-cy))/den;K=1-U-V;Z=U*z[tr[0]]+V*z[tr[1]]+K*z[tr[2]]
 block=depth[lo[1]:hi[1]+1,lo[0]:hi[0]+1];idx=face[lo[1]:hi[1]+1,lo[0]:hi[0]+1];mask=(U>=-.001)&(V>=-.001)&(K>=-.001)&(Z<block);block[mask]=Z[mask];idx[mask]=i
im=np.asarray(Image.open('native/frames/jaw_front_0.png')).astype(int)[:,:,:3];R,G,B=im.transpose(2,0,1);Y,X=np.mgrid[:H,:W]
# Source render shows a broad upper incisor strip between the upper nose and
# narrow dark gum line; sample that actual visible ivory region only.
mask=(X>277)&(X<443)&(Y>342)&(Y<369)&(R>135)&(G>120)&(B>105)&(R-G<50)&(G-B<44)&(face>=0)
ids,counts=np.unique(face[mask],return_counts=True);order=np.argsort(counts)[::-1];ids=ids[order];counts=counts[order]
for i,cnt in zip(ids,counts):
 print('tri',i,'pix',cnt,'range',p[f[i]].min(0).round(4),p[f[i]].max(0).round(4),'jaw',jw[f[i]].round(3).tolist(),'ids',f[i].tolist())
# Pin all triangle support for the selected actual upper row, plus their
# coincident corners; lower mouth remains independent.
sel=ids[counts>=1];verts=np.unique(f[sel]);idx=np.unique(np.round(p,5),axis=0,return_inverse=True)[1];pin=np.isin(idx,idx[verts]);np.savez_compressed('upper_teeth_fit.npz',pin=pin,tri=sel)
out=im.copy();out[mask]=[0,255,0];Image.fromarray(out.astype(np.uint8)).save('native/frames/jaw_upper_tooth_selection.png')
print('actual visible upper tooth selected',len(sel),len(verts),pin.sum(), 'weighted',sum(jw[pin]>.001))
