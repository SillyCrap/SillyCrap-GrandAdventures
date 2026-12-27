"""Derive conventional 1024x512 HDR equirectangular sky from CC0 original.
No source photographic surface maps used; this never enters neural shader."""
import bpy,sys,numpy as np
from pathlib import Path
src=Path(sys.argv[-2]);dest=Path(sys.argv[-1])
im=bpy.data.images.load(str(src),check_existing=False)
print('Original panorama',im.size[:],flush=True)
im.colorspace_settings.name='Linear Rec.709'
im.scale(1024,512)
a=np.empty(1024*512*4,np.float32);im.pixels.foreach_get(a)
# Blender stores bottom-up rows; Godot image row zero is top.
rgb=np.ascontiguousarray(a.reshape(512,1024,4)[::-1,:,:3])
assert np.isfinite(rgb).all() and np.max(rgb)>1.0
rgb.tofile(dest)
print('Derived linear HDR panorama',rgb.shape,'min/max',float(rgb.min()),float(rgb.max()),flush=True)
