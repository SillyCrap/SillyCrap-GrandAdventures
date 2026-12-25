"""Blender 4.3+ reproducible authoring rig, fitted to the verified corrupted Tarot #16 Mayor Chuanshan OBJ.
The source archive is immutable. Usage:
  blender --background --factory-startup --python rig_character.py -- \
    --input /path/to/Meshy_AI_Mayor_Chuanshan_20261225_texture.obj \
    --output /path/to/project/assets/characters/tarot_16_mayor_chuanshan_rigged.glb
Measured +Z-forward Y-up OBJ maps to Blender -Y-forward Z-up. The fitted fractions
describe this model only; other anatomy/poses require another inspected profile.
"""
import argparse, math, os, sys, hashlib, json
import bpy
from mathutils import Vector, Quaternion
import numpy as np

p=argparse.ArgumentParser()
p.add_argument('--input',required=True);p.add_argument('--output',required=True)
p.add_argument('--triangles',type=int,default=270000,help='Derivative triangle target (0 preserves full source topology).')
p.add_argument('--check-source',action=argparse.BooleanOptionalAction,default=True)
a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
if not os.path.isfile(a.input): raise SystemExit(f'Missing source: {a.input}')
if a.check_source:
    with open(a.input,'rb') as f: source_hash=hashlib.file_digest(f,'sha256').hexdigest()
    if source_hash!='47599163b59b486011f824a62de09c1dd9f4ebcfa5623ce008a05b611a0cf60b':
        raise SystemExit('Source differs from the visually inspected Mayor profile; fit another profile before proceeding.')
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene;s.render.fps=30
if a.input.lower().endswith('.obj'):
    # Explicit axis conversion: source +Z forward, +Y up; Blender -Y forward, +Z up.
    bpy.ops.wm.obj_import(filepath=a.input,forward_axis='NEGATIVE_Z',up_axis='Y',use_split_objects=True)
elif a.input.lower().endswith('.glb'): bpy.ops.import_scene.gltf(filepath=a.input)
else: raise SystemExit('Only OBJ or GLB accepted')
meshes=[o for o in s.objects if o.type=='MESH']
assert meshes and not any(o.type=='ARMATURE' for o in s.objects),'Expect unrigged mesh'
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:o.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
if len(meshes)>1:bpy.ops.object.join()
m=bpy.context.object;m.name='Mayor_Chuanshan_Mesh'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
vs=np.empty(len(m.data.vertices)*3,dtype=np.float32)
m.data.vertices.foreach_get('co',vs);vs=vs.reshape(-1,3)
lo=vs.min(axis=0);hi=vs.max(axis=0);span=hi-lo
print('SOURCE_BOUNDS',lo.tolist(),hi.tolist(),'VERTICES',len(vs),'FACES',len(m.data.polygons),flush=True)
# Source coordinates have known dimensions; detect accidental mirror/axis pipeline.
if not np.allclose(span,[1.902637,.898892,1.609227],atol=.002):
    raise RuntimeError(f'Unexpected source bounding dimensions: {span}')
# Preserve original source geometry + albedo. Only the exported derived runtime mesh is decimated.
if a.triangles>0 and len(m.data.polygons)>a.triangles:
    d=m.modifiers.new('UV-preserving derived mesh','DECIMATE');d.ratio=a.triangles/len(m.data.polygons)
    bpy.ops.object.modifier_apply(modifier=d.name)
    print('DERIVATIVE',len(m.data.vertices),len(m.data.polygons),flush=True)
# Place bones based on verified normalized bounds. Coordinates x, y(front=-Y), z(up).
# Front silhouette and side profile inspected: two jointed legs, large outstretched arms,
# robe, head/neck, scaled tail curling to character's right, disconnected carved staff.
def pt(f):
    return Vector(tuple(float(lo[i]+span[i]*f[i]) for i in range(3)))
bpy.ops.object.select_all(action='DESELECT')
arm_data=bpy.data.armatures.new('Armature')
arm=bpy.data.objects.new('Armature',arm_data);s.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm;arm.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.mode_set(mode='EDIT')
def bone(name,h,t,parent=None,deform=True):
    b=arm_data.edit_bones.new(name);b.head=pt(h);b.tail=pt(t);b.use_deform=deform
    if parent:b.parent=arm_data.edit_bones[parent]
    return b
bone('root',(.50,.5,.025),(.50,.5,.15),deform=False)
bone('pelvis',(.5,.54,.37),(.5,.53,.48),'root')
bone('spine',(.5,.53,.48),(.5,.53,.60),'pelvis')
bone('chest',(.5,.53,.60),(.5,.51,.71),'spine')
bone('neck',(.5,.51,.71),(.5,.37,.80),'chest')
bone('head',(.5,.37,.80),(.5,.38,.92),'neck')
for sign,side in ((1,'l'),(-1,'r')):
    fx=lambda q: .5+sign*q
    bone('clavicle_'+side,(.50,.52,.70),(fx(.12),.53,.68),'chest')
    bone('upper_arm_'+side,(fx(.12),.53,.68),(fx(.255),.52,.64),'clavicle_'+side)
    bone('forearm_'+side,(fx(.255),.52,.64),(fx(.385),.49,.63),'upper_arm_'+side)
    bone('hand_'+side,(fx(.385),.49,.63),(fx(.45),.48,.60),'forearm_'+side)
    bone('fingers_'+side,(fx(.45),.48,.60),(fx(.48),.45,.57),'hand_'+side)
    bone('thigh_'+side,(fx(.085),.54,.37),(fx(.111),.47,.18),'pelvis')
    bone('shin_'+side,(fx(.111),.47,.18),(fx(.116),.61,.065),'thigh_'+side)
    bone('foot_'+side,(fx(.116),.61,.065),(fx(.116),.35,.03),'shin_'+side)
    bone('toe_'+side,(fx(.116),.35,.03),(fx(.129),.25,.035),'foot_'+side)
    # Garment panels are continuous and should move with pelvis, not legs slicing the robe.
    bone('robe_'+side,(fx(.10),.45,.45),(fx(.16),.45,.21),'pelvis')
bone('tail_01',(.50,.72,.38),(.53,.79,.23),'pelvis')
bone('tail_02',(.53,.79,.23),(.60,.86,.12),'tail_01')
bone('tail_03',(.60,.86,.12),(.70,.90,.05),'tail_02')
bone('tail_04',(.70,.90,.05),(.79,.91,.015),'tail_03')
# Physical source staff is disconnected and should stay posture-independent in this
# first rig pass. A later author can explicitly pick it up; preserve its rest position.
bone('staff',(.10,.52,.02),(.10,.52,.46),'root',deform=False)
bpy.ops.object.mode_set(mode='OBJECT')
# Mesh and rig both transformed before parenting. Auto weights first; targeted
# geometric fallback handles non-manifold, disconnected Meshy islands if needed.
bpy.ops.object.select_all(action='DESELECT')
m.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
auto=False
try:
    result=bpy.ops.object.parent_set(type='ARMATURE_AUTO');auto='FINISHED' in result
except RuntimeError as e: print('AUTO_WEIGHT_ERROR',str(e),flush=True)
deform=[b for b in arm.data.bones if b.use_deform]
m.parent=arm
if not any(md.type=='ARMATURE' and md.object==arm for md in m.modifiers):
    md=m.modifiers.new('Armature','ARMATURE');md.object=arm
else:
    md=next(md for md in m.modifiers if md.type=='ARMATURE' and md.object==arm)
md.use_deform_preserve_volume=True
def group(name):
    return m.vertex_groups.get(name) or m.vertex_groups.new(name=name)
for b in deform:group(b.name)
staff_bone=arm.data.bones['staff'];staff_bone.use_deform=True;staff_group=group('staff')
deform=[b for b in arm.data.bones if b.use_deform]
group_index={g.index:g for g in m.vertex_groups}
pos=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',pos);pos=pos.reshape(-1,3)
norm=(pos-lo)/span
# Disconnected staff has unique x/z footprint, verified from +Z projection. Never
# assign its vertices to moving wrist, leg or clothing.
staff=(norm[:,0]<.19)&(norm[:,2]<.49)
if not 100<int(staff.sum())<len(pos)*.2: raise RuntimeError('Staff footprint failed profile validation')
all_names={b.name for b in deform}
di=[b for b in deform if b.name!='staff']
names=[b.name for b in di]
starts=np.array([list(b.head_local) for b in di]);ends=np.array([list(b.tail_local) for b in di])
seg=ends-starts
fix=[];staff_ids=np.nonzero(staff)[0].tolist()
for v in m.data.vertices:
    if staff[v.index]: continue
    ws=sum(g.weight for g in v.groups if group_index[g.group].name in all_names and group_index[g.group].name!='staff' and g.weight>1e-8)
    if ws<=1e-8:fix.append(v.index)
print('AUTO_WEIGHT_OPERATION_FINISHED',auto,'ZERO_WEIGHTS_BEFORE_FALLBACK',len(fix),flush=True)
# Preserve auto weighting where it succeeded. Fallback uses normalized weighted
# distance to inspected anatomical bone segments, never alters mesh/UV geometry.
for st in range(0,len(fix),4096):
    ids=fix[st:st+4096];coords=pos[ids]
    rel=coords[:,None,:]-starts[None,:,:]
    u=np.clip(np.sum(rel*seg[None,:,:],axis=2)/np.sum(seg*seg,axis=1)[None,:],0,1)
    dd=np.sum((rel-u[:,:,None]*seg[None,:,:])**2,axis=2)
    nearest=np.argsort(dd,axis=1)[:,:4]
    dist=np.take_along_axis(dd,nearest,axis=1)
    w=(dist+(.015*span[2])**2)**-2;w/=w.sum(axis=1,keepdims=True)
    for idx,keys,weights in zip(ids,nearest,w):
        for k,weight in zip(keys,weights):group(names[int(k)]).add([idx],float(weight),'REPLACE')
# Diffuse auto-weights locally across real mesh edges before capping to four glTF
# influences. This reduces abrupt weight changes at Meshy's fine surface folds.
# Staff weights are excluded throughout, and all source UVs remain unchanged.
bone_group_ids=[group(b.name).index for b in di]
col={i:k for k,i in enumerate(bone_group_ids)}
W=np.zeros((len(pos),len(bone_group_ids)),np.float32)
for v in m.data.vertices:
    if staff[v.index]:continue
    for g in v.groups:
        if g.group in col and g.weight>0:W[v.index,col[g.group]]=g.weight
W/=np.maximum(W.sum(axis=1,keepdims=True),1e-8)
ed=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
ed=ed[~(staff[ed[:,0]]|staff[ed[:,1]])]
src=np.concatenate([ed[:,0],ed[:,1]]);dst=np.concatenate([ed[:,1],ed[:,0]])
# Length-weighted neighborhood avoids tiny decimation edges mixing distant anatomy.
weights=1/np.maximum(np.linalg.norm(pos[src]-pos[dst],axis=1),.001*span[2])
sums=np.bincount(src,weights=weights,minlength=len(pos)).astype(np.float32)
counts=np.maximum(sums,1e-8)
for _ in range(12):
    avg=np.empty_like(W)
    for j in range(W.shape[1]):
        avg[:,j]=np.bincount(src,weights=weights*W[dst,j],minlength=len(pos))/counts
    W=np.where((sums>0)[:,None],.48*W+.52*avg,W)
# Smooth rank transition by subtracting ninth-largest weight; cap to eight
# influences (two standard glTF JOINTS/WEIGHTS sets, supported by Godot 4).
keep=np.argsort(-W,axis=1,kind='stable')[:,:8]
ordered=np.take_along_axis(W,keep,axis=1)
cut=np.partition(W,-9,axis=1)[:,-9:] .min(axis=1)
active=np.maximum(ordered-cut[:,None],0)
bad=active.sum(axis=1)<1e-7
active[bad]=ordered[bad]
active/=np.maximum(active.sum(axis=1,keepdims=True),1e-8)
for g in m.vertex_groups:
    g.remove(list(range(len(pos))))
for idx,(keys,weights) in enumerate(zip(keep,active)):
    if staff[idx]:continue
    if weights.sum()<.999:raise RuntimeError(f'Unweighted vertex {idx}')
    for k,w in zip(keys,weights):
        if w>1e-7:group_index[bone_group_ids[int(k)]].add([idx],float(w),'REPLACE')
staff_group.add(staff_ids,1.0,'REPLACE')
zero=[];max_err=0.0
for v in m.data.vertices:
    sm=sum(g.weight for g in v.groups if group_index[g.group].name in all_names and g.weight>0)
    if sm<1e-8:zero.append(v.index)
    max_err=max(max_err,abs(1-sm))
if zero or max_err>1e-4:raise RuntimeError(f'Weight verification failed count={len(zero)}, err={max_err}')
print('WEIGHT_CHECK',len(m.data.vertices),len(arm.data.bones),len(zero),max_err,'staff_vertices',len(staff_ids),flush=True)
# Animate in pose mode. The source is outstretched A/T pose, so relax the arms
# down from shoulder; swing happens around global sagittal axis after lowering.
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.mode_set(mode='POSE')
for b in arm.pose.bones:b.rotation_mode='QUATERNION'
arm.animation_data_create()
def axis_q(b,axis,deg):
    basis=b.bone.matrix_local.to_quaternion()
    return basis.inverted() @ Quaternion(Vector(axis),math.radians(deg)) @ basis
def rotate(n,angles):
    b=arm.pose.bones[n];rot=Quaternion()
    for axis,deg in angles:rot=axis_q(b,axis,deg) @ rot
    b.rotation_quaternion=rot
def movement(n,delta):
    b=arm.pose.bones[n];b.location=b.bone.matrix_local.to_quaternion().inverted() @ Vector(delta)
def pose(t,kind):
    if t==1.0:t=0.0
    c=2*math.pi*t
    for b in arm.pose.bones:b.location=(0,0,0);b.rotation_quaternion=(1,0,0,0);b.scale=(1,1,1)
    walk=kind=='walk'
    step=math.sin(c)
    movement('pelvis',(span[0]*(.012*step if walk else .002*step),0,span[2]*(.012*(1-math.cos(c*2))/2 if walk else .003*(1-math.cos(c))/2)))
    rotate('pelvis',[((0,1,0),2.5*step if walk else .5*step)])
    rotate('spine',[((0,1,0),-2.2*step if walk else -.3*step),((1,0,0),1.4*math.cos(c) if walk else .8*step)])
    rotate('neck',[((0,1,0),1.6*step),((1,0,0),1.4*math.cos(c))])
    rotate('head',[((0,0,1),2.0*math.sin(c))])
    for j,side in ((1,'l'),(-1,'r')):
        turn=j*step
        rotate('clavicle_'+side,[((0,1,0),j*3)])
        rotate('upper_arm_'+side,[((0,1,0),j*(49+1.5*math.cos(c))),((1,0,0),-17*turn if walk else 1.8*turn)])
        rotate('forearm_'+side,[((0,1,0),j*9),((1,0,0),-10-8*max(0,-turn) if walk else -7)])
        rotate('hand_'+side,[((0,0,1),j*(3+2*step))])
        rotate('fingers_'+side,[((0,1,0),j*(3+2*math.cos(c)))])
        if walk:
            rotate('thigh_'+side,[((1,0,0),22*turn)])
            rotate('shin_'+side,[((1,0,0),-32*max(0,-turn))])
            rotate('foot_'+side,[((1,0,0),-8*turn+16*max(0,-turn))])
            rotate('toe_'+side,[((1,0,0),7*max(0,turn))])
        else:
            rotate('thigh_'+side,[((0,1,0),j*.6*step)])
        rotate('robe_'+side,[((1,0,0),(6*turn if walk else 1.1*turn))])
    for i in range(1,5):
        rotate(f'tail_{i:02}',[((0,0,1),(5 if walk else 2)*math.sin(c-.35*i)),((1,0,0),1.5*math.sin(c-.35*i))])
def action(name,nframes):
    act=bpy.data.actions.new(name);arm.animation_data.action=act
    # Explicit endpoints identical; one sample per four frames for readable curves.
    frames=sorted(set(list(range(1,nframes,4))+[nframes]))
    for f in frames:
        pose((f-1)/(nframes-1),name)
        for b in arm.pose.bones:
            b.keyframe_insert('location',frame=f,group=b.name);b.keyframe_insert('rotation_quaternion',frame=f,group=b.name)
    for fc in act.fcurves:
        for k in fc.keyframe_points:k.interpolation='BEZIER';k.handle_left_type='AUTO_CLAMPED';k.handle_right_type='AUTO_CLAMPED'
        if abs(fc.keyframe_points[0].co[1]-fc.keyframe_points[-1].co[1])>1e-6:raise RuntimeError(f'{name} loop endpoint mismatch')
    track=arm.animation_data.nla_tracks.new();track.name=name
    strip=track.strips.new(name,1,act);strip.action_frame_start=1;strip.action_frame_end=nframes
    track.mute=False
    arm.animation_data.action=None
    # Ensure prior tracks do not continue to influence poses while authoring another action.
    track.mute=True
    return track
tracks=[action('idle',60),action('walk',30)]
for tr in tracks:tr.mute=False
bpy.ops.object.mode_set(mode='OBJECT')
s.frame_set(1);s.frame_start=1;s.frame_end=60
for t in tracks:
    st=t.strips[0];print('ACTION_NLA',st.action.name,list(st.action.frame_range),t.name,'mute',t.mute,flush=True)
os.makedirs(os.path.dirname(os.path.abspath(a.output)),exist_ok=True)
bpy.ops.object.select_all(action='DESELECT');m.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.export_scene.gltf(filepath=a.output,export_format='GLB',use_selection=True,
    export_yup=True,export_apply=True,export_skins=True,export_animations=True,export_all_influences=True,
    export_nla_strips=True,export_animation_mode='NLA_TRACKS',export_optimize_animation_size=False)
# Read-only output check: no glTF manipulation. Confirm skin/track names exactly.
import struct
with open(a.output,'rb') as f:
    magic,version,length=struct.unpack('<4sII',f.read(12));n,typ=struct.unpack('<I4s',f.read(8));gltf=json.loads(f.read(n))
assert magic==b'glTF' and version==2 and gltf.get('skins')
anims={x['name'] for x in gltf.get('animations',[])}
assert anims=={'idle','walk'},anims
print('EXPORTED',a.output,'bones',len(arm.data.bones),'vertices',len(m.data.vertices),'zero_weights',len(zero),'animations',sorted(anims),flush=True)
