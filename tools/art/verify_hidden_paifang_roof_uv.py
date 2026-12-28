"""Reimport exact GLB and check every retained donor roof position/UV pair
against the independent dark master, with 0.1mm position and 0.0001 UV tolerance.
Run from original dark master, blender -b ... --python this.py -- <GLB>.
"""
import bpy,sys,collections,itertools,json
from mathutils import Vector
src=sys.argv[sys.argv.index("--")+1]
donors=[o for o in bpy.context.scene.objects if o.type=="MESH" and ("original dock" in o.name or "original cliff" in o.name)]
assert len(donors)==3
original={}
for ob in donors:
 uv=ob.data.uv_layers[0].data
 original[ob.name]=[(tuple(ob.matrix_world@ob.data.vertices[loop.vertex_index].co),tuple(uv[loop.index].uv)) for loop in ob.data.loops]
bpy.ops.import_scene.gltf(filepath=src)
imported=[ob for ob in bpy.context.selected_objects if ob.type=="MESH"]
assert len(imported)==1
ob=imported[0];assert len(ob.data.uv_layers)==2
uv=ob.data.uv_layers[1].data
grid=collections.defaultdict(list)
eps=.0001
def bucket(p):return tuple(round(v/eps) for v in p)
for loop in ob.data.loops:
 p=tuple(ob.matrix_world@ob.data.vertices[loop.vertex_index].co)
 t=tuple(uv[loop.index].uv)
 grid[bucket(p)].append((p,t))
report={}
for name,pairs in original.items():
 matched=0
 for p,t in pairs:
  xyz=bucket(p);matches=grid.get(xyz,[])
  def close(c):return max(abs(a-b) for a,b in zip(p,c[0]))<=eps and max(abs(a-b) for a,b in zip(t,c[1]))<=eps
  found=any(close(c) for c in matches)
  if not found:
   for offset in itertools.product((-1,0,1),repeat=3):
    k=tuple(a+b for a,b in zip(xyz,offset))
    if any(close(c) for c in grid.get(k,[])):
     found=True;break
  matched+=int(found)
 report[name]={"matched":matched,"total":len(pairs)}
print(json.dumps(report,indent=2))
assert all(x["matched"]==x["total"] for x in report.values())
