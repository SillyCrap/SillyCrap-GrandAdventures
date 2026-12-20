"""Stamp independent leg weights onto the exact original Alf GLB; no vertex or animation edits."""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
import struct
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components, dijkstra

p = argparse.ArgumentParser()
p.add_argument("source", type=Path)
p.add_argument("target",type=Path)
args=p.parse_args()
src=args.source.read_bytes()
assert hashlib.sha1(b"blob %d\0"%len(src)+src).hexdigest()=="e99783f1d59639f33528dda185c24012f99b7fbb"
count=struct.unpack_from("<I",src,12)[0]
doc=json.loads(src[20:20+count]); raw=bytearray(src[28+count:])
prim=doc["meshes"][0]["primitives"][0]
def view(i):
 a=doc["accessors"][i]; q=doc["bufferViews"][a["bufferView"]]
 n={"SCALAR":1,"VEC3":3,"VEC4":4}[a["type"]]
 dt=np.dtype({5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"}[a["componentType"]])
 return np.ndarray((a["count"],n),dt,buffer=raw,offset=q.get("byteOffset",0)+a.get("byteOffset",0),strides=(q.get("byteStride",n*dt.itemsize),dt.itemsize))
pos=view(prim["attributes"]["POSITION"])
bones=view(prim["attributes"]["JOINTS_0"])
weights=view(prim["attributes"]["WEIGHTS_0"])
idx=view(prim["indices"]).reshape(-1,3)
names=[doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]]
p,welded=np.unique(np.round(pos,5),axis=0,return_inverse=True)
t=welded[idx]
edges=np.unique(np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),axis=1),axis=0)
def graph(edges, d):
 return coo_matrix((d,(edges[:,0],edges[:,1])),shape=(len(p),len(p))).tocsr()
low=p[:,1]<.263
under=edges[np.all(low[edges],axis=1)];_,group=connected_components(graph(under,np.ones(len(under))),directed=False)
groups=sorted([(i,int(sum(group==i)),np.mean(p[group==i],axis=0)) for i in np.unique(group[low]) if sum(group==i)>35 and p[group==i,2].mean()<-.08],key=lambda x:x[2][0])
assert len(groups)==2
e=graph(edges,np.linalg.norm(p[edges[:,0]]-p[edges[:,1]],axis=1))
seeds=[np.flatnonzero((group==i)&(p[:,1]<.235)) for i,n,c in groups]
distance=[dijkstra(e,indices=q,directed=False,min_only=True) for q in seeds]
def soft(a,b,x):
 t=np.clip((x-a)/(b-a),0.0,1.0)
 return t*t*(3.0-2.0*t)
stats=[]
for side,(i,n,c) in zip(("L","R"),groups):
 bottom=(group[welded]==i)&(pos[:,1]<.10)
 b=names.index("backlower."+side)
 stats.append([side,int(sum(bottom)),float(np.sum(weights[bottom]*(bones[bottom]==b),axis=1).mean()),bottom,b])
updates={}
for i,q in enumerate(welded):
 y=pos[i,1]; z=pos[i,2]
 if y>.423 or z>-.050 or not np.isfinite(distance[0][q]+distance[1][q]):continue
 side=soft(-.075,.075,distance[0][q]-distance[1][q])
 nearest=min(distance[0][q],distance[1][q])
 alpha=(1.0-soft(.267,.423,y))*(1.0-soft(.110,.230,nearest))
 # Low masks are exactly the two connected hind legs. No forelegs, tail
 # fringe, or loose scan islands get edited via a crude x-axis split.
 if group[q]==groups[0][0]:
  side=0.0
 elif group[q]==groups[1][0]:
  side=1.0
 elif y<.224: continue
 if alpha<.008:continue
 blend=np.bincount(bones[i],weights=weights[i],minlength=len(names))*(1-alpha)
 lower=1.0-soft(.152,.250,y)
 for sh,w in (("L",1-side),("R",side)):
  blend[names.index("backlower."+sh)] += alpha*lower*w
  blend[names.index("backupper."+sh)] += alpha*(1.0-lower)*w
 top=np.argsort(-blend,kind="stable")[:4]
 bones[i]=top; weights[i]=blend[top]/blend[top].sum()
 updates[i]=1
assert np.allclose(weights.sum(1),1,atol=1e-6)
for side,n,before,bottom,b in stats:
 after=np.sum(weights[bottom]*(bones[bottom]==b),axis=1)
 assert min(after)>.999
 print(side,n,before,float(after.mean()))
ds=json.dumps(doc,separators=(",",":")).encode();ds+=b" "*((-len(ds))%4)
out=struct.pack("<I4s",len(ds),b"JSON")+ds+struct.pack("<I4s",len(raw),b"BIN\0")+raw
args.target.write_bytes(struct.pack("<4sII",b"glTF",2,len(out)+12)+out)
print("Repainted hind-region vertices:",len(updates),"Same geometry and exact animation data")
