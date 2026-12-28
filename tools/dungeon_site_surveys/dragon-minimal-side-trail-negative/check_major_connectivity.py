"""Run with the earlier scaled survey's dragon_connected_route_nodes.json
and this stage's dragon_visual_trail_blockers.json in same working directory."""
import json,collections
raw=json.load(open('dragon_visual_trail_blockers.json'))
nodes={(round(a[0]*2),round(a[2]*2)):a for a in raw['nodes'] if not a[4]}
seeds={(round(a[0]*2),round(a[2]*2)) for a in json.load(open('dragon_connected_route_nodes.json')) if a[3]==0.}
k=(154,-1722);q=collections.deque([k]);seen={k}
while q:
 t=q.popleft()
 for dx,dz in [(1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1)]:
  v=(t[0]+dx,t[1]+dz)
  if v in nodes and v not in seen and (not dx*dz or ((t[0]+dx,t[1]) in nodes and (t[0],t[1]+dz) in nodes)):
   seen.add(v);q.append(v)
print('Major visual preserved reachable ignore all soft/grade',len(seen),'seeds reached',len(seen&seeds),'seed clear',len(seeds&set(nodes)))
