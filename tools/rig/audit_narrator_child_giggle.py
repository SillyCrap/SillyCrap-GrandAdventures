#!/usr/bin/env python3
import json,sys
from pathlib import Path
import numpy as np
p=Path(sys.argv[1]); j=json.loads((p/'native.json').read_text())
v=np.fromfile(p/'verts.bin',dtype='<f4').reshape(-1,3).astype(np.float64)
tri=np.fromfile(p/'indices.bin',dtype='<i4').reshape(-1,3)
idx=np.fromfile(p/'joints.bin',dtype='<i4').reshape(len(v),-1)
w=np.fromfile(p/'weights.bin',dtype='<f4').reshape(len(v),-1).astype(np.float64)
edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[0,2]]]),axis=1),axis=0)
L=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
edges=edges[L>0.003];L=L[L>0.003]
pairs=[np.where((idx==i)&(w>1e-8))for i in range(j['bones'])]
def skin(m):
 m=np.asarray(m).reshape(-1,3,4)
 out=np.zeros_like(v)
 for i,(r,c) in enumerate(pairs):
  out[r]+=(v[r]@m[i,:,:3].T+m[i,:,3])*w[r,c,None]
 return out
def metrics(a):
 d=np.linalg.norm(a[edges[:,0]]-a[edges[:,1]],axis=1)
 return d/L,d
base_count=0;new_count=0;added=0;maxbase=0;maxgiggle=0;maxdiff=0;foot=0
for frame in j['rows']:
 a=skin(frame['base']);b=skin(frame['giggle']);ra,da=metrics(a);rb,db=metrics(b)
 pa=(ra>1.6)&((da-L)>.01);pb=(rb>1.6)&((db-L)>.01)
 base_count+=pa.sum();new_count+=pb.sum();added+=np.sum(pb&~pa)
 maxbase=max(maxbase,ra.max());maxgiggle=max(maxgiggle,rb.max())
 maxdiff=max(maxdiff,np.linalg.norm(a-b,axis=1).max())
 foot=max(foot,np.linalg.norm(a[v[:,1]<.08]-b[v[:,1]<.08],axis=1).max(initial=0))
print('source vertices',len(v),'triangles',len(tri),'tested edges',len(edges),'native frames',len(j['rows']))
print('actual physical >1.6x + >1cm edge incidences base',base_count,'giggle',new_count,'new',added)
print('peak stretch base',maxbase,'giggle',maxgiggle,'max actual vertex motion metres',maxdiff,'near-floor drift metres',foot)
if added or foot>0.0001 or maxdiff<.015:raise SystemExit(1)
