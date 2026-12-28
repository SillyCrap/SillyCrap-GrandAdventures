import bpy, sys, json, shutil, pathlib, time
root=pathlib.Path(sys.argv[sys.argv.index('--')+1]).resolve()
output=root/'reduced';output.mkdir(exist_ok=True)
targets={'bee_honey_overhang':42000,'cliff_rock_balcony':42000,'cliff_pagoda_rock':75000,'cliff_rock_stairs':35000,'cliff_rock_winch':30000,'snow_crag_a':16000,'snow_crag_b':15000,'snow_curved_cliff':18000,'snow_crag_c':14000,'snow_crag_d':14000}
for name,target in targets.items():
 bpy.ops.wm.read_factory_settings(use_empty=True)
 t=time.time();bpy.ops.import_scene.gltf(filepath=str(root/(name+'.gltf')),merge_vertices=True)
 mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
 mesh.data.calc_loop_triangles();old=len(mesh.data.loop_triangles)
 bpy.context.view_layer.objects.active=mesh
 bpy.ops.object.select_all(action='DESELECT');mesh.select_set(True)
 mod=mesh.modifiers.new('Selective original geometry reduction','DECIMATE');mod.decimate_type='COLLAPSE';mod.ratio=target/old;mod.use_collapse_triangulate=True
 bpy.ops.object.modifier_apply(modifier=mod.name)
 mesh.data.calc_loop_triangles();new=len(mesh.data.loop_triangles)
 dest=output/(name+'_runtime.gltf')
 bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLTF_SEPARATE',export_materials='EXPORT',export_image_format='AUTO',export_cameras=False,export_lights=False,use_selection=True)
 g=json.loads(dest.read_text());oldg=json.loads((root/(name+'.gltf')).read_text())
 oldtex=oldg['images'][0]['uri']; assert len(g['images'])==1
 # Shared known source atlas bytes remain identical, no additional re-encoding.
 g['images'][0]['uri']=oldtex
 (root/dest.name).write_text(json.dumps(g,separators=(',',':')))
 for b in g['buffers']:
  shutil.copy2(output/b['uri'],root/b['uri'])
 print('REDUCE',name,old,new,len(mesh.data.uv_layers),round(time.time()-t,1),flush=True)
