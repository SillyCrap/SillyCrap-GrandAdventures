"""Author Officer Brock's standing patrol derivative. Run from the project root:
blender -b --python-exit-code 1 -P tools/blender/brock_patrol.py
"""
import hashlib
import math
from math import cos, sin, pi, tau
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector, Quaternion

SOURCE = Path("assets/models/folk/badger.glb").resolve()
OUTPUT = SOURCE.with_name("badger_patrol.glb")
assert hashlib.sha256(SOURCE.read_bytes()).hexdigest() == "673d1d8c03f811beaebf65acca7e61d2835b1b4be9d1b89ccac2b6295755ad96"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(SOURCE))
scene = bpy.context.scene
arm = next(o for o in scene.objects if o.type == "ARMATURE")
body = next(o for o in scene.objects if o.type == "MESH" and o.find_armature() == arm)
# Capture the original one-off acting on the source rig before changing rest space.
# The arm/face channels can then be replayed without importing seated hips or legs.
preserved = {}
for action in list(bpy.data.actions):
    name = action.name.removesuffix("_rig")
    if name in ("idle", "walk", "run"):
        continue
    arm.animation_data_create()
    arm.animation_data.use_nla = False
    arm.animation_data.action = action
    start, end = action.frame_range
    frames = []
    for t in np.linspace(start, end, round((end-start)*30/scene.render.fps)+1):
        scene.frame_set(int(t), subframe=float(t % 1))
        frames.append({b.name:b.matrix_basis.to_quaternion() for b in arm.pose.bones
                       if not b.name.startswith(("root","hips","thigh","shin","foot","toe"))})
    preserved[name] = frames
arm.animation_data_clear()
arm.data.pose_position = 'REST'
scene.render.fps = 30
mesh = body.data


def ease(a, b, v):
    u = np.clip((v-a)/(b-a), 0., 1.)
    return u*u*(3.-2.*u)


# Vertical in Blender is Z. The source faces -Y. Unfold the seated leg
# below the coat hem. Keep the head, coat, belt and both cuffs together.
def torso(p):
    x, y, h = p
    a = math.radians(21)
    return Vector((x, (y-.088)*math.cos(a)+(h-.35)*math.sin(a),
                   .625 + (h-.35)*math.cos(a)-(y-.088)*math.sin(a)))


# Add real loops across the very sparse rear knees before reshaping them.
bm = bmesh.new()
bm.from_mesh(mesh)
edges = [e for e in bm.edges if min(v.co.z for v in e.verts) < .25 and
         max(v.co.z for v in e.verts) < .32 and e.calc_length() > .028]
bmesh.ops.subdivide_edges(bm, edges=edges, cuts=2, use_grid_fill=True)
bmesh.ops.triangulate(bm, faces=list(bm.faces))
bm.to_mesh(mesh)
bm.free()
mesh.update()
p, inverse = np.unique(np.array([v.co[:] for v in mesh.vertices]).round(5), axis=0, return_inverse=True)
inverse = inverse.flatten()
x, f, h = p[:, 0], -p[:, 1], p[:, 2]
q = np.array([torso(pt)[:] for pt in p])
d, radius = (f-h)*.707107, (f+h)*.707107
# The toe's lower plane was tipped up. Rotate the paw rigidly about
# the ankle. Broaden the contact patch without flattening the claws.
angle = math.radians(27.)
sole = np.cos(angle)*h - np.sin(angle)*f
foot = np.column_stack((x, .17-np.cos(angle)*f-np.sin(angle)*h, sole+.077))
leg = ease(-.15, -.015, d) * (1.-ease(.267,.299,h)) * ease(.048,.102,abs(x))
# Treat the cuff and paw as one. Use the original knee cross section,
# carried back over the paw, to give the trouser leg some taper.
knee = np.column_stack((x, .142-radius, .192-1.67*d))
boot = ease(-.045,.046,d)
lower = (1-boot[:, None])*knee + boot[:, None]*foot
q += leg[:, None]*(lower-q)
q[:, 2] = np.where(q[:, 2]<.026, .026*ease(.001,.026,q[:, 2]), q[:, 2])
# Redistribute stretched edge loops over the back of the thigh. A welded
# index is used so both sides of every UV seam move by the same amount.
links = inverse[np.array([e.vertices[:] for e in mesh.edges])]
links = np.unique(np.vstack([links, links[:, ::-1]]), axis=0)
i, j = links.T
blend = .4*ease(-.24,-.10,d)*(1.-ease(-.035,.02,d))*(1.-ease(.23,.28,h))*ease(.03,.095,abs(x))
for _ in range(14):
    means = np.zeros_like(q)
    np.add.at(means, i, q[j])
    means /= np.maximum(1,np.bincount(i, minlength=len(q)))[:, None]
    q += blend[:, None]*(means-q)
HEIGHT = float(q[:, 2].max())
q /= HEIGHT
# Bring the rear of the formerly seated thighs down under the pelvis.
# Broaden the back of each thigh progressively, retaining the original
# boot/cuff profile, vent, and crotch. Keep the UV splits welded.
level = q[:, 2]
mid = ease(.08, .31, level) * (1.-ease(.318, .407, level))
flesh = mid * ease(.025, .089, np.abs(q[:, 0]))
q[:, 1] += flesh * (.055 + .028 * ease(-.125, -.022, q[:, 1])) * (1.-ease(.01,.085,q[:,1]))
q[:, 1] -= .049 * ease(.06,.159,q[:,1]) * (1.-ease(.334,.395,level))
q[:, 0] += flesh * .21 * (q[:, 0] - np.sign(q[:, 0])*.14)
# Soften the sharp fold where the old seat met the trouser legs.
relax = .32 * ease(.22,.305,level)*(1.-ease(.325,.39,level))*ease(.018,.07,abs(q[:,0]))
degrees = np.maximum(1, np.bincount(i, minlength=len(q)))[:, None]
for _ in range(16):
    sums = np.zeros_like(q)
    np.add.at(sums, i, q[j])
    q += relax[:,None]*(sums/degrees-q)


# Repaint the complete lower chain from actual standing positions, not
# the old thigh heads in front of the seated belly. Preserve uniform islands.
HIP, KNEE, ANKLE = .418, .235, .065
# Keep the officer's arm weights all the way down to his cuffs. Diffuse
# on actual mesh adjacency, so his hands never get sewn to the waist.
weights = np.zeros((len(q), len(body.vertex_groups)))
names = [g.name for g in body.vertex_groups]
for v, vi in zip(mesh.vertices, inverse):
    v.co = q[vi]
    for g in v.groups:
        weights[vi,g.group] = g.weight
weights /= np.maximum(1.e-8,weights.sum(axis=1,keepdims=True))
lateral = ease(.012,.089,abs(q[:,0]))
limb = (1.-ease(.288,.439,level)) * lateral
limb *= 1.-ease(.047,.126,q[:,1]) * ease(.245,.325,level)
shin = 1.-ease(KNEE-.077,KNEE+.077,level)
paw = 1.-ease(.085,.165,level)
toe = ease(.044,.121,-q[:,1])
upper = ease(.421,.487,level)
# The old seated thigh influenced the belt, back and some vertices in
# the forearm. Transfer those weights to the nearest torso segment.
for idx, group in enumerate(names):
    if group.startswith(("thigh", "shin", "foot", "toe_pad")):
        weights[:, names.index("spine")] += weights[:, idx]
        weights[:, idx] = 0.
weights *= upper[:, None]
weights[:,names.index("hips")] += (1.-limb)*(1.-upper)
for side,mask in [(".L", x<0),(".R", x>=0)]:
    for bone,w in [("thigh",1.-shin),("shin",shin*(1.-paw)),
                   ("foot",shin*paw*(1.-toe)),("toe_pad",shin*paw*toe)]:
        weights[:,names.index(bone+side)] += mask*limb*w*(1.-upper)
# Soften abrupt transitions left by the original baked seated mesh.
soft = .53*ease(.058,.123,level)*(1.-ease(.61,.745,level))
for _ in range(13):
    means = np.zeros_like(weights)
    np.add.at(means,i,weights[j])
    weights += soft[:,None]*(means/degrees - weights)
# Retain smooth normals across imported UV splits, including new loops.
normals = np.zeros_like(q)
for poly in mesh.polygons:
    normals[inverse[list(poly.vertices)]] += np.array(poly.normal)*poly.area
normals /= np.maximum(np.linalg.norm(normals,axis=1),1.e-10)[:,None]
mesh.normals_split_custom_set_from_vertices(normals[inverse].tolist())

bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
bones = arm.data.edit_bones
original = {b.name:(b.head.copy(), b.tail.copy()) for b in bones}
for b in bones:
    b.use_connect = False
for b in bones:
    if b.name != 'root':
        b.head, b.tail = (torso(c)/HEIGHT for c in original[b.name])
bones["hips"].head = Vector((0,0,HIP))
bones["hips"].tail = bones["spine"].head
for side, sign in [(".L",-1),(".R",1)]:
    sx = .141*sign
    chain = [(sx,0,HIP),(sx,-.031,KNEE),(sx,.007,ANKLE),(sx,-.074,.037),(sx,-.155,.032)]
    for k, name in enumerate(["thigh","shin","foot","toe_pad"]):
        b = bones[name+side]
        b.head, b.tail, b.roll = chain[k], chain[k+1], 0
bpy.ops.object.mode_set(mode='OBJECT')
arm.data.pose_position = 'POSE'
for b in arm.pose.bones:
    b.matrix_basis = Matrix.Identity(4)
    b.rotation_mode = 'QUATERNION'
print("Standing mesh", len(mesh.vertices), "height", HEIGHT, "foot min", q[:,2].min())

def export():
    bpy.ops.object.select_all(action='DESELECT')
    for ob in (arm,body):
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format='GLB', use_selection=True,
        export_yup=True, export_skins=True, export_all_influences=True, export_animations=True,
        export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_frame_range=False,
        export_optimize_animation_size=True,export_image_format='AUTO')


def turn(bone, axis, angle):
    # Author anatomically in rest space, independent of the local bone roll.
    local = arm.data.bones[bone].matrix_local.to_3x3().inverted() @ Vector(axis)
    pb[bone].rotation_quaternion = Quaternion(local, angle) @ pb[bone].rotation_quaternion


def leg_pose(side, phase, bounce, fast, moving, sway):
    # 0.66 body heights per walk cycle. Constant ground speed through stance,
    # then toe release, heel recovery, and a softened reach before touchdown.
    contact = .40 if fast else .54
    stride = (1.03 if fast else .66) if moving else 0.
    sweep = .5 * stride * contact
    u = float(np.clip((phase-contact)/(1-contact), 0., 1.))
    forward = sweep - phase*stride + stride*u*u*(3.-2.*u)
    lift = (.113 if fast else .065)*sin(pi*u)**2 if moving else 0.
    pitch = -.26 * sin(tau*u)*sin(pi*u) if moving else 0.
    a, b, c = ("thigh"+side, "shin"+side, "foot"+side)
    upper, lower = (arm.data.bones[k].length for k in (a,b))
    # Solve the lateral shift as well. An ankle locked only in the
    # sagittal plane would slide sideways with the officer's hips.
    drop = HIP + bounce-ANKLE-lift
    bank = math.atan2(sway, drop)
    target = Vector((forward-.007, math.hypot(drop, sway)))
    dist = min(target.length, upper+lower-.0001)
    along = math.atan2(target.x,target.y)
    thigh = along + math.acos(np.clip((upper**2 + dist**2 - lower**2)/(2*upper*dist),-1.,1.))
    shin = along - math.acos(np.clip((lower**2 + dist**2 - upper**2)/(2*lower*dist),-1.,1.))
    da = thigh - math.atan2(.031,HIP-KNEE)
    db = shin - math.atan2(-.038,KNEE-ANKLE)
    turn(a, (1,0,0), -da)
    turn(a, (0,1,0), bank)
    turn(b, (1,0,0), da-db)
    turn(c, (1,0,0), pitch)
    turn(c, (0,1,0), -bank)
    turn(c, (1,0,0), db)
    turn("toe_pad"+side, (1,0,0), -.52*pitch)


pb = arm.pose.bones
data = arm.animation_data_create()
data.use_nla = True
for name, count in [("idle",60), ("walk",30), ("run",20)] + [(k,len(v)-1) for k,v in preserved.items()]:
    action = bpy.data.actions.new("Brock_"+name)
    data.action = action
    moving, fast = name in ("walk","run"), name=="run"
    prev = {}
    for t in range(count+1):
        scene.frame_set(t)
        for b in pb:
            b.matrix_basis = Matrix.Identity(4)
        u = (t % count)/count
        a = tau*u
        bounce = sway = 0.
        if moving:
            sway = -.016*sin(a-.05)
            bounce = (-.055-.021*cos(2*a+.51)) if fast else (-.028-.015*cos(2*a-.30))
            pb["hips"].location = arm.data.bones["hips"].matrix_local.to_3x3().inverted() @ Vector((
                sway,0,bounce))
            turn("spine",(1,0,0),(.17 if fast else .064) + .024*cos(2*a-.5))
            turn("chest",(0,0,1),.126*cos(a-.16))
            turn("head",(0,0,1),-.092*cos(a-.29))
            turn("head",(1,0,0),-.045-.029*cos(2*a-.89))
        elif name=="idle":
            sniff = math.exp(-8*(1-cos(a-3.8)))
            turn("chest",(1,0,0),.031*sin(a))
            turn("head",(0,0,1),.155*sin(a-.35))
            turn("head",(1,0,0),.082*sniff-.026*sin(a-.51))
            turn("ear.L",(0,1,0),.19*sniff)
            turn("jaw",(1,0,0),.058*sniff)
            turn("forearm.R",(1,0,0),-.082*sin(a-.21))
        else:
            for k,quat in preserved[name][t].items():
                # Shorter reach on the standing torso keeps the fused sleeve
                # from pulling the belt along with the old seated gestures.
                if k.startswith(("upperarm", "forearm")):
                    quat = Quaternion().slerp(quat, .68)
                pb[k].rotation_quaternion = quat
        if moving or name == "idle":
            # Keep the cone hand forward. Lower the free arm off the reins
            # and swing it across the opposite step, away from the coat.
            turn("upperarm.L", (0,1,0), .22)
            turn("upperarm.L", (1,0,0), .40)
            turn("forearm.L", (1,0,0), .25 + .06*sin(a))
            turn("forearm.R", (1,0,0), -.18)
        for side, offset, sign in ((".L",0,1),(".R",.5,-1)):
            leg_pose(side,(u+offset)%1,bounce,fast,moving,sway)
            if moving:
                turn("upperarm"+side,(1,0,0),sign*(.26 if fast else .18)*cos(a-.23)*(.43 if side==".R" else 1.))
                turn("forearm"+side,(1,0,0),.07*sign*cos(a-.58))
                turn("ear"+side,(1,0,0),.092*sin(2*a-.86))
        pb["hips"].keyframe_insert("location", frame=t)
        for b in pb:
            if b.name=="root":
                continue
            qrot = b.rotation_quaternion
            if b.name in prev and qrot.dot(prev[b.name]) < 0:
                qrot.negate()
            prev[b.name] = qrot.copy()
            b.keyframe_insert("rotation_quaternion",frame=t)
    for fc in action.fcurves:
        for key in fc.keyframe_points:
            key.interpolation = "BEZIER"
    data.action = None
    track = data.nla_tracks.new()
    track.name = name
    track.strips.new(name,0,action)
    track.mute = True

def settle_weights():
    # Evaluate true armature matrices from the new actions. Project local
    # overstretch back toward the neighbouring weights, using welded indices
    # so a cuff, the coat vent and tight corners at UV seams cannot split.
    frames = []
    for track in data.nla_tracks:
        track.mute = False
        end = round(track.strips[0].frame_end)
        for frame in range(0,end+1,2):
            scene.frame_set(frame)
            frames.append([np.asarray(pb[n].matrix @ arm.data.bones[n].matrix_local.inverted())[:3,:]
                           for n in names])
        track.mute = True
    transforms = np.asarray(frames, dtype=np.float32).transpose(1,3,0,2).reshape(len(names)*4,-1)
    points = np.column_stack((q, np.ones(len(q)))).astype(np.float32)
    edges = links[i<j]
    distances = np.linalg.norm(q[edges[:,0]]-q[edges[:,1]],axis=1)
    limits = np.maximum(distances*1.76, distances+.0074)
    active = np.arange(len(q))
    posed = np.empty((len(q),len(frames),3),np.float32)
    for step in range(170):
        w = weights[active]
        w[np.arange(len(active))[:,None],w.argsort()[:,:-8]] = 0.
        w /= w.sum(axis=1)[:,None]
        weights[active] = w
        basis = w.astype(np.float32)[:,:,None]*points[active,None,:]
        posed[active] = (basis.reshape(len(active),-1) @ transforms).reshape(len(active),-1,3)
        test = np.any(np.isin(edges,active),axis=1)
        e = edges[test]
        diff = posed[e[:,0]] - posed[e[:,1]]
        bad = np.max(np.einsum("ijk,ijk->ij",diff,diff),axis=1) > limits[test]**2
        if not np.any(bad):
            break
        pair = e[bad]
        a,b = np.vstack((pair,pair[:,::-1])).T
        active = np.unique(a)
        update = np.zeros_like(weights)
        np.add.at(update,a,weights[b]-weights[a])
        weights[active] += .34*update[active]/np.bincount(a)[active,None]
    print("Weight passes",step,"outstanding safety margin edges",np.sum(bad))

settle_weights()
for v, vi in zip(mesh.vertices, inverse):
    for g in list(v.groups):
        body.vertex_groups[g.group].remove([v.index])
    row = weights[vi]
    keep = np.argsort(row)[-8:]
    for idx in keep:
        if row[idx] > 1.e-6:
            body.vertex_groups[int(idx)].add([v.index], float(row[idx]/row[keep].sum()), 'REPLACE')
mesh.update()
for track in data.nla_tracks:
    track.mute = False
scene.frame_start = 0
scene.frame_set(0)
export()
