## A contact sheet: each .glb in a folder rendered small from a 3/4 view, for naming kit pieces.
## blender -b -P kit_contact.py -- out_dir file1.glb file2.glb ...   (writes out_dir/<name>.png per file)
import bpy, sys, os, math
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
out = a[0]; files = a[1:]
os.makedirs(out, exist_ok=True)
for f in files:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 4; sc.render.resolution_x = 260; sc.render.resolution_y = 260
    sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.8, 0.8, 0.82)
    vs = [o.matrix_world @ v.co for o in sc.objects if o.type == 'MESH' for v in o.data.vertices]
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    c = (lo + hi) / 2; r = (hi - lo).length * 0.5
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    d = Vector((0.6, -1.0, 0.55)).normalized()
    cam.location = c + d * r * 3.2
    cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 50
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", 'SUN')); sun.data.energy = 4; sc.collection.objects.link(sun)
    sun.rotation_euler = (0.6, 0.2, 0.8)
    sc.render.filepath = os.path.join(out, os.path.basename(f).replace(".glb", ".png"))
    bpy.ops.render.render(write_still=True)
