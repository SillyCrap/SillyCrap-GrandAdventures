import numpy as np,json,sys
from pathlib import Path
p=Path(sys.argv[1]); j=json.loads((p/'native.json').read_text())
v=np.fromfile(p/'verts.bin',dtype=np.float32).reshape(-1,3)
e=np.fromfile(p/'indices.bin',dtype=np.int32).reshape(-1,3);e=np.unique(np.sort(np.concatenate([e[:,[0,1]],e[:,[0,2]],e[:,[1,2]]]),axis=1),axis=0)
b=np.fromfile(p/'joints.bin',dtype=np.int32).reshape(len(v),-1);w=np.fromfile(p/'weights.bin',dtype=np.float32).reshape(len(v),-1)
base=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);mask=base>.0015
h=np.c_[v,np.ones(len(v),dtype=np.float32)]
by={}; last={}; failures=[]
for row in j['rows']:
 mat=np.array(row['matrices'],np.float32).reshape(-1,3,4)
 a=np.zeros_like(v)
 for k in range(b.shape[1]):a+=np.einsum('nij,nj->ni',mat[b[:,k]],h)*w[:,k,None]
 dist=np.linalg.norm(a[e[:,0]]-a[e[:,1]],axis=1)
 ratio=dist[mask]/base[mask];severe=int(((dist>base*1.6)&(dist-base>.01)).sum());delta=float((dist-base).max())
 d=by.setdefault(row['clip'],[0,0.,0.,0.,1e9]); d[4]=min(d[4],float(a[:,1].min()))
 if severe: failures.append((row['clip'],row['t'],severe))
 if row['clip']=='Defeat_Preview' and row['t']>=1.5:last.setdefault(row['clip'],[]).append((row['t'],float(a[:,1].min())))
 d[0]=max(d[0],severe);d[1]=max(d[1],float(np.quantile(ratio,.99)));d[2]=max(d[2],delta);d[3]=max(d[3],float(ratio.max()))
print("native poses",len(j['rows']),"edges",len(e),"vertices",len(v),"[max severe, p99 stretch, max expansion meters, peak ratio, min Y]")
for k,v in by.items():print(k,v)

print("defeat floor/hold",last)
print("severe frames",failures)
assert not failures, "Severe native skin edges exceed the 1.6x and 1cm threshold"
assert all(row[4] >= -.002 for row in by.values()), "Source mesh floor penetration exceeds 2 mm"
