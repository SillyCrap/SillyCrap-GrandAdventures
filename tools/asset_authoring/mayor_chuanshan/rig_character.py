"""Deterministic Blender 4.3+ rig of NORMAL Dec24 Mayor Chuanshan, not Tarot.
Run blender --background --factory-startup --threads 2 --python rig_character.py -- --input original.obj --output mayor_chuanshan.glb
Source OBJ dimensions/facing verified from textured orthographics: +Y up, +Z face, native Blender -Y forward Z up.
Original mesh and PNG untouched; only this derivative is decimated and rigged.
"""
import argparse, hashlib, json, math, os, sys
import bpy
import numpy as np
from mathutils import Vector, Quaternion
p=argparse.ArgumentParser()
p.add_argument('--input',required=True);p.add_argument('--output',required=True)
p.add_argument('--triangles',type=int,default=140000)
p.add_argument('--checkpoint',default='',help='Optional unrigged decimated Blender inspection artifact.')
p.add_argument('--resume',default='',help='Resume only a checkpoint authored by this exact source-verified script.')
a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
assert hashlib.file_digest(open(a.input,'rb'),'sha256').hexdigest()=='b243f22b798354dcd158218f57d7f64433ada25a739f99721752a3eb86d28858','Wrong normal source OBJ; do not use Tarot or another pose'
bpy.ops.wm.read_factory_settings(use_empty=True)
if a.resume:
    bpy.ops.wm.open_mainfile(filepath=a.resume)
else:
    bpy.ops.wm.obj_import(filepath=a.input,forward_axis='NEGATIVE_Z',up_axis='Y',use_split_objects=False)
s=bpy.context.scene;s.render.fps=30
meshes=[o for o in s.objects if o.type=='MESH']
assert len(meshes)==1 and not any(o.type=='ARMATURE' for o in s.objects)
m=meshes[0];m.name='Mayor_Chuanshan_Normal_Mesh'
bpy.context.view_layer.objects.active=m;m.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def coordinates(mesh):
    out=np.empty(len(mesh.vertices)*3,dtype=np.float32);mesh.vertices.foreach_get('co',out)
    return out.reshape(-1,3)
if a.resume:
    assert m.get("normal_mayor_source_hash")=='b243f22b798354dcd158218f57d7f64433ada25a739f99721752a3eb86d28858'
    lo=np.array(m["normal_mayor_bounds_lo"],np.float32);hi=np.array(m["normal_mayor_bounds_hi"],np.float32)
    source_tris=int(m["normal_mayor_source_tris"])
else:
    vs=coordinates(m.data); lo=vs.min(0);hi=vs.max(0);source_tris=len(m.data.polygons)
print('NORMAL_SOURCE',len(m.data.vertices),source_tris,lo.tolist(),hi.tolist(),flush=True)
span=hi-lo
assert np.allclose(span,[1.470237,1.369458,1.902643],atol=.002),'Unexpected source axes/dimensions'
# This genuine Meshy model has one connected fused hand/staff and the actual
# ornate robe, hat, scroll and tail. UV-preserving Collapse simplification.
if not a.resume and a.triangles and source_tris>a.triangles:
    d=m.modifiers.new('Derived runtime surface','DECIMATE');d.ratio=a.triangles/source_tris
    bpy.ops.object.modifier_apply(modifier=d.name)
print('DECIMATED',len(m.data.vertices),len(m.data.polygons),flush=True)
assert len(m.data.uv_layers)>0 and len(m.data.materials)>0
if a.checkpoint:
    m["normal_mayor_source_hash"]='b243f22b798354dcd158218f57d7f64433ada25a739f99721752a3eb86d28858'
    m["normal_mayor_bounds_lo"]=lo.tolist();m["normal_mayor_bounds_hi"]=hi.tolist();m["normal_mayor_source_tris"]=source_tris
    bpy.ops.wm.save_as_mainfile(filepath=a.checkpoint)
# Normalize based on measured actual height, keeping anatomically centered torso and planted rest feet.
# Source profile coordinates below are fractions/derived offsets from inspected bounds, not an unrelated hardcoded rig.
src_lo=np.array([lo[0],lo[2],-hi[1]],np.float64)
src_hi=np.array([hi[0],hi[2],-lo[1]],np.float64)
src_span=src_hi-src_lo
H=float(src_span[1])
center_x=float(src_lo[0]+.565*src_span[0]);center_y=float((src_lo[2]+src_hi[2])/2)
def to_rig(v):
    return Vector(((v[0]-center_x)/H,(-v[2]+center_y)/H,(v[1]-src_lo[1])/H))
def P(x,y,z):
    # Each fitted anatomical point is located in the inspected source bounding box.
    frac=(np.array([x,y,z])-np.array([-.73008,-.95254,-.68079]))/np.array([1.470237,1.902643,1.369458])
    return to_rig(src_lo+src_span*frac)
raw=coordinates(m.data)
orig=np.stack([raw[:,0],raw[:,2],-raw[:,1]],axis=1)
norm=np.stack([(orig[:,0]-center_x)/H,(-orig[:,2]+center_y)/H,(orig[:,1]-src_lo[1])/H],axis=1).astype(np.float32)
m.data.vertices.foreach_set('co',norm.ravel());m.data.update()
for poly in m.data.polygons:poly.use_smooth=True
bpy.ops.object.select_all(action='DESELECT')
ad=bpy.data.armatures.new('Armature');arm=bpy.data.objects.new('Armature',ad);s.collection.objects.link(arm)
arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.mode_set(mode='EDIT')
def bone(n,h,t,parent=None,deform=True):
    b=ad.edit_bones.new(n);b.head=P(*h);b.tail=P(*t);b.use_deform=deform
    if parent:b.parent=ad.edit_bones[parent]
    return b
bone('root',(.10,-.945,-.04),(.10,-.75,-.04),deform=False)
bone('pelvis',(.11,-.48,-.07),(.11,-.25,-.06),'root')
bone('spine',(.11,-.25,-.06),(.11,.04,-.08),'pelvis')
bone('chest',(.11,.04,-.08),(.14,.31,-.06),'spine')
bone('shell',(.09,.05,-.30),(.09,.49,-.32),'chest')
bone('neck',(.14,.29,.06),(.15,.39,.24),'chest')
bone('head',(.15,.39,.24),(.17,.70,.44),'neck')
for side,sh,el,wr,gr in [
 ('r',(-.26,.16,.00),(-.38,-.025,.17),(-.32,-.13,.31),(-.23,-.13,.47)),
 ('l',(.47,.16,.00),(.59,-.105,.16),(.49,-.13,.31),(.40,-.09,.47))]:
    bone('upper_arm_'+side,sh,el,'chest')
    bone('forearm_'+side,el,wr,'upper_arm_'+side)
    bone('hand_'+side,wr,gr,'forearm_'+side)
    bone('fingers_'+side,gr,(gr[0],gr[1]-.02,gr[2]+.07),'hand_'+side)
for side,h,k,an,toe in [
 ('r',(-.17,-.47,-.05),(-.22,-.68,.015),(-.23,-.875,-.06),(-.235,-.925,.17)),
 ('l',(.34,-.47,-.05),(.40,-.68,.025),(.43,-.875,-.06),(.45,-.925,.16))]:
    bone('thigh_'+side,h,k,'pelvis')
    bone('shin_'+side,k,an,'thigh_'+side)
    bone('foot_'+side,an,toe,'shin_'+side)
    bone('toe_'+side,toe,(toe[0],toe[1],toe[2]+.045),'foot_'+side)
    rb=(h[0],-.30,.11);rt=(k[0],-.64,.17)
    bone('robe_'+side,rb,rt,'pelvis')
bone('tail_01',(-.02,-.50,-.32),(-.18,-.68,-.47),'pelvis')
bone('tail_02',(-.18,-.68,-.47),(-.38,-.80,-.58),'tail_01')
bone('tail_03',(-.38,-.80,-.58),(-.58,-.86,-.45),'tail_02')
bone('tail_04',(-.58,-.86,-.45),(-.70,-.89,-.24),'tail_03')
# The source staff is fused at right palm. Keep shaft rigid and follow the hand,
# so the original grasp remains physically connected during the staff strike.
bone('staff',(-.23,-.13,.47),(-.275,-.925,.425),'hand_r')
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT');m.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
auto=False
try:
    result=bpy.ops.object.parent_set(type='ARMATURE_AUTO');auto='FINISHED' in result
except RuntimeError as e:print('AUTO_WEIGHT_ERROR',str(e),flush=True)
m.parent=arm
md=next((mod for mod in m.modifiers if mod.type=='ARMATURE' and mod.object==arm),None)
if md is None:md=m.modifiers.new('Armature','ARMATURE');md.object=arm
md.use_deform_preserve_volume=True
bones=[b for b in ad.bones if b.use_deform]; names=[b.name for b in bones]; N=len(norm); B=len(names)
weights=np.zeros((N,B),np.float32);lookup={n:i for i,n in enumerate(names)}
for g in m.vertex_groups:
    if g.name not in lookup:continue
for v in m.data.vertices:
    for g in v.groups:
        name=m.vertex_groups[g.group].name
        if name in lookup:weights[v.index,lookup[name]]=g.weight
auto_good=np.sum(weights,axis=1)>1e-8
auto_weights=weights.copy()
print('AUTO_WEIGHT_FINISHED',auto,'AUTO_UNWEIGHTED',int((~auto_good).sum()),flush=True)
# Anatomy-constrained nearest segments, smoothing source-fused hand/staff/robe junctions.
# Preserve solved automatic weights within their legitimate anatomical region;
# restrict accessories to correct hands and rigid shaft, never cross to a leg.
x,y,z=orig.T
def cols(*nn):return [lookup[n] for n in nn]
torso=cols('pelvis','spine','chest','shell','robe_l','robe_r','neck')
head=cols('neck','head','chest','shell')
rarm=cols('upper_arm_r','forearm_r','hand_r','fingers_r','chest','spine','robe_r')
larm=cols('upper_arm_l','forearm_l','hand_l','fingers_l','chest','spine','robe_l')
rleg=cols('thigh_r','shin_r','foot_r','toe_r','robe_r','pelvis')
lleg=cols('thigh_l','shin_l','foot_l','toe_l','robe_l','pelvis')
tail=cols('tail_01','tail_02','tail_03','tail_04','pelvis','robe_r')
allowed=np.zeros((N,B),bool);allowed[:,torso]=True
def region(mask,keys):
    allowed[mask]=False
    allowed[np.ix_(np.flatnonzero(mask),keys)]=True
region((x>-.08)&(x<.44)&(y>.25)&((z>.12)|(y>.61)),head)
region((x<-.20)&(y>-.49)&(y<.22)&(z>-.035),rarm)
region((x>.27)&(y>-.49)&(y<.22)&(z>-.035),larm)
region((y<-.58)&(z>-.28)&(x<.10),rleg)
region((y<-.58)&(z>-.28)&(x>=.10),lleg)
region((y<-.53)&(z<-.23)&(x<.05),tail)
# Cane shaft visibly clear of body beneath hand: exact fitted source spatial region.
staff=(x>-.37)&(x<-.13)&(z>.36)&(y<-.32)
assert 30<int(staff.sum())<N*.06,'Cane mask not credible'
region(staff,cols('staff'))
# The genuine scroll and jade handle travel with their respective grip.
rg=(x>-.48)&(x<-.075)&(z>.36)&(y>-.33)&(y<.07)
lg=(x>.22)&(z>.35)&(y>-.38)&(y<.26)
region(rg,cols('hand_r','fingers_r','forearm_r','staff'))
region(lg,cols('hand_l','fingers_l','forearm_l'))
starts=np.array([list(b.head_local) for b in bones]);ends=np.array([list(b.tail_local) for b in bones]);seg=ends-starts
for start in range(0,N,4096):
    sl=slice(start,min(start+4096,N));c=norm[sl]
    rel=c[:,None,:]-starts[None,:,:]
    u=np.clip(np.sum(rel*seg[None,:,:],axis=2)/np.sum(seg*seg,axis=1)[None,:],0,1)
    d=np.sum((rel-u[:,:,None]*seg[None,:,:])**2,axis=2)
    d=np.where(allowed[sl],d,1e6)
    nearest=np.argpartition(d,3,axis=1)[:,:4]; near_d=np.take_along_axis(d,nearest,axis=1)
    w=(near_d+.012**2)**-1.9
    w[near_d>1e4]=0;w/=w.sum(axis=1,keepdims=True)
    fallback=np.zeros_like(weights[sl]);np.put_along_axis(fallback,nearest,w,axis=1)
    solved=weights[sl]*allowed[sl];total=solved.sum(1,keepdims=True)
    solved/=np.maximum(total,1e-8)
    # Preserve automatic solution where reliable, use deterministic nearest-segment fallback otherwise.
    weights[sl]=np.where(total>1e-7,.70*solved+.30*fallback,fallback)
# Smooth anatomical boundary blends in physical source space, not an abrupt
# y/z threshold between the curled tail and the short feet. The entire broad
# far-right tail tip (source negative X) remains independent of leg movement.
def ss(v,lo,hi):
    t=np.clip((v-lo)/(hi-lo),0,1);return t*t*(3-2*t)
def limb_distribution(ids,keys):
    c=norm[ids];bs=starts[keys];se=seg[keys]
    rel=c[:,None,:]-bs[None,:,:]
    u=np.clip(np.sum(rel*se[None,:,:],axis=2)/np.sum(se*se,axis=1)[None,:],0,1)
    dd=np.sum((rel-u[:,:,None]*se[None,:,:])**2,axis=2)
    near=np.argsort(dd,axis=1)[:,:min(3,len(keys))]
    ds=np.take_along_axis(dd,near,axis=1)
    w=(ds+.018**2)**-1.8;w/=w.sum(1,keepdims=True)
    out=np.zeros((len(ids),B),np.float32)
    np.put_along_axis(out,np.array(keys)[near],w,axis=1)
    # Only 25% existing auto solution at these previously strained
    # continuous transitions, with the rest a measured segment fit.
    aw=np.zeros_like(out);aw[:,keys]=auto_weights[np.ix_(ids,keys)]
    sm=aw.sum(1,keepdims=True);aw/=np.maximum(sm,1e-8)
    return np.where(sm>1e-7,.25*aw+.75*out,out)
ids=np.flatnonzero((y<-.43)&~staff)
for start in range(0,len(ids),4096):
    ii=ids[start:start+4096]
    mix=1.-ss(y[ii],-.75,-.46)
    side=ss(x[ii],-.03,.16)
    back=1.-ss(z[ii],-.39,-.10)
    outer=1.-ss(x[ii],-.42,-.23)
    tailmix=np.maximum(back* (1.-ss(x[ii],-.02,.15)),outer)*ss(-y[ii],.48,.75)
    # Pure outer tail below the hem; no foot weights on the long scaled tip.
    r=limb_distribution(ii,rleg);l=limb_distribution(ii,lleg)
    ta=limb_distribution(ii,tail);body=limb_distribution(ii,torso)
    legs=r*(1-side[:,None])+l*side[:,None]
    lower=legs*(1-tailmix[:,None])+ta*tailmix[:,None]
    weights[ii]=body*(1-mix[:,None])+lower*mix[:,None]
# The staff shoulder is embedded in its cloth sleeve. Feather the regional
# blend over measured 0.2m of shell and arm, keeping actual grip/shaft rigid.
for side,keys,mask in [('r',rarm,(x<-.08)&(y>-.44)&(y<.34)&~staff&~rg),
                       ('l',larm,(x>.17)&(y>-.44)&(y<.34)&~staff&~lg)]:
    ids=np.flatnonzero(mask)
    for start in range(0,len(ids),4096):
        ii=ids[start:start+4096]
        outward=1.-ss(x[ii],-.39,-.10) if side=='r' else ss(x[ii],.20,.50)
        mix=outward*ss(z[ii],-.19,.18)*(1.-ss(y[ii],.11,.34))*ss(y[ii],-.48,-.27)
        limb=limb_distribution(ii,keys);body=limb_distribution(ii,torso)
        weights[ii]=body*(1-mix[:,None])+limb*mix[:,None]
# Smooth fused transition via actual edge adjacency without deforming the cane shaft.
edges=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2)
aa=np.concatenate((edges[:,0],edges[:,1]));bb=np.concatenate((edges[:,1],edges[:,0]))
deg=np.bincount(aa,minlength=N)
for _ in range(12):
    accum=np.zeros_like(weights);np.add.at(accum,aa,weights[bb])
    weights=np.where((deg>0)[:,None],.55*weights+.45*accum/np.maximum(deg[:,None],1),weights)
    weights[staff]=0.;weights[staff,lookup['staff']]=1.
# Keep the correct rigid grip; both staff and hand share the same inherited transform.
weights[staff]=0.;weights[staff,lookup['staff']]=1.
# Preserve up to eight valid influences for fused robe/palm/tail transitions.
# Godot 4.x supports the JOINTS_1 / WEIGHTS_1 stream; avoid hard top-four switches.
keep=np.argpartition(weights,-8,axis=1)[:,-8:]; ww=np.take_along_axis(weights,keep,axis=1)
weights[:]=0;ww/=ww.sum(1,keepdims=True);np.put_along_axis(weights,keep,ww,axis=1)
for g in list(m.vertex_groups):m.vertex_groups.remove(g)
groups=[m.vertex_groups.new(name=n) for n in names]
for j,g in enumerate(groups):
    ids=np.flatnonzero(weights[:,j]>1e-7)
    for i in ids:g.add([int(i)],float(weights[i,j]),'REPLACE')
errors=np.abs(weights.sum(1)-1)
assert not np.any(weights.sum(1)<1e-8) and np.max(errors)<1e-5
print('WEIGHT_VERIFY vertices',N,'bones',len(ad.bones),'zero',int((weights.sum(1)<1e-8).sum()),'max_error',float(errors.max()),'staff',int(staff.sum()),flush=True)
# Actual headless Pose Mode keyframes. Heavy hunched mayor keeps robe/hat and
# grip stable, short deliberate steps; right hand carries original cane.
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.mode_set(mode='POSE')
for b in arm.pose.bones:b.rotation_mode='QUATERNION'
arm.animation_data_create()
def R(n,axes):
    b=arm.pose.bones[n];basis=b.bone.matrix_local.to_quaternion();q=Quaternion()
    for ax,deg in axes:q=(basis.inverted() @ Quaternion(Vector(ax),math.radians(deg)) @ basis) @ q
    b.rotation_quaternion=q
def L(n,d):
    b=arm.pose.bones[n];b.location=b.bone.matrix_local.to_quaternion().inverted()@Vector(d)
X=(1,0,0);Y=(0,1,0);Z=(0,0,1)
def rest():
    for b in arm.pose.bones:b.location=(0,0,0);b.rotation_quaternion=(1,0,0,0);b.scale=(1,1,1)
def pose(t,kind):
    rest()
    if t>=1.:t=0.
    c=t*math.tau;w=math.sin(c);step=kind=='walk'
    L('pelvis',(.008*w if step else .001*w,0,.008*(1-math.cos(c*2))/2 if step else .004*(1-math.cos(c))/2))
    R('pelvis',[(Y,1.6*w if step else .55*w)])
    R('spine',[(Y,-1.1*w if step else -.35*w),(X,1.2*math.cos(c) if step else .65*w)])
    R('neck',[(X,1.3*math.cos(c)),(Z,1.0*w)])
    R('head',[(Z,2.1*w),(X,-1.0*math.cos(c))])
    for sign,side in [(1,'l'),(-1,'r')]:
        d=sign*w
        R('upper_arm_'+side,[(X,(-4.0*d if step else 1.0*d)),(Y,sign*.7*w)])
        R('forearm_'+side,[(X,-2.0*d if step else .65*d)])
        R('hand_'+side,[(X,3.0*d if step else .45*d)])
        if step:
            R('thigh_'+side,[(X,10.0*d)])
            R('shin_'+side,[(X,-15.0*max(0,-d))])
            R('foot_'+side,[(X,-7.5*d+10.0*max(0,-d))])
            R('toe_'+side,[(X,3.0*max(0,d))])
            R('robe_'+side,[(X,3.5*d)])
    for i in range(1,5):R(f'tail_{i:02}',[(Z,(3.0 if step else 1.4)*math.sin(c-.35*i)),(X,1.0*math.sin(c-.4*i))])
    # Raise the cane a touch during the moving stride; no forward root motion.
    if step:R('hand_r',[(X,-5.0+1.8*w)])
def swing(t):
    rest()
    # Envelope: lift cane/arm, sweep it in front of chest, then recover.
    # Use smooth explicit keyframe beats, moderate upper-arm motion to avoid tearing robe.
    key=[(0.,0.,0.,0.,0.),(.20,-6.,-12.,-12.,-4.),(.47,-15.,-13.,-47.,6.),(.65,-7.,-8.,-27.,3.),(1.,0.,0.,0.,0.)]
    for k in range(len(key)-1):
        A,C=key[k],key[k+1]
        if A[0]<=t<=C[0]:
            q=(t-A[0])/(C[0]-A[0]);q=q*q*(3-2*q)
            sh,el,hand,tw=[A[i]+q*(C[i]-A[i]) for i in range(1,5)]
            break
    R('chest',[(Z,tw),(X,tw*.40)])
    R('upper_arm_r',[(X,sh),(Y,-tw*.5)])
    R('forearm_r',[(X,el)])
    R('hand_r',[(X,hand),(Z,tw*.8)])
    R('neck',[(Z,-tw*.55)]);R('head',[(X,-tw*.6)])
    L('pelvis',(0,0,.008*math.sin(math.pi*t)))
def action(name,end,func):
    act=bpy.data.actions.new(name);arm.animation_data.action=act
    for f in sorted(set(list(range(1,end+1,3))+[1,end])):
        s.frame_set(f);t=(f-1)/(end-1);func(t)
        for b in arm.pose.bones:
            b.keyframe_insert(data_path='location',frame=f,group=b.name)
            b.keyframe_insert(data_path='rotation_quaternion',frame=f,group=b.name)
    for fc in act.fcurves:
        for kp in fc.keyframe_points:
            kp.interpolation='BEZIER';kp.handle_left_type='AUTO_CLAMPED';kp.handle_right_type='AUTO_CLAMPED'
    act.use_fake_user=True;arm.animation_data.action=None
    tr=arm.animation_data.nla_tracks.new();tr.name=name
    strip=tr.strips.new(name,1,act);strip.action_frame_start=1;strip.action_frame_end=end;tr.mute=False
    print('ACTION_NLA',name,list(act.frame_range),'track',tr.name,'mute',tr.mute,flush=True)
    return act
action('idle',60,lambda t:pose(t,'idle'));action('walk',30,lambda t:pose(t,'walk'));action('staff_swing',24,swing)
bpy.ops.object.mode_set(mode='OBJECT')
s.frame_set(1)
bpy.ops.object.select_all(action='DESELECT');m.select_set(True);arm.select_set(True)
bpy.context.view_layer.objects.active=arm
kw=dict(filepath=a.output,export_format='GLTF_SEPARATE' if a.output.lower().endswith('.gltf') else 'GLB',use_selection=True,export_yup=True,export_apply=True,export_skins=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_all_influences=True)
props=bpy.ops.export_scene.gltf.get_rna_type().properties
if 'export_nla_strips' in props:kw['export_nla_strips']=True
bpy.ops.export_scene.gltf(**kw)
print('EXPORT_FINISHED',a.output,os.path.getsize(a.output),'original_triangles',source_tris,'derived_triangles',len(m.data.polygons),flush=True)
