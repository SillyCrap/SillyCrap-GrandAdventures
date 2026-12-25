"""Blender 4.3+ reproducible authoring rig, fitted to the verified Tarot #6 Corrupted Carl OBJ.
The source archive is immutable. Usage:
  blender --background --factory-startup --python rig_character.py -- \
    --input /path/to/Meshy_AI_Corrupted_Carl_20261224_texture.obj \
    --output /path/to/project/assets/characters/tarot_06_corrupted_carl_rigged.glb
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
    if source_hash!='ea5b848897fe5ff73c006200414a1033ac02ee1413126f8a2d990b3f27dace89':
        raise SystemExit('Source differs from the visually inspected Corrupted Carl profile; fit another profile before proceeding.')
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
m=bpy.context.object;m.name='Corrupted_Carl_Mesh'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
vs=np.empty(len(m.data.vertices)*3,dtype=np.float32)
m.data.vertices.foreach_get('co',vs);vs=vs.reshape(-1,3)
lo=vs.min(axis=0);hi=vs.max(axis=0);span=hi-lo
print('SOURCE_BOUNDS',lo.tolist(),hi.tolist(),'VERTICES',len(vs),'FACES',len(m.data.polygons),flush=True)
# One connected source component: keep every arrow, horn, bell, tongue,
# tail and original body surface. No display pedestal or disconnected trim.
if not np.allclose(span,[.996534,1.924220,1.501773],atol=.002):
    raise RuntimeError(f'Unexpected source bounding dimensions: {span}')
# Preserve original source geometry + albedo. Only the exported derived runtime mesh is decimated.
if a.triangles>0 and len(m.data.polygons)>a.triangles:
    d=m.modifiers.new('UV-preserving derived mesh','DECIMATE');d.ratio=a.triangles/len(m.data.polygons)
    bpy.ops.object.modifier_apply(modifier=d.name)
    print('DERIVATIVE',len(m.data.vertices),len(m.data.polygons),flush=True)
# Place bones based on verified normalized bounds. Coordinates x, y(front=-Y), z(up).
# Front and side silhouettes verified with four jointed hooved legs,
# bovine head, independent ears/tongue, full torso and a long hanging tail.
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
# Four-limbed quadruped, measured from true front and side source projections.
# Forward = Blender -Y. The belly is low/full; prop arrows stay attached
# to nearby body bones, and the connected horns remain part of head.
bone('root',(.50,.52,.03),(.50,.52,.15),deform=False)
bone('pelvis',(.50,.76,.61),(.50,.65,.63),'root')
bone('spine',(.50,.65,.63),(.50,.48,.65),'pelvis')
bone('chest',(.50,.48,.65),(.50,.35,.66),'spine')
bone('neck_lower',(.50,.35,.66),(.50,.25,.71),'chest')
bone('neck',(.50,.25,.71),(.50,.18,.78),'neck_lower')
bone('head',(.50,.18,.78),(.50,.09,.79),'neck')
bone('jaw',(.50,.15,.73),(.50,.045,.675),'head')
bone('tongue_01',(.50,.06,.675),(.50,.025,.635),'jaw')
bone('tongue_02',(.50,.025,.635),(.50,.008,.61),'tongue_01')
bone('collar_bell',(.50,.27,.66),(.50,.28,.45),'neck_lower')
bone('belly_front',(.50,.42,.48),(.50,.44,.255),'chest')
bone('belly_rear',(.50,.63,.48),(.50,.65,.25),'spine')
for sign,side in ((1,'l'),(-1,'r')):
    fx=lambda q: .5+sign*q
    bone('ear_'+side,(fx(.20),.17,.83),(fx(.36),.19,.83),'head')
    bone('ear_bell_'+side,(fx(.32),.19,.82),(fx(.32),.18,.76),'ear_'+side)
    bone('front_shoulder_'+side,(fx(.17),.35,.62),(fx(.18),.34,.43),'chest')
    bone('front_leg_'+side,(fx(.18),.34,.43),(fx(.20),.38,.25),'front_shoulder_'+side)
    bone('front_forearm_'+side,(fx(.20),.38,.25),(fx(.20),.37,.085),'front_leg_'+side)
    bone('front_pastern_'+side,(fx(.20),.37,.085),(fx(.20),.349,.038),'front_forearm_'+side)
    bone('front_hoof_'+side,(fx(.20),.349,.038),(fx(.20),.32,.018),'front_pastern_'+side)
    bone('back_hip_'+side,(fx(.17),.76,.60),(fx(.20),.76,.39),'pelvis')
    bone('back_leg_'+side,(fx(.20),.76,.39),(fx(.205),.80,.25),'back_hip_'+side)
    bone('back_shin_'+side,(fx(.205),.80,.25),(fx(.20),.88,.145),'back_leg_'+side)
    bone('back_hock_'+side,(fx(.20),.88,.145),(fx(.20),.85,.05),'back_shin_'+side)
    bone('back_hoof_'+side,(fx(.20),.85,.05),(fx(.20),.80,.019),'back_hock_'+side)
bone('tail_01',(.5,.86,.67),(.5,.925,.59),'pelvis')
bone('tail_02',(.5,.925,.59),(.5,.965,.46),'tail_01')
bone('tail_03',(.5,.965,.46),(.5,.966,.31),'tail_02')
bone('tail_04',(.5,.966,.31),(.5,.98,.21),'tail_03')
bone('tail_tuft',(.5,.98,.21),(.5,.96,.145),'tail_04')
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
group_index={g.index:g for g in m.vertex_groups}
pos=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',pos);pos=pos.reshape(-1,3)
all_names={b.name for b in deform}
di=deform
names=[b.name for b in di]
starts=np.array([list(b.head_local) for b in di]);ends=np.array([list(b.tail_local) for b in di])
seg=ends-starts
fix=[]
for v in m.data.vertices:
    ws=sum(g.weight for g in v.groups if group_index[g.group].name in all_names and g.weight>1e-8)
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
# Every original connected source feature is preserved; all UVs remain unchanged.
bone_group_ids=[group(b.name).index for b in di]
col={i:k for k,i in enumerate(bone_group_ids)}
W=np.zeros((len(pos),len(bone_group_ids)),np.float32)
for v in m.data.vertices:
    for g in v.groups:
        if g.group in col and g.weight>0:W[v.index,col[g.group]]=g.weight
W/=np.maximum(W.sum(axis=1,keepdims=True),1e-8)
ed=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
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
    if weights.sum()<.999:raise RuntimeError(f'Unweighted vertex {idx}')
    for k,w in zip(keys,weights):
        if w>1e-7:group_index[bone_group_ids[int(k)]].add([idx],float(w),'REPLACE')
zero=[];max_err=0.0
for v in m.data.vertices:
    sm=sum(g.weight for g in v.groups if group_index[g.group].name in all_names and g.weight>0)
    if sm<1e-8:zero.append(v.index)
    max_err=max(max_err,abs(1-sm))
if zero or max_err>1e-4:raise RuntimeError(f'Weight verification failed count={len(zero)}, err={max_err}')
print('WEIGHT_CHECK',len(m.data.vertices),len(arm.data.bones),len(zero),max_err,flush=True)
# Animate in actual quadruped pose mode. Fore and opposite rear legs share
# phase, with knee/cannon articulation, restrained weighty belly bob and head
# counterbalance. Root remains stationary.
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
    walk=kind=='walk';step=math.sin(c)
    movement('pelvis',(span[0]*(.007*step if walk else .002*step),0,span[2]*(.009*(1-math.cos(c*2))/2 if walk else .005*(1-math.cos(c))/2)))
    rotate('pelvis',[((0,1,0),1.2*step if walk else .45*step)])
    rotate('spine',[((0,1,0),-1.3*step if walk else -.3*step),((1,0,0),.7*math.cos(c))])
    rotate('chest',[((0,1,0),-.9*step if walk else .15*step)])
    rotate('neck_lower',[((1,0,0),1.4*math.cos(c))])
    rotate('neck',[((0,1,0),1.3*step),((1,0,0),-1.5*math.cos(c))])
    rotate('head',[((0,0,1),1.2*step),((1,0,0),.7*math.cos(c))])
    rotate('jaw',[((1,0,0),.8+.6*step)])
    rotate('tongue_01',[((0,1,0),2.0*step)])
    rotate('tongue_02',[((0,1,0),3.0*math.sin(c-.5)),((1,0,0),2.0*math.cos(c))])
    rotate('collar_bell',[((0,1,0),1.5*step if walk else .6*step)])
    # Belly is plump; breathing shifts tiny native controls rather than an
    # artificial whole-body scale or stretching the source geometry.
    movement('belly_front',(0,0,-span[2]*.0025*math.sin(c)))
    movement('belly_rear',(0,0,-span[2]*.002*math.sin(c-.3)))
    for j,side in ((1,'l'),(-1,'r')):
        front=j*step;back=-front
        rotate('ear_'+side,[((0,1,0),j*2*math.sin(c+.6)),((1,0,0),1.2*math.cos(c))])
        rotate('ear_bell_'+side,[((0,1,0),j*2.4*math.sin(c-.3))])
        if walk:
            rotate('front_shoulder_'+side,[((1,0,0),5*front)])
            rotate('front_leg_'+side,[((1,0,0),16*front)])
            rotate('front_forearm_'+side,[((1,0,0),-23*max(0,-front))])
            rotate('front_pastern_'+side,[((1,0,0),-5*front+8*max(0,-front))])
            rotate('front_hoof_'+side,[((1,0,0),4*front)])
            rotate('back_hip_'+side,[((1,0,0),3*back)])
            rotate('back_leg_'+side,[((1,0,0),17*back)])
            rotate('back_shin_'+side,[((1,0,0),-22*max(0,-back))])
            rotate('back_hock_'+side,[((1,0,0),-7*back+10*max(0,-back))])
            rotate('back_hoof_'+side,[((1,0,0),4*back)])
        else:
            rotate('front_shoulder_'+side,[((0,1,0),j*.35*step)])
            rotate('back_hip_'+side,[((0,1,0),j*.3*step)])
    for i in range(1,5):
        rotate(f'tail_{i:02}',[((0,1,0),(6 if walk else 3)*math.sin(c-.4*i)),((0,0,1),1.5*math.sin(c-.5*i))])
    rotate('tail_tuft',[((0,1,0),4*math.sin(c-1.8))])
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
