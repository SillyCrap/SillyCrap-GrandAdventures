import json,math,heapq
from pathlib import Path
import numpy as np
raw=json.load(open('dragon_visual_trail_blockers.json'));records=raw['records']
rows={(round(a[0]*2),round(a[2]*2)):a for a in raw['nodes'] if not a[4]}
road_nodes=json.load(open('dragon_connected_route_nodes.json'));targets={(round(a[0]*2),round(a[2]*2)) for a in road_nodes if a[3]==0.}
target=(76.7625,-861.2375);near=[(math.hypot(a[0]-target[0],a[2]-target[1]),k,a) for k,a in rows.items()]
starts=[k for d,k,a in sorted(near) if d<.75]
print('actual visual+physical-clear route start cells',len(starts),'nodes',len(rows),'road seeds overlapping actual clear grid',len(targets.intersection(rows)))
DELTAS=[(1,0),(0,1),(-1,0),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1)]
def search(deg,maxsoft):
 q=[];prev={};dist={};states={}
 for s in starts:
  r=frozenset(rows[s][5]);key=(s,r);dist[key]=0.;prev[key]=None;heapq.heappush(q,(0.,0,key));states.setdefault(s,[]).append(key)
 serial=0
 while q:
  c,_,key=heapq.heappop(q);k,soft=key
  if c!=dist.get(key):continue
  if k in targets:
   path=[key]
   while prev[path[-1]] is not None:path.append(prev[path[-1]])
   return [rows[n[0]] for n in path[::-1]],soft,dist[key],len(dist)
  for dx,dz in DELTAS:
   v=k[0]+dx,k[1]+dz
   if v not in rows:continue
   if dx*dz and ((k[0]+dx,k[1]) not in rows or (k[0],k[1]+dz) not in rows):continue
   a,b=rows[k],rows[v];l=.5*math.hypot(dx,dz);grade=abs(a[1]-b[1])/l
   if grade>math.tan(math.radians(deg)) or min(a[3],b[3])<.15:continue
   z=soft.union(b[5])
   if dx*dz:z=z.union(rows[(k[0]+dx,k[1])][5],rows[(k[0],k[1]+dz)][5])
   if len(z)>maxsoft:continue
   nc=c+l*(1+6*max(0.,grade-.5)**2)+2*max(0.,.80-min(a[3],b[3]))+30*(len(z)-len(soft))
   nxt=(v,z)
   if nc>=dist.get(nxt,math.inf):continue
   prior=states.get(v,[])
   if any(a0[1].issubset(z) and dist.get(a0,math.inf)<=nc for a0 in prior):continue
   for a0 in prior[:]:
    if z.issubset(a0[1]) and nc<=dist.get(a0,math.inf):dist.pop(a0,None);prior.remove(a0)
   dist[nxt]=nc;prev[nxt]=key;prior.append(nxt);states[v]=prior;serial+=1;heapq.heappush(q,(nc,serial,nxt))
 return None,set(),0,len(dist)
for deg in [35,45,60]:
 for n in [0,1,2,3,4,5]:
  p,soft,c,num=search(deg,n)
  print(deg,'maxsoft',n,'reach',num,'path',len(p) if p else 0)
  if p:
   a=np.array([x[:4] for x in p]);diff=np.diff(a[:,[0,1,2]],axis=0);length=np.linalg.norm(diff,axis=1).sum();slope=np.degrees(np.arctan(np.abs(diff[:,1])/np.linalg.norm(diff[:,[0,2]],axis=1)))
   print('length',length,'max grade angle',max(slope),'min Y',a[:,1].min(),'max Y',a[:,1].max(),'min normal',a[:,3].min(),'road end',p[-1][:4],'soft records',[(i,records[i]['kind'],records[i]['transform']) for i in soft])
   Path(f'dragon_visual_side_trail_plan_{deg}.json').write_text(json.dumps({'samples':p,'soft_records':[records[i] for i in soft],'max_grade':float(max(slope)),'length_m':float(length)}))
   break
