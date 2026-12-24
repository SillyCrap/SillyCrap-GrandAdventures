import numpy as np, json
from pathlib import Path
p=Path('/tmp/queen-opening-acting')
data=json.loads((p/'skin.json').read_text())
rows=data['rows']
for surf in range(data['surfaces']):
 v=np.fromfile(p/f'v{surf}',dtype=np.float32).reshape(-1,3)
 i=np.fromfile(p/f'i{surf}',dtype=np.int32).reshape(-1,3)
 j=np.fromfile(p/f'j{surf}',dtype=np.int32).reshape(len(v),-1)
 w=np.fromfile(p/f'w{surf}',dtype=np.float32).reshape(len(v),-1)
 v=np.c_[v,np.ones(len(v),dtype=np.float32)]
 edges=np.unique(np.sort(np.concatenate([i[:,[0,1]],i[:,[1,2]],i[:,[0,2]]]),axis=1),axis=0)
 def skin(k):
  mat=np.array(k,dtype=np.float32).reshape(-1,3,4)
  out=np.zeros((len(v),3),dtype=np.float32)
  for influence in range(j.shape[1]):
   out += np.einsum('nij,nj->ni',mat[j[:,influence]],v)*w[:,influence,None]
  return out
 limit=0; max_ratio=0.; peak_dist=0.; details={}
 for row in rows:
  a=skin(row['base']); b=skin(row['after'])
  la=np.linalg.norm(a[edges[:,0]]-a[edges[:,1]],axis=1);lb=np.linalg.norm(b[edges[:,0]]-b[edges[:,1]],axis=1)
  ratio=np.divide(lb,la,out=np.ones_like(lb),where=la>1e-7)
  if surf==0 and row["tick"]==10:
   x=np.where((ratio>1.6)&(lb-la>.01))[0]; print(row["style"],[([int(q) for q in j[e[0]]], [int(q) for q in j[e[1]]],round(float(lb[k]-la[k]),4)) for k,e in zip(x,edges[x])][:20])
  severe=int(np.sum((ratio>1.6)&(lb-la>.01)))
  if severe: print("SEVERE",row["style"],row["tick"],[(j[e[0]].tolist(),j[e[1]].tolist(),float(lb[k]-la[k])) for k,e in zip(np.where((ratio>1.6)&(lb-la>.01))[0],edges[(ratio>1.6)&(lb-la>.01)])])
  maximum=np.max(ratio[la>.001],initial=0.)
  distance=np.max(np.linalg.norm(b-a,axis=1),initial=0.)
  d=details.setdefault(row['style'],[0,0.,0.])
  d[0]=max(d[0],severe);d[1]=max(d[1],maximum);d[2]=max(d[2],distance)
 print("SURFACE",surf, "vertices",len(v),"edges",len(edges),"peaks by style (new severe >1.6x AND >.01m, max edge ratio for >.001m, max displacement m)",details)
