"""Standalone Blender 4.3+ authoring rig for authentic Tarot #5 Larry the Llama.
Source +Z forward and Y-up; Blender -Y-forward and Z-up. Bounds/profile verified
against this exact source SHA. Normal playable Larry is not a dependency.
Run:
  blender --background --factory-startup --python rig_character.py -- \
      --input /path/to/Meshy_AI_Larry_the_Llama_20261224_texture.obj \
      --output /path/to/project/assets/characters/tarot_05_larry_the_llama_rigged.glb
Optional --triangles N derives a separate runtime mesh; 0 (default) preserves
all original geometry. The immutable master OBJ, MTL and PNG are never edited.
"""
import argparse, hashlib, math, os, sys, json, struct
import bpy
import numpy as np
from mathutils import Vector, Quaternion

parser=argparse.ArgumentParser()
parser.add_argument('--input',required=True);parser.add_argument('--output',required=True)
parser.add_argument('--triangles',type=int,default=0)
a=parser.parse_args(sys.argv[sys.argv.index('--')+1:])
with open(a.input,'rb') as f: src_hash=hashlib.file_digest(f,'sha256').hexdigest()
assert src_hash=='cf54b11a8460785d224109b8ca8d0c36471c3d1e8e4d2e7164ea2fbcb1b1f438','Unexpected source; remeasure anatomy and bind profile'
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene;s.render.fps=30
bpy.ops.wm.obj_import(filepath=a.input,forward_axis='NEGATIVE_Z',up_axis='Y',use_split_objects=True)
meshes=[o for o in s.objects if o.type=='MESH']
assert meshes and not any(o.type=='ARMATURE' for o in s.objects)
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:o.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
if len(meshes)>1:bpy.ops.object.join()
m=bpy.context.object;m.name='Tarot05_Larry_the_Llama_Mesh'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def coords(mesh):
    arr=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',arr);return arr.reshape(-1,3)
p=coords(m.data);lo=p.min(0);hi=p.max(0);span=hi-lo
print('SOURCE_BOUNDS',lo.tolist(),hi.tolist(),'vertices',len(p),'triangles',len(m.data.polygons),flush=True)
assert np.allclose(span,[.832889,1.342976,1.903416],atol=.001)
if a.triangles>0 and len(m.data.polygons)>a.triangles:
    mod=m.modifiers.new('UV-preserving runtime derivative','DECIMATE');mod.ratio=a.triangles/len(m.data.polygons)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    print('DERIVATIVE',len(m.data.vertices),len(m.data.polygons),flush=True)
# Profile uses source-normalized (x, forward_z, height_y), mapped to actual
# Blender measured dimensions. Asymmetric front legs are individually fitted.
def pt(v):return Vector((lo[0]+span[0]*v[0],lo[1]+span[1]*(1-v[1]),lo[2]+span[2]*v[2]))
arm_data=bpy.data.armatures.new('Armature')
arm=bpy.data.objects.new('Armature',arm_data);s.collection.objects.link(arm)
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.mode_set(mode='EDIT')
def bone(n,h,t,parent=None,deform=True):
    b=arm_data.edit_bones.new(n);b.head=pt(h);b.tail=pt(t);b.use_deform=deform
    if parent:b.parent=arm_data.edit_bones[parent]
    return b
bone('root',(.50,.43,.015),(.50,.43,.17),deform=False)
bone('pelvis',(.50,.24,.43),(.50,.36,.47),'root')
bone('spine',(.50,.36,.47),(.50,.51,.49),'pelvis')
bone('chest',(.50,.51,.49),(.50,.67,.51),'spine')
bone('neck_base',(.50,.67,.51),(.50,.72,.65),'chest')
bone('neck',(.50,.72,.65),(.50,.76,.80),'neck_base')
bone('head',(.50,.76,.80),(.50,.87,.86),'neck')
bone('muzzle',(.50,.87,.86),(.50,.96,.81),'head')
bone('jaw',(.50,.81,.78),(.50,.94,.735),'head')
bone('tail_01',(.50,.12,.48),(.50,.055,.455),'pelvis')
bone('tail_02',(.50,.055,.455),(.50,.018,.395),'tail_01')
for side,side_x in [('l',1),('r',-1)]:
    fx=lambda t:.5+side_x*t
    bone('ear_'+side,(fx(.14),.78,.885),(fx(.20),.80,.94),'head')
    bone('ear_tip_'+side,(fx(.20),.80,.94),(fx(.21),.84,.975),'ear_'+side)
    bone('tassel_'+side,(fx(.14),.77,.78),(fx(.23),.73,.72),'neck')
    bone('pack_'+side,(fx(.16),.43,.48),(fx(.36),.43,.48),'spine')
    bone('cape_'+side,(fx(.22),.43,.37),(fx(.28),.43,.18),'spine')
# Individually measured left and right front hoof position/leg trajectory.
profiles={
'front_leg_l':[(.68,.66,.44),(.68,.675,.285),(.67,.705,.17),(.67,.72,.055),(.685,.79,.015)],
'front_leg_r':[(.32,.65,.44),(.32,.645,.285),(.35,.655,.165),(.35,.605,.055),(.32,.67,.015)],
'back_leg_l':[(.67,.25,.43),(.68,.255,.25),(.65,.102,.145),(.65,.11,.045),(.67,.17,.015)],
'back_leg_r':[(.33,.25,.43),(.32,.255,.25),(.35,.102,.145),(.35,.11,.045),(.32,.17,.015)]
}
for n,points in profiles.items():
    parent='chest' if n.startswith('front') else 'pelvis'
    names=[n,n.replace('leg','knee'),n.replace('leg','ankle'),n.replace('leg','hoof')]
    for i,name in enumerate(names):
        bone(name,points[i],points[i+1],parent)
        parent=name
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT');m.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
auto=False
try:auto='FINISHED' in bpy.ops.object.parent_set(type='ARMATURE_AUTO')
except RuntimeError as e:print('AUTO_WEIGHT_ERROR',e,flush=True)
m.parent=arm
md=next((x for x in m.modifiers if x.type=='ARMATURE' and x.object==arm),None)
if md is None:md=m.modifiers.new('Armature','ARMATURE');md.object=arm
md.use_deform_preserve_volume=True
deform=[b for b in arm.data.bones if b.use_deform]
groups=[m.vertex_groups.get(b.name) or m.vertex_groups.new(name=b.name) for b in deform]
group_ids={g.index:k for k,g in enumerate(groups)}
names=[b.name for b in deform]; ni={n:i for i,n in enumerate(names)}
p=coords(m.data);N=len(p);x=(p[:,0]-lo[0])/span[0];f=1-(p[:,1]-lo[1])/span[1];h=(p[:,2]-lo[2])/span[2]
W=np.zeros((N,len(groups)),np.float32)
for v in m.data.vertices:
    for g in v.groups:
        if g.group in group_ids and g.weight>0: W[v.index,group_ids[g.group]]=g.weight
raw=W.sum(1);zero=(raw<1e-8);print('AUTO_WEIGHT_FINISHED',auto,'zero_before_fallback',int(zero.sum()),flush=True)
W/=np.maximum(raw[:,None],1e-8)
# Nearest segment fallback and anatomical prior use measured bone positions.
# Lower legs are isolated by BOTH actual side and front/back footprint so
# heat cannot bind a hoof to the opposite leg or a dangling cape to a hoof.
starts=np.array([b.head_local[:] for b in deform],np.float32);ends=np.array([b.tail_local[:] for b in deform],np.float32);seg=ends-starts
def smoothstep(t):t=np.clip(t,0,1);return t*t*(3-2*t)
for st in range(0,N,10000):
    sl=slice(st,min(st+10000,N));pp=p[sl];xx=x[sl];ff=f[sl];hh=h[sl];w=W[sl]
    v=pp[:,None,:]-starts[None,:,:];u=np.clip(np.sum(v*seg[None,:,:],axis=2)/np.sum(seg*seg,axis=1)[None,:],0,1)
    dd=np.sum((v-u[:,:,None]*seg[None,:,:])**2,axis=2)
    w0=np.zeros_like(dd)
    nearest=np.argsort(dd,axis=1)[:,:4];dist=np.take_along_axis(dd,nearest,axis=1)
    ww=(dist+(.013*span[2])**2)**-2;ww/=ww.sum(axis=1,keepdims=True)
    np.put_along_axis(w0,nearest,ww,axis=1)
    missing=zero[sl];w[missing]=w0[missing]
    # Soft separation only at fitted lower-leg volumes. Central cloth is
    # deliberately isolated and remains attached to trunk/cape controls.
    strength=np.zeros(len(pp),np.float32)
    prior=np.zeros_like(w)
    for n in profiles:
        side=n[-1];right=(xx<.5) if side=='r' else (xx>.5)
        depth=(ff>.55) if n.startswith('front') else (ff<.31)
        ids=[ni[n],ni[n.replace('leg','knee')],ni[n.replace('leg','ankle')],ni[n.replace('leg','hoof')]]
        d=dd[:,ids];min_dist=np.sqrt(d.min(1))
        # Complete isolation at hoof, taper smoothly to ordinary heat at hip.
        gate=smoothstep((.31-hh)/.11)*smoothstep((.115-min_dist)/.07)*right*depth
        iw=(d+(.017*span[2])**2)**-2;iw/=iw.sum(1,keepdims=True)
        prior[:,ids]=iw*gate[:,None]
        strength=np.maximum(strength,gate)
    w[:]=w*(1-strength[:,None])+prior
    w/=np.maximum(w.sum(1,keepdims=True),1e-8)
# Smooth weights along real mesh edges. Length weighting preserves fine
# surface anatomy, and smooth rank capping avoids abrupt influence seams.
edges=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2)
src=np.concatenate([edges[:,0],edges[:,1]]);dst=np.concatenate([edges[:,1],edges[:,0]])
weight=1/np.maximum(np.linalg.norm(p[src]-p[dst],axis=1),.001*span[2]);sums=np.bincount(src,weights=weight,minlength=N).astype(np.float32);den=np.maximum(sums,1e-8)
# High-resolution runtime skin smooths with a dozen local passes. Source
# full topology is separately selectable; smoothing count follows density.
for _ in range(12):
    avg=np.empty_like(W)
    for j in range(W.shape[1]):avg[:,j]=np.bincount(src,weights=weight*W[dst,j],minlength=N)/den
    W=np.where((sums>0)[:,None],.48*W+.52*avg,W)
keep=np.argsort(-W,axis=1,kind='stable')[:,:8];ordered=np.take_along_axis(W,keep,axis=1)
cut=np.partition(W,-9,axis=1)[:,-9];active=np.maximum(ordered-cut[:,None],0)
bad=active.sum(1)<1e-7;active[bad]=ordered[bad];active/=np.maximum(active.sum(1,keepdims=True),1e-8)
# Remove previous weights and assign normalized eight-or-fewer glTF values.
for g in list(m.vertex_groups):g.remove(list(range(N)))
for idx,(keys,vals) in enumerate(zip(keep,active)):
    assert vals.sum()>.999
    for k,w in zip(keys,vals):
        if w>1e-7:groups[int(k)].add([idx],float(w),'REPLACE')
bad=0;err=0.;owned={g.index for g in groups}
for v in m.data.vertices:
    total=sum(g.weight for g in v.groups if g.group in owned and g.weight>0)
    bad+=total<1e-8;err=max(err,abs(total-1))
assert bad==0 and err<1e-4,(bad,err)
print('WEIGHT_CHECK',N,'bones',len(arm.data.bones),'zero',bad,'max_error',err,flush=True)
# Two genuine deterministic actions in pose mode; root remains fixed. Four
# leg chains use diagonal walk phase; distal joints bend independently.
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.mode_set(mode='POSE')
for b in arm.pose.bones:b.rotation_mode='QUATERNION'
arm.animation_data_create()
def rotate(n,angles):
    b=arm.pose.bones[n];basis=b.bone.matrix_local.to_quaternion();r=Quaternion()
    for axis,deg in angles:r=(basis.inverted()@Quaternion(Vector(axis),math.radians(deg))@basis)@r
    b.rotation_quaternion=r
def move(n,d):
    b=arm.pose.bones[n];b.location=b.bone.matrix_local.to_quaternion().inverted()@Vector(d)
def toe_position(points,angles,parent_matrix):
    # Rest segment vectors in armature coordinates; all gait rotations are
    # around the corresponding rest-space sagittal axis. Cumulative x rotation
    # gives the exact chain tip for that parent pose, without extra mesh evals.
    tip=np.array(points[0],np.float64);theta=0.
    for i,delta in enumerate(np.diff(np.array(points,np.float64),axis=0)):
        theta+=math.radians(angles[i]);co=math.cos(theta);si=math.sin(theta)
        tip += (delta[0],co*delta[1]-si*delta[2],si*delta[1]+co*delta[2])
    world=parent_matrix @ Vector(tip)
    return np.array([world.y,world.z],np.float64)

def grounded_angles(n,travel,lift):
    pts=[pt(v) for v in profiles[n]]
    parent=arm.pose.bones['chest' if n.startswith('front') else 'pelvis']
    mat=parent.matrix @ parent.bone.matrix_local.inverted()
    front=n.startswith('front')
    goal=np.array([pts[-1].y+.118*travel,pts[-1].z+(.072 if front else .082)*lift])
    v=np.array([10.5*travel, (15 if front else 20)*lift,(-12 if front else -16)*lift,-3*travel-3*lift],np.float64)
    bounds=np.array([25.,40.,40.])
    for _ in range(10):
        cur=toe_position(pts,v,mat);error=goal-cur
        if np.linalg.norm(error)<.0008:break
        J=np.zeros((2,3))
        for k in range(3):
            test=v.copy();test[k]+=.2;J[:,k]=(toe_position(pts,test,mat)-cur)/.2
        # Min-norm damped correction across shoulder/hip, knee and ankle.
        # A finite bound keeps the silhouette anatomical even for an
        # unusually short limb in this original asymmetric sculpt.
        correction=J.T@np.linalg.solve(J@J.T+np.eye(2)*1e-7,error)
        v[:3]=np.clip(v[:3]+np.clip(correction,-10,10),-bounds,bounds)
    return v

def pose(t,kind):
    if t>=1.:t=0.
    c=2*math.pi*t;walk=kind=='walk';phase=math.sin(c)
    for b in arm.pose.bones:b.location=(0,0,0);b.rotation_quaternion=(1,0,0,0);b.scale=(1,1,1)
    move('pelvis',(span[0]*(.013*phase if walk else .0015*phase),0,span[2]*(.008*(1-math.cos(2*c))/2 if walk else .003*(1-math.cos(c))/2)))
    rotate('pelvis',[((0,1,0),1.5*phase if walk else .45*phase)])
    rotate('spine',[((0,1,0),-1.2*phase if walk else -.25*phase),((1,0,0),.9*math.cos(c))])
    rotate('chest',[((0,1,0),-.8*phase)])
    rotate('neck_base',[((1,0,0),1.8*math.cos(c) if walk else .9*phase)])
    rotate('neck',[((1,0,0),-2.6*math.cos(c) if walk else .7*phase),((0,0,1),1.2*phase)])
    rotate('head',[((1,0,0),1.2*math.cos(c)),((0,0,1),1.7*phase)])
    rotate('jaw',[((1,0,0),.5*(1-math.cos(c)))])
    for side,sg in [('l',1),('r',-1)]:
        rotate('ear_'+side,[((0,1,0),sg*(2.0*math.sin(c+.6*sg))),((1,0,0),1.3*math.cos(c))])
        rotate('ear_tip_'+side,[((0,1,0),sg*2*math.cos(c-.2))])
        rotate('tassel_'+side,[((1,0,0),2.2*math.sin(c-.5)),((0,1,0),sg*1.6*phase)])
        rotate('cape_'+side,[((1,0,0),2.8*math.sin(c-.65) if walk else .8*phase)])
        rotate('pack_'+side,[((1,0,0),.8*math.cos(c))])
    # Alternating diagonal stance/swing; black-box toe targets computed on
    # the measured four rest chains. Each planted toe follows the ground
    # while unplanted toes lift toward the next stride.
    if walk:bpy.context.view_layer.update()
    for n in profiles:
        diag=1 if n in ['front_leg_l','back_leg_r'] else -1
        if walk:
            travel=diag*math.cos(c)
            lift=max(0.,-diag*math.sin(c))
            angles=grounded_angles(n,travel,lift)
        else:angles=(.4*diag*phase,0,0,0)
        for key,deg in zip([n,n.replace('leg','knee'),n.replace('leg','ankle'),n.replace('leg','hoof')],angles):
            rotate(key,[((1,0,0),float(deg))])
    rotate('tail_01',[((0,0,1),5*math.sin(c-.2) if walk else 2.5*math.sin(c-.2))])
    rotate('tail_02',[((0,0,1),7*math.sin(c-.55) if walk else 3.5*math.sin(c-.55))])
def action(name,end):
    act=bpy.data.actions.new(name);arm.animation_data.action=act
    frames=sorted(set(list(range(1,end,3))+[end]))
    for frame in frames:
        pose((frame-1)/(end-1),name)
        for b in arm.pose.bones:
            b.keyframe_insert('location',frame=frame,group=b.name);b.keyframe_insert('rotation_quaternion',frame=frame,group=b.name)
    for fc in act.fcurves:
        for k in fc.keyframe_points:
            k.interpolation='BEZIER';k.handle_left_type='AUTO_CLAMPED';k.handle_right_type='AUTO_CLAMPED'
        assert abs(fc.keyframe_points[0].co[1]-fc.keyframe_points[-1].co[1])<1e-6
    track=arm.animation_data.nla_tracks.new();track.name=name;strip=track.strips.new(name,1,act);strip.action_frame_start=1;strip.action_frame_end=end
    arm.animation_data.action=None;track.mute=True
    return track
tracks=[action('idle',60),action('walk',30)]
for tr in tracks:tr.mute=False
bpy.ops.object.mode_set(mode='OBJECT');s.frame_set(1);s.frame_start=1;s.frame_end=60
for tr in tracks: print('ACTION_NLA',tr.name,tr.strips[0].action.name,list(tr.strips[0].action.frame_range),'mute',tr.mute,flush=True)
os.makedirs(os.path.dirname(os.path.abspath(a.output)),exist_ok=True)
bpy.ops.object.select_all(action='DESELECT');m.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.export_scene.gltf(filepath=a.output,export_format='GLB',use_selection=True,export_yup=True,export_apply=True,
    export_skins=True,export_animations=True,export_all_influences=True,export_nla_strips=True,export_animation_mode='NLA_TRACKS',export_optimize_animation_size=False)
with open(a.output,'rb') as f:
    magic,version,length=struct.unpack('<4sII',f.read(12));n,typ=struct.unpack('<I4s',f.read(8));gltf=json.loads(f.read(n))
assert magic==b'glTF' and version==2 and gltf.get('skins')
assert {x['name'] for x in gltf['animations']}=={'idle','walk'}
print('EXPORTED',a.output,'vertices',N,'bones',len(arm.data.bones),'zero_weights',bad,'tracks',sorted(x['name'] for x in gltf['animations']),flush=True)
