"""Blender 4.3+ reproducible authoring rig, fitted to the verified Tarot #4 Tyrant Sergeant Cheeks OBJ.
The source archive is immutable. Usage:
  blender --background --factory-startup --python rig_character.py -- \
    --input /path/to/Meshy_AI_Tyrant_Sergeant_Cheeks_20261224_texture.obj \
    --output /path/to/project/assets/characters/tarot_04_tyrant_sergeant_cheeks_rigged.glb
Measured +Z-forward Y-up OBJ maps to Blender -Y-forward Z-up. The fitted fractions
describe this model only; other anatomy/poses require another inspected profile.
"""
import argparse, math, os, sys, hashlib, json
import bpy
from mathutils import Vector, Quaternion
import numpy as np

p=argparse.ArgumentParser()
p.add_argument('--input',required=True);p.add_argument('--output',required=True)
p.add_argument('--triangles',type=int,default=360000,help='Derivative triangle target (0 preserves full source topology).')
p.add_argument('--check-source',action=argparse.BooleanOptionalAction,default=True)
a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
if not os.path.isfile(a.input): raise SystemExit(f'Missing source: {a.input}')
if a.check_source:
    with open(a.input,'rb') as f: source_hash=hashlib.file_digest(f,'sha256').hexdigest()
    if source_hash!='bfda3e258b5fc5713a88c50661de3862ec407377fe95ca8a5133277ae51027b0':
        raise SystemExit('Source differs from the visually inspected bird profile; fit another profile before proceeding.')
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
m=bpy.context.object
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
# Exact source disconnected components. Preserve each independent Meshy object
# with original texture and geometry. Props are not skin-weighted to the bird.
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.separate(type='LOOSE')
bpy.ops.object.mode_set(mode='OBJECT')
pieces=sorted((o for o in s.objects if o.type=='MESH'),key=lambda o:len(o.data.vertices),reverse=True)
assert [len(o.data.vertices) for o in pieces]==[771316,39031,23276,22714],[(o.name,len(o.data.vertices)) for o in pieces]
m,megaphone,dagger,plaque=pieces
m.name='Tyrant_Sergeant_Cheeks_Mesh'
os.makedirs(os.path.dirname(os.path.abspath(a.output)),exist_ok=True)
for prop,label in [(megaphone,'spiked_megaphone'),(dagger,'dagger'),(plaque,'display_plaque')]:
    prop.name='Tyrant_Sergeant_Cheeks_'+label
    bpy.ops.object.select_all(action='DESELECT');prop.select_set(True);bpy.context.view_layer.objects.active=prop
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    # Separate component exported at its actual source origin. No fictional grip.
    bpy.ops.export_scene.gltf(filepath=os.path.splitext(a.output)[0]+'_'+label+'.glb',export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_animations=False)
    print('SEPARATE_PROP',label,len(prop.data.vertices),len(prop.data.polygons),flush=True)
bpy.ops.object.select_all(action='DESELECT');m.select_set(True);bpy.context.view_layer.objects.active=m
vs=np.empty(len(m.data.vertices)*3,dtype=np.float32);m.data.vertices.foreach_get('co',vs);vs=vs.reshape(-1,3)
lo=vs.min(axis=0);hi=vs.max(axis=0);span=hi-lo
print('SOURCE_BODY_BOUNDS',lo.tolist(),hi.tolist(),'VERTICES',len(vs),'FACES',len(m.data.polygons),flush=True)
assert np.allclose(span,[1.671557,1.057632,1.57265],atol=.002),span
# Feet rest at actual character sole, not the separate authoring plaque.
# Keep props in their unmodified independent source positions for future refit.
m.location.z=-float(lo[2]);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
lo[2]=0.;hi[2]=span[2]
# Preserve original source geometry + albedo. Only the exported derived runtime mesh is decimated.
if a.triangles>0 and len(m.data.polygons)>a.triangles:
    d=m.modifiers.new('UV-preserving derived mesh','DECIMATE');d.ratio=a.triangles/len(m.data.polygons)
    bpy.ops.object.modifier_apply(modifier=d.name)
    print('DERIVATIVE',len(m.data.vertices),len(m.data.polygons),flush=True)
# Place bones based on verified normalized bounds. Coordinates x, y(front=-Y), z(up).
# Front silhouette and side profile inspected: two jointed bird legs and outstretched wings,
# jacket, beak, tail fan, three separately preserved source props.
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
# Fitted against exact front/rear/side/top and low-region foot projections.
# Source is a T-posed avian biped, not human fingers. Five distinct wing-tip
# feather groups, four toe/claw rays per foot (incl. hallux), and tail fan.
bone('root',(.50,.45,.007),(.50,.45,.115),deform=False)
bone('pelvis',(.50,.47,.27),(.50,.46,.36),'root')
bone('spine',(.50,.46,.36),(.50,.41,.445),'pelvis')
bone('chest',(.50,.41,.445),(.50,.38,.54),'spine')
bone('neck',(.50,.38,.54),(.50,.34,.625),'chest')
bone('head',(.50,.34,.625),(.50,.36,.87),'neck')
bone('upper_beak',(.50,.15,.708),(.50,.025,.688),'head')
bone('jaw',(.50,.18,.644),(.50,.062,.603),'head')
for sign,side in ((1,'l'),(-1,'r')):
    fx=lambda x:.5+sign*(x-.5)
    bone('clavicle_'+side,(.50,.38,.54),(fx(.648),.39,.528),'chest')
    bone('wing_upper_'+side,(fx(.648),.39,.528),(fx(.744),.37,.502),'clavicle_'+side)
    bone('wing_fore_'+side,(fx(.744),.37,.502),(fx(.827),.345,.489),'wing_upper_'+side)
    bone('wing_wrist_'+side,(fx(.827),.345,.489),(fx(.865),.328,.505),'wing_fore_'+side)
    for k,(root,mid,tip) in enumerate([
        ((.850,.342,.527),(.928,.318,.544),(.994,.307,.548)),
        ((.854,.340,.510),(.922,.322,.505),(.978,.312,.496)),
        ((.845,.347,.492),(.899,.330,.471),(.939,.320,.458)),
        ((.834,.352,.475),(.870,.337,.451),(.894,.328,.433)),
        ((.827,.350,.461),(.847,.340,.437),(.858,.329,.426))
    ],1):
        h,m_,t=[(fx(q[0]),q[1],q[2]) for q in (root,mid,tip)]
        bone(f'primary_{k:02}_01_{side}',h,m_,'wing_wrist_'+side)
        bone(f'primary_{k:02}_02_{side}',m_,t,f'primary_{k:02}_01_{side}')
    bone('thigh_'+side,(fx(.602),.46,.27),(fx(.617),.39,.183),'pelvis')
    bone('shin_'+side,(fx(.617),.39,.183),(fx(.621),.475,.112),'thigh_'+side)
    bone('hock_'+side,(fx(.621),.475,.112),(fx(.624),.442,.043),'shin_'+side)
    bone('foot_'+side,(fx(.624),.442,.043),(fx(.624),.414,.026),'hock_'+side)
    # Sole-only projection confirms 4 toes: outer lateral, forward-outer,
    # forward-inner, and rear hallux. Separate their claws at the native tips.
    for toe,chain in {
        'forward_outer':((.624,.414,.025),(.665,.289,.021),(.681,.238,.010)),
        'forward_inner':((.623,.416,.025),(.584,.326,.023),(.560,.280,.012)),
        'lateral':((.628,.417,.025),(.713,.396,.021),(.748,.385,.012)),
        'hallux':((.625,.433,.025),(.601,.523,.025),(.584,.578,.012))
    }.items():
        h,j,t=[(fx(q[0]),q[1],q[2]) for q in chain]
        bone(f'toe_{toe}_{side}',h,j,'foot_'+side)
        bone(f'claw_{toe}_{side}',j,t,f'toe_{toe}_{side}')
    bone('jacket_flap_'+side,(fx(.666),.48,.355),(fx(.749),.61,.235),'pelvis')
    bone('jacket_hem_'+side,(fx(.749),.61,.235),(fx(.705),.70,.165),'jacket_flap_'+side)
bone('tail_01',(.50,.62,.245),(.50,.745,.179),'pelvis')
bone('tail_02',(.50,.745,.179),(.50,.856,.126),'tail_01')
bone('tail_central',(.50,.856,.126),(.50,.996,.079),'tail_02')
for sign,side in ((1,'l'),(-1,'r')):
    fx=lambda x:.5+sign*(x-.5)
    bone('tail_inner_'+side,(fx(.514),.827,.139),(fx(.537),.972,.090),'tail_02')
    bone('tail_outer_'+side,(fx(.532),.805,.150),(fx(.575),.900,.099),'tail_02')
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
# The detached props are excluded; all character UVs remain unchanged.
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
all_ids=list(range(len(pos)))
for g in m.vertex_groups:
    g.remove(all_ids)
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
# Animate in pose mode. The source is outstretched T pose, so relax the wings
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
    walk=kind=='walk';step=math.sin(c)
    movement('pelvis',(span[0]*(.010*step if walk else .001*step),0,span[2]*(.009*(1-math.cos(c*2))/2 if walk else .0025*(1-math.cos(c))/2)))
    rotate('pelvis',[((0,1,0),1.6*step if walk else .35*step)])
    rotate('spine',[((0,1,0),-1.4*step if walk else -.25*step),((1,0,0),1.0*math.cos(c) if walk else .4*step)])
    rotate('chest',[((1,0,0),.6*math.sin(c))])
    rotate('neck',[((0,1,0),1.3*step),((1,0,0),1.1*math.cos(c))])
    rotate('head',[((0,0,1),1.5*step)])
    rotate('jaw',[((1,0,0),.7*math.sin(c))])
    for j,side in ((1,'l'),(-1,'r')):
        turn=j*step
        lift=max(0,turn)
        rotate('clavicle_'+side,[((0,1,0),j*.8)])
        # Heavy jacket stays near its authored wing-out neutral while the actual
        # armature relaxes, with a modest alternate march swing.
        rotate('wing_upper_'+side,[((0,1,0),j*(12+1.4*math.cos(c))),((0,0,1),j*3.4*turn if walk else j*.8*turn)])
        rotate('wing_fore_'+side,[((0,1,0),j*(3+2.0*turn)),((0,0,1),-j*2*turn)])
        rotate('wing_wrist_'+side,[((0,1,0),j*(2+1.0*math.cos(c)))])
        for k in range(1,6):
            for n in ('01','02'):
                rotate(f'primary_{k:02}_{n}_{side}',[((0,1,0),j*.7*math.sin(c-.31*k)*(1 if n=='01' else .5))])
        if walk:
            # Opposite hip swings, ankle/hock articulation and toe push-off.
            rotate('thigh_'+side,[((1,0,0),15*turn)])
            rotate('shin_'+side,[((1,0,0),-19*lift)])
            rotate('hock_'+side,[((1,0,0),9*lift-4*turn)])
            rotate('foot_'+side,[((1,0,0),-3*turn)])
        for toe in ('forward_outer','forward_inner','lateral','hallux'):
            if walk:
                rotate(f'toe_{toe}_{side}',[((1,0,0),4.0*lift if toe!='hallux' else -2.4*lift)])
                rotate(f'claw_{toe}_{side}',[((1,0,0),2.0*lift if toe!='hallux' else -1.2*lift)])
        rotate('jacket_flap_'+side,[((1,0,0),2.0*turn if walk else .55*turn)])
        rotate('jacket_hem_'+side,[((0,1,0),j*.6*turn),((1,0,0),1.5*turn)])
    rotate('tail_01',[((0,0,1),2.5*step if walk else .65*step)])
    rotate('tail_02',[((0,0,1),2.0*math.sin(c-.4)),((1,0,0),.8*math.sin(c-.4))])
    for n in ('tail_central','tail_inner_l','tail_inner_r','tail_outer_l','tail_outer_r'):
        rotate(n,[((1,0,0),.7*math.sin(c-.6))])
# Ground contact is solved from the actual evaluated, normalized weighted
# toe mesh (not blind shin rotation). The source sole is grounded at Z=0.
# Low projected toe rays delimit both feet and exclude the rear tail fan.
sole_mask=(pos[:,2]<.13)&(np.abs(pos[:,0])>.075)&(pos[:,1]<.22)
assert sole_mask.sum()>1000
def ground_contact(kind):
    bpy.context.view_layer.update()
    ob=m.evaluated_get(bpy.context.evaluated_depsgraph_get())
    evaluated=ob.to_mesh()
    coords=np.empty(len(pos)*3,np.float32)
    evaluated.vertices.foreach_get('co',coords)
    ob.to_mesh_clear()
    floor=float(coords.reshape(-1,3)[sole_mask,2].min())
    adjustment=(.0005-floor) if kind=='walk' else max(0.,.0005-floor)
    # Root remains exactly in place. All foot/toe bones descend from pelvis.
    correction=arm.pose.bones['pelvis'].bone.matrix_local.to_quaternion().inverted() @ Vector((0,0,adjustment))
    arm.pose.bones['pelvis'].location+=correction
    return floor,adjustment

def action(name,nframes):
    act=bpy.data.actions.new(name);arm.animation_data.action=act
    # Key every frame so the actual contact solve survives export/resampling.
    frames=list(range(1,nframes+1)); contact=[]
    for f in frames:
        s.frame_set(f)
        pose((f-1)/(nframes-1),name)
        contact.append(ground_contact(name))
        for b in arm.pose.bones:
            b.keyframe_insert('location',frame=f,group=b.name);b.keyframe_insert('rotation_quaternion',frame=f,group=b.name)
    print('SOURCE_SOLE_SOLVE',name,'raw_min',min(x[0] for x in contact),'max_correction',max(x[1] for x in contact),flush=True)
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
