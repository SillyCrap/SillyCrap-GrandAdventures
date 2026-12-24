import bpy, sys
from mathutils import Vector
from pathlib import Path
key=sys.argv[sys.argv.index('--')+1]; token= 'Pom_Eye' if key=='PomEye' else 'General_Pom_Kai'
root=Path.cwd(); src=root/(key+'_cluster.obj')
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=str(src),forward_axis='NEGATIVE_Z',up_axis='Y')
obj=bpy.context.selected_objects[0]; bpy.context.view_layer.objects.active=obj
print('SOURCE',key,len(obj.data.vertices),len(obj.data.polygons),obj.dimensions,flush=True)
mod=obj.modifiers.new('High Detail Runtime LOD','DECIMATE'); mod.ratio=180000/len(obj.data.polygons)
bpy.ops.object.modifier_apply(modifier=mod.name)
for p in obj.data.polygons: p.use_smooth=True
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
bb=[obj.matrix_world @ Vector(p) for p in obj.bound_box]
mn=Vector(tuple(min(p[i] for p in bb) for i in range(3))); mx=Vector(tuple(max(p[i] for p in bb) for i in range(3)))
print('RUNTIME',len(obj.data.vertices),len(obj.data.polygons),'bounds',mn,mx,flush=True)
obj.location-=Vector(((mn.x+mx.x)/2,(mn.y+mx.y)/2,mn.z)); bpy.context.view_layer.update()
obj.name=key+'_BodyMesh';obj.data.name=key+'_Surface'
for m in obj.data.materials:
 m.name=key+'_OriginalSurface';
 for n in m.node_tree.nodes:
  if n.type=='TEX_IMAGE' and n.image:n.image.name=key+'_OwnerBaseColor'
 print('MAT',m.name, [(n.image.name,n.image.size[:]) for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image],flush=True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(root/(key+'_runtime.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/(key+'_runtime.glb')),export_format='GLB',use_selection=True,export_apply=False,export_yup=True)
scene=bpy.context.scene
scene.render.engine='BLENDER_WORKBENCH'; scene.display.shading.light='STUDIO'; scene.display.shading.color_type='TEXTURE'; scene.display.shading.show_shadows=True; scene.display.shading.show_cavity=True
scene.render.resolution_x=700;scene.render.resolution_y=700;scene.render.resolution_percentage=100
bpy.ops.object.camera_add(); cam=bpy.context.object; scene.camera=cam;cam.data.type='ORTHO'
height=mx.z-mn.z; dia=max(mx.x-mn.x,mx.y-mn.y,height); cam.data.ortho_scale=dia*1.23
target=Vector((0,0,height/2))
for name,dir in [('front',(0,-1,.1)),('back',(0,1,.1)),('side',(1,0,.1)),('persp',(1,-1,.35))]:
 cam.location=target+Vector(dir).normalized()*dia*3; cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();scene.render.filepath=str(root/(key+'_'+name+'.png'));bpy.ops.render.render(write_still=True)
