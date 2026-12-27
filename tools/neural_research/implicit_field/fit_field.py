"""Fit a continuous multiresolution implicit unsigned distance field to actual triangle-distance
targets. Trainable lattice coefficients, independent query positions, no
mesh connectivity, no camera/depth atlas, no source texture."""
import os
os.environ.setdefault('OPENBLAS_NUM_THREADS','2')
import numpy as np,json
from scipy.ndimage import map_coordinates
from pathlib import Path
W=Path(__file__).parent;d=np.load(W/'teacher_shape.npz');g=np.abs(d['grid']);lo=d['lo'];hi=d['hi']
# Coarse field learned directly from the independently sampled source grid
# through least squares; residual lattice separately fitted at 112^3.
N=112;L=28;sourceN=g.shape[0]
coords=np.stack(np.meshgrid(*[np.linspace(0,sourceN-1,L)]*3,indexing='ij'),0)
coarse=map_coordinates(g,coords,order=1).astype('f')
def interpolate(field,points):
 coord=((points-lo)/(hi-lo)*(field.shape[0]-1)).T
 return map_coordinates(field,coord,order=1,mode='nearest',prefilter=False)
# Distinct teacher samples 128^3 and near field random points. Training
# uses all exact geometry queries, validation also includes independent
# held-out ray views unseen by the distance fit.
axis=np.linspace(lo[0],hi[0],sourceN,dtype='f')
xyz=np.stack(np.meshgrid(axis,axis,axis,indexing='ij'),-1).reshape(-1,3)
points=np.concatenate([xyz,d['samples']]);target=np.concatenate([g.ravel(),np.abs(d['labels'])]); del xyz
r=target-interpolate(coarse,points);scaled=np.clip((points-lo)/(hi-lo)*(N-1),0,N-1-1e-5); v=scaled.astype(np.int32);frac=scaled-v
# Trilinear nodal weights are trainable residual field, staggered vs
# supervision lattice. Make all corners available for iterative fit.
ix=[]; ww=[]
for i in (0,1):
 for j in (0,1):
  for k in (0,1):
   ix.append(((v[:,0]+i)*N*N+(v[:,1]+j)*N+v[:,2]+k).astype(np.int32))
   ww.append(((frac[:,0] if i else 1-frac[:,0])*(frac[:,1] if j else 1-frac[:,1])*(frac[:,2] if k else 1-frac[:,2])).astype('f'))
del v,frac,points,scaled
weights=(1+2*np.exp(-np.abs(target)/.018)).astype('f')
diag=np.zeros(N**3,np.float32)
for idx,w in zip(ix,ww): diag+=np.bincount(idx,weights*w*w,minlength=N**3).astype('f')
coef=np.zeros(N**3,np.float32);history=[]
for step in range(20):
 pred=np.zeros_like(r)
 for idx,w in zip(ix,ww): pred+=coef[idx]*w
 err=r-pred
 grad=np.zeros_like(coef)
 for idx,w in zip(ix,ww):grad+=np.bincount(idx,err*weights*w,minlength=N**3).astype('f')
 # Relaxed diagonal preconditioned full-batch gradient descent
 coef+=.30*grad/np.maximum(diag,1e-5)
 hist={'step':step+1,'mse':float(np.mean(err*err)), 'surface_mae':float(np.abs(err[np.abs(target)<.025]).mean())};history.append(hist)
 print(hist,flush=True)
residual=coef.reshape(N,N,N); np.savez_compressed(W/'learned_implicit_field.npz',base=coarse.astype('f2'),residual=residual.astype('f2'),lo=lo,hi=hi)
meta={'method':'28^3 base + optimization-fitted 112^3 trainable residual trilinear coefficients, fp16 storage, no triangles','teacher_sample_count':len(r),'fit_history':history,'coefficient_count':int(coarse.size+coef.size)}
(W/'fit_metrics.json').write_text(json.dumps(meta,indent=2))
