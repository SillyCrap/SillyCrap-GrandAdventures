"""Blender 4.3+ reproducible authoring rig, fitted to the verified Tarot #8 Blood-Mad Boxer Bear OBJ.
The source archive is immutable. Usage:
  blender --background --factory-startup --python rig_character.py -- \
    --input /path/to/Meshy_AI_Blood_Mad_Boxer_Bear_20261224_texture.obj \
    --output /path/to/project/assets/characters/tarot_08_blood_mad_boxer_bear_rigged.glb
Measured +Z-forward Y-up OBJ maps to Blender -Y-forward Z-up. The fitted fractions
describe this model only; other anatomy/poses require another inspected profile.
"""
import argparse, math, os, sys, hashlib, json
import bpy
from mathutils import Vector, Quaternion
import numpy as np

p=argparse.ArgumentParser()
p.add_argument('--input',required=True);p.add_argument('--output',required=True)
p.add_argument('--triangles',type=int,default=320000,help='Derivative triangle target (0 preserves full source topology).')
p.add_argument('--check-source',action=argparse.BooleanOptionalAction,default=True)
a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
if not os.path.isfile(a.input): raise SystemExit(f'Missing source: {a.input}')
if a.check_source:
    with open(a.input,'rb') as f: source_hash=hashlib.file_digest(f,'sha256').hexdigest()
    if source_hash!='d646dfe592bb4905bcc51dba2399172d55be4cdde7f17062e493b6e9424055ea':
        raise SystemExit('Source differs from the visually inspected Blood-Mad Boxer Bear profile; fit another profile before proceeding.')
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
m=bpy.context.object;m.name='Blood_Mad_Boxer_Bear_Mesh'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
vs=np.empty(len(m.data.vertices)*3,dtype=np.float32)
m.data.vertices.foreach_get('co',vs);vs=vs.reshape(-1,3)
lo=vs.min(axis=0);hi=vs.max(axis=0);span=hi-lo
print('SOURCE_BOUNDS',lo.tolist(),hi.tolist(),'VERTICES',len(vs),'FACES',len(m.data.polygons),flush=True)
# One connected source component. Wrapped hands have five measured clawed
# digits on each side; there are no removable boxing gloves or plinth.
if not np.allclose(span,[1.903018,.697056,1.384508],atol=.002):
    raise RuntimeError(f'Unexpected source bounding dimensions: {span}')
# Preserve original source geometry + albedo. Only the exported derived runtime mesh is decimated.
if a.triangles>0 and len(m.data.polygons)>a.triangles:
    d=m.modifiers.new('UV-preserving derived mesh','DECIMATE');d.ratio=a.triangles/len(m.data.polygons)
    bpy.ops.object.modifier_apply(modifier=d.name)
    print('DERIVATIVE',len(m.data.vertices),len(m.data.polygons),flush=True)
# Place bones based on verified normalized bounds. Coordinates x, y(front=-Y), z(up).
# Front, side, top-paw projections and exact digit tips inspected.
# Bear is an upright biped with heavy arms, five visible digits and plantigrade paws.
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
# T-posed biped bear. Bounds and top/front paw projections measured explicitly.
# Native +Z forward Y-up source maps to Blender -Y forward Z-up.
bone('root',(.50,.55,.015),(.50,.55,.14),deform=False)
bone('pelvis',(.50,.64,.35),(.50,.62,.48),'root')
bone('spine',(.50,.62,.48),(.50,.57,.60),'pelvis')
bone('chest',(.50,.57,.60),(.50,.50,.74),'spine')
bone('neck',(.50,.50,.74),(.50,.42,.83),'chest')
bone('head',(.50,.42,.83),(.50,.30,.95),'neck')
bone('jaw',(.50,.28,.83),(.50,.09,.76),'head')
bone('chin_drip',(.50,.09,.76),(.50,.10,.68),'jaw')
bone('tail_01',(.50,.85,.37),(.50,.93,.40),'pelvis')
bone('tail_02',(.50,.93,.40),(.50,.985,.37),'tail_01')
# Individual digits fitted to source absolute x (distance from centre), +Z
# depth and Y height, measured in the actual paw geometry. Convert to fractions.
def source_pt(sign,x,depth,height):
    return ((sign*x-lo[0])/span[0],(-depth-lo[1])/span[1],(height-lo[2])/span[2])
# In proximal-to-distal order across each paw, from forward-most to rear-most.
digit_points=[
    ((.775,.160,.261),(.850,.211,.226),(.888,.232,.197),(.909,.241,.167)),
    ((.800,.115,.265),(.865,.157,.240),(.919,.188,.204),(.947,.202,.168)),
    ((.807,.075,.271),(.867,.104,.255),(.916,.129,.230),(.944,.138,.207)),
    ((.803,.040,.252),(.860,.073,.235),(.908,.095,.215),(.930,.108,.177)),
    ((.774,.007,.235),(.835,.038,.214),(.873,.052,.181),(.896,.061,.149)),
]
for sign,side in ((1,'l'),(-1,'r')):
    fx=lambda q: .5+sign*q
    bone('ear_'+side,(fx(.055),.40,.91),(fx(.079),.38,.946),'head')
    bone('clavicle_'+side,(.50,.52,.73),(fx(.135),.52,.75),'chest')
    bone('upper_arm_'+side,(fx(.135),.52,.75),(fx(.275),.49,.69),'clavicle_'+side)
    bone('forearm_'+side,(fx(.275),.49,.69),(fx(.381),.42,.67),'upper_arm_'+side)
    bone('hand_'+side,(fx(.381),.42,.67),(fx(.426),.39,.675),'forearm_'+side)
    for i,points in enumerate(digit_points,1):
        p=[source_pt(sign,*xyz) for xyz in points]
        parent='hand_'+side
        for j in range(3):
            name=f'finger_{i}_{j+1}_{side}'
            bone(name,p[j],p[j+1],parent)
            parent=name
    # Hanging bandage flap and ragged vest are attached to their actual region.
    bone('wrist_wrap_'+side,(fx(.355),.45,.658),(fx(.355),.43,.598),'forearm_'+side)
    bone('forearm_wrap_'+side,(fx(.285),.47,.68),(fx(.270),.50,.72),'forearm_'+side)
    bone('vest_flap_'+side,(fx(.100),.29,.50),(fx(.12),.32,.42),'chest')
    bone('thigh_'+side,(fx(.100),.64,.35),(fx(.105),.60,.19),'pelvis')
    bone('shin_'+side,(fx(.105),.60,.19),(fx(.124),.70,.055),'thigh_'+side)
    bone('foot_'+side,(fx(.124),.70,.055),(fx(.135),.44,.020),'shin_'+side)
    bone('toe_'+side,(fx(.135),.44,.020),(fx(.151),.30,.016),'foot_'+side)
    bone('leg_wrap_'+side,(fx(.105),.57,.25),(fx(.105),.54,.17),'thigh_'+side)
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
# Native biped pose-mode animation. A heavy boxer leans into alternating
# planted footsteps; five genuine clawed digit chains retain distinct controls.
# Evaluate the actual deformed plantar vertices to ground the weight at each
# authored keyframe; root never translates, pelvis compensates vertically.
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
# Plantar landmarks selected from actual source vertices, not an assumed floor.
sole_ids=np.where(pos[:,2] < lo[2]+.016*span[2])[0]
assert len(sole_ids)>100
ground_ref=float(pos[sole_ids,2].min())
def ground_pose(x,z):
    bpy.context.view_layer.update()
    evaluated=m.evaluated_get(bpy.context.evaluated_depsgraph_get())
    ev=evaluated.to_mesh()
    co=np.empty(len(ev.vertices)*3,np.float32);ev.vertices.foreach_get('co',co);co=co.reshape(-1,3)
    min_z=float(co[sole_ids,2].min())
    evaluated.to_mesh_clear()
    movement('pelvis',(x,0,z+ground_ref-min_z))
def pose(t,kind):
    if t==1.0:t=0.0
    c=2*math.pi*t
    for b in arm.pose.bones:b.location=(0,0,0);b.rotation_quaternion=(1,0,0,0);b.scale=(1,1,1)
    walk=kind=='walk';step=math.sin(c)
    x=span[0]*(.009*step if walk else .002*step)
    bob=span[2]*(.010*(1-math.cos(c*2))/2 if walk else .003*(1-math.cos(c))/2)
    movement('pelvis',(x,0,bob))
    movement('spine',(0,0,span[2]*(.004 if walk else .006)*math.sin(c)))
    rotate('pelvis',[((0,1,0),1.6*step if walk else .3*step)])
    rotate('spine',[((0,1,0),-1.5*step if walk else -.25*step),((1,0,0),1.1*math.cos(c))])
    rotate('chest',[((0,0,1),2.5*step if walk else .6*step)])
    rotate('neck',[((0,1,0),1.2*step),((1,0,0),-1.3*math.cos(c))])
    rotate('head',[((0,0,1),1.5*step),((1,0,0),.8*math.cos(c))])
    rotate('jaw',[((1,0,0),.9+.7*math.sin(c))])
    rotate('chin_drip',[((1,0,0),2*math.sin(c-.5))])
    for j,side in ((1,'l'),(-1,'r')):
        turn=j*step
        rotate('ear_'+side,[((0,1,0),j*1.5*math.sin(c+.6))])
        rotate('clavicle_'+side,[((0,1,0),j*2)])
        # Relax massive extended arms into a deliberate wide boxing-ready stance.
        rotate('upper_arm_'+side,[((0,1,0),j*(39+1.4*math.cos(c))),((1,0,0),-15*turn if walk else 1.5*turn)])
        rotate('forearm_'+side,[((0,1,0),j*8),((1,0,0),-18-8*max(0,-turn) if walk else -16)])
        rotate('hand_'+side,[((0,0,1),j*(2+step))])
        # Curl each genuine digit a little around the hand's sagittal axis.
        for digit in range(1,6):
            for joint in range(1,4):
                amount=(2.2+1.1*math.cos(c-.16*digit))*(1 if joint!=2 else 1.3)
                rotate(f'finger_{digit}_{joint}_{side}',[((0,1,0),j*amount)])
        if walk:
            rotate('thigh_'+side,[((1,0,0),20*turn)])
            rotate('shin_'+side,[((1,0,0),-29*max(0,-turn))])
            rotate('foot_'+side,[((1,0,0),-8*turn+14*max(0,-turn))])
            rotate('toe_'+side,[((1,0,0),6*max(0,turn))])
        else:
            rotate('thigh_'+side,[((0,1,0),j*.4*step)])
        rotate('wrist_wrap_'+side,[((1,0,0),4*turn if walk else 1.1*turn)])
        rotate('forearm_wrap_'+side,[((0,0,1),1.5*turn)])
        rotate('vest_flap_'+side,[((1,0,0),2.5*turn if walk else .8*turn)])
        rotate('leg_wrap_'+side,[((1,0,0),1.5*turn)])
    rotate('tail_01',[((0,0,1),2.8*step)])
    rotate('tail_02',[((0,0,1),4*math.sin(c-.7))])
    ground_pose(x,bob)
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
