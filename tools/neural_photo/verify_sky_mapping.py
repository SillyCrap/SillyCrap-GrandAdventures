"""Compare derived panorama orientation to heldout offline sky rays.
No photographic surface data used. Sky is conventional background only."""
import numpy as np,sys
from pathlib import Path
w=Path(sys.argv[1]);f=Path(sys.argv[2]);pano=np.fromfile(f,np.float32).reshape(512,1024,3)
data=[]
for key in [4,14,19,29,39,49,59,74]:
 d=np.load(w/'data_photo_v2'/f'frame_{key:03d}.npz');H,W=d['rgb'].shape[:2]
 pos=d['camera'];aim=np.array([0,.15,.72]);forward=aim-pos;forward/=np.linalg.norm(forward);right=np.cross(forward,[0,0,1]);right/=np.linalg.norm(right);up=np.cross(right,forward)
 y,x=np.nonzero((d['id'][...,0]<.5))
 # Skip skyline fringe and exceptionally high sun pixels; compare average robust.
 rg=d['rgb'][y,x,:3]
 keep=(np.max(rg,1)<10)&(np.min(rg,1)>=0)
 y,x,rg=y[keep][::20],x[keep][::20],rg[keep][::20]
 rays=forward[None]+right[None]*((2*(x+.5)/W-1)*36/(2*42))[:,None]+up[None]*((1-2*(y+.5)/H)*36/(2*42)*H/W)[:,None]
 rays/=np.linalg.norm(rays,axis=-1,keepdims=True);data.append((rays,rg))
ray,tar=map(np.concatenate,zip(*data));z=ray[:,2];az=np.arctan2(ray[:,1],ray[:,0])/(2*np.pi)
best=[]
for sign in [-1,1]:
 for offset in [0,.25,.5,.75]:
  for flip in [False,True]:
   u=(sign*az+offset)%1;v=np.arccos(np.clip(z,-1,1))/np.pi
   if flip:v=1-v
   pred=pano[np.minimum((v*512).astype(int),511),np.minimum((u*1024).astype(int),1023)]*.62
   diff=np.mean(np.abs(np.log1p(np.maximum(pred,0))-np.log1p(np.maximum(tar,0))))
   best.append((diff,sign,offset,flip))
print('Best convention', sorted(best)[:4],'sample sky rays',len(tar))
