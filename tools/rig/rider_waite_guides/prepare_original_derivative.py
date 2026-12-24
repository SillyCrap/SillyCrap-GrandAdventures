import bpy, sys, os, math, json
from mathutils import Vector
from pathlib import Path
src=Path(sys.argv[sys.argv.index("--")+1]); label=sys.argv[sys.argv.index("--")+2]; root=src.parent.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=str(src),forward_axis='NEGATIVE_Z',up_axis='Y')
o=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.context.view_layer.objects.active=o
o.name=label; o.data.name=label+"_Mesh"
print('SOURCE',len(o.data.vertices),len(o.data.polygons), 'bounds', list(o.dimensions),flush=True)
orig_count=len(o.data.polygons)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if orig_count>180000:
 m=o.modifiers.new("NativeHighDetailDerivative","DECIMATE"); m.ratio=180000/orig_count
 bpy.ops.object.modifier_apply(modifier=m.name)
print('DERIVATIVE',len(o.data.vertices),len(o.data.polygons),flush=True)
coords=[v.co for v in o.data.vertices]; lo=Vector(tuple(min(v[i] for v in coords) for i in range(3))); hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)))
center=(hi+lo)/2; shift=Vector((-center.x,-center.y,-lo.z))
for v in o.data.vertices: v.co=(v.co+shift)/(hi.z-lo.z)
for poly in o.data.polygons: poly.use_smooth=True
o['asset_id']=label
o['asset_role']='dimension_guide'
o['rig_status']='unrigged_owner_source_first_pass'
o['source_obj']=src.name
o.data.update()
for mat in o.data.materials:
 mat.name=label+"_OriginalMaterial"; mat.use_nodes=True
 for node in mat.node_tree.nodes:
  if node.type=='TEX_IMAGE' and node.image:
   node.image.name=label+"_OriginalAlbedo"; node.image.pack()
o.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(root/(label+"_editable.blend")),compress=True)
bpy.ops.export_scene.gltf(filepath=str(root/(label+".glb")), export_format='GLB',use_selection=True, export_image_format='AUTO',export_materials='EXPORT',export_extras=True)
# previews use the full-resolution original albedo and derivative geometry
scene=bpy.context.scene
scene.render.engine='BLENDER_WORKBENCH'
scene.display.shading.light='STUDIO'; scene.display.shading.color_type='TEXTURE'; scene.display.shading.show_shadows=True; scene.display.shading.show_cavity=True
scene.render.resolution_x=720; scene.render.resolution_y=720;scene.render.resolution_percentage=100
scene.world=bpy.data.worlds.new('World');scene.world.color=(.25,.25,.25)
scene.view_settings.view_transform='Standard'
maxdim=max(o.dimensions); target=Vector((0,0,o.dimensions.z*.52))
for i,direction in enumerate([(1,-1.6,2.0),(-1,1.1,1.3),(1,1,.5)]):
 bpy.ops.object.light_add(type='AREA',location=Vector(direction)*maxdim*1.8)
 light=bpy.context.object; light.data.energy=650*maxdim**2; light.data.shape='DISK'; light.data.size=maxdim*2
 light.rotation_euler=(target-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add()
camera=bpy.context.object;camera.data.type='ORTHO';camera.data.ortho_scale=maxdim*1.25;scene.camera=camera
for name,direction in [('front',(0,-1,.15)),('side',(1,0,.15)),('back',(0,1,.15)),('threequarter',(0.7,-1,.2))]:
 camera.location=target+Vector(direction)*maxdim*2.5
 camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath=str(root/(label+'_'+name+'.png'))
 bpy.ops.render.render(write_still=True)
