"""Cut a Meshy "kit sheet" (many pieces laid out on a grid, one mesh) into its pieces.
Separates loose parts, then groups the parts that overlap (on the ground plane) into pieces; exports each as
<outdir>/<prefix>_<n>.glb, origin at the middle of its base; prints each piece's size, and saves a top-down
picture of the sheet with the numbers on.
usage: blender -b --python split_kit.py -- kit.glb outdir prefix
"""
import bpy, sys, os, bmesh
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT, PRE = a[0], a[1], a[2]
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
bpy.context.view_layer.objects.active = mesh
mesh.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=0.0005)
bpy.ops.mesh.separate(type='LOOSE')
bpy.ops.object.mode_set(mode='OBJECT')
parts = [o for o in bpy.context.scene.objects if o.type == 'MESH']


def box(o):
    ws = [o.matrix_world @ Vector(c) for c in o.bound_box]
    return [min(w.x for w in ws), min(w.y for w in ws), min(w.z for w in ws), max(w.x for w in ws), max(w.y for w in ws), max(w.z for w in ws)]

boxes = {o.name: box(o) for o in parts}
span = max(b[3] for b in boxes.values()) - min(b[0] for b in boxes.values())
M = span * 0.004
# union-find over overlapping footprints
par = {o.name: o.name for o in parts}
def f(x):
    while par[x] != x:
        par[x] = par[par[x]]; x = par[x]
    return x
names = list(boxes)
for i in range(len(names)):
    bi = boxes[names[i]]
    for j in range(i + 1, len(names)):
        bj = boxes[names[j]]
        if bi[0] - M <= bj[3] and bj[0] - M <= bi[3] and bi[1] - M <= bj[4] and bj[1] - M <= bi[4]:
            par[f(names[i])] = f(names[j])
groups = {}
for n in names:
    groups.setdefault(f(n), []).append(n)
# order: rows (by y, top first), then x
def gbox(g):
    bs = [boxes[n] for n in g]
    return [min(b[0] for b in bs), min(b[1] for b in bs), min(b[2] for b in bs), max(b[3] for b in bs), max(b[4] for b in bs), max(b[5] for b in bs)]
gl = [g for g in groups.values() if (gbox(g)[3] - gbox(g)[0]) + (gbox(g)[4] - gbox(g)[1]) > span * 0.015]
gl.sort(key=lambda g: (-round(gbox(g)[4] / (span * 0.08)), gbox(g)[0]))
labels = []
for k, g in enumerate(gl):
    bpy.ops.object.select_all(action='DESELECT')
    objs = [bpy.data.objects[n] for n in g]
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    b = box(o)
    centre = Vector(((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, b[2]))
    o.data.transform(__import__("mathutils").Matrix.Translation(-centre))
    o.location = (0, 0, 0)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    path = os.path.join(OUT, "%s_%d.glb" % (PRE, k))
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_image_format='JPEG', export_jpeg_quality=85)
    print("PIECE %d size %.3f x %.3f x %.3f at %.2f,%.2f" % (k, b[3] - b[0], b[4] - b[1], b[5] - b[2], centre.x, centre.y))
    labels.append((k, centre.x, centre.y))
    o.location = centre
import json
json.dump(labels, open(os.path.join(OUT, PRE + "_labels.json"), "w"))
