import json,heapq,pathlib,collections,sys
d=pathlib.Path(__file__).parent
p=json.loads((d/'fortress_west_soft_graph.json').read_text());nodes={tuple(x['key']):x for x in p['graph']};target=tuple(p['target'])
records={int(k):v for k,v in p['records'].items()};allowed={r for r,v in records.items() if v[0] in ('snow bank','drift')}
for budget in range(0,4):
 q=[];best={};parents={};by_node=collections.defaultdict(dict)
 for key,n in nodes.items():
  if not n['seed']:continue
  hs=frozenset(n['hits'])
  if hs or len(hs)>budget:continue # no changes on ordinary public road
  state=(key,hs);best[state]=0;by_node[key][hs]=0;parents[state]=None;heapq.heappush(q,(len(hs),0,key,tuple(sorted(hs))))
 result=None
 while q:
  _,distance,key,items=heapq.heappop(q);hs=frozenset(items);state=(key,hs)
  if distance!=best.get(state):continue
  if key==target:result=state;break
  for nb,dist,hit in nodes[key]['edges']:
   nh=hs|set(hit)
   if len(nh)>budget or not nh<=allowed:continue
   nk=tuple(nb);nd=distance+dist
   # Subset at same node with no more distance dominates superset.
   if any(h<=nh and v<=nd for h,v in by_node[nk].items()):continue
   st=(nk,nh);old=best.get(st,float('inf'))
   if nd>=old:continue
   best[st]=nd;by_node[nk][nh]=nd;parents[st]=state
   heapq.heappush(q,(len(nh),nd,nk,tuple(sorted(nh))))
 print('Snow-only budget',budget,'states',len(best),'target reachable',result is not None)
 if result:
  path=[];st=result;distance=best[result];hs=result[1]
  while st is not None:
   path.append(nodes[st[0]]['world']);st=parents[st]
  path.reverse();out={'target':target,'distance_m':distance,'snow_records':{str(i):records[i] for i in sorted(hs)},'route':path}
  print(json.dumps(out,indent=2))
  (d/'fortress_west_minimal_snow_candidate.json').write_text(json.dumps(out,indent=2))
  break
else:(d/'fortress_west_minimal_snow_candidate.json').write_text('{}')
