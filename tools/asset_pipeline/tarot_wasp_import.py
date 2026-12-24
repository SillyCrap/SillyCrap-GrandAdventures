import bpy,sys,glob,os,math
from mathutils import Vector
name=sys.argv[-1]
src=name+"_cluster.obj"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=os.path.abspath(src),forward_axis="NEGATIVE_Z",up_axis="Y")
o=bpy.context.selected_objects[0]; bpy.context.view_layer.objects.active=o
print("SOURCE",o.name,len(o.data.vertices),len(o.data.polygons),o.dimensions[:],o.rotation_euler[:],flush=True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
mod=o.modifiers.new('High-detail UV-preserving native LOD0','DECIMATE'); mod.ratio=240000/len(o.data.polygons)
bpy.ops.object.modifier_apply(modifier=mod.name)
print("REDUCED",len(o.data.vertices),len(o.data.polygons),o.dimensions[:],flush=True)
for p in o.data.polygons:p.use_smooth=True
# normalize origin at feet / body center with height 1
coords=[v.co for v in o.data.vertices]
lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)))
center=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
for v in o.data.vertices:v.co=v.co-center
o.name=name+'_BodyMesh'; o.data.name=name+'_Surface'
for mat in o.data.materials:
 if mat and mat.use_nodes:
  bsdf=next((n for n in mat.node_tree.nodes if n.type=="BSDF_PRINCIPLED"),None)
  if bsdf:bsdf.inputs["Roughness"].default_value=.65
for img in bpy.data.images:
 if img.source=='FILE':img.pack()
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(name+'_lod0.blend'))
bpy.ops.export_scene.gltf(filepath=os.path.abspath(name+'_lod0.glb'),export_format='GLB',export_yup=True)
scene=bpy.context.scene; scene.render.engine='BLENDER_WORKBENCH';scene.render.resolution_x=900;scene.render.resolution_y=900;scene.render.resolution_percentage=100
scene.display.shading.light='STUDIO'; scene.display.shading.color_type='TEXTURE'; scene.display.shading.show_cavity=True
def aim(obj,v):obj.rotation_euler=(Vector(v)-obj.location).to_track_quat('-Z','Y').to_euler()
for loc,power,size in [((2,-3,4),500,3),((-2,2,2),350,2)]:
 bpy.ops.object.light_add(type='AREA',location=loc); b=bpy.context.object;b.data.energy=power;b.data.shape='DISK';b.data.size=size;aim(b,(0,0,.5))
bpy.ops.object.camera_add(location=(1.4,-2.4,1.1)); cam=bpy.context.object;cam.data.type='ORTHO';cam.data.ortho_scale=max(hi-lo)*1.15;scene.camera=cam;aim(cam,(0,0,(hi.z-lo.z)/2))
for i,loc in enumerate([(0,-4,1.0),(4,0,1.0),(0,4,1.0),(2,-4,1.5)]):
 cam.location=loc;aim(cam,(0,0,(hi.z-lo.z)/2));scene.render.filepath=os.path.abspath(name+'_view'+str(i)+'.png');bpy.ops.render.render(write_still=True)
