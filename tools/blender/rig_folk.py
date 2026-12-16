"""Rig and animate a townsperson (a 1 m tall, feet-at-0, facing -Y Meshy model) in Blender.
Body types: biped (stands on two legs, arms), quad (four legs, neck, tail), rear (a quadruped up on its hind
legs: the front legs are arms), bird (Walter: wings, waddle). Bones are placed from per-character landmarks
(read off front/side renders on a 0.1 grid), the mesh bound with automatic (heat) weights, falling back to
envelopes; then idle / walk / act cycles are keyed and the lot exported as a .glb.
usage: blender -b --python rig_folk.py -- in.glb out.glb who
"""
import bpy, sys, math
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT, WHO = a[0], a[1], a[2]

# Landmarks, Blender coords (x right, y back: the front is -Y, z up), in model units (1 = height).
# biped: hip z, foot x, foot y, shoulder z, shoulder x, hand (x, y, z) L and R, neck z, head top, tail (y,z) or None
B = {
    "bear":   dict(hip=0.36, fx=0.17, fy=0.0, sz=0.70, sx=0.22, hl=(-0.30, -0.15, 0.66), hr=(0.30, -0.15, 0.66), neck=0.78, tail=None, crate=0.0),
    "gomez":  dict(hip=0.36, fx=0.11, fy=0.0, sz=0.66, sx=0.17, hl=(-0.22, -0.15, 0.60), hr=(0.22, -0.15, 0.60), neck=0.72, tail=(0.15, 0.30), crate=0.0),
    "ram":    dict(hip=0.40, fx=0.10, fy=0.03, sz=0.66, sx=0.19, hl=(-0.30, -0.12, 0.52), hr=(0.05, -0.12, 0.45), neck=0.74, tail=None, crate=0.0),
    "rat":    dict(hip=0.36, fx=0.12, fy=0.0, sz=0.60, sx=0.15, hl=(-0.25, -0.05, 0.48), hr=(0.24, -0.12, 0.55), neck=0.68, tail=(0.12, 0.25), crate=0.0),
    "ratkid": dict(hip=0.30, fx=0.11, fy=0.0, sz=0.52, sx=0.12, hl=(-0.07, -0.18, 0.48), hr=(0.07, -0.18, 0.48), neck=0.58, tail=(0.15, 0.15), crate=0.0),
    "ralph":  dict(hip=0.33, fx=0.16, fy=-0.02, sz=0.64, sx=0.15, hl=(-0.20, -0.05, 0.78), hr=(0.18, -0.05, 0.42), neck=0.72, tail=None, crate=0.0),
    "cheeks": dict(hip=0.42, fx=0.08, fy=0.0, sz=0.64, sx=0.13, hl=(-0.32, -0.12, 0.72), hr=(0.32, -0.05, 0.70), neck=0.70, tail=(0.25, 0.50), crate=0.30),
    "walter": dict(hip=0.30, fx=0.15, fy=-0.08, sz=0.60, sx=0.20, hl=(-0.45, 0.0, 0.34), hr=(0.45, 0.0, 0.34), neck=0.66, tail=(0.15, 0.10), crate=0.0),
    "cat_honey":   dict(hip=0.36, fx=0.10, fy=0.0, sz=0.62, sx=0.15, hl=(-0.13, -0.18, 0.52), hr=(0.13, -0.18, 0.52), neck=0.70, tail=(0.30, 0.45), crate=0.0),
    "cat_frantic": dict(hip=0.36, fx=0.10, fy=0.0, sz=0.62, sx=0.15, hl=(-0.24, -0.05, 0.66), hr=(0.22, -0.05, 0.62), neck=0.70, tail=(0.30, 0.45), crate=0.0),
    "herder": dict(hip=0.27, fx=0.15, fy=0.0, sz=0.54, sx=0.18, hl=(-0.09, -0.26, 0.45), hr=(0.29, -0.15, 0.51), neck=0.58, tail=(0.22, 0.28), crate=0.0),
    "badger": dict(hip=0.30, fx=0.17, fy=-0.15, sz=0.72, sx=0.25, hl=(-0.22, -0.25, 0.42), hr=(0.22, -0.25, 0.42), neck=0.78, tail=None, crate=0.0),
    "chick":  dict(hip=0.22, fx=0.10, fy=0.0, sz=0.50, sx=0.22, hl=(-0.42, 0.0, 0.48), hr=(0.42, 0.0, 0.48), neck=0.60, tail=(0.30, 0.30), crate=0.0),
}
# quad: leg top z, front leg y, back leg y, leg x, chest (y,z), rump (y,z), head (y,z), tail tip (y,z)
Q = {
    "carl":  dict(top=0.48, fy=-0.25, by=0.32, lx=0.12, chest=(-0.25, 0.55), rump=(0.40, 0.58), head=(-0.55, 0.62), tail=(0.62, 0.20)),
    "casey": dict(top=0.50, fy=-0.18, by=0.30, lx=0.09, chest=(-0.18, 0.58), rump=(0.35, 0.60), head=(-0.60, 0.72), tail=(0.62, 0.35)),
    "yak":   dict(top=0.32, fy=-0.30, by=0.30, lx=0.17, chest=(-0.35, 0.55), rump=(0.45, 0.60), head=(-0.85, 0.65), tail=(0.88, 0.40)),
    "alf":   dict(top=0.42, fy=-0.10, by=0.26, lx=0.10, chest=(-0.10, 0.50), rump=(0.30, 0.52), head=(-0.22, 0.88), tail=(0.42, 0.50)),
}
# rearing (Belton): hind legs as legs, front legs as arms
R = {"belton": dict(hip=0.40, fx=0.10, fy=0.10, sz=0.62, sx=0.14, hl=(-0.20, -0.30, 0.55), hr=(0.20, -0.30, 0.55), neck=0.72, tail=(0.60, 0.45), crate=0.0)}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
mesh = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
mesh.parent = None
bpy.context.view_layer.objects.active = mesh
mesh.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
# glTF splits vertices along UV seams; bone heat needs one connected surface (UVs live per corner, so merging is safe)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=0.0004)
bpy.ops.object.mode_set(mode='OBJECT')

arm_data = bpy.data.armatures.new("rig")
arm = bpy.data.objects.new("rig", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
eb = arm_data.edit_bones


def bone(name, head, tail, parent=None, connect=False, roll=0.0):
    b = eb.new(name)
    b.head = Vector(head); b.tail = Vector(tail); b.roll = roll
    if parent:
        b.parent = eb[parent]; b.use_connect = connect
    return b


kind = "biped" if WHO in B else "quad" if WHO in Q else "rear" if WHO in R else "serpent" if WHO == "medusa" else "bird"
if kind in ("biped", "rear"):
    d = B.get(WHO) or R[WHO]
    c0 = d["crate"]
    hip_y = d["fy"] if kind == "biped" else d["fy"]
    bone("root", (0, 0, 0), (0, 0.15, 0))
    bone("hips", (0, hip_y, d["hip"]), (0, hip_y, d["hip"] + 0.08), "root")
    sp = (d["sz"] - d["hip"])
    bone("spine", (0, hip_y, d["hip"] + 0.08), (0, hip_y * 0.5, d["hip"] + sp * 0.55), "hips", True)
    chest_back = -0.05 if kind == "rear" else 0.0
    bone("chest", (0, hip_y * 0.5, d["hip"] + sp * 0.55), (0, chest_back, d["neck"]), "spine", True)
    bone("head", (0, chest_back, d["neck"]), (0, chest_back - 0.05, 1.0), "chest", True)
    for s, side in ((-1, "L"), (1, "R")):
        fx = d["fx"] * s
        kz = c0 + (d["hip"] - c0) * 0.5
        bone("thigh." + side, (fx * 0.8, hip_y, d["hip"]), (fx * 0.95, d["fy"] - 0.02, kz), "hips")
        bone("shin." + side, (fx * 0.95, d["fy"] - 0.02, kz), (fx, d["fy"], c0 + 0.04), "thigh." + side, True)
        bone("foot." + side, (fx, d["fy"], c0 + 0.04), (fx, d["fy"] - 0.08, c0 + 0.01), "shin." + side, True)
        h = Vector(d["hl"] if s < 0 else d["hr"])
        sh = Vector((d["sx"] * s, chest_back, d["sz"]))
        el = sh.lerp(h, 0.5) + Vector((0, 0.03, -0.02))
        bone("upperarm." + side, sh, el, "chest")
        bone("forearm." + side, el, h, "upperarm." + side, True)
    if d["tail"]:
        ty, tz = d["tail"]
        bone("tail", (0, hip_y + 0.05, d["hip"]), (0, ty, tz), "hips")
    if WHO == "belton":                          # (a little something that swings as he walks)
        bone("jiggle", (0, 0.06, 0.31), (0, 0.06, 0.2), "hips")
elif kind == "quad":
    d = Q[WHO]
    bone("root", (0, 0, 0), (0, 0.15, 0))
    rump, chest = Vector((0, *d["rump"])), Vector((0, *d["chest"]))
    bone("hips", rump, rump.lerp(chest, 0.45), "root")
    bone("chest", rump.lerp(chest, 0.45), chest, "hips", True)
    hd = Vector((0, *d["head"]))
    neck_end = chest.lerp(hd, 0.6)
    bone("neck", chest, neck_end, "chest", True)
    bone("head", neck_end, hd + (hd - neck_end).normalized() * 0.05, "neck", True)
    for s, side in ((-1, "L"), (1, "R")):
        x = d["lx"] * s
        for end, y, par in (("front", d["fy"], "chest"), ("back", d["by"], "hips")):
            top = Vector((x, y, d["top"])); knee = Vector((x, y + (0.02 if end == "front" else -0.03), d["top"] * 0.5))
            bone(f"{end}upper.{side}", top, knee, par)
            bone(f"{end}lower.{side}", knee, (x, y, 0.02), f"{end}upper.{side}", True)
    ty, tz = d["tail"]
    bone("tail", rump + Vector((0, 0.04, 0)), (0, ty, tz), "hips")
elif kind == "serpent":   # Medusa: a coiled snake tail for a base, a woman's body rising out of it
    bone("root", (0, 0, 0), (0, 0.15, 0))
    bone("coil", (0, 0.05, 0.02), (0, 0.05, 0.2), "root")
    bone("spine1", (0, 0.05, 0.2), (0, 0.04, 0.38), "coil", True)
    bone("spine2", (0, 0.04, 0.38), (0, 0.02, 0.5), "spine1", True)
    bone("chest", (0, 0.02, 0.5), (0, 0.0, 0.62), "spine2", True)
    bone("head", (0, 0.0, 0.62), (0, -0.02, 1.0), "chest", True)
    for s_, side in ((-1, "L"), (1, "R")):
        bone("upperarm." + side, (0.1 * s_, 0.0, 0.57), (0.21 * s_, 0.0, 0.49), "chest")
        bone("forearm." + side, (0.21 * s_, 0.0, 0.49), (0.25 * s_, -0.05, 0.66), "upperarm." + side, True)
    bone("tail", (0.15, 0.05, 0.08), (0.27, 0.05, 0.28), "coil")
else:   # bird: Walter, flying pose: body along Y
    bone("root", (0, 0, 0), (0, 0.15, 0))
    bone("hips", (0, 0.25, 0.45), (0, 0.0, 0.5), "root")
    bone("chest", (0, 0.0, 0.5), (0, -0.25, 0.6), "hips", True)
    bone("head", (0, -0.25, 0.6), (0, -0.55, 0.75), "chest", True)
    for s, side in ((-1, "L"), (1, "R")):
        bone("wing." + side, (0.2 * s, -0.05, 0.6), (0.65 * s, 0.05, 0.62), "chest")
        bone("wingtip." + side, (0.65 * s, 0.05, 0.62), (0.98 * s, 0.15, 0.6), "wing." + side, True)
        bone("foot." + side, (0.08 * s, 0.45, 0.25), (0.08 * s, 0.62, 0.12), "hips")

bpy.ops.object.mode_set(mode='OBJECT')

# bind: heat weights; envelopes if that fails (some meshes have holes)
bpy.ops.object.select_all(action='DESELECT')
mesh.select_set(True); arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
weighted = sum(1 for v in mesh.data.vertices if len(v.groups) > 0)
if weighted < len(mesh.data.vertices) * 0.9:
    print("HEAT FAILED", weighted, len(mesh.data.vertices), "-> nearest-bone weights")
    mesh.vertex_groups.clear()
    # nearest bone segment, softly blended with the next nearest
    bones = [(b.name, b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones if b.name != "root"]
    groups = {n: mesh.vertex_groups.new(name=n) for n, _, _ in bones}
    for v in mesh.data.vertices:
        p = v.co
        ds = []
        for n, h, t in bones:
            ab = t - h; u = max(0.0, min(1.0, (p - h).dot(ab) / max(ab.length_squared, 1e-9)))
            ds.append(((p - (h + ab * u)).length, n))
        ds.sort()
        d0, n0 = ds[0]; d1, n1 = ds[1]
        w1 = max(0.0, 1.0 - (d1 - d0) / 0.04) * 0.5
        groups[n0].add([v.index], 1.0 - w1, 'REPLACE')
        if w1 > 0.01:
            groups[n1].add([v.index], w1, 'REPLACE')

# ---------------------------------------------------------------- animation
scene = bpy.context.scene
scene.render.fps = 24
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')
pb = arm.pose.bones
for p in pb:
    p.rotation_mode = 'XYZ'


def has(n):
    return n in pb


def key(action_name, frames, fn):
    """Make an action: fn(t 0..1) sets the pose; keyed at every 2nd frame over [frames]."""
    act = bpy.data.actions.new(action_name)
    arm.animation_data_create()
    arm.animation_data.action = act
    for p in pb:
        p.rotation_euler = (0, 0, 0); p.location = (0, 0, 0); p.scale = (1, 1, 1)
    for f in range(0, frames + 1, 2):
        for p in pb:
            p.rotation_euler = (0, 0, 0); p.location = (0, 0, 0); p.scale = (1, 1, 1)
        fn(f / frames)
        for p in pb:
            p.keyframe_insert("rotation_euler", frame=f + 1)
            p.keyframe_insert("location", frame=f + 1)
            p.keyframe_insert("scale", frame=f + 1)
    act.use_fake_user = True
    trk = arm.animation_data.nla_tracks.new(); trk.name = action_name
    trk.strips.new(action_name, 1, act)
    arm.animation_data.action = None
    return act


def rot(n, x=0.0, y=0.0, z=0.0):
    if has(n):
        e = pb[n].rotation_euler
        pb[n].rotation_euler = (e[0] + x, e[1] + y, e[2] + z)


def up(n, dz):
    if has(n):
        pb[n].location = (pb[n].location[0], pb[n].location[1] + dz, pb[n].location[2])   # along the bone (Y)


S = math.sin; TAU = math.tau

# ---------------------------------------------------------------- personality: their own idle, walk, and a fidget
# (a little something they do now and then standing about). OV[name] -> fn(t) (walks: fn(t, big)).
OV = {}
if WHO == "carl":                                   # vain: chin up, a prance; flicks his hair
    def _i(t):
        rot("neck", x=-0.22 + 0.03 * S(t * TAU)); rot("head", x=0.12, z=0.1 * S(t * TAU * 0.5)); rot("tail", z=0.35 * S(t * TAU))
    def _w(t, big=1.0):
        a = S(t * TAU)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("frontupper." + side, x=0.55 * big * a * s_ - 0.1 * big); rot("backupper." + side, x=-0.35 * big * a * s_)
            rot("frontlower." + side, x=-0.85 * big * max(0.0, S(t * TAU + (0 if s_ > 0 else math.pi))))   # high-stepping
            rot("backlower." + side, x=0.4 * big * max(0.0, -S(t * TAU + (0 if s_ > 0 else math.pi))))
        rot("neck", x=-0.25 + 0.05 * S(t * TAU * 2)); rot("head", x=0.12); rot("hips", y=0.06 * big * a); rot("tail", z=0.5 * a)
    def _f(t):                                      # the hair flip: dip, then a big toss to the side and back
        k = S(min(1.0, t * 1.4) * math.pi)
        rot("neck", x=0.25 * S(min(1.0, t * 4.0) * math.pi) - 0.45 * k, z=0.5 * S(t * TAU) * k)
        rot("head", z=0.6 * S(t * TAU) * k, x=0.2 * k); rot("tail", z=0.6 * S(t * TAU * 2))
    OV = {"idle": _i, "walk": _w, "fidget": _f}
elif WHO == "casey":                                # drunk: sways, lolls; the legs don't quite agree; hiccups
    def _i(t):
        rot("root", z=0.07 * S(t * TAU), y=0.05 * S(t * TAU * 0.5))
        rot("neck", x=0.3 + 0.12 * S(t * TAU * 0.5 + 1.0), z=0.2 * S(t * TAU * 0.5)); rot("head", z=0.25 * S(t * TAU * 0.5 + 2.0))
        for side, s_ in (("L", 1), ("R", -1)):
            rot("frontupper." + side, z=0.12 * s_ + 0.05 * S(t * TAU)); rot("backupper." + side, z=0.1 * s_)
        rot("tail", z=0.2 * S(t * TAU * 0.5))
    def _w(t, big=1.0):
        a = S(t * TAU)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("frontupper." + side, x=0.45 * big * a * s_, z=0.15 * s_ * S(t * TAU * 0.5)); rot("backupper." + side, x=-0.4 * big * a * s_)
            rot("frontlower." + side, x=-0.4 * big * max(0.0, S(t * TAU + (0 if s_ > 0 else math.pi))))
            rot("backlower." + side, x=0.5 * big * max(0.0, -S(t * TAU + (0 if s_ > 0 else math.pi + 0.7))))   # out of step
        rot("root", z=0.12 * S(t * TAU * 0.5)); rot("neck", x=0.35 + 0.15 * S(t * TAU), z=0.2 * S(t * TAU * 0.5))
        rot("head", z=0.3 * S(t * TAU * 0.5 + 1.0)); rot("tail", z=0.3 * a)
    def _f(t):                                      # *hic!*: a jolt that runs through him, then the sway again
        j = math.exp(-((t - 0.3) * 14.0) ** 2)
        rot("root", x=-0.18 * j, z=0.07 * S(t * TAU)); rot("neck", x=-0.5 * j + 0.3, z=0.2 * S(t * TAU))
        rot("head", x=-0.3 * j); rot("tail", x=0.6 * j)
        if has("root"): pb["root"].location = (0, 0, 0.05 * j)
    OV = {"idle": _i, "walk": _w, "fidget": _f}
elif WHO == "alf":                                  # laid back: nodding to a beat only he can hear
    def _i(t):
        b = S(t * TAU * 4)                          # (four beats a loop)
        rot("neck", x=0.12 * max(0.0, b)); rot("head", x=0.18 * max(0.0, b), z=0.12 * S(t * TAU))
        rot("root", z=0.04 * S(t * TAU * 2)); rot("tail", z=0.3 * S(t * TAU * 4))
    def _w(t, big=1.0):
        a = S(t * TAU)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("frontupper." + side, x=0.32 * big * a * s_); rot("backupper." + side, x=-0.32 * big * a * s_)
            rot("frontlower." + side, x=-0.35 * big * max(0.0, S(t * TAU + (0 if s_ > 0 else math.pi))))
            rot("backlower." + side, x=0.35 * big * max(0.0, -S(t * TAU + (0 if s_ > 0 else math.pi))))
        rot("neck", x=0.1 * S(t * TAU * 2) + 0.08); rot("head", z=0.15 * S(t * TAU)); rot("root", z=0.06 * a)
        if has("root"): pb["root"].location = (0, 0, 0.015 * abs(S(t * TAU * 2)))   # a loose bounce
    def _f(t):                                      # eyes shut, head rolling round with the music
        rot("neck", x=0.2 * S(t * TAU * 2), z=0.35 * S(t * TAU)); rot("head", z=0.4 * S(t * TAU + 1.0), x=-0.2)
        rot("root", z=0.08 * S(t * TAU)); rot("tail", z=0.5 * S(t * TAU * 4))
    OV = {"idle": _i, "walk": _w, "fidget": _f}
elif WHO == "cheeks":                               # the boss: wings on hips, chest out; a pigeon strut; orders
    def _akimbo():
        for side, s_ in (("L", 1), ("R", -1)):
            rot("upperarm." + side, y=-0.6 * s_, z=0.3 * s_); rot("forearm." + side, x=-0.9)
    def _i(t):
        _akimbo(); rot("chest", x=-0.15 + 0.03 * S(t * TAU)); rot("head", x=-0.1, z=0.25 * S(t * TAU * 0.5))
        rot("tail", z=0.2 * S(t * TAU))
    def _w(t, big=1.0):
        a = S(t * TAU)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("thigh." + side, x=-0.5 * big * a * s_); rot("shin." + side, x=0.5 * big * max(0.0, -S(t * TAU + (0 if s_ > 0 else math.pi) - 0.6)))
        _akimbo()
        rot("chest", x=-0.18); rot("head", x=0.25 * S(t * TAU * 2)); rot("hips", z=0.1 * big * a)    # the head bob
    def _f(t):                                      # "YOU! Yes, YOU!": a wing jabbed out, head forward
        k = S(min(1.0, t * 1.5) * math.pi)
        rot("upperarm.R", x=-1.3 * k, y=0.2); rot("forearm.R", x=-0.1 * k)
        rot("upperarm.L", y=-0.6, z=0.3); rot("forearm.L", x=-0.9)
        jab = abs(S(t * TAU * 3)) * k
        rot("chest", x=0.2 * jab - 0.1); rot("head", x=0.35 * jab)
    OV = {"idle": _i, "walk": _w, "fidget": _f}
elif WHO == "gomez":                                # hunched over the barrel, paws out to the warmth
    def _i(t):
        rub = S(t * TAU * 3)
        rot("chest", x=0.3); rot("head", x=-0.15, z=0.1 * S(t * TAU))
        for side, s_ in (("L", 1), ("R", -1)):
            rot("upperarm." + side, x=-0.9, y=0.25 * s_); rot("forearm." + side, x=-0.6, y=0.15 * s_ * rub)
        rot("tail", z=0.15 * S(t * TAU))
    def _w(t, big=1.0):
        a = S(t * TAU)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("thigh." + side, x=-0.3 * big * a * s_); rot("shin." + side, x=0.35 * big * max(0.0, -S(t * TAU + (0 if s_ > 0 else math.pi) - 0.6)))
            rot("upperarm." + side, x=0.15 * big * -a * s_ - 0.1, z=0.1 * s_); rot("forearm." + side, x=-0.4)
        rot("chest", x=0.35); rot("head", x=-0.2, z=0.05 * a); rot("hips", z=0.06 * a)   # the shuffle
    def _f(t):                                      # a good scratch behind the ear
        k = S(min(1.0, t * 1.6) * math.pi)
        sc = S(t * TAU * 8) * k
        rot("upperarm.R", x=-1.6 * k, y=-0.4 * k, z=0.3 * sc); rot("forearm.R", x=-1.2 * k + 0.25 * sc)
        rot("head", z=-0.35 * k, x=0.1 * k); rot("chest", x=0.2, z=-0.1 * k); rot("tail", z=0.5 * S(t * TAU * 6) * k)
    OV = {"idle": _i, "walk": _w, "fidget": _f}
elif WHO == "ram":                                  # old: bent over, a small tremble, slow small steps; listening
    def _i(t):
        rot("chest", x=0.35 + 0.015 * S(t * TAU * 7)); rot("head", x=-0.25, z=0.1 * S(t * TAU * 0.5))
        for side, s_ in (("L", 1), ("R", -1)):
            rot("upperarm." + side, x=-0.3, y=0.15 * s_); rot("forearm." + side, x=-0.5)
    def _w(t, big=1.0):
        a = S(t * TAU)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("thigh." + side, x=-0.22 * big * a * s_); rot("shin." + side, x=0.25 * big * max(0.0, -S(t * TAU + (0 if s_ > 0 else math.pi) - 0.6)))
            rot("upperarm." + side, x=-0.3, y=0.15 * s_); rot("forearm." + side, x=-0.5)
        rot("chest", x=0.4); rot("head", x=-0.3, z=0.04 * a); rot("hips", z=0.05 * a)
    def _f(t):                                      # a hoof cupped to her ear: "...the chimes, dearie."
        k = S(min(1.0, t * 1.8) * math.pi * 0.5) * (1.0 - max(0.0, t - 0.8) * 5.0)
        rot("upperarm.L", x=-1.3 * k, y=-0.6 * k); rot("forearm.L", x=-1.5 * k)
        rot("head", z=0.35 * k, x=-0.2); rot("chest", x=0.3, z=0.1 * k)
    OV = {"idle": _i, "walk": _w, "fidget": _f}
elif WHO == "rat":                                  # the worker: a trudge; a stretch of the back, a wipe of the brow
    def _w(t, big=1.0):
        a = S(t * TAU)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("thigh." + side, x=-0.4 * big * a * s_); rot("shin." + side, x=0.5 * big * max(0.0, -S(t * TAU + (0 if s_ > 0 else math.pi) - 0.6)))
            rot("upperarm." + side, x=0.25 * big * -a * s_); rot("forearm." + side, x=-0.3)
        rot("chest", x=0.2); rot("head", x=0.1, z=0.05 * a); rot("hips", z=0.1 * a); rot("tail", z=0.4 * a)
    def _f(t):
        if t < 0.5:                                 # hands on the small of his back, leaning back
            k = S(t * 2.0 * math.pi)
            for side, s_ in (("L", 1), ("R", -1)):
                rot("upperarm." + side, x=0.5 * k, y=0.6 * s_ * k); rot("forearm." + side, x=-1.0 * k)
            rot("chest", x=-0.35 * k); rot("head", x=-0.3 * k)
        else:                                       # and a wipe of the brow
            k = S((t - 0.5) * 2.0 * math.pi)
            rot("upperarm.R", x=-1.5 * k, y=-0.3 * k); rot("forearm.R", x=-1.3 * k, z=0.4 * S(t * TAU * 3) * k)
            rot("head", x=-0.1 * k)
    OV = {"walk": _w, "fidget": _f}
elif WHO == "ratkid":                               # bouncy: can't keep still
    def _i(t):
        b = abs(S(t * TAU * 2))
        if has("hips"): pb["hips"].location = (0, 0.04 * b, 0)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("thigh." + side, x=-0.2 * b); rot("shin." + side, x=0.35 * b); rot("upperarm." + side, y=-0.4 * s_ * b)
        rot("head", z=0.2 * S(t * TAU)); rot("tail", z=0.6 * S(t * TAU * 2))
    def _w(t, big=1.0):                             # a skip
        a = S(t * TAU)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("thigh." + side, x=-0.65 * big * a * s_); rot("shin." + side, x=0.7 * big * max(0.0, -S(t * TAU + (0 if s_ > 0 else math.pi) - 0.6)))
            rot("upperarm." + side, x=0.6 * big * -a * s_, y=-0.3 * s_)
        if has("hips"): pb["hips"].location = (0, 0.06 * big * abs(S(t * TAU)), 0)
        rot("head", z=0.1 * a); rot("tail", z=0.6 * a)
    def _f(t):                                      # a spin and a "ta-da"
        rot("root", z=TAU * min(1.0, t * 1.6))
        k = S(min(1.0, max(0.0, t * 1.6 - 0.6)) * math.pi)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("upperarm." + side, x=-1.2 * k, y=-0.6 * s_ * k)
    OV = {"idle": _i, "walk": _w, "fidget": _f}
elif WHO == "belton":                               # the strongman: a double-biceps flex
    def _f(t):
        k = S(min(1.0, t * 1.5) * math.pi * 0.5) * (1.0 - max(0.0, t - 0.8) * 5.0)
        pump = 0.1 * S(t * TAU * 3) * k
        for side, s_ in (("L", 1), ("R", -1)):
            rot("upperarm." + side, x=-0.3 * k, y=-1.3 * s_ * k); rot("forearm." + side, x=-1.6 * k - pump)
        rot("chest", x=-0.15 * k); rot("head", x=-0.15 * k, z=0.2 * S(t * TAU))
        rot("jiggle", x=0.3 * S(t * TAU * 4))
    OV = {"fidget": _f}
elif WHO in ("cat_frantic", "cat_honey"):          # a lick of the paw, a wipe over the ear
    def _f(t):
        k = S(min(1.0, t * 1.5) * math.pi * 0.5) * (1.0 - max(0.0, t - 0.8) * 5.0)
        lick = S(t * TAU * 6) * k
        rot("upperarm.R", x=-1.2 * k, y=-0.2 * k); rot("forearm.R", x=-1.4 * k + 0.2 * lick)
        rot("head", x=0.3 * k + 0.1 * lick, z=-0.2 * k); rot("tail", z=0.6 * S(t * TAU * 2))
    OV = {"fidget": _f}
elif WHO == "badger":                               # a big lick of his ice cream, eyes shut, bliss
    def _f(t):
        k = S(min(1.0, t * 1.5) * math.pi * 0.5) * (1.0 - max(0.0, t - 0.8) * 5.0)
        lick = S(t * TAU * 4) * k
        rot("upperarm.R", x=-1.1 * k, y=-0.25 * k); rot("forearm.R", x=-1.3 * k)
        rot("head", x=-0.25 * k + 0.12 * lick, z=-0.15 * k); rot("chest", x=-0.08 * k)
    OV = {"fidget": _f}
elif WHO == "yak":                                  # a slow shake of the shaggy head; the bells ring
    def _f(t):
        k = S(t * math.pi)
        rot("head", z=0.35 * S(t * TAU * 2.5) * k, x=0.15 * k); rot("neck", z=0.15 * S(t * TAU * 2.5) * k)
        rot("tail", z=0.5 * S(t * TAU * 3))
    OV = {"fidget": _f}
elif WHO == "bear":                                 # a slow, satisfying belly scratch
    def _f(t):
        k = S(min(1.0, t * 1.5) * math.pi * 0.5) * (1.0 - max(0.0, t - 0.8) * 5.0)
        sc = S(t * TAU * 5) * k
        rot("upperarm.R", x=-0.4 * k, y=0.3 * k); rot("forearm.R", x=-1.0 * k + 0.3 * sc)
        rot("chest", x=-0.2 * k); rot("head", x=-0.3 * k, z=0.15 * S(t * TAU))
    OV = {"fidget": _f}
elif WHO == "herder":                               # a puff on his pipe
    def _f(t):
        k = S(min(1.0, t * 1.5) * math.pi * 0.5) * (1.0 - max(0.0, t - 0.8) * 5.0)
        rot("upperarm.L", x=-1.0 * k, y=-0.3 * k); rot("forearm.L", x=-1.4 * k)
        rot("head", x=-0.15 * k); rot("chest", x=-0.1 * k + 0.05 * S(t * TAU * 2))
    OV = {"fidget": _f}
elif WHO == "medusa":                               # a toss of the snakes, a hiss
    def _f(t):
        k = S(t * math.pi)
        rot("head", z=0.5 * S(t * TAU * 1.5) * k, x=0.3 * k); rot("chest", y=0.2 * S(t * TAU) * k)
        rot("upperarm.R", x=-0.9 * k); rot("forearm.R", x=-0.6 * k); rot("tail", y=0.6 * S(t * TAU * 2))
    OV = {"fidget": _f}
elif WHO == "walter":                               # smoothing down his feathers with a flipper
    def _f(t):
        k = S(min(1.0, t * 1.5) * math.pi * 0.5) * (1.0 - max(0.0, t - 0.8) * 5.0)
        sw = S(t * TAU * 3) * k
        rot("upperarm.L", x=-0.4 * k, z=-0.6 * k + 0.25 * sw); rot("head", x=0.35 * k, z=0.25 * k)
        rot("chest", z=0.1 * k)
    OV = {"fidget": _f}
if kind in ("biped", "rear"):
    def idle(t):
        rot("chest", x=0.04 * S(t * TAU)); rot("head", z=0.18 * S(t * TAU * 0.5), x=0.05 * S(t * TAU))
        for side, s in (("L", -1), ("R", 1)):
            rot("upperarm." + side, x=0.06 * S(t * TAU + s), y=0.04 * s * S(t * TAU))
        rot("tail", z=0.3 * S(t * TAU))
        if has("chest"): pb["chest"].scale = (1 + 0.015 * S(t * TAU), 1, 1 + 0.015 * S(t * TAU))

    def walk(t, big=1.0):
        a = S(t * TAU)
        for side, s in (("L", 1), ("R", -1)):
            sw = a * s
            rot("thigh." + side, x=-0.45 * big * sw)
            rot("shin." + side, x=0.55 * big * max(0.0, -S(t * TAU * 1 + (0 if s > 0 else math.pi) - 0.6)))
            rot("foot." + side, x=0.2 * big * sw)
            rot("upperarm." + side, x=0.4 * big * -sw)
            rot("forearm." + side, x=-0.25 * big)
        rot("hips", z=0.12 * big * a, y=0.06 * big * a)
        rot("chest", z=-0.14 * big * a, x=0.05 * big)
        rot("head", z=0.07 * big * a)
        rot("tail", z=0.35 * a)
        if has("hips"): pb["hips"].location = (0, 0.02 * big * abs(S(t * TAU)), 0)

    def act(t):                                     # a punch (Belton, the bear) / a big gesture (everyone else)
        k = S(min(1.0, t * 2.2) * math.pi)
        rot("upperarm.R", x=-1.4 * k, z=-0.3 * k); rot("forearm.R", x=-0.6 * (1 - k))
        rot("chest", z=-0.15 * k, x=0.06 * k); rot("head", z=0.12 * k)
        rot("upperarm.L", x=0.4 * k)
    if WHO == "ralph":                           # hands in his pockets, a swagger; the finger comes out; then he LAUGHS
        POCKET = 2.3                             # (the model's left hand is up, flipping the bird: tuck it away)
        def pockets():
            rot("upperarm.L", x=0.15, y=0.0, z=POCKET * 0.55); rot("forearm.L", x=0.0, z=0.7)
            rot("upperarm.R", z=0.25); rot("forearm.R", z=0.5)
        def idle(t):
            pockets()
            rot("chest", x=-0.05 + 0.03 * S(t * TAU), y=0.05 * S(t * TAU * 0.5)); rot("head", z=0.15 * S(t * TAU * 0.5), x=-0.1)
        def walk(t, big=1.0):
            a = S(t * TAU)
            for side, s_ in (("L", 1), ("R", -1)):
                sw = a * s_
                rot("thigh." + side, x=-0.4 * big * sw)
                rot("shin." + side, x=0.5 * big * max(0.0, -S(t * TAU + (0 if s_ > 0 else math.pi) - 0.6)))
            pockets()
            rot("hips", z=0.15 * big * a, y=0.1 * big * a)                  # a cocky swagger
            rot("chest", z=-0.18 * big * a, x=-0.08); rot("head", z=0.1 * big * a, x=-0.12)
        def act(t):                                  # out comes the finger (the model's own pose), jabbed
            k = S(min(1.0, t * 3.0) * math.pi * 0.5)
            rot("upperarm.L", z=POCKET * 0.55 * (1.0 - k), x=0.15 * (1.0 - k) + 0.2 * S(t * TAU * 3) * k)
            rot("forearm.L", z=0.7 * (1.0 - k))
            rot("upperarm.R", z=0.25); rot("forearm.R", z=0.5)
            rot("chest", x=-0.1 * k); rot("head", x=-0.15 * k)
        def laugh(t):                                # doubled over, shaking, slapping his knee
            k = S(min(1.0, t * 4.0) * math.pi * 0.5)
            shake = S(t * TAU * 7)
            rot("chest", x=0.55 * k + 0.08 * shake); rot("head", x=-0.3 * k + 0.12 * shake, z=0.08 * S(t * TAU * 3))
            rot("upperarm.L", x=0.6 * k, z=-0.3); rot("forearm.L", x=-0.5)
            rot("upperarm.R", x=0.8 * k + 0.35 * S(t * TAU * 3.5), z=0.2); rot("forearm.R", x=-0.4)
            for side in ("L", "R"):
                rot("thigh." + side, x=-0.2 * k); rot("shin." + side, x=0.35 * k)
            if has("hips"): pb["hips"].location = (0, -0.03 * k + 0.012 * shake, 0)
        key("laugh", 48, laugh)
    if WHO == "herder":                          # the jui jui herder: up goes the stick, WHACK
        def act(t):
            up = S(min(1.0, t / 0.45) * math.pi * 0.5)                   # wind up over his head...
            down = S(max(0.0, min(1.0, (t - 0.45) / 0.15)) * math.pi * 0.5)  # ...and bring it down hard
            k = up * (1.0 - down)
            rot("upperarm.R", x=-2.5 * k - 0.9 * down, z=-0.2)
            rot("forearm.R", x=-0.7 * k)
            rot("chest", x=-0.2 * k + 0.3 * down, z=-0.1 * k); rot("head", x=-0.15 * k + 0.15 * down)
            rot("upperarm.L", x=0.3 * k - 0.3 * down)
            for side in ("L", "R"):
                rot("thigh." + side, x=-0.15 * down); rot("shin." + side, x=0.25 * down)
    if WHO == "belton":                          # swinging along behind the stride
        _idle0, _walk0 = idle, walk
        def idle(t):
            _idle0(t); rot("jiggle", x=0.12 * S(t * TAU * 2 + 0.6), z=0.08 * S(t * TAU + 1.2))
        def walk(t, big=1.0):
            _walk0(t, big); rot("jiggle", x=0.35 * big * S(t * TAU * 2 - 1.1), z=0.3 * big * S(t * TAU - 1.4))
    key("idle", 48, OV.get("idle", idle)); key("walk", 24, OV.get("walk", walk)); key("run", 16, lambda t: OV.get("walk", walk)(t, 1.5)); key("act", 20, act)
    if "fidget" in OV: key("fidget", 48, OV["fidget"])
elif kind == "quad":
    def idle(t):
        rot("neck", x=0.06 * S(t * TAU)); rot("head", z=0.15 * S(t * TAU * 0.5)); rot("tail", z=0.45 * S(t * TAU * 2))
        if has("chest"): pb["chest"].scale = (1 + 0.012 * S(t * TAU), 1, 1 + 0.012 * S(t * TAU))

    def walk(t, big=1.0):
        a = S(t * TAU)
        for side, s in (("L", 1), ("R", -1)):
            rot("frontupper." + side, x=0.4 * big * a * s); rot("backupper." + side, x=-0.4 * big * a * s)
            rot("frontlower." + side, x=-0.45 * big * max(0.0, S(t * TAU + (0 if s > 0 else math.pi))))
            rot("backlower." + side, x=0.45 * big * max(0.0, -S(t * TAU + (0 if s > 0 else math.pi))))
        rot("neck", x=0.08 * big * S(t * TAU * 2)); rot("head", x=-0.05 * big * S(t * TAU * 2))
        rot("hips", y=0.05 * big * a); rot("tail", z=0.4 * a)
    def act(t):                                     # a toss of the head
        k = S(t * math.pi)
        rot("neck", x=-0.5 * k); rot("head", x=0.3 * k, z=0.2 * S(t * TAU * 2)); rot("tail", z=0.8 * S(t * TAU * 3))
    def sit(t):                                     # plonked on his backside, swaying (Casey, drunk)
        rot("root", x=-0.5 + 0.04 * S(t * TAU))
        if has("root"): pb["root"].location = (0, 0, -0.06)
        for side in ("L", "R"):
            rot("frontupper." + side, x=0.5); rot("backupper." + side, x=-1.0); rot("backlower." + side, x=1.8)
        rot("neck", x=0.15 + 0.1 * S(t * TAU), z=0.15 * S(t * TAU * 0.5)); rot("head", z=0.25 * S(t * TAU * 0.5 + 1))
        rot("tail", z=0.3 * S(t * TAU))
    key("idle", 48, OV.get("idle", idle)); key("walk", 24, OV.get("walk", walk)); key("run", 16, lambda t: OV.get("walk", walk)(t, 1.5)); key("act", 20, act)
    if "fidget" in OV: key("fidget", 48, OV["fidget"])
    key("sit", 48, sit)
else:
    def idle(t):
        for side, s in (("L", 1), ("R", -1)):
            rot("wing." + side, y=0.15 * s * S(t * TAU)); rot("wingtip." + side, y=0.1 * s * S(t * TAU + 1))
        rot("head", z=0.2 * S(t * TAU * 0.5))
    def walk(t, big=1.0):
        a = S(t * TAU)
        rot("hips", y=0.18 * big * a); rot("chest", y=-0.08 * big * a)
        for side, s in (("L", 1), ("R", -1)):
            rot("foot." + side, x=0.5 * big * a * s); rot("wing." + side, y=0.2 * s * S(t * TAU * 2))
    def act(t):                                     # FLAP
        for side, s in (("L", 1), ("R", -1)):
            rot("wing." + side, y=0.9 * s * S(t * TAU * 3)); rot("wingtip." + side, y=0.5 * s * S(t * TAU * 3 - 0.8))
    key("idle", 48, OV.get("idle", idle)); key("walk", 24, OV.get("walk", walk)); key("run", 16, lambda t: OV.get("walk", walk)(t, 1.5)); key("act", 20, act)
    if "fidget" in OV: key("fidget", 48, OV["fidget"])

if kind == "serpent":
    def idle(t):                                    # swaying up out of her coils, like a charmed snake
        a = S(t * TAU)
        rot("spine1", y=0.08 * a); rot("spine2", y=0.1 * a, x=0.03 * S(t * TAU * 2)); rot("chest", y=0.06 * a)
        rot("head", z=0.2 * S(t * TAU * 0.5), y=-0.1 * a)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("forearm." + side, x=0.15 * S(t * TAU + s_), z=0.1 * s_ * a)
        rot("tail", y=0.4 * S(t * TAU * 1.5))
    def walk(t, big=1.0):                           # slithering: the whole body weaves
        a = S(t * TAU)
        rot("coil", z=0.15 * big * a); rot("spine1", y=0.16 * big * a, x=0.08 * big); rot("spine2", y=-0.12 * big * a)
        rot("chest", y=0.08 * big * a); rot("tail", y=0.6 * S(t * TAU + 1))
    def act(t):                                     # the spell: arms up, head back, the sky answers
        k = S(t * math.pi)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("upperarm." + side, x=-0.9 * k, y=0.3 * s_ * k); rot("forearm." + side, x=-0.5 * k)
        rot("chest", x=0.25 * k); rot("head", x=0.35 * k, z=0.15 * S(t * TAU * 3))
        rot("tail", y=0.8 * S(t * TAU * 2))
    key("idle", 48, OV.get("idle", idle)); key("walk", 24, OV.get("walk", walk)); key("run", 16, lambda t: OV.get("walk", walk)(t, 1.5)); key("act", 36, act)
    if "fidget" in OV: key("fidget", 48, OV["fidget"])

# ---------------------------------------------------------------- moves for playing them
# air: a jump (0 take-off, 0.5 tucked at the top, 1 reaching for the ground); crouch: landing;
# special: their own X move (held at its middle while gliding, played through for a head-butt).
def lunge(k):
    if has("root"): pb["root"].location = (0, 0.0, -0.06 * k)


if kind in ("biped", "rear"):
    def air(t):
        k = S(t * math.pi)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("thigh." + side, x=-0.9 * k - 0.15); rot("shin." + side, x=1.3 * k + 0.15); rot("foot." + side, x=-0.4 * k)
            rot("upperarm." + side, x=0.5 + 0.6 * k, y=-0.5 * s_ * k); rot("forearm." + side, x=0.3)
        rot("chest", x=-0.12 + 0.15 * k); rot("head", x=0.1 * k); rot("tail", x=-0.5 * k)

    def crouch(t):
        k = S(min(1.0, t * 1.5) * math.pi * 0.5) * (1.0 - t * 0.5)
        for side, s_ in (("L", 1), ("R", -1)):
            rot("thigh." + side, x=-0.8 * k); rot("shin." + side, x=1.3 * k); rot("foot." + side, x=-0.5 * k)
            rot("upperarm." + side, y=-0.4 * s_ * k)
        rot("chest", x=-0.25 * k)
        if has("hips"): pb["hips"].location = (0, -0.09 * k, 0)

    def special(t):
        k = S(min(1.0, t * 1.6) * math.pi * 0.5)                        # into the move, then hold
        shake = S(t * TAU * 4)
        if WHO == "ralph":                       # the bird, thrust right at you, and a wheezing laugh
            rot("upperarm.L", x=1.3 * k, y=0.3 * k); rot("forearm.L", x=-0.4 * k)
            rot("chest", x=-0.25 * k, y=0.08 * shake); rot("head", x=-0.35 * k, z=0.1 * shake)
            rot("upperarm.R", x=-0.3 * k, y=0.4 * k)
        elif WHO == "ram":                       # head down, horns first: the charge
            rot("chest", x=0.6 * k); rot("head", x=0.55 * k)
            for side, s_ in (("L", 1), ("R", -1)):
                rot("thigh." + side, x=(0.5 * S(t * TAU * 2) * s_) * k - 0.2 * k); rot("shin." + side, x=-0.4 * k)
                rot("upperarm." + side, x=-0.5 * k, y=-0.4 * s_ * k)
            lunge(k)
        elif WHO == "belton":                    # one-two: left jab, right haymaker
            j1 = S(min(1.0, t * 3.0) * math.pi); j2 = S(max(0.0, min(1.0, t * 2.0 - 0.6)) * math.pi)
            rot("upperarm.L", x=1.4 * j1); rot("forearm.L", x=-0.8 * (1 - j1))
            rot("upperarm.R", x=1.5 * j2, z=0.3 * j2); rot("forearm.R", x=-0.9 * (1 - j2))
            rot("chest", z=0.25 * j1 - 0.35 * j2, x=0.15); rot("head", x=0.1)
        elif WHO == "cheeks":                    # wings out, beak first: the peck dive
            for side, s_ in (("L", 1), ("R", -1)):
                rot("upperarm." + side, y=-(0.9 + 0.5 * S(t * TAU * 5)) * s_ * k)
            rot("chest", x=0.55 * k); rot("head", x=0.5 * k * (0.7 + 0.3 * shake)); rot("tail", x=-0.6 * k)
        elif WHO == "walter":                    # flop: a belly slide, flippers back
            rot("root", x=1.45 * k)
            if has("root"): pb["root"].location = (0, 0.0, 0.17 * k)    # (lifted: he's lying on his belly)
            for side, s_ in (("L", 1), ("R", -1)):
                rot("upperarm." + side, x=-0.9 * k, y=0.25 * s_ * k)
                rot("thigh." + side, x=0.4 * k)
            rot("head", x=-0.5 * k)
        else:
            rot("upperarm.R", x=1.3 * k); rot("chest", x=0.2 * k)
    key("air", 24, air); key("crouch", 12, crouch); key("special", 20, special)
    if WHO == "walter":
        def flap(t):                             # trying very hard to fly
            f = S(t * TAU * 4)
            for side, s_ in (("L", 1), ("R", -1)):
                rot("upperarm." + side, z=(0.5 + 0.7 * f) * s_, x=0.2); rot("forearm." + side, z=0.3 * f * s_)
            rot("chest", x=-0.1 + 0.05 * f); rot("head", x=-0.25)
            for side in ("L", "R"):
                rot("foot." + side, x=-0.3 * max(0.0, f))
            if has("hips"): pb["hips"].location = (0, 0.03 * max(0.0, f), 0)

        def brush(t):                            # patting the snow off his belly, a shake of the head
            p_ = S(t * TAU * 3)
            rot("chest", x=0.25); rot("head", x=0.35 + 0.1 * S(t * TAU * 1.5), z=0.25 * S(t * TAU * 1.5))
            for side, s_ in (("L", 1), ("R", -1)):
                ph = p_ if s_ > 0 else -p_
                rot("upperarm." + side, x=0.6 + 0.35 * ph, z=-0.25 * s_); rot("forearm." + side, x=0.5 + 0.3 * ph)
        key("flap", 12, flap); key("brush", 36, brush)
elif kind == "quad":
    def air(t):
        k = S(t * math.pi)
        for side in ("L", "R"):
            rot("frontupper." + side, x=-0.8 * k); rot("frontlower." + side, x=1.0 * k)
            rot("backupper." + side, x=0.8 * k); rot("backlower." + side, x=-0.5 * k)
        rot("neck", x=-0.25 * k); rot("tail", x=0.6 * k)

    def crouch(t):
        k = S(min(1.0, t * 1.5) * math.pi * 0.5) * (1.0 - t * 0.5)
        for side in ("L", "R"):
            rot("frontupper." + side, x=-0.4 * k); rot("frontlower." + side, x=0.8 * k)
            rot("backupper." + side, x=0.5 * k); rot("backlower." + side, x=-0.9 * k)
        rot("neck", x=0.25 * k)
        if has("root"): pb["root"].location = (0, 0.0, -0.07 * k)

    def special(t):
        k = S(min(1.0, t * 1.6) * math.pi * 0.5)
        if WHO == "casey":                       # up on his hind legs, front hooves flailing
            rot("root", x=-0.75 * k)
            for side, s_ in (("L", 1), ("R", -1)):
                rot("frontupper." + side, x=(-0.9 + 0.5 * S(t * TAU * 3 + s_)) * k); rot("frontlower." + side, x=1.1 * k)
                rot("backupper." + side, x=0.4 * k)
            rot("neck", x=-0.4 * k, z=0.2 * S(t * TAU * 2)); rot("tail", z=0.6 * S(t * TAU * 3))
        else:                                    # Carl, Alf: stretched out flat, flying (the glide)
            for side in ("L", "R"):
                rot("frontupper." + side, x=-1.3 * k); rot("frontlower." + side, x=0.2 * k)
                rot("backupper." + side, x=1.3 * k); rot("backlower." + side, x=-0.2 * k)
            rot("neck", x=-0.3 * k); rot("head", x=0.2 * k); rot("tail", x=0.8 * k, z=0.3 * S(t * TAU * 4))
    key("air", 24, air); key("crouch", 12, crouch); key("special", 20, special)

bpy.ops.object.mode_set(mode='OBJECT')
print("RIGGED", WHO, kind, len(arm.data.bones), "bones")
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=85,
                          export_animations=True, export_nla_strips=True, export_force_sampling=True)
