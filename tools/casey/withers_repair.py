#!/usr/bin/env python3
"""Target only Casey's welded body-neck corners and the connected scalp cap."""
from pathlib import Path
from collections import defaultdict
from itertools import combinations
import sys,numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from withers_probe import mesh

def smooth(a,b,v):
 t=np.clip((v-a)/(b-a),0,1)
 return t*t*(3-2*t)
def flat_rows(j,w,N):
 A=np.zeros((len(j),N),float)
 np.add.at(A,(np.arange(len(j))[:,None],j),w)
 return A
def pack(J,W,index,v):
 order=np.argsort(-v,kind="stable")[:4]; a=v[order]
 J[index]=order
 W[index]=a/a.sum()
def arrays(state,rd,i):
 p=state["meshes"][0]["primitives"][i];a=p["attributes"]
 return [rd(a[k]) for k in ("POSITION","NORMAL","JOINTS_0","WEIGHTS_0")]+[rd(p["indices"]).reshape(-1,3)]
def main(source,output,tension=0.0):
 g,bones,header,buf,rd=mesh(source)
 P,N,J,W,F=arrays(g,rd,0); flat=flat_rows(J,W,len(bones)); original=flat.copy()
 supported=[bones.index(b) for b in ["chest","casey_withers","neck","casey_upper_neck","head","casey_mane"]]
 vp,inv=np.unique(np.round(P,6),axis=0,return_inverse=True)
 groups=defaultdict(list)
 for i,k in enumerate(inv):groups[int(k)].append(i)
 A=[set() for _ in P];edge=defaultdict(int);outgoing=[set() for _ in P];incoming=[set() for _ in P]
 for f in F:
  for k in range(3):
   i,j,q=f[k],f[(k+1)%3],f[(k+2)%3]
   A[i].update([j,q]);outgoing[i].add(int(inv[j]));incoming[i].add(int(inv[q]))
   edge[tuple(sorted((int(inv[i]),int(inv[j]))))]+=1

 changed=[];pairs=[]
 for loc,group in groups.items():
  x,y,z=vp[loc]
  # Preserve front of face, ears/crown, scarf and saddle. Only the axial shell.
  if len(group)<2 or not (abs(x)<.127 and .505<y<.845 and .038<z<.389):continue
  candidates=[i for i in group if flat[i,supported].sum()>.80]
  if len(candidates)<2:continue
  graph={i:set() for i in candidates}
  for i,j in combinations(candidates,2):
   if N[i]@N[j]<.90:continue
   across=(outgoing[i]&incoming[j])|(outgoing[j]&incoming[i])
   valid=any(edge[tuple(sorted([loc,q]))]==2 for q in across)
   if not valid:
    # Some duplicated adjacent face corners create incidence 3/4. Accept
    # such a bridge only when there's one matching opposite half-edge
    # across this position group, not two stacked surfaces.
    for neighbor in across:
     if edge[tuple(sorted((loc,neighbor)))]>4:continue
     if neighbor in outgoing[i] and neighbor in incoming[j]:
      if sum(neighbor in outgoing[k] for k in group)==1 and sum(neighbor in incoming[k] for k in group)==1:valid=True
     if neighbor in incoming[i] and neighbor in outgoing[j]:
      if sum(neighbor in outgoing[k] for k in group)==1 and sum(neighbor in incoming[k] for k in group)==1:valid=True
   if valid:graph[i].add(j);graph[j].add(i)
  live=set(candidates)
  while live:
   i=live.pop();sub=[i]
   for j in sub:
    ready=graph[j]&live
    live-=ready;sub+=sorted(ready)
   if len(sub)<2:continue
   old=flat[sub]
   spread=np.max(np.abs(old[:,None,:]-old[None,:,:]).sum(2))
   if spread<.014:continue
   # Preserve the common deformed center; fanning influences of a
   # stand-alone mane strip out along adjoining body faces is avoided.
   v=old.mean(0)
   for k in sub:pack(J,W,k,v)
   pairs.append(sub);changed+=sub
 # Diffuse a little into the one-edge cushion, but only by 3D edge and
 # similar normals. To prevent any new UV seam from opening, handle an
 # entire position cluster at once and don't touch separate copies.
 if tension>0:
  knitted=set(changed);close=set()
  for i in knitted:close.update(q for q in A[i] if inv[q]!=inv[i])
  seed=flat_rows(J,W,len(bones))
  for i in close-knitted:
   x,y,z=P[i]
   if len(groups[int(inv[i])])!=1 or not (.515<y<.828 and .042<z<.375 and abs(x)<.12):continue
   if seed[i,supported].sum()<.88:continue
   active=[q for q in A[i] if N[i]@N[q]>.86 and seed[q,supported].sum()>.85]
   if not active:continue
   d=np.linalg.norm(P[active]-P[i],axis=1);kernel=np.exp(-d/.027);v=(seed[active]*kernel[:,None]).sum(0)/kernel.sum()
   pack(J,W,i,seed[i]*(1-tension)+v*tension)
 # The rigid-ish crown overlay is NOT the fluttering groom. Identify the
 # actual isolated largest scalp component by indexed triangle connectivity.
 P,N,J,W,F=arrays(g,rd,2);flat=flat_rows(J,W,len(bones)); head=bones.index("head")
 edge=np.vstack((F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]))
 _,component=connected_components(coo_matrix((np.ones(len(edge)),(edge[:,0],edge[:,1])),shape=(len(P),len(P))).tocsr(),directed=False)
 big=int(np.argmax(np.bincount(component))); donors=[bones.index(b) for b in ["neck","casey_upper_neck","casey_withers","chest"]]
 cap=0
 patch=np.flatnonzero(component==big)
 profiles=flat[patch]
 protected=[k for k in range(len(bones)) if k not in donors+[head]]
 axial=donors+[head]
 # Smooth the axial weight field as a whole (not a new cut mask through
 # existing triangles). Retain each vertex's original fringe influences.
 points=P[patch].astype(float)
 spread=np.array([.045,.037,.055])
 dist=(points[:,None,:]-points[None,:,:])/spread
 k=np.exp(-.5*np.sum(dist**2,axis=2))
 k/=k.sum(1)[:,None]
 field=k@profiles[:,axial]
 for ix,i in enumerate(patch):
  before=flat[i]
  v=before.copy()
  axial_sum=float(before[axial].sum())
  if axial_sum<.70:continue
  smooth_axial=field[ix]/max(field[ix].sum(),1e-7)*axial_sum
  v[axial]=.16*before[axial]+.84*smooth_axial
  # Original fringe joints keep exactly their intended residual share.
  if np.sum(np.abs(v-before))>.0001:
   pack(J,W,i,v);cap+=1
 Path(output).write_bytes(header+buf)
 print("WITHERS", len(pairs),"body groups",len(set(changed)),"body seam corners",cap,"scalp-cap vertices; independent strands not modified")
if __name__=='__main__':main(sys.argv[1],sys.argv[2],float(sys.argv[3]) if len(sys.argv)>3 else 0)
