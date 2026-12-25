"""Blender 4.3+ reproducible authoring rig, fitted to the verified corrupted Tarot #7 Cinder-Draught Casey OBJ.
The source archive is immutable. Usage:
  blender --background --factory-startup --python rig_character.py -- \
    --input /path/to/Meshy_AI_Cinder_Draught_Casey_20261224_texture.obj \
    --output /path/to/project/assets/characters/tarot_07_cinder_draught_casey_rigged.glb
Measured +Z-forward Y-up OBJ maps to Blender -Y-forward Z-up. The fitted fractions
describe this model only; other anatomy/poses require another inspected profile.
"""
import argparse, math, os, sys, hashlib, json
import bpy
from mathutils import Vector, Quaternion
import numpy as np

p=argparse.ArgumentParser()
p.add_argument('--input',required=True);p.add_argument('--output',required=True)
p.add_argument('--triangles',type=int,default=300000,help='Derivative triangle target (0 preserves full source topology).')
p.add_argument('--check-source',action=argparse.BooleanOptionalAction,default=True)
a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
if not os.path.isfile(a.input): raise SystemExit(f'Missing source: {a.input}')
if a.check_source:
    with open(a.input,'rb') as f: source_hash=hashlib.file_digest(f,'sha256').hexdigest()
    if source_hash!='d79f630bfbb7b3b9837159536fa15b65acaf4d3e18cf2ff25b460a655089a76f':
        raise SystemExit('Source differs from the visually inspected Cinder-Draught Casey profile; fit another profile before proceeding.')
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
m=bpy.context.object;m.name='Cinder_Draught_Casey_Mesh'
# Original is one connected component: its tack, reins, mane and tail
# belong to this owner-authored sculpt. Do not cut the geometry blindly.
assert len(m.data.vertices)==842321 and len(m.data.polygons)==1685814
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
vs=np.empty(len(m.data.vertices)*3,dtype=np.float32)
m.data.vertices.foreach_get('co',vs);vs=vs.reshape(-1,3)
lo=vs.min(axis=0);hi=vs.max(axis=0);span=hi-lo
print('SOURCE_BOUNDS',lo.tolist(),hi.tolist(),'VERTICES',len(vs),'FACES',len(m.data.polygons),flush=True)
# Ground the actor derivative at actual hoof sole height.
m.location.z=-float(lo[2]);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);lo[2]=0;hi[2]=span[2]
# Source coordinates have known dimensions; detect accidental mirror/axis pipeline.
if not np.allclose(span,[0.639657,1.904175,1.501792],atol=.002):
    raise RuntimeError(f'Unexpected source bounding dimensions: {span}')
# Preserve original source geometry + albedo. Only the exported derived runtime mesh is decimated.
if a.triangles>0 and len(m.data.polygons)>a.triangles:
    d=m.modifiers.new('UV-preserving derived mesh','DECIMATE');d.ratio=a.triangles/len(m.data.polygons)
    bpy.ops.object.modifier_apply(modifier=d.name)
    print('DERIVATIVE',len(m.data.vertices),len(m.data.polygons),flush=True)
# Place bones based on verified normalized bounds. Coordinates x, y(front=-Y), z(up).
# Front and side profiles inspected: horse quadruped with long neck, articulated fore and hind limbs, mane, ears, tail and fused tack.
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
# Fitted from orthographic +Z/-Z/+X/-X projections of this exact body.
bone('root',(.5,.58,.015),(.5,.58,.18),deform=False)
bone('pelvis',(.5,.783,.655),(.5,.70,.695),'root')
bone('spine_01',(.5,.70,.695),(.5,.60,.70),'pelvis')
bone('spine_02',(.5,.60,.70),(.5,.47,.72),'spine_01')
bone('chest',(.5,.47,.72),(.5,.36,.72),'spine_02')
bone('neck_01',(.5,.36,.72),(.5,.30,.79),'chest')
bone('neck_02',(.5,.30,.79),(.5,.225,.875),'neck_01')
bone('neck_03',(.5,.225,.875),(.5,.16,.91),'neck_02')
bone('head',(.5,.16,.91),(.5,.026,.716),'neck_03')
bone('jaw',(.5,.13,.845),(.5,.04,.685),'head')
for sign,side in ((1,'l'),(-1,'r')):
    fx=lambda q: .5+sign*q
    bone('ear_'+side,(fx(.095),.17,.937),(fx(.155),.15,.99),'head')
    # Forelimb scapula, humerus, radius, cannon/fetlock, pastern and hoof.
    bone('front_scapula_'+side,(fx(.185),.44,.72),(fx(.205),.385,.55),'chest')
    bone('front_upper_'+side,(fx(.205),.385,.55),(fx(.205),.43,.43),'front_scapula_'+side)
    bone('front_forearm_'+side,(fx(.205),.43,.43),(fx(.205),.395,.255),'front_upper_'+side)
    bone('front_cannon_'+side,(fx(.205),.395,.255),(fx(.205),.389,.085),'front_forearm_'+side)
    bone('front_pastern_'+side,(fx(.205),.389,.085),(fx(.205),.367,.035),'front_cannon_'+side)
    bone('front_hoof_'+side,(fx(.205),.367,.035),(fx(.205),.321,.019),'front_pastern_'+side)
    # Equine hind limb: the stifle forward of hock, cannon to fetlock,
    # pastern and real hoof. This mirrors the actual horse side profile.
    bone('back_thigh_'+side,(fx(.19),.783,.655),(fx(.20),.77,.45),'pelvis')
    bone('back_shin_'+side,(fx(.20),.77,.45),(fx(.20),.855,.255),'back_thigh_'+side)
    bone('back_cannon_'+side,(fx(.20),.855,.255),(fx(.20),.82,.085),'back_shin_'+side)
    bone('back_pastern_'+side,(fx(.20),.82,.085),(fx(.20),.795,.035),'back_cannon_'+side)
    bone('back_hoof_'+side,(fx(.20),.795,.035),(fx(.20),.753,.019),'back_pastern_'+side)
    # Fused real reins trace a gentle sling from breast harness to mouth.
    bone('rein_01_'+side,(fx(.34),.40,.70),(fx(.34),.30,.642),'chest')
    bone('rein_02_'+side,(fx(.34),.30,.642),(fx(.27),.18,.66),'rein_01_'+side)
    bone('rein_03_'+side,(fx(.27),.18,.66),(fx(.20),.097,.70),'rein_02_'+side)
    bone('tack_hang_'+side,(fx(.40),.53,.65),(fx(.47),.53,.36),'spine_02')
# Sculpted mane and tail, no mesh substitution and no destructive cuts.
bone('mane_01',(.48,.30,.85),(.47,.34,.90),'neck_01')
bone('mane_02',(.48,.225,.93),(.43,.27,.96),'neck_02')
bone('mane_03',(.49,.155,.965),(.44,.18,.99),'head')
bone('tail_01',(.50,.90,.66),(.50,.96,.53),'pelvis')
bone('tail_02',(.50,.96,.53),(.49,.95,.39),'tail_01')
bone('tail_03',(.49,.95,.39),(.51,.93,.25),'tail_02')
bone('tail_04',(.51,.93,.25),(.50,.934,.15),'tail_03')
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
norm=(pos-lo)/span
# Single connected mesh must retain continuous anatomical weights.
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
# Source topology remains continuous and source UVs unchanged.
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
for _ in range(16):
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
# Animate native pose bones in place and bake a coordinated diagonal quadruped gait.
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
def signed_angle(cur,desired):
    return math.atan2(cur.y*desired.z-cur.z*desired.y,cur.y*desired.y+cur.z*desired.z)
def aim(name,point):
    b=arm.pose.bones[name]
    delta=signed_angle(b.tail-b.head,point-b.head)
    q=b.matrix.to_quaternion().inverted() @ Vector((1,0,0))
    b.rotation_quaternion=b.rotation_quaternion @ Quaternion(q,delta)
    bpy.context.view_layer.update()
def solve_distal(first,second,target):
    # Analytic sagittal two-joint IK baked into normal FK pose keys.
    # Choose the bend branch from this source's actual rest configuration.
    b=arm.pose.bones[first];d=arm.pose.bones[second]
    h=b.head.copy();u=Vector((0,target.y-h.y,target.z-h.z))
    length=math.hypot(u.y,u.z)
    l1=(b.bone.tail_local-b.bone.head_local).length;l2=(d.bone.tail_local-d.bone.head_local).length
    if length<1e-6:return
    direction=u/length
    span_=min(max(length,abs(l1-l2)+.0001),l1+l2-.0001)
    f=(l1*l1-l2*l2+span_*span_)/(2*span_)
    lift=math.sqrt(max(0,l1*l1-f*f))
    rest_dir=d.bone.tail_local-b.bone.head_local
    rest_knee=b.bone.tail_local-b.bone.head_local
    sign=1 if rest_dir.y*rest_knee.z-rest_dir.z*rest_knee.y>=0 else -1
    perp=Vector((0,-direction.z,direction.y))
    knee=h+direction*f+perp*(sign*lift)
    ankle=h+direction*span_
    aim(first,knee);aim(second,ankle)
def pose(t,kind):
    if t==1.0:t=0.0
    c=2*math.pi*t
    for b in arm.pose.bones:b.location=(0,0,0);b.rotation_quaternion=(1,0,0,0);b.scale=(1,1,1)
    walk=kind=='walk'
    step=math.sin(c)
    # Small real pelvis bob gives the knees/hocks space for a grounded stride.
    movement('pelvis',(span[0]*.003*step,0,-.028+.010*(1-math.cos(2*c))/2 if walk else .0025*math.sin(c)**2))
    rotate('spine_01',[((1,0,0),.8*step if walk else .35*step)])
    rotate('spine_02',[((1,0,0),-.7*step if walk else -.22*step)])
    rotate('neck_01',[((1,0,0),1.0*math.cos(c) if walk else .6*step)])
    rotate('neck_02',[((1,0,0),-.65*math.cos(c) if walk else .35*step)])
    rotate('neck_03',[((1,0,0),.45*math.sin(c+.4))])
    rotate('head',[((1,0,0),.6*math.sin(c+.3)),((0,0,1),.6*step)])
    rotate('jaw',[((1,0,0),.35*(1+step))])
    for j,side in ((1,'l'),(-1,'r')):
        rotate('ear_'+side,[((0,1,0),j*2.2*math.sin(c+.3*j))])
        rotate('front_scapula_'+side,[((1,0,0),4*j*step if walk else .4*j*step)])
        rotate('front_upper_'+side,[((1,0,0),10*j*step if walk else 0)])
        rotate('back_thigh_'+side,[((1,0,0),-14*j*step if walk else 0)])
        rotate('tack_hang_'+side,[((1,0,0),2*j*step if walk else .3*j*step)])
        for k in range(1,4):
            rotate(f'rein_{k:02}_{side}',[((1,0,0),.24*k*math.sin(c-.2*k))])
    for k in range(1,4):
        rotate(f'mane_{k:02}',[((0,1,0),1.3*math.sin(c-.28*k))])
    for k in range(1,5):
        rotate(f'tail_{k:02}',[((0,0,1),(5 if walk else 2)*math.sin(c-.35*k)),((1,0,0),2*math.sin(c-.35*k))])
    bpy.context.view_layer.update()
    for j,side in ((1,'l'),(-1,'r')):
        for label,first,phase in (('front','front_forearm_',c if j==1 else c+math.pi),('back','back_shin_',c+math.pi if j==1 else c)):
            cannon=label+'_cannon_'+side
            b=arm.pose.bones[cannon]
            rest=b.bone.tail_local.copy()
            if walk:
                yshift=.115*math.cos(phase)
                hoist=.095*max(0,math.sin(phase))
            else:yshift=hoist=0
            target=rest+Vector((0,yshift,hoist))
            solve_distal(first+side,cannon,target)
            # Preserve planted hoof orientation; flex the pastern/hoof in swing.
            for suffix in ('pastern','hoof'):
                n=label+'_'+suffix+'_'+side
                bb=arm.pose.bones[n];v=bb.bone.tail_local-bb.bone.head_local
                if walk and hoist>0:
                    v=Quaternion(Vector((1,0,0)),math.radians(9*math.sin(phase))) @ v
                aim(n,bb.head+v)
def action(name,nframes):
    act=bpy.data.actions.new(name);arm.animation_data.action=act
    # Explicit endpoints identical; one sample per four frames for readable curves.
    frames=sorted(set(list(range(1,nframes,2))+[nframes]))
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
