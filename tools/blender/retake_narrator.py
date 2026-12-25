#!/usr/bin/env python3
"""Standalone native bpy authoring retake of a verified skinned narrator GLB.
No source asset mutation or direct glTF edits. Existing weights/morphs/rig preserved.
Use --quality-scale to reduce only newly authored motion if QA reveals localized deformation.
"""
import bpy,sys,math,json,hashlib,pathlib,argparse,importlib.util
from mathutils import Vector,Quaternion,Matrix
P=pathlib.Path
argv=sys.argv[sys.argv.index('--')+1:];ap=argparse.ArgumentParser();ap.add_argument('--source',type=P,required=True);ap.add_argument('--profile',type=P,required=True);ap.add_argument('--shared-script',type=P,required=True);ap.add_argument('--output',type=P,required=True);ap.add_argument('--quality-scale',type=float,default=1.0);ap.add_argument('--repair-edge-neighborhood',action='store_true',help='Tiny measured upper_arm_r edge seam repair after pose authoring');ap.add_argument('--shoulder-gain',type=float,default=1.0,help='Independent shoulder swing gain; leg IK and real elbow flex unchanged');ap.add_argument('--repair-shoulder',action='store_true',help='Localized existing skin seam repair on derivative only; used for measured son right shoulder');args=ap.parse_args(argv)
assert .2<=args.quality_scale<=1.2
if args.output.exists():raise FileExistsError(args.output)
S=importlib.util.spec_from_file_location('common_rig',args.shared_script);R=importlib.util.module_from_spec(S);S.loader.exec_module(R)
old_pose=R.pose;quality=args.quality_scale
ST=.58

def track(q,L):
    """Virtual treadmill contact: stance has constant rearward velocity, swing
    returns to front on a Hermite curve, matching the stance endpoint velocity.
    Vertical lift zero at contact; fixed footprint lateral coordinate."""
    q=q%1.;half=.145*L*quality;lift=.120*L*quality
    if q<=ST:return -half+2*half*q/ST,0.,0.,True
    u=(q-ST)/(1-ST);m=2*half*(1-ST)/ST
    h00=2*u*u*u-3*u*u+1;h10=u*u*u-2*u*u+u;h01=-2*u*u*u+3*u*u;h11=u*u*u-u*u
    y=h00*half+h10*m+h01*(-half)+h11*m
    z=lift*math.sin(math.pi*u)**1.5
    pitch=math.radians((-8*math.sin(math.pi*u)+3*math.sin(2*math.pi*u))*quality)
    return y,z,pitch,False

def update():bpy.context.view_layer.update()

def set_rot_world(b,q):
    loc=b.location.copy();scale=b.scale.copy();mat=q.to_matrix().to_4x4();mat.translation=b.head.copy();b.matrix=mat;b.location=loc;b.scale=scale;b.rotation_mode='XYZ';update()

def align_child(b,child,wanted):
    cur=child.head-b.head
    if min(cur.length,wanted.length)<1e-6:raise RuntimeError('Degenerate anatomical link '+b.name)
    delta=cur.normalized().rotation_difference(wanted.normalized());set_rot_world(b,delta@b.matrix.to_quaternion())

def world_offset(b,vec):b.location=b.bone.matrix_local.to_3x3().inverted()@Vector(vec);update()

def project(v,onto):return v-onto*v.dot(onto)

def leg_data(arm,s):
    d=arm.data.bones;t=d['thigh_'+s].head_local;k=d['shin_'+s].head_local;a=d['foot_'+s].head_local
    return (k-t).length,(a-k).length,a.copy()

def leg_solve(arm,s,phase):
    b=arm.pose.bones;th=b['thigh_'+s];sh=b['shin_'+s];fo=b['foot_'+s];to=b['toe_'+s];l1,l2,a0=leg_data(arm,s);L=l1+l2
    q=(phase/(2*math.pi)+(0 if s=='l' else .5))%1.;y,z,pitch,stance=track(q,L);ankle=a0+Vector((0,y,z))
    hip=th.head.copy();v=ankle-hip;dist=v.length;u=v.normalized();d=max(abs(l1-l2)+1e-5,min(l1+l2-1e-5,dist));along=(l1*l1-l2*l2+d*d)/(2*d);bend=math.sqrt(max(0,l1*l1-along*along));pole=project(Vector((0,-1,0)),u).normalized();knee=hip+u*along+pole*bend
    align_child(th,sh,knee-hip);align_child(sh,fo,ankle-sh.head)
    foot_q=Quaternion(Vector((1,0,0)),pitch)@fo.bone.matrix_local.to_quaternion();set_rot_world(fo,foot_q)
    # Toe controls remain on the authentic foot/toe axis. Slight flex in recovery
    # only, with no stance contact displacement or foot telescoping.
    if not stance:
        uu=(q-ST)/(1-ST);q0=to.matrix.to_quaternion();delta=Quaternion(Vector((1,0,0)),math.radians(5*math.sin(math.pi*uu)*quality));set_rot_world(to,delta@q0)

def arm_motion(arm,s,phase):
    bones=arm.pose.bones;up=bones['upper_arm_'+s];fore=bones['forearm_'+s];hand=bones['hand_'+s]
    base_u=(fore.head-up.head).normalized();base_f=(hand.head-fore.head).normalized();neutral_flex=math.degrees(base_u.angle(base_f))
    # Slight additional lowering beyond the previously proven neutral shoulder;
    # use actual world side and flex plane, not guessed local Euler X.
    side=1 if s=='l' else -1;ph=phase+(0 if s=='l' else math.pi);down=Quaternion(Vector((0,-1,0)),math.radians(-side*8*quality*args.shoulder_gain));counter=Quaternion(Vector((1,0,0)),math.radians(-14*math.sin(ph)*quality*args.shoulder_gain));u=(counter@down@base_u).normalized()
    # The original rest elbow is almost straight. Preserve its plane but bias to
    # the anatomical front so elbow flex, not whole-arm translation, is visible.
    existing=project(base_f,base_u);forward=project(Vector((0,-1,0)),u);ep=project(existing,u)
    p=(forward.normalized()*.65+ep.normalized()*.35).normalized() if ep.length>1e-5 and forward.length>1e-5 else forward.normalized()
    low=max(20.,min(37.,neutral_flex));high=min(62.,low+29.*quality);flex=math.radians(low+(high-low)*(.5+.5*math.cos(ph+math.pi*.35)))
    align_child(up,fore,u);f=(u*math.cos(flex)+p*math.sin(flex)).normalized();align_child(fore,hand,f)

def pose(arm,phase,kind,height,roles=None,neutral=None):
    old_pose(arm,phase,'idle' if kind=='walk' else kind,height,roles,neutral)
    if kind!='walk':update();return
    update();b=arm.pose.bones;l1,l2,_=leg_data(arm,'l');L=l1+l2
    # Hip rises over support, drops and shifts over stance side, with actual
    # shoulder counter twist. No world/root translation or scale keyframes.
    sx=.035*L*math.cos(phase-math.pi*ST)*quality;dz=(-.038+.014*(1-math.cos(2*phase)))*L*quality
    world_offset(b['pelvis'],(sx,0,dz))
    hipq=Quaternion(Vector((0,0,1)),math.radians(2.5*math.sin(phase)*quality));set_rot_world(b['pelvis'],hipq@b['pelvis'].matrix.to_quaternion())
    cq=Quaternion(Vector((0,0,1)),math.radians(-3.5*math.sin(phase)*quality));set_rot_world(b['chest'],cq@b['chest'].matrix.to_quaternion())
    for s in ('l','r'):leg_solve(arm,s,phase);arm_motion(arm,s,phase)
    if b['root'].location.length>1e-7:raise RuntimeError('In-place root translation changed')


def exact_shoulder_edge_repair(arm,body,acts):
    # Detect only the actual measured extreme edges, then equalize their
    # source skin influences including coincident seam duplicates. No vertices,
    # triangles, UVs, materials, poses or actions are modified.
    import numpy as np
    ref=R.mesh_coords(body);edges=np.array([tuple(e.vertices) for e in body.data.edges],dtype=int);lens=np.linalg.norm(ref[edges[:,0]]-ref[edges[:,1]],axis=1);mask=lens>1e-5;edges=edges[mask];lens=lens[mask];ad=arm.animation_data;tracks=list(ad.nla_tracks)
    for tr in tracks:tr.mute=True
    act,end=next((a,e) for a,e in acts if a.name=='walk');ad.action=act;sc=bpy.context.scene;bad=set()
    def dominant(i):
        g=max(body.data.vertices[i].groups,key=lambda g:g.weight);return body.vertex_groups[g.group].name
    for f in sorted(set([1,end]+list(range(1,end+1,max(1,end//12))))):
        sc.frame_set(f);update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();pts=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',pts);pts=pts.reshape(-1,3);ev.to_mesh_clear();actual=np.linalg.norm(pts[edges[:,0]]-pts[edges[:,1]],axis=1);idx=np.flatnonzero((actual/lens>2)&(actual-lens>.01))
        for i in idx:
            a,b=map(int,edges[i]);
            if dominant(a)==dominant(b)=='upper_arm_r':bad.add((min(a,b),max(a,b)))
    ad.action=None
    for tr in tracks:tr.mute=False
    if not bad:print('EXACT_EDGE_REPAIR none',flush=True);return 0
    coords=ref;scale=max(float(np.ptp(coords,axis=0).max())*1e-6,1e-8);_,inv=np.unique(np.round(coords/scale).astype(np.int64),axis=0,return_inverse=True);groups={};components=[]
    for a,b in sorted(bad):
        merged={a,b};keep=[]
        for c in components:
            if c & merged:merged|=c
            else:keep.append(c)
        components=keep+[merged]
    # Expand to coincident UV seam duplicates; merge overlapping groups.
    expanded=[]
    for c in components:
        dup=set(np.flatnonzero(np.isin(inv,list({int(inv[i]) for i in c}))).tolist());merged=c|dup;keep=[]
        for old in expanded:
            if old&merged:merged|=old
            else:keep.append(old)
        expanded=keep+[merged]
    total=sum(len(c) for c in expanded)
    if total>100:raise RuntimeError('Refusing broad edge seam repair '+str(total))
    for comp in expanded:
        weights={}
        for i in comp:
            for gg in body.data.vertices[i].groups:weights[gg.group]=weights.get(gg.group,0)+gg.weight/len(comp)
        best=sorted(weights.items(),key=lambda x:-x[1])[:4];tot=sum(x[1] for x in best)
        for i in sorted(comp):
            for old in list(body.data.vertices[i].groups):body.vertex_groups[old.group].remove([i])
            for gi,w in best:
                if w>1e-8:body.vertex_groups[gi].add([i],w/tot,'REPLACE')
    print('EXACT_EDGE_REPAIR',len(bad),'measured edges',total,'vertices',flush=True);return total

def digest(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for c in iter(lambda:f.read(2**20),b''):h.update(c)
 return h.hexdigest()

def main():
    original=digest(args.source);bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(args.source));
    arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(x.type=='ARMATURE' and x.object==arm for x in o.modifiers)];body=max(meshes,key=lambda o:len(o.data.vertices));count=len(arm.data.bones);verts=sum(len(o.data.vertices) for o in meshes)
    for o in bpy.context.scene.objects:
        if o.animation_data:o.animation_data_clear()
        if o.type=='MESH' and o.data.shape_keys and o.data.shape_keys.animation_data:o.data.shape_keys.animation_data_clear()
    for a in list(bpy.data.actions):bpy.data.actions.remove(a)
    for pb in arm.pose.bones:pb.rotation_mode='XYZ';pb.location=(0,0,0);pb.rotation_euler=(0,0,0);pb.scale=(1,1,1)
    update();profile=json.loads(args.profile.read_text());
    if args.repair_shoulder:
        from types import SimpleNamespace
        cfg=SimpleNamespace(weight_smoothing={'iterations':4,'factor':.55,'bones':['upper_arm_r','clavicle_r','forearm_r'],'weld_coincident':True})
        R.smooth_fitted_weights(cfg,body,{b.name for b in arm.data.bones if b.use_deform})
    height=R.bounds(meshes)[2][2];R.pose=pose;acts=R.make_actions(arm,height,profile['roles'],profile.get('neutral',[]));repair_count=exact_shoulder_edge_repair(arm,body,acts) if args.repair_edge_neighborhood else 0;qa=R.verify_poses(arm,body,acts);print('POSE_QA_RETAKE',json.dumps(qa,sort_keys=True),flush=True)
    zeros=sum(sum(not any(g.weight>1e-8 for g in v.groups) for v in m.data.vertices) for m in meshes);assert not zeros
    args.output.parent.mkdir(parents=True,exist_ok=True);R.export_glb(args.output,arm,meshes);rt=R.roundtrip(args.output);assert digest(args.source)==original
    result={'source':str(args.source),'source_sha256':original,'output':str(args.output),'output_sha256':digest(args.output),'bone_count':count,'source_vertex_count':verts,'zero_weight_count':zeros,'pose_quality':qa,'roundtrip':rt,'quality_scale':quality,'exact_edge_repaired_vertices':repair_count,'shoulder_gain':args.shoulder_gain,'localized_right_shoulder_repair':args.repair_shoulder,'stance_fraction':ST,'clip_ranges':{'idle':[1,60],'walk':[1,30]},'fps':30,'original_models_untouched':True}
    args.output.with_suffix('.retake.json').write_text(json.dumps(result,indent=2)+'\n');print('SUCCESS_RETAKE',json.dumps(result,sort_keys=True),flush=True)
if __name__=='__main__':main()
