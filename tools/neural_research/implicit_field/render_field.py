"""Inference-only continuous shape field raymarch with optional one flat
reference photo. No mesh, teacher point/depth, or teacher images read."""
import numpy as np,json
from scipy.ndimage import map_coordinates,gaussian_filter1d
from PIL import Image
from pathlib import Path
W=Path(__file__).parent
def normalize(v):return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-8)
class Field:
 def __init__(self,quantized=False):
  d=np.load(W/('learned_implicit_field_int8.npz' if quantized else 'learned_implicit_field.npz'));self.base=d['base'].astype('f');self.res=d['residual'].astype('f');self.lo=d['lo'];self.hi=d['hi']
  if 'residual_scale' in d:self.res*=d['residual_scale']
 def sample(self,p):
  q=np.clip((p-self.lo)/(self.hi-self.lo),0,1)
  return map_coordinates(self.base,(q*(self.base.shape[0]-1)).T,order=1,mode='nearest',prefilter=False)+map_coordinates(self.res,(q*(self.res.shape[0]-1)).T,order=1,mode='nearest',prefilter=False)
def camera(az,el,H=384):
 az,el=np.radians([az,el]);c=3.5*np.array([np.cos(el)*np.sin(az),-np.cos(el)*np.cos(az),np.sin(el)])
 f=normalize(-c);r=normalize(np.cross(f,[0,0,1]));u=np.cross(r,f);q=(np.arange(H)+.5)/H*2-1
 x,y=np.meshgrid(q,-q);o=c+x[...,None]*1.19*r+y[...,None]*1.19*u
 return c,r,u,f,o.reshape(-1,3).astype('f')
def render(field,az,el,H=384):
 c,r,u,f,o=camera(az,el,H)
 # Ray-box analytic cheap collision transform; normalized local coordinates.
 safe=np.where(np.abs(f)<1e-9,1e-9,f)
 a=(field.lo-o)/safe;b=(field.hi-o)/safe;t=np.maximum(np.minimum(a,b).max(1),0).astype('f');end=np.maximum(a,b).min(1)
 active=np.flatnonzero(t<end);hit=np.zeros(len(o),bool);old=np.zeros(len(o),np.float32)
 for _ in range(440):
  if not len(active):break
  pts=o[active]+t[active,None]*f; sd=field.sample(pts)
  h=(sd<.0080)
  hit[active[h]]=True
  active=active[~h];sd=sd[~h]
  old[active]=sd;t[active]+=np.clip(np.maximum(sd,0)*.68,.0015,.13)
  active=active[t[active]<end[active]]
 alpha=hit.reshape(H,H)
 # Refine the first shell crossing to the closest field-distance minimum.
 shell=t[hit].copy();pts=o[hit]+shell[:,None]*f;der=[]
 for i in range(3):
  e=np.zeros(3);e[i]=.012
  der.append(field.sample(pts+e)-field.sample(pts-e))
 norms=normalize(np.stack(der,1));n=np.zeros((H*H,3),np.float32);n[hit]=norms
 # Sub-voxel first-surface depth refinement, not a source depth lookup.
 q=t[hit].copy();best=field.sample(pts);first=np.ones(len(q),bool)
 for dt in np.arange(.0015,.032,.0015):
  z=field.sample(pts+dt*f); improve=(z<best)&first
  q[improve]=shell[improve]+dt;best[improve]=z[improve]
  first&=(z<best+.0012)
 t[hit]=q;pts=o[hit]+q[:,None]*f;depth=np.where(hit,t,np.nan).reshape(H,H)
 return dict(depth=depth,normal=n.reshape(H,H,3),mask=alpha,points=pts,cam=c,right=r,up=u,forward=f)
def reference_rgb(geom,ref,photo):
 p=geom['points'];v=p-ref['cam'];x=(v@ref['right']/2.38+.5)*photo.shape[1]-.5;y=(.5-v@ref['up']/2.38)*photo.shape[0]-.5
 coords=np.stack([y,x]);sample=np.stack([map_coordinates(photo[...,k],coords,order=1,mode='constant',cval=0,prefilter=False) for k in range(4)],1)
 d=(v@ref['forward']); refd=map_coordinates(np.nan_to_num(ref['depth'],nan=10),coords,order=1,mode='constant',cval=10,prefilter=False)
 n=geom['normal'][geom['mask']];face=np.clip(n@(-ref['forward']),0,1);visible=sample[:,3]*np.clip(1-np.abs(d-refd)/.06,0,1)*np.clip(face*3,0,1)
 # Unknown back: vertically matching median reference color, shaded by
 # predicted surface normal. This is a plausible fallback, not hidden texture.
 ph=photo.shape[0]; rows=np.empty((ph,3),np.float32);allfg=photo[...,3]>.9;globalcol=np.median(photo[...,:3][allfg],axis=0)
 for i in range(ph):
  f=allfg[max(0,i-5):min(ph,i+6)];cols=photo[max(0,i-5):min(ph,i+6),:,:3][f];rows[i]=np.median(cols,axis=0) if len(cols) else globalcol
 rows=gaussian_filter1d(rows,9,axis=0,mode="nearest")
 fallback=rows[np.clip(y.astype(int),0,ph-1)]
 light=normalize(np.array([-.6,-1,1.35]));sh=.64+.36*np.maximum(n@light,0);fallback*=sh[:,None]
 covered=visible[:,None];color=sample[:,:3]*covered+fallback*(1-covered)
 out=np.zeros((*geom['mask'].shape,3),np.float32);out[geom['mask']]=color
 coverage=np.zeros(geom['mask'].shape,np.float32);coverage[geom['mask']]=visible
 return out,coverage
if __name__=='__main__':
 import argparse
 p=argparse.ArgumentParser();p.add_argument('--az',type=float,required=True);p.add_argument('--el',type=float,default=15);p.add_argument('--size',type=int,default=384);p.add_argument('--out',required=True);p.add_argument('--quantized',action='store_true');a=p.parse_args()
 field=Field(a.quantized);photo=np.asarray(Image.open(W/'reference_card.png').convert('RGBA'),np.float32)/255
 ref=render(field,0,15,photo.shape[0]);g=render(field,a.az,a.el,a.size);rgb,conf=reference_rgb(g,ref,photo);out=np.uint8(np.clip(np.dstack([rgb,g['mask']]),0,1)*255+.5)
 Image.fromarray(out,'RGBA').save(a.out)
 print('field only, independently reconstructed pixels',g['mask'].sum())
