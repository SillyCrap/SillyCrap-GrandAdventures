import bpy, sys, os, bmesh
from mathutils import Vector
a = sys.argv[sys.argv.index("--")+1:]
src, dst, tris, tex_out = a[0], a[1], int(a[2]), a[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
if src.endswith(".glb"):
    bpy.ops.import_scene.gltf(filepath=src)
else:
    bpy.ops.wm.obj_import(filepath=src)
objs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
if len(objs) > 1: bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
n = len(o.data.polygons)
if n > tris:
    m = o.modifiers.new("d", 'DECIMATE'); m.ratio = tris / n
    bpy.ops.object.modifier_apply(modifier="d")
bs = [o.matrix_world @ Vector(c) for c in o.bound_box]
mn = Vector((min(v.x for v in bs), min(v.y for v in bs), min(v.z for v in bs)))
mx = Vector((max(v.x for v in bs), max(v.y for v in bs), max(v.z for v in bs)))
h = mx.z - mn.z
off = Vector(((mn.x+mx.x)/2, (mn.y+mx.y)/2, mn.z))
o.data.transform(__import__('mathutils').Matrix.Translation(-off))
s = 1.0 / h   # normalise to 1 m tall; game sets real size
o.data.transform(__import__('mathutils').Matrix.Scale(s, 4))
bpy.ops.object.shade_smooth()
for mat in o.data.materials:
    if not mat or not mat.use_nodes: continue
    for nd in mat.node_tree.nodes:
        if nd.type == 'TEX_IMAGE' and nd.image:
            img = nd.image; img.scale(1024, 1024)
            img.filepath_raw = tex_out; img.file_format = 'JPEG'; img.save()
print("RESULT", os.path.basename(dst), n, len(o.data.polygons), "size", (mx-mn)*s)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=85, use_selection=False)
