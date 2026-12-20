#!/usr/bin/env python3
"""Stitch same-shell Casey neck UV seam skin vectors without welding geometry."""
import json,struct,sys
from collections import defaultdict
from pathlib import Path
import numpy as np

input_path, output_path = map(Path,sys.argv[1:3])
original=input_path.read_bytes()
header_len=struct.unpack_from('<I',original,12)[0]
state=json.loads(original[20:20+header_len])
body_offset=28+header_len
body_buffer=bytearray(original[body_offset:])
bones=[state['nodes'][n]['name'] for n in state['skins'][0]['joints']]
attrs=state['meshes'][0]['primitives'][0]['attributes']
primary=state['meshes'][0]['primitives'][0]
entries=[v for m in state['meshes'] for pr in m['primitives'] for v in pr['attributes'].values()]
assert entries.count(attrs['JOINTS_0'])==entries.count(attrs['WEIGHTS_0'])==1
def accessor(index):
 a=state['accessors'][index];b=state['bufferViews'][a['bufferView']]
 dt=np.dtype({5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']])
 width={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.ndarray((a['count'],width),dtype=dt,buffer=body_buffer,offset=b.get('byteOffset',0)+a.get('byteOffset',0),
                   strides=(b.get('byteStride',width*dt.itemsize),dt.itemsize))
pos,norm,joints,weights=[accessor(attrs[x]) for x in ['POSITION','NORMAL','JOINTS_0','WEIGHTS_0']]
triangles=accessor(primary['indices']).reshape(-1,3)
unique,ids=np.unique(np.round(pos,6),axis=0,return_inverse=True)
groups=defaultdict(list)
for raw,canonical in enumerate(ids):groups[int(canonical)].append(raw)
neighbor=[set() for _ in pos]
incident=defaultdict(int)
for i,k,m in triangles:
 a,b,c=map(int,(ids[i],ids[k],ids[m]))
 neighbor[i].update((b,c));neighbor[k].update((c,a));neighbor[m].update((a,b))
 for u,v in [(a,b),(b,c),(c,a)]:incident[tuple(sorted((u,v)))]+=1

skin=np.zeros((len(pos),len(bones)),dtype=float)
np.add.at(skin,(np.arange(len(pos))[:,None],joints),weights)
neck_ids=[bones.index(x) for x in ['hips','casey_lumbar','chest','casey_withers','neck','casey_upper_neck','head','casey_mane'] if x in bones]
allowed=skin[:,neck_ids].sum(1)>.95
changed=[]
stitch_sets=[]
def fenced(point):
 x,y,z=point
 return abs(x)<.14 and .49<y<.835 and .034<z<.410
for key, members0 in groups.items():
 if len(members0)<2 or not fenced(unique[key]):
  continue
 members=[m for m in members0 if allowed[m]]
 if len(members)<2:continue
 connected={m:set() for m in members}
 for i,a in enumerate(members):
  for b in members[i+1:]:
   if norm[a]@norm[b]<.78:continue
   # Both representations must share a paired manifold edge. This leaves
   # coincident but independent cutouts, straps and hair cards alone.
   if not any(incident[tuple(sorted((key,v)))]==2 for v in neighbor[a]&neighbor[b]):
    continue
   connected[a].add(b);connected[b].add(a)
 unseen=set(members)
 while unseen:
  links={unseen.pop()}
  stack=list(links)
  while stack:
   for more in connected[stack.pop()]&unseen:
    unseen.remove(more);links.add(more);stack.append(more)
  if len(links)<2:continue
  subset=np.array(sorted(links))
  spread=np.max(np.abs(skin[subset,None,:]-skin[None,subset,:]).sum(2))
  if spread<.02:continue
  blend=skin[subset].mean(0)
  # Keep skull-side authority as the neck reaches the head, and do not
  # spread a swinging mane bone beyond the existing hairline/body roots.
  if unique[key][2]>.33 and unique[key][1]>.77:
   head=skin[subset,bones.index('head')]
   blend=(skin[subset]*(1.0+.55*head[:,None])).sum(0)/(1.0+.55*head).sum()
  joint_ids=np.argsort(-blend,kind='stable')[:4]
  m=blend[joint_ids];m/=m.sum()
  joints[subset]=joint_ids;weights[subset]=m
  changed.extend(subset.tolist())
  stitch_sets.append(subset.tolist())
output_path.write_bytes(original[:body_offset]+body_buffer)
print("CASEY_NECK_SEAM",len(stitch_sets),"seam groups",len(set(changed)),"skin corners",len(original),"bytes")
