#!/usr/bin/env python3
"""Fit shared neck seam weights to local edge lengths in native recorded poses."""
import contextlib, io, runpy, sys, json
from scipy.optimize import minimize
import numpy as np
from pathlib import Path
root=Path(__file__).parent
source, sewn, posed, output = sys.argv[1:5]
sys.argv=['repair_neck_seam_weights.py',source,sewn]
with contextlib.redirect_stdout(io.StringIO()):
 s=runpy.run_path(str(root/'repair_neck_seam_weights.py'))
pos=s['pos']; j=s['joints']; w=s['weights']; triangles=s['triangles']; ids=s['ids']; groups=s['stitch_sets']
snap=json.loads(Path(posed).read_text())
mats=np.array([[f['mat'][bone] for bone in s['bones']] for f in snap]); rot=mats[:,:,:9].reshape(len(snap),-1,3,3).transpose(0,1,3,2); trans=mats[:,:,9:]
_,n=w.shape
def skin_vertex(points,joints,weights):
 return ((np.einsum('fvjab,vb->fvja',rot[:,joints],points)+trans[:,joints])*weights[None,:,:,None]).sum(2)
skin=skin_vertex(pos,j,w)
old=np.copy(w)
nview=[set() for _ in pos]
for a,b,c in triangles:
 nview[a].update((b,c)); nview[b].update((c,a)); nview[c].update((a,b))
admissible=0
for _ in range(3):
 for group in groups:
  idx=int(group[0]); support=j[idx,old[idx]>.000001].astype(int)
  if len(support)<2: continue
  sides=sorted(set().union(*(nview[g] for g in group))-set(group))
  ds=np.linalg.norm(pos[sides]-pos[idx],axis=1)
  use=ds>.0025
  if not use.any(): continue
  lengths=ds[use]; around=skin[:,np.asarray(sides)[use]]
  a=(np.einsum('fjab,b->fja',rot[:,support],pos[idx])+trans[:,support])
  prior=old[idx,:len(support)].astype(float)
  before=w[idx,:len(support)].astype(float)
  def loss(q):
   center=np.einsum('fja,j->fa',a,q)
   ratio=np.linalg.norm(around-center[:,None,:],axis=2)/lengths[None,:]
   # Leave ordinary local bending alone; concentrate corrections on
   # conspicuous stretch/compression and keep the solution near the stitch.
   excessive=np.maximum(ratio-1.35,0.0)
   crushed=np.minimum(ratio-.64,0.0)
   return np.mean(excessive**2+crushed**2)+.18*np.sum((prior-q)**2)
  ans=minimize(loss,before,method='SLSQP',bounds=[(0,1)]*len(support),
               constraints={'type':'eq','fun':lambda q:q.sum()-1.0},options={'maxiter':40,'ftol':1e-10})
  if not ans.success or loss(ans.x)>loss(before)+1e-8:continue
  q=np.clip(ans.x,0,1);q/=q.sum()
  if np.linalg.norm(q-before)<1e-5:continue
  if np.linalg.norm(q-prior)>.33:
   q=prior+.33*(q-prior)/np.linalg.norm(q-prior)
  w[group,:len(support)]=q
  skin[:,group]=skin_vertex(pos[group],j[group],w[group])
  admissible+=1
Path(output).write_bytes(s['original'][:s['body_offset']]+s['body_buffer'])
print("CASEY_NECK_RELAX",admissible,"fit steps",len(groups),"preserved seam groups")
