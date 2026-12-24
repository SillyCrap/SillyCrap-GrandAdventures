import bpy,pathlib,sys
root=pathlib.Path(sys.argv[sys.argv.index('--')+1]).resolve()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root/'native_mangrove/mangrove-tree.gltf'))
objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
print("EDITABLE_OBJECTS",[(o.name,len(o.data.polygons),tuple(o.scale),tuple(o.location)) for o in objects],flush=True)
assert len(objects)==4
assert sum(len(p.vertices)-2 for o in objects for p in o.data.polygons)==45786
assert {o.name for o in objects}=={'branches','leaves','stilt_roots','trunk'}
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(root/'mangrove_tree_editable.blend'),compress=True)
