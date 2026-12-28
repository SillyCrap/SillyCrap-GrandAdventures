import bpy,sys,os
from mathutils import Vector
old=bpy.data.objects['HiddenPaifang_StoneStructure'];bpy.data.objects.remove(old,do_unlink=True)
src,out=sys.argv[sys.argv.index('--')+1:]
bpy.ops.import_scene.gltf(filepath=src)
scene=bpy.context.scene
# Existing authored real volumetric fog and portal VFX, unchanged central aperture,
# narrower framing in actual offline Blender camera; no image processing.
scene.render.resolution_x=1080;scene.render.resolution_y=940;scene.render.resolution_percentage=100;scene.cycles.samples=24
scene.camera.data.lens*=1.10
scene.render.filepath=out;scene.render.image_settings.file_format='PNG'
bpy.ops.render.render(write_still=True)
