"""Native Blender separate glTF export of the exact packed review master."""
import bpy,sys
from pathlib import Path
src,out=map(Path,sys.argv[sys.argv.index('--')+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(src))
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLTF_SEPARATE',
 export_yup=True,export_apply=False,export_texcoords=True,export_normals=True,
 export_tangents=True,export_materials='EXPORT',export_animations=False,
 export_cameras=False,export_lights=False,export_image_format='AUTO')
