import bpy, sys, pathlib
stem = sys.argv[-1]
root=pathlib.Path.cwd()
src=next((root/'source').glob(f'*{stem}*/*.obj'))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=str(src))
obs=[o for o in bpy.context.selected_objects if o.type=='MESH']
assert obs
for o in obs:
 o.select_set(True)
bpy.context.view_layer.objects.active=obs[0]
if len(obs)>1: bpy.ops.object.join()
o=bpy.context.object
before=sum(len(p.vertices)-2 for p in o.data.polygons)
d=o.modifiers.new('Preview reduction','DECIMATE')
d.ratio=min(1,15000/before)
d.use_collapse_triangulate=True
bpy.ops.object.modifier_apply(modifier=d.name)
after=sum(len(p.vertices)-2 for p in o.data.polygons)
for p in o.data.polygons: p.use_smooth=True
for im in bpy.data.images:
 if im.source=='FILE' and max(im.size)>1024:
  im.scale(1024,1024)
  im.pack()
bpy.ops.export_scene.gltf(filepath=str(root/'models'/f'{stem}.glb'),export_format='GLB')
print('ASSET', stem,before,after,tuple(o.dimensions),[tuple(v) for v in o.bound_box],flush=True)
