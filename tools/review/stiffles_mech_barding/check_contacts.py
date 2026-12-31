import json,sys
from pathlib import Path
from mathutils.bvhtree import BVHTree
folder=Path(sys.argv[sys.argv.index('--')+1])
rest=json.load(open(folder/'rest.json'))
def tree(m):
 return BVHTree.FromPolygons(m['verts'],m['faces'],all_triangles=True,epsilon=0) if m['faces'] else None
def overlap(a,b): return a.overlap(b) if a and b else []
def padded_zone(i,v):
 x,y,z=v
 if abs(x)<.14 or y>-.09:return False
 centre=-.25 if i==0 else (-.651 if x<0 else -.54)
 return abs(z-centre)<.065
n=0;fits=0
for p in sorted(folder.glob('*.json')):
 pose=p.stem;data=json.load(open(p))
 armor=[tree(m) for m in data['armor']]
 other=[tree(m) for m in data['other']]
 skin=[tree(m) for m in data['skin']]
 shell=len(overlap(armor[0],armor[1]))
 gear=[[len(overlap(a,b)) for b in other] for a in armor]
 body=[[overlap(a,b) for b in skin] for a in armor]
 counts=[[len(c) for c in row] for row in body]
 outside=[]
 for i in range(2):
  faces=data['armor'][i]['faces'];v=rest['armor'][i]['verts']
  # Body contact is permitted only in the support zone, all other contacts forbidden.
  outside.append(sum(1 for tri,_ in body[i][0] if not all(padded_zone(i,v[vi]) for vi in faces[tri])))
 ok=not shell and not any(v for l in gear for v in l) and not any(v for l in counts for v in l[1:]) and not any(outside)
 n+=1;fits+=ok
 print('PASS' if ok else 'FAIL',pose,'armor',shell,'gear',gear,'body_pad_contact',counts,'outside_pad_zone',outside,flush=True)
print('SKIN NAMES',[m['name'] for m in data['skin']])
print('CONTACT SUMMARY',fits,'/',n)
if fits!=n or n!=23:raise RuntimeError('Expected 23 clear shell/gear/bell poses; only padded-zone body contact permitted')
