"""Native high-detail derivative of exact owner-supplied Crystal Ram Explorer T-pose."""
import bpy,sys,pathlib,json,hashlib
from mathutils import Vector
root=pathlib.Path(sys.argv[sys.argv.index('--')+1]).resolve()
src=next(root.glob('Meshy*/daughter_cluster.obj'))
tex=next(root.glob('Meshy*/Meshy*.png'))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=str(src),forward_axis='NEGATIVE_Z',up_axis='Y')
o=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.context.view_layer.objects.active=o
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
before=len(o.data.polygons)
bmin=[min(v.co[i] for v in o.data.vertices) for i in range(3)]
bmax=[max(v.co[i] for v in o.data.vertices) for i in range(3)]
print("CLUSTER",before,bmin,bmax,flush=True)
mod=o.modifiers.new('High-detail UV seam retaining native derivative','DECIMATE');mod.ratio=220000/before
bpy.ops.object.modifier_apply(modifier=mod.name)
changed=o.data.validate(verbose=True,clean_customdata=False)
print('VALIDATION',changed,flush=True)
offset=Vector(((bmin[0]+bmax[0])/2,(bmin[1]+bmax[1])/2,bmin[2]))
for v in o.data.vertices:v.co-=offset
for p in o.data.polygons:p.use_smooth=True
o.data.update()
o.name="NarratorsDaughter_TPose";o.data.name="CrystalRamExplorer_OriginalSurface"
o["source_alias"]="Crystal Ram Explorer";o["rig_status"]="unrigged static T-pose";o["source_filename"]="narrator Daughter.obj"
for m in o.data.materials:
 m.name="Original owner baked texture"
 for node in m.node_tree.nodes:
  if node.type=='TEX_IMAGE' and node.image:
   node.image.pack()
  if node.type=='BSDF_PRINCIPLED':node.inputs["Roughness"].default_value=.65
bpy.ops.wm.save_as_mainfile(filepath=str(root/'narrator_daughter_editable.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'narrator_daughter.glb'),export_format='GLB',export_animations=False,export_extras=True,export_yup=True)
metrics={'source_archive':'narrator Daughter.obj','source_alias':'Crystal Ram Explorer','source_vertices':975273,'source_triangles':1951178,'clustered_triangles':before,'native_triangles':len(o.data.polygons),'native_blender_vertices':len(o.data.vertices),'source_cluster_bounds_blender':[bmin,bmax],'ground_offset_blender':list(offset),'native_bounds_blender':[list(o.bound_box[0]),list(o.bound_box[6])],'mesh_validation_changed':changed,'rig_status':'static neutral T-pose, not rigged'}
(root/'native_metrics.json').write_text(json.dumps(metrics,indent=2)+'\n')
print('METRICS',metrics,flush=True)
