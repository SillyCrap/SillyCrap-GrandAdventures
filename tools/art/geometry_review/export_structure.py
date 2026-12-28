import bpy, sys, pathlib
from mathutils import Vector
out=pathlib.Path(sys.argv[sys.argv.index("--")+1])
scene=bpy.context.scene
keep=[]
for ob in list(scene.objects):
 if ob.type not in ('MESH','CURVE'): continue
 if ob.name.startswith(("Floating weathered","Neutral snow review","Weathered rubble review","Framed violet")): continue
 names=[m.name for m in ob.data.materials if m]
 if any(("lightning" in n.lower() or "spectral" in n.lower() or "core" in n.lower()) for n in names): continue
 keep.append(ob)
bpy.ops.object.select_all(action='DESELECT')
for ob in keep: ob.select_set(True)
bpy.context.view_layer.objects.active=keep[0]
bpy.ops.object.convert(target="MESH")
for ob in bpy.context.selected_objects:
 ob.data.materials.clear()
bpy.ops.object.join()
ob=bpy.context.object
ob.name="GatewayStructuralReviewOnly"
world=[ob.matrix_world@Vector(v) for v in ob.bound_box]
print("BOUNDARY_M", [min(v[k] for v in world) for k in range(3)], [max(v[k] for v in world) for k in range(3)])
print("geometry", len(ob.data.vertices),len(ob.data.polygons))
bpy.ops.export_scene.gltf(filepath=str(out),export_format="GLB",use_selection=True,export_materials="NONE",export_animations=False)
