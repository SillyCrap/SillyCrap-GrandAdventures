import json,math,heapq
from pathlib import Path
import numpy as np
raw=json.load(open('dragon_minimal_trail_raster.json'));rows={(round(a[0]*2),round(a[2]*2)):a for a in raw}
road_nodes=json.load(open('dragon_connected_route_nodes.json'));targets={(round(a[0]*2),round(a[2]*2)) for a in road_nodes}
target=(76.7625,-861.2375)
near=[(math.hypot(a[0]-target[0],a[2]-target[1]),k,a) for k,a in rows.items() if a[4]]
for i in sorted(near)[:8]:print('start candidate',i)
starts=[k for d,k,a in sorted(near) if d<.75]
DELTAS=[(1,0),(0,1),(-1,0),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1)]
def search(deg):
 q=[];prev={};dist={}
 for s in starts:dist[s]=0.;prev[s]=None;heapq.heappush(q,(0.,s))
 while q:
  c,k=heapq.heappop(q)
  if c!=dist[k]:continue
  if k in targets:
   path=[k]
   while prev[path[-1]] is not None:path.append(prev[path[-1]])
   return [rows[n] for n in path[::-1]],dist[k],len(dist)
  for dx,dz in DELTAS:
   v=k[0]+dx,k[1]+dz
   if v not in rows or not rows[v][4]:continue
   if dx*dz and (not rows.get((k[0]+dx,k[1]),[0,0,0,0,False])[4] or not rows.get((k[0],k[1]+dz),[0,0,0,0,False])[4]):continue
   a,b=rows[k],rows[v];l=.5*math.hypot(dx,dz);grade=abs(a[1]-b[1])/l
   if grade>math.tan(math.radians(deg)) or min(a[3],b[3])<.15:continue
   nc=c+l*(1+5*max(0.,grade-.5)**2)+2*max(0.,.80-min(a[3],b[3]))
   if nc>=dist.get(v,math.inf):continue
   dist[v]=nc;prev[v]=k;heapq.heappush(q,(nc,v))
 return None,0,len(dist)
for deg in [35,42,50,58,65,85]:
 p,c,num=search(deg)
 print(deg,'deg', 'reach',num,'path',len(p) if p else 0)
 if p:
  a=np.array(p,float);diff=np.diff(a[:,[0,1,2]],axis=0);length=np.linalg.norm(diff,axis=1).sum();horizontal=np.linalg.norm(diff[:,[0,2]],axis=1).sum();slope=np.degrees(np.arctan(np.abs(diff[:,1])/np.linalg.norm(diff[:,[0,2]],axis=1)));print('length',length,'horizontal',horizontal,'max grade angle',max(slope),'min y',a[:,1].min(),'max y',a[:,1].max(),'min normal',a[:,3].min(),'end',p[-1]);Path(f'dragon_side_trail_plan_{deg}.json').write_text(json.dumps(p))
