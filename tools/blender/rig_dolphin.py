"""Rig and animate a giant sky dolphin (a 1 m tall, facing -Y Meshy model): a spine from snout to flukes,
a wing out each side, bound with heat weights (envelopes if that fails), and one slow "fly" cycle: the flukes
beat up and down through the body and the wings sweep. usage: blender -b --python rig_dolphin.py -- in.glb out.glb
"""
import bpy, sys, math
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = a[0], a[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
mesh.parent = None
bpy.context.view_layer.objects.active = mesh
mesh.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=0.0004); bpy.ops.object.mode_set(mode='OBJECT')

vs = [v.co.copy() for v in mesh.data.vertices]
ys = [v.y for v in vs]
y0, y1 = min(ys), max(ys)
L = y1 - y0
def mid_z(y, half=0.04):            # the body's centre line at [y] (only the middle, not the wings)
    zs = [v.z for v in vs if abs(v.y - y) < half and abs(v.x) < 0.12]
    return sum(zs) / len(zs) if zs else 0.4
wing = [v for v in vs if abs(v.x) > 0.35]
wy = sum(v.y for v in wing) / max(1, len(wing)); wz = sum(v.z for v in wing) / max(1, len(wing))
wx = max(abs(v.x) for v in vs)

arm_data = bpy.data.armatures.new("rig")
arm = bpy.data.objects.new("rig", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
eb = arm_data.edit_bones
def bone(n, h, t, parent=None, connect=False):
    b = eb.new(n); b.head = Vector(h); b.tail = Vector(t)
    if parent: b.parent = eb[parent]; b.use_connect = connect
    return b
cuts = [0.0, 0.3, 0.55, 0.75, 0.9, 1.0]            # head, chest, belly, tail1, tail2 (flukes)
pts = [(0, y0 + L * c, mid_z(y0 + L * c)) for c in cuts]
bone("root", (0, 0, 0), (0, 0.2, 0))
names = ["head", "chest", "belly", "tail1", "tail2"]
# the head bone points forward from the chest; the rest run back to the flukes
bone("chest", pts[2], pts[1], "root")
bone("head", pts[1], pts[0], "chest", True)
bone("belly", pts[2], pts[3], "root")
bone("tail1", pts[3], pts[4], "belly", True)
bone("tail2", pts[4], pts[5], "tail1", True)
for side, s in (("L", -1), ("R", 1)):
    bone("wing." + side, (s * 0.12, wy, wz), (s * wx * 0.55, wy + 0.05, wz + 0.05), "chest")
    bone("wingtip." + side, (s * wx * 0.55, wy + 0.05, wz + 0.05), (s * wx, wy + 0.12, wz + 0.15), "wing." + side, True)
bpy.ops.object.mode_set(mode='OBJECT')
mesh.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
try:
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    ok = any(len(v.groups) for v in mesh.data.vertices)
except Exception:
    ok = False
if not ok:
    bpy.ops.object.parent_set(type='ARMATURE_ENVELOPE')

scene = bpy.context.scene; scene.render.fps = 24
bpy.ops.object.mode_set(mode='POSE')
pb = arm.pose.bones
for p in pb: p.rotation_mode = 'XYZ'
act = bpy.data.actions.new("fly"); arm.animation_data_create(); arm.animation_data.action = act
F = 72
for f in range(0, F + 1, 3):
    t = f / F; S = math.sin(t * math.tau)
    for p in pb: p.rotation_euler = (0, 0, 0)
    pb["belly"].rotation_euler = (0.08 * S, 0, 0)
    pb["tail1"].rotation_euler = (0.22 * math.sin(t * math.tau - 0.6), 0, 0)
    pb["tail2"].rotation_euler = (0.35 * math.sin(t * math.tau - 1.2), 0, 0)
    pb["head"].rotation_euler = (-0.05 * S, 0, 0)
    for side, s in (("L", 1), ("R", -1)):
        pb["wing." + side].rotation_euler = (0, 0.35 * s * math.sin(t * math.tau + 0.8), 0)
        pb["wingtip." + side].rotation_euler = (0, 0.25 * s * math.sin(t * math.tau + 0.2), 0)
    for p in pb: p.keyframe_insert("rotation_euler", frame=f + 1)
act.use_fake_user = True
trk = arm.animation_data.nla_tracks.new(); trk.name = "fly"; trk.strips.new("fly", 1, act)
arm.animation_data.action = None
bpy.ops.object.mode_set(mode='OBJECT')
print("RIGGED dolphin", L, wx, ok)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=85,
                          export_animations=True, export_nla_strips=True, export_force_sampling=True)
