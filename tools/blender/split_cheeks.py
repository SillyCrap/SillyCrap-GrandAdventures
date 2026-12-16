## Cheeks came standing on his crate, all one mesh. Split them: every loose piece entirely below his feet is the
## crate (its own model, no rig); the rest is Cheeks, moved down so his feet are on the ground, rig and moves kept.
## blender -b -P split_cheeks.py -- cheeks.glb cheeks_out.glb crate_out.glb [cut]
import bpy, sys
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
src, out_body, out_crate = a[0], a[1], a[2]
cut = float(a[3]) if len(a) > 3 else 0.265
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
body = [o for o in bpy.data.objects if o.type == "MESH" and o.name != "Icosphere"][0]
rig = body.parent
bpy.context.view_layer.objects.active = body
body.select_set(True)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.separate(type="LOOSE")
bpy.ops.object.mode_set(mode="OBJECT")
parts = [o for o in bpy.data.objects if o.type == "MESH" and o.name != "Icosphere"]
crate, keep = [], []
for p in parts:
    top = max((p.matrix_world @ v.co).z for v in p.data.vertices)
    (crate if top < cut else keep).append(p)
print("crate pieces", len(crate), "cheeks pieces", len(keep))
def join(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    return bpy.context.view_layer.objects.active
crate_ob = join(crate)
body_ob = join(keep)
top = max((crate_ob.matrix_world @ v.co).z for v in crate_ob.data.vertices)
lift = min((body_ob.matrix_world @ v.co).z for v in body_ob.data.vertices)
print("crate top", round(top, 3), "feet", round(lift, 3))
# the crate: its own plain object, on the ground, centred
crate_ob.modifiers.clear()
crate_ob.vertex_groups.clear()
bpy.ops.object.select_all(action="DESELECT"); crate_ob.select_set(True); bpy.context.view_layer.objects.active = crate_ob
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bb = [Vector(c) for c in crate_ob.bound_box]
ctr = Vector(((min(v.x for v in bb) + max(v.x for v in bb)) / 2, (min(v.y for v in bb) + max(v.y for v in bb)) / 2, min(v.z for v in bb)))
crate_ob.data.transform(__import__("mathutils").Matrix.Translation(-ctr))
bpy.ops.export_scene.gltf(filepath=out_crate, export_format="GLB", use_selection=True, export_animations=False)
# Cheeks: down by where his feet were (so he stands on the ground) and back up to 1 tall (townsfolk models are
# 1 unit tall; the game sizes them). Done in the data: the mesh, the bones, and the moves' location keys.
bpy.data.objects.remove(crate_ob)
from mathutils import Matrix
k = 1.0 / (1.0 - lift)
inv = rig.matrix_world.inverted()
drop = Matrix.Translation(inv.to_3x3() @ Vector((0, 0, -lift)))
fix = Matrix.Scale(k, 4) @ drop
body_ob.data.transform(body_ob.matrix_world.inverted() @ rig.matrix_world @ fix @ inv @ body_ob.matrix_world)
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = rig; rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for eb in rig.data.edit_bones:
    eb.head = fix @ eb.head; eb.tail = fix @ eb.tail
bpy.ops.object.mode_set(mode="OBJECT")
for act in bpy.data.actions:
    for fc in act.fcurves:
        if fc.data_path.endswith(".location"):
            for kp in fc.keyframe_points:
                kp.co.y *= k; kp.handle_left.y *= k; kp.handle_right.y *= k
bpy.ops.object.select_all(action="DESELECT")
bpy.ops.export_scene.gltf(filepath=out_body, export_format="GLB", use_selection=False)
print("done")
