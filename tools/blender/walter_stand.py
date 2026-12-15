import bpy, sys, math
from mathutils import Matrix, Vector
a = sys.argv[sys.argv.index("--")+1:]
src, dst, fold, tilt = a[0], a[1], float(a[2]), float(a[3])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o = [x for x in bpy.context.scene.objects if x.type == 'MESH'][0]
bpy.context.view_layer.objects.active = o
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = o.data
R = Matrix.Rotation(-math.pi / 2, 4, 'X')          # stand him up: head up, feet down, belly to the front
me.transform(R)
# the wings stick straight out sideways now: fold each down to his side, bending at the shoulder
zs = [v.co.z for v in me.vertices]; zmin, zmax = min(zs), max(zs)
sh_z = zmin + (zmax - zmin) * 0.62
for v in me.vertices:
    x = v.co.x
    s = 1 if x > 0 else -1
    ax = abs(x)
    k = min(1.0, max(0.0, (ax - 0.18) / 0.12))    # 0 at the body, 1 out on the wing
    if k <= 0: continue
    ang = -s * math.radians(fold) * k
    pivot = Vector((0.2 * s, v.co.y, sh_z))
    rel = v.co - pivot
    rot = Matrix.Rotation(ang, 3, 'Y')
    v.co = pivot + rot @ rel
# the head was tipped back looking ahead in flight: nod it forward round the neck
neck_z = zmin + (zmax - zmin) * 0.7
for v in me.vertices:
    k = min(1.0, max(0.0, (v.co.z - neck_z) / 0.12))
    if k <= 0: continue
    pivot = Vector((0, 0.0, neck_z))
    v.co = pivot + Matrix.Rotation(math.radians(tilt) * k, 3, 'X') @ (v.co - pivot)
me.update()
bs = [v.co for v in me.vertices]
mn = Vector((min(p.x for p in bs), min(p.y for p in bs), min(p.z for p in bs)))
mx = Vector((max(p.x for p in bs), max(p.y for p in bs), max(p.z for p in bs)))
h = mx.z - mn.z
me.transform(Matrix.Translation(-Vector(((mn.x+mx.x)/2, (mn.y+mx.y)/2, mn.z))))
me.transform(Matrix.Scale(1.0 / h, 4))
print("STOOD", (mx - mn) / h)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=85)
