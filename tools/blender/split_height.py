## Split a kit piece whose parts are stacked (one above the other): loose parts whose middle is above [cut]
## (a fraction of the height) go to the top file, the rest to the bottom file; each sits on its own base.
## blender -b -P split_height.py -- in.glb top.glb bottom.glb [cut]
import bpy, sys
from mathutils import Vector, Matrix
a = sys.argv[sys.argv.index("--") + 1:]
src, top_f, bot_f = a[0], a[1], a[2]
cut = float(a[3]) if len(a) > 3 else 0.5
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
bpy.context.view_layer.objects.active = ob; ob.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
zs = [v.co.z for v in ob.data.vertices]; lo, hi = min(zs), max(zs); zc = lo + (hi - lo) * cut
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.separate(type="LOOSE")
bpy.ops.object.mode_set(mode="OBJECT")
parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
groups = {"top": [], "bot": []}
for p in parts:
    pz = [v.co.z for v in p.data.vertices]
    groups["top" if (min(pz) + max(pz)) / 2 > zc else "bot"].append(p)
for key, f in (("top", top_f), ("bot", bot_f)):
    objs = groups[key]
    print(key, len(objs))
    if not objs:
        continue
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    j = bpy.context.view_layer.objects.active
    vs = [v.co for v in j.data.vertices]
    base = Vector(((min(v.x for v in vs) + max(v.x for v in vs)) / 2, (min(v.y for v in vs) + max(v.y for v in vs)) / 2, min(v.z for v in vs)))
    j.data.transform(Matrix.Translation(-base))
    bpy.ops.object.select_all(action="DESELECT"); j.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f, export_format="GLB", use_selection=True)
    bpy.data.objects.remove(j)
