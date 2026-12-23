"""Keep the editable Blender master small and point its nine textures at the
matching repo-local external GLTF textures. No source pixels or mesh changed."""
import bpy,sys
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];src,dest=args
bpy.ops.wm.open_mainfile(filepath=src)
for im in bpy.data.images:
 if not im.packed_file:continue
 # Packed source file was named via the actual runtime maps.
 nm=Path(bpy.path.abspath(im.filepath)).stem
 if nm.endswith('4k'):nm=nm.replace('4k','2k')
 # GLB exporter named axe images as their underlying file stems.
 filename=nm+'.jpg'
 if 'wooden_axe_03' in filename and not filename.endswith('_2k.jpg'):filename=filename.replace('.jpg','_2k.jpg')
 im.unpack(method='REMOVE')
 im.filepath='//../../../assets/shared/world_detail/bog_props/woodcut_yard/'+filename
 print('SOURCE_IMAGE',im.name,im.filepath)
bpy.ops.wm.save_as_mainfile(filepath=dest,compress=True)
