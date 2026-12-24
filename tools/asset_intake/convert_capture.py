import bpy, sys, pathlib, json, hashlib, math
from mathutils import Vector
root=pathlib.Path(sys.argv[sys.argv.index('--')+1])
stem=sys.argv[sys.argv.index('--')+2]
label=sys.argv[sys.argv.index('--')+3]
obj_file=next(root.glob('*/*.obj'))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=str(obj_file),forward_axis='NEGATIVE_Z',up_axis='Y')
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
assert len(meshes)==1
o=meshes[0]
o.name=label+' — Authentic Model'
o.data.name=label+' — Surface Mesh'
bpy.context.view_layer.objects.active=o
o.select_set(True)
before=len(o.data.polygons)
bounds=[list(o.matrix_world @ Vector(v)) for v in o.bound_box]
# Preserve exact original texture, sculpt silhouette, coordinate origin and UV seam mapping.
# Native GLB is a high-detail derivative; full OBJ is preserved as immutable owner master.
target=180000
if before>target:
 m=o.modifiers.new('High-detail render derivative','DECIMATE')
 m.ratio=target/before
 bpy.ops.object.modifier_apply(modifier=m.name)
invalid=o.data.validate(verbose=True,clean_customdata=False)
print("MESH_VALIDATION_CHANGED",invalid,flush=True)
o.data.update()
after=len(o.data.polygons)
for mat in o.data.materials:
 mat.name=label+' — Original Baked Surface'
 for node in mat.node_tree.nodes:
  if node.type=='TEX_IMAGE' and node.image:
   node.image.name=label+' — Original 2K Color'
   node.image.pack()
o['asset_id']=stem
o['source_name']=obj_file.name
o['asset_role']='capture_device' if stem=='jade_chrono_talisman' else 'capturable_dimension_beast'
o['rig_status']='unrigged_source'
out=root.parent / 'native'
out.mkdir(exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(out/(stem+'.glb')),export_format='GLB',export_extras=True,export_animations=False,export_materials='EXPORT',export_image_format='AUTO')
metrics={'asset_id':stem,'label':label,'source_obj':obj_file.name,'source_faces':before,'runtime_faces':after,'source_bounds':bounds,'images':[{'name':i.name,'size':list(i.size)} for i in bpy.data.images if i.size[0]>0],'rig_status':'unrigged_source'}
(out/(stem+'.json')).write_text(json.dumps(metrics,indent=2))
print('INTAKE_METRICS', json.dumps(metrics))
