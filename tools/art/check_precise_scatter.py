import bpy,sys,json,glob,pathlib
from mathutils import Vector
from mathutils.bvhtree import BVHTree
src,pattern=sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=src)
o=next(o for o in bpy.context.scene.objects if o.type=='MESH');o.data.calc_loop_triangles()
v=[o.matrix_world@x.co for x in o.data.vertices];tris=[tuple(t.vertices) for t in o.data.loop_triangles]
for path in glob.glob(pattern):
 data=json.load(open(path));sc=data['scale']
 # Blender x,y,z vs native Godot x,z,-y.
 vs=[Vector((p.x,p.z,-p.y))*sc for p in v]
 gate=BVHTree.FromPolygons(vs,tris,all_triangles=True)
 print("Exact candidate",data['center'])
 for obstacle in data['obstacles']:
  vv=[Vector(v) for v in obstacle['triangles']];tt=[(i,i+1,i+2) for i in range(0,len(vv),3)]
  b=BVHTree.FromPolygons(vv,tt,all_triangles=True)
  overlap=gate.overlap(b)
  print("Exact retained triangles ",obstacle['kind']," pairs ",len(overlap))
