import bpy
from mathutils import Vector
dg=bpy.context.evaluated_depsgraph_get();total=0.;mom=Vector((0,0,0))
for o in bpy.context.scene.objects:
 if o.type!='MESH':continue
 ev=o.evaluated_get(dg);me=ev.to_mesh();me.calc_loop_triangles()
 vtot=0.;vmom=Vector((0,0,0))
 for tri in me.loop_triangles:
  a,b,c=[o.matrix_world@me.vertices[i].co for i in tri.vertices]
  v=a.dot(b.cross(c))/6
  vtot+=v;vmom+=v*(a+b+c)/4
 if vtot<0:vtot=-vtot;vmom=-vmom
 total+=vtot;mom+=vmom
 print(o.name,vtot,list(vmom/vtot))
 ev.to_mesh_clear()
print('GROSS',total,'COM',list(mom/total),'GODOT',list((mom.x/total,mom.z/total,-mom.y/total)))
