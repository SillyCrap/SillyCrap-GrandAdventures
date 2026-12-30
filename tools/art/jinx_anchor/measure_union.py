import bpy
from mathutils import Vector
bpy.ops.object.select_all(action='DESELECT')
parts=[o for o in bpy.context.scene.objects if o.type=='MESH']
for o in parts:
 bpy.context.view_layer.objects.active=o;o.select_set(True)
 for mod in list(o.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
 o.select_set(False)
for o in parts:o.select_set(True)
bpy.context.view_layer.objects.active=parts[0]
bpy.ops.object.join()
o=bpy.context.object
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
o.data.remesh_voxel_size=.0035
bpy.ops.object.voxel_remesh()
me=o.data;me.calc_loop_triangles();vtot=0.;vmom=Vector((0,0,0))
for tri in me.loop_triangles:
 a,b,c=[me.vertices[i].co for i in tri.vertices]
 v=a.dot(b.cross(c))/6;vtot+=v;vmom+=v*(a+b+c)/4
if vtot<0:vtot=-vtot;vmom=-vmom
print('UNION',vtot,'COM',list(vmom/vtot),'GODOT',list((vmom.x/vtot,vmom.z/vtot,-vmom.y/vtot)),'kg at 7200',vtot*7200)
