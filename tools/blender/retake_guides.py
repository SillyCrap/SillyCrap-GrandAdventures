#!/usr/bin/env python3
"""Native bpy retakes for the authentic four-arm Doc and four-wing Marty.
Doc walks on actual digitigrade limbs. Marty uses a true wing-powered hover in
legacy walk slot: the source's fused opposite legs cannot safely take normal strides.
No production replacement, no direct glTF editing; preserve original rig and texture.
"""
import bpy,sys,math,json,pathlib,hashlib,argparse,importlib.util
from mathutils import Vector,Quaternion
P=pathlib.Path;ap=argparse.ArgumentParser();ap.add_argument('--character',choices=['doc','marty'],required=True);ap.add_argument('--source',type=P,required=True);ap.add_argument('--profile',type=P,required=True);ap.add_argument('--shared-script',type=P,required=True);ap.add_argument('--output',type=P,required=True);ap.add_argument('--leg-gain',type=float,default=1);ap.add_argument('--arm-gain',type=float,default=1);ap.add_argument('--wing-gain',type=float,default=1);ap.add_argument('--repair-edge-neighborhood',action='store_true');ap.add_argument('--repair-weight-seams',action='store_true');args=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
if args.output.exists():raise FileExistsError(args.output)
for g in (args.leg_gain,args.arm_gain,args.wing_gain):assert .15<=g<=1.2
S=importlib.util.spec_from_file_location('common_rig',args.shared_script);R=importlib.util.module_from_spec(S);S.loader.exec_module(R);base_pose=R.pose;ST=.58

def update():bpy.context.view_layer.update()
def set_world_rot(b,q):
 loc=b.location.copy();scale=b.scale.copy();m=q.to_matrix().to_4x4();m.translation=b.head.copy();b.matrix=m;b.location=loc;b.scale=scale;b.rotation_mode='XYZ';update()
def delta_world(b,axis,deg):set_world_rot(b,Quaternion(Vector(axis),math.radians(deg))@b.matrix.to_quaternion())
def offset(b,d):b.location=b.bone.matrix_local.to_3x3().inverted()@Vector(d);update()
def project(v,u):return v-u*v.dot(u)
def align_child(b,child,v):
 cur=child.head-b.head
 if min(cur.length,v.length)<1e-6:raise RuntimeError('Degenerate chain '+b.name)
 set_world_rot(b,cur.normalized().rotation_difference(v.normalized())@b.matrix.to_quaternion())
def rest_leg(arm,s):
 d=arm.data.bones;h=d['thigh_'+s].head_local;k=d['shin_'+s].head_local;f=d['foot_'+s].head_local;v=(f-h).normalized();pole=project(k-h,v).normalized();return (k-h).length,(f-k).length,f.copy(),pole

def solve_leg(arm,s,ankle):
 b=arm.pose.bones;th=b['thigh_'+s];sh=b['shin_'+s];fo=b['foot_'+s];l1,l2,_,pole=rest_leg(arm,s);h=th.head.copy();v=ankle-h;u=v.normalized();dist=max(abs(l1-l2)+1e-5,min(l1+l2-1e-5,v.length));along=(l1*l1-l2*l2+dist*dist)/(2*dist);bh=math.sqrt(max(0,l1*l1-along*along));p=project(pole,u)
 if p.length<1e-5:p=project(Vector((0,-1,0)),u)
 knee=h+u*along+p.normalized()*bh;align_child(th,sh,knee-h);align_child(sh,fo,ankle-sh.head);set_world_rot(fo,fo.bone.matrix_local.to_quaternion())

def ground_track(q,L):
 q=q%1.;half=.10*L*args.leg_gain;lift=.075*L*args.leg_gain
 if q<=ST:return -half+2*half*q/ST,0.,0.
 u=(q-ST)/(1-ST);m=2*half*(1-ST)/ST;y=(2*u**3-3*u*u+1)*half+(u**3-2*u*u+u)*m+(-2*u**3+3*u*u)*(-half)+(u**3-u*u)*m;return y,lift*math.sin(math.pi*u)**1.5,(-7*math.sin(math.pi*u))*args.leg_gain

def chain_arm(arm,upper,lower,hand,phase,kind):
 b=arm.pose.bones;u=b[upper];v=b[lower];w=b[hand];vec=(v.head-u.head).normalized();f=(w.head-v.head).normalized();base_flex=math.degrees(vec.angle(f));existing=project(f,vec).normalized();g=args.arm_gain
 if kind=='equipment':
  # Upper pair keeps real scanner/scroll rigid relative to original hand.
  # Slow asymmetrical re-check gesture, stable shoulder and authored grip.
  swing=3.5*math.sin(phase)*g;lo=max(8,base_flex-4*g);hi=min(125,base_flex+8*g)
 else:swing=11*math.sin(phase)*g;lo=max(10,base_flex-5*g);hi=min(105,max(base_flex+13*g,lo+20*g))
 new=(Quaternion(Vector((1,0,0)),math.radians(swing))@vec).normalized();pole=project(existing,new)
 if pole.length<1e-5:pole=project(Vector((0,-1,0)),new)
 flex=math.radians(lo+(hi-lo)*(.5+.5*math.cos(phase+math.pi*.32)));align_child(u,v,new);align_child(v,w,new*math.cos(flex)+pole.normalized()*math.sin(flex))

def pose(arm,phase,kind,height,roles=None,neutral=None):
 base_pose(arm,phase,'idle' if kind=='walk' else kind,height,roles,neutral);update();b=arm.pose.bones
 if kind!='walk':return
 s=math.sin(phase);c=math.cos(phase);s2=math.sin(2*phase);c2=math.cos(2*phase);l1,l2,_,_=rest_leg(arm,'l');L=l1+l2;G=args.leg_gain;W=args.wing_gain
 if args.character=='doc':
  sx=.018*L*math.cos(phase-math.pi*ST)*G;dz=(-.022+.009*(1-c2))*L*G;offset(b['pelvis'],(sx,0,dz));delta_world(b['pelvis'],(0,0,1),1.5*s*G);delta_world(b['chest'],(0,0,1),-1.6*s*G)
  for side,sg,ph in [('l',1,phase),('r',-1,phase+math.pi)]:
   q=(ph/(2*math.pi))%1;y,z,pitch=ground_track(q,L);_,_,a0,_=rest_leg(arm,side);solve_leg(arm,side,a0+Vector((0,y,z)));delta_world(b['foot_'+side],(1,0,0),pitch)
   chain_arm(arm,'lower_arm_'+side,'lower_forearm_'+side,'lower_hand_'+side,ph,'free');chain_arm(arm,'upper_arm_'+side,'upper_forearm_'+side,'upper_hand_'+side,phase+sg*.75,'equipment')
   # Folded wings articulate subtly but don't pretend to power flight.
   delta_world(b['wing_'+side],(0,0,1),sg*(3.5+2*s2)*W);delta_world(b['wing_'+side],(0,1,0),sg*2.5*c2*W)
   delta_world(b['antenna_'+side],(1,0,0),4*math.sin(ph)*args.arm_gain);delta_world(b['antenna_tip_'+side],(0,0,1),sg*5*math.sin(ph-.5)*args.arm_gain);delta_world(b['coat_tail_'+side],(1,0,0),1.7*math.sin(phase-.7)*G)
 else:
  # Temporal Drifter: true hero hover, original fused legs never pulled in opposite
  # directions. In-place body floats +5cm, coupled leg tuck, four independent wing beats.
  lift=height*(.060+.014*(1-c2));offset(b['pelvis'],(.012*height*s,0,lift));delta_world(b['chest'],(1,0,0),3*s2);delta_world(b['pelvis'],(0,0,1),1.8*s)
  for side,sg,ph in [('l',1,phase),('r',-1,phase+math.pi)]:
   _,_,a0,_=rest_leg(arm,side);dy=-.008*height*(1+c2)*G;z=lift+.014*height*(1+s2)*G;target=a0+Vector((0,dy,z));solve_leg(arm,side,target)
   chain_arm(arm,'upper_arm_'+side,'forearm_'+side,'hand_'+side,ph,'free')
   # Actual wing roots lie at +/-X behind the thorax. Global forward axis flap,
   # plus vertical-axis opening, upper and lower pairs lag independently.
   delta_world(b['upper_wing_'+side],(0,1,0),sg*(14*math.sin(2*phase)+6)*W);delta_world(b['upper_wing_'+side],(0,0,1),sg*9*math.cos(2*phase)*W)
   delta_world(b['lower_wing_'+side],(0,1,0),sg*(11*math.sin(2*phase-.7)-4)*W);delta_world(b['lower_wing_'+side],(0,0,1),sg*7*math.cos(2*phase-.7)*W)
   delta_world(b['mandible_'+side],(0,0,1),sg*3*math.sin(ph)*args.arm_gain);delta_world(b['mandible_tip_'+side],(1,0,0),2*math.sin(ph-.4)*args.arm_gain)
 if b['root'].location.length>1e-7:raise RuntimeError('in-place root translation')

def exact_guide_edge_repair(arm,body,acts):
    # Detect only the actual measured extreme edges, then equalize their
    # source skin influences including coincident seam duplicates. No vertices,
    # triangles, UVs, materials, poses or actions are modified.
    import numpy as np
    ref=R.mesh_coords(body);edges=np.array([tuple(e.vertices) for e in body.data.edges],dtype=int);lens=np.linalg.norm(ref[edges[:,0]]-ref[edges[:,1]],axis=1);mask=lens>1e-5;edges=edges[mask];lens=lens[mask];ad=arm.animation_data;tracks=list(ad.nla_tracks)
    for tr in tracks:tr.mute=True
    act,end=next((a,e) for a,e in acts if a.name=='walk');ad.action=act;sc=bpy.context.scene;bad=set()
    def dominant(i):
        g=max(body.data.vertices[i].groups,key=lambda g:g.weight);return body.vertex_groups[g.group].name
    allowed={'coat_tail_l','coat_tail_r','lower_forearm_l','scroll_l','shin_l','shin_r','wing_l'}
    for f in sorted(set([1,end]+list(range(1,end+1,max(1,end//12))))):
        sc.frame_set(f);update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();pts=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',pts);pts=pts.reshape(-1,3);ev.to_mesh_clear();actual=np.linalg.norm(pts[edges[:,0]]-pts[edges[:,1]],axis=1);idx=np.flatnonzero((actual/lens>2)&(actual-lens>.01))
        for i in idx:
            a,b=map(int,edges[i]);
            if dominant(a) in allowed and dominant(b) in allowed:bad.add((min(a,b),max(a,b)))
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
    if total>150:raise RuntimeError('Refusing broad edge seam repair '+str(total))
    for comp in expanded:
        weights={}
        for i in comp:
            for gg in body.data.vertices[i].groups:weights[gg.group]=weights.get(gg.group,0)+gg.weight/len(comp)
        best=sorted(weights.items(),key=lambda x:-x[1])[:4];tot=sum(x[1] for x in best)
        for i in sorted(comp):
            for group_id in [old.group for old in body.data.vertices[i].groups]:body.vertex_groups[group_id].remove([i])
            for gi,w in best:
                if w>1e-8:body.vertex_groups[gi].add([i],w/tot,'REPLACE')
    print('EXACT_EDGE_REPAIR',len(bad),'measured edges',total,'vertices',flush=True);return total

def digest(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for c in iter(lambda:f.read(2**20),b''):h.update(c)
 return h.hexdigest()

def main():
 src=digest(args.source);bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(args.source));arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(m.type=='ARMATURE' and m.object==arm for m in o.modifiers)];body=max(meshes,key=lambda x:len(x.data.vertices));bones=len(arm.data.bones);verts=sum(len(x.data.vertices) for x in meshes)
 for o in bpy.context.scene.objects:
  if o.animation_data:o.animation_data_clear()
  if o.type=='MESH' and o.data.shape_keys and o.data.shape_keys.animation_data:o.data.shape_keys.animation_data_clear()
 for a in list(bpy.data.actions):bpy.data.actions.remove(a)
 for b in arm.pose.bones:b.rotation_mode='XYZ';b.location=(0,0,0);b.rotation_euler=(0,0,0);b.scale=(1,1,1)
 update();pr=json.loads(args.profile.read_text())
 if args.repair_weight_seams:
  from types import SimpleNamespace
  names=(['thigh_l','thigh_r','shin_l','shin_r','foot_l','foot_r','wing_l','wing_r','coat_tail_l','coat_tail_r','lower_arm_l','lower_arm_r','lower_forearm_l','lower_forearm_r','upper_arm_l','upper_arm_r','upper_forearm_l','upper_forearm_r'] if args.character=='doc' else ['thigh_l','thigh_r','shin_l','shin_r','foot_l','foot_r','upper_wing_l','upper_wing_r','lower_wing_l','lower_wing_r','upper_arm_l','upper_arm_r','forearm_l','forearm_r']);cfg=SimpleNamespace(weight_smoothing={'iterations':3,'factor':.45,'bones':names,'weld_coincident':True});R.smooth_fitted_weights(cfg,body,{b.name for b in arm.data.bones if b.use_deform})
 height=R.bounds(meshes)[2][2];R.pose=pose;acts=R.make_actions(arm,height,pr['roles'],pr.get('neutral',[]));edge_repair=exact_guide_edge_repair(arm,body,acts) if args.repair_edge_neighborhood and args.character=='doc' else 0;qa=R.verify_poses(arm,body,acts);print('GUIDE_POSE_QA',json.dumps(qa,sort_keys=True),flush=True);z=sum(sum(not any(g.weight>1e-8 for g in v.groups) for v in m.data.vertices) for m in meshes);assert z==0
 args.output.parent.mkdir(parents=True,exist_ok=True);R.export_glb(args.output,arm,meshes);rt=R.roundtrip(args.output);assert digest(args.source)==src;out={'character':args.character,'locomotion':'ground' if args.character=='doc' else 'hover in walk slot; no unsafe fused leg stride','source':str(args.source),'source_sha256':src,'output':str(args.output),'output_sha256':digest(args.output),'bones':bones,'source_vertices':verts,'zero_weight_vertices':z,'qa':qa,'roundtrip':rt,'leg_gain':args.leg_gain,'arm_gain':args.arm_gain,'wing_gain':args.wing_gain,'exact_edge_repaired_vertices':edge_repair,'localized_weight_seams':args.repair_weight_seams,'review_only':True};args.output.with_suffix('.retake.json').write_text(json.dumps(out,indent=2)+'\n');print('SUCCESS_GUIDE',json.dumps(out,sort_keys=True),flush=True)
if __name__=='__main__':main()
