from pathlib import Path
import numpy as np, scipy.sparse as sp, scipy.sparse.csgraph as cg, json,sys
from PIL import Image
from collections import defaultdict
p=Path(sys.argv[1])
out=Path('inventory')/p.parent.name;out.mkdir(parents=True,exist_ok=True)
v=[];uv=[];n=[];f=[]
with p.open() as fp:
 for line in fp:
  if line.startswith('v '): v.append([float(x) for x in line.split()[1:]])
  elif line.startswith('vt '):uv.append([float(x) for x in line.split()[1:3]])
  elif line.startswith('vn '):n.append([float(x) for x in line.split()[1:]])
  elif line.startswith('f '):
   f.append([int(j)-1 for i in line.split()[1:] for j in i.split('/')])
v=np.asarray(v,np.float32);uv=np.asarray(uv,np.float32);n=np.asarray(n,np.float32);f=np.asarray(f,np.int32).reshape(-1,3,3)
i=f[:,:,0];g=sp.coo_matrix((np.ones(i.size,dtype=np.int8),(i.ravel(),i[:,[1,2,0]].ravel())),shape=(len(v),len(v))).tocsr()
count,lbl=cg.connected_components(g,directed=False)
group=lbl[i[:,0]]
cts=np.bincount(group,minlength=count)
inventory=[]
for idx in np.argsort(cts)[::-1]:
 if cts[idx]<20:break
 q=v[lbl==idx];a=q.min(0);b=q.max(0)
 inventory.append(dict(component=int(idx),verts=len(q),tris=int(cts[idx]),min=a.tolist(),max=b.tolist(),center=((a+b)*.5).tolist(),extent=(b-a).tolist()))
np.savez(out/'source.npz',v=v,uv=uv,n=n,f=f,labels=lbl,face_labels=group)
(out/'components.json').write_text(json.dumps(dict(verts=len(v),tris=len(f),components=count,inventory=inventory),indent=2))
print(p.name,len(v),len(f),count, 'major',len(inventory),flush=True)
for r in inventory[:25]: print(r['component'],r['tris'],np.round(r['center'],3),np.round(r['extent'],3),flush=True)
