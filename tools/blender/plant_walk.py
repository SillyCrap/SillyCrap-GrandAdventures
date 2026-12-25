"""Native Blender fitted two-segment hoof-contact cycle; candidate only."""
import bpy,sys,json,math,hashlib,runpy
import numpy as np
from mathutils import Vector,Quaternion,Matrix
from pathlib import Path
A=sys.argv[sys.argv.index('--')+1:];inp,out,common=map(Path,A[:3]);name=A[3]
assert inp.resolve()!=out.resolve();out.parent.mkdir(parents=True,exist_ok=True);R=runpy.run_path(str(common))
def sha(p):return hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
def load(p):
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(p));arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)];body=max(meshes,key=lambda x:len(x.data.vertices));return arm,meshes,body
def mesh_sig(meshes):
 sig=[]
 for m in meshes:
  m.data.calc_loop_triangles();v=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',v);imgs=[]
  for mat in m.data.materials:
   if mat and mat.node_tree:
    for nd in mat.node_tree.nodes:
     if nd.type=='TEX_IMAGE' and nd.image:
      px=np.empty(len(nd.image.pixels),np.float32);nd.image.pixels.foreach_get(px);imgs.append((tuple(nd.image.size),hashlib.sha256(px.tobytes()).hexdigest()))
  sig.append({'mesh':m.name,'vertices':len(m.data.vertices),'tris':len(m.data.loop_triangles),'point_sha':hashlib.sha256(v.tobytes()).hexdigest(),'textures':imgs})
 return sig
def content_sig(s):return sorted((x['tris'],tuple(sorted(x['textures']))) for x in s)
def make_specs(arm,body):
 b=arm.data.bones;coords=np.array([tuple(arm.matrix_world.inverted()@body.matrix_world@v.co) for v in body.data.vertices]);groups={g.index:g.name for g in body.vertex_groups}
 feet={}
 for leg in ('front','back'):
  for side in ('l','r'):
   k=leg+'_'+side;u=leg+'_leg_'+side;l=leg+'_knee_'+side;f=leg+'_hoof_'+side
   H=b[u].head_local.copy();K=b[l].head_local.copy();A=b[f].head_local.copy()
   d=(A-H).normalized();pole=K-(H+d*((K-H).dot(d)))
   assert pole.length>1e-5
   ids=[v.index for v in body.data.vertices if any(groups.get(g.group)==f and g.weight>.55 for g in v.groups)]
   vv=coords[ids];order=np.argsort(vv[:,2]);sole=np.array(ids)[order[:max(4,len(ids)//8)]];offsets=coords[sole]-np.asarray(A)
   feet[k]={'u':u,'k':l,'f':f,'H':H,'K':K,'A':A,'l1':(K-H).length,'l2':(A-K).length,'pole':pole.normalized(),'sole_ids':sole,'sole_offsets':offsets,'rest_sole_z':float(np.min(coords[sole,2])),'phase':0. if (leg=='front' and side=='l') or (leg=='back' and side=='r') else .5}
 return feet
arm,meshes,body=load(inp);src_sha=sha(inp);sig=mesh_sig(meshes);ad=arm.animation_data;oldidle=next(a for a in bpy.data.actions if a.name.startswith('idle'));oldwalk=next(a for a in bpy.data.actions if a.name.startswith('walk'))
feet=make_specs(arm,body);floor=min(x['rest_sole_z'] for x in feet.values())
# Stiffles deliberate slower deliberate gait; Larry slightly more stride and lift.
profile={'stance_fraction':.62,'amplitude':.09 if name=='stiffles' else .105,'lift':.078 if name=='stiffles' else .086,'crouch':.028 if name=='stiffles' else .032,'bounce':.006,'sway':.005,'toe_roll_degrees':8}
S=profile['stance_fraction'];amp=profile['amplitude'];lift=profile['lift'];s=profile
def qrot(axis,degrees):return Quaternion(Vector(axis),math.radians(degrees))
def update():bpy.context.view_layer.update()
def world_rot(p,axis,deg):
 if p is None:return
 h=p.head.copy();p.matrix=Matrix.Translation(h)@qrot(axis,deg).to_matrix().to_4x4()@Matrix.Translation(-h)@p.matrix
def reset():
 for b in arm.pose.bones:b.rotation_mode='QUATERNION';b.rotation_quaternion=(1,0,0,0);b.location=(0,0,0);b.scale=(1,1,1)
def target(leg,p):
 phase=(p+leg['phase'])%1
 if phase<S:
  yn=-amp+2*amp*phase/S;z=0.;tail=max(0.,(phase-(S-.13))/.13);pitch=-s['toe_roll_degrees']*math.sin(math.pi*tail/2)
 else:
  t=(phase-S)/(1-S);h=t*t*(3-2*t);yn=amp*(1-2*h)+(2*amp/S)*(1-S)*(2*t**3-3*t*t+t)
  z=lift*(math.sin(math.pi*t)**1.35);pitch=-s['toe_roll_degrees']*(1-t)*math.cos(math.pi*t)+5*math.sin(2*math.pi*t)
 M=qrot((1,0,0),pitch).to_matrix();mat=np.array(M)
 rotated=leg['sole_offsets']@mat.T;ankle=leg['A'].copy();ankle.y+=yn;ankle.z=floor-float(np.min(rotated[:,2]))+z
 return ankle,pitch,phase,z,yn
def solve(leg,desired,pitch):
 pb=arm.pose.bones;u=pb[leg['u']];k=pb[leg['k']];f=pb[leg['f']];H=u.head.copy();dv=desired-H;dist=dv.length
 a,b=leg['l1'],leg['l2'];safe=min(max(dist,abs(a-b)+1e-5),a+b-1e-5);d=dv.normalized();A=H+d*safe
 pole=leg['pole']-d*leg['pole'].dot(d)
 if pole.length<1e-7:pole=Vector((0,-1,0))-d*Vector((0,-1,0)).dot(d)
 pole.normalize()
 along=(a*a-b*b+safe*safe)/(2*safe);height=math.sqrt(max(0,a*a-along*along));want=H+d*along+pole*height
 def align(bone,current,wanted):
  h=bone.head.copy();q=(current-h).rotation_difference(wanted-h);bone.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@bone.matrix
 align(u,k.head.copy(),want);update();align(k,f.head.copy(),A);update()
 # Keep the actual fitted hoof bind orientation relative to floor except
 # intentional push-off/swing articulation. No arbitrary bone-tail relocation.
 F=f.head.copy();rot=qrot((1,0,0),pitch).to_matrix()@arm.data.bones[leg['f']].matrix_local.to_3x3()
 f.matrix=Matrix.Translation(F)@rot.to_4x4();update()
 return float((f.head-desired).length),bool(abs(safe-dist)>1e-6)
def bend_angle(u,k,a):
 v=(k-u);w=(a-k);return math.degrees(v.angle(w))
def metrics(act,phases=False):
 ad.action=act;frames=[];e=[] 
 for f in range(1,31):
  bpy.context.scene.frame_set(f);update();pb=arm.pose.bones;p=0 if f==30 else (f-1)/29
  ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();coords=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',coords);coords=coords.reshape(-1,3);ev.to_mesh_clear()
  row={'frame':f,'root_loc':tuple(pb['root'].location),'feet':{}}
  for key,leg in feet.items():
   H=pb[leg['u']].head.copy();K=pb[leg['k']].head.copy();A=pb[leg['f']].head.copy();v=coords[leg['sole_ids']];z=float(v[:,2].min());foot_center=v.mean(0)
   aim,pitch,phase,intended_lift,relative_y=target(leg,p)
   row['feet'][key]={'knee_flex_deg':bend_angle(H,K,A),'hip_to_hoof_m':(A-H).length,'upper_bone_deg_from_rest':math.degrees((K-H).angle(leg['K']-leg['H'])),'ankle_xyz':tuple(A),'sole_center_xyz':foot_center.tolist(),'sole_floor_error_m':z-floor,'gait_phase':phase,'stance':phase<S,'target_lift_m':intended_lift,'target_ankle_error_m':(A-aim).length if phases else None,'expected_pitch_deg':pitch}
  frames.append(row)
 ad.action=None
 summary={}
 for key in feet:
  vs=[x['feet'][key] for x in frames];stance=[v for v in vs if v['stance']];swing=[v for v in vs if not v['stance']]
  def extrema(k):return [min(v[k] for v in vs),max(v[k] for v in vs)]
  summary[key]={'knee_flex_deg':extrema('knee_flex_deg'),'hip_to_hoof_m':extrema('hip_to_hoof_m'),'upper_bone_deg_from_rest':extrema('upper_bone_deg_from_rest'),'sole_floor_error_m':extrema('sole_floor_error_m'),'max_stance_floor_error_m':max(abs(v['sole_floor_error_m']) for v in stance),'max_swing_clearance_m':max(v['sole_floor_error_m'] for v in swing),'max_target_ankle_error_m':max(v['target_ankle_error_m'] for v in vs) if phases else None,'max_root_translation_m':max(Vector(x['root_loc']).length for x in frames)}
  # In-place stance should cancel intended forward root translation -Y.
  # Compare actual sole center + virtual root displacement (within continuous
  # stance segment only; no wrap-boundary comparison).
  if phases:
   speed=2*amp/S;segments=[];cur=[]
   for i,v in enumerate(vs):
    if v['stance']:
     cur.append(v['sole_center_xyz'][1]-speed*(i/29))
    elif cur:segments.append(cur);cur=[]
   if cur:segments.append(cur)
   summary[key]['stance_virtual_world_sole_y_max_drift_m']=max(max(x)-min(x) for x in segments)
 return {'feet':summary,'frames':frames}
for tr in ad.nla_tracks:tr.mute=True
baseline=metrics(oldwalk)
act=bpy.data.actions.new('walk_contact');act.use_fake_user=True
# Bake by actual pose matrices; no constraint tracks or unknown targets in GLB.
ad.action=None;ad.action=act
clamp=0;maxerr=0
for f in range(1,31):
 p=0 if f==30 else (f-1)/29;phi=2*math.pi*p
 reset();pb=arm.pose.bones;pel=pb['pelvis'];world_delta=Vector((s['sway']*math.sin(phi),0,-s['crouch']+s['bounce']*(1-math.cos(2*phi))*.5));pel.location=pel.bone.matrix_local.to_3x3().inverted()@world_delta;update()
 world_rot(pel,(0,1,0),.7*math.sin(phi));update()
 world_rot(pb.get('spine'),(0,0,1),-.7*math.sin(phi));update()
 world_rot(pb.get('chest'),(0,1,0),-.5*math.sin(phi));update()
 world_rot(pb.get('neck'),(1,0,0),1.2*math.sin(2*phi+.2));update()
 world_rot(pb.get('head'),(1,0,0),-.9*math.sin(2*phi+.2));update()
 world_rot(pb.get('tail'),(0,0,1),3.5*math.sin(phi+.4));update()
 if pb.get('bell'):world_rot(pb['bell'],(1,0,0),2*math.sin(phi+.8));update()
 if pb.get('scarf'):world_rot(pb['scarf'],(1,0,0),2*math.sin(phi+.8));update()
 for key,leg in feet.items():
  aim,pitch,phase,z,yn=target(leg,p);err,c=solve(leg,aim,pitch);maxerr=max(maxerr,err);clamp+=int(c)
 for bone in pb:
  bone.keyframe_insert(data_path='location',frame=f,group=bone.name);bone.keyframe_insert(data_path='rotation_quaternion',frame=f,group=bone.name)
for fc in R['action_curves'](act):
 for k in fc.keyframe_points:k.interpolation='BEZIER';k.handle_left_type='AUTO_CLAMPED';k.handle_right_type='AUTO_CLAMPED'
 fc.update()
 assert abs(fc.evaluate(1)-fc.evaluate(30))<1e-5,fc.data_path
print('SOLVE_TARGETS',maxerr,clamp,flush=True)
assert clamp==0 and maxerr<1e-4,'inaccessible target: tune stride/crouch honestly'
new=metrics(act,True);print('BASELINE_FEET',json.dumps(baseline['feet']),flush=True);print('CONTACT_FEET',json.dumps(new['feet']),flush=True)
quality=R['verify_poses'](arm,body,[(oldidle,60),(act,30)])
assert all(v['max_root_translation_m']<1e-6 for v in new['feet'].values())
assert all(v['knee_flex_deg'][1]-v['knee_flex_deg'][0]>15 for v in new['feet'].values())
assert all(v['max_stance_floor_error_m']<.025 for v in new['feet'].values())
assert all(v['max_swing_clearance_m']>.05 for v in new['feet'].values())
assert mesh_sig(meshes)==sig
# Keep original source; derivative has exact unchanged idle and new exact walk.
ad.action=None
for t in list(ad.nla_tracks):ad.nla_tracks.remove(t)
oldidle.name='idle';act.name='walk'
for k,a in [('idle',oldidle),('walk',act)]:
 tr=ad.nla_tracks.new();tr.name=k;tr.strips.new(k,1,a);tr.mute=False
bpy.context.scene.frame_set(1);R['export_glb'](out,arm,meshes);ranges=R['roundtrip'](out)
arm2=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');ms2=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)];sig2=mesh_sig(ms2)
assert content_sig(sig2)==content_sig(sig)
report={'source':str(inp),'source_sha256':src_sha,'output_sha256':sha(out),'bones':len(arm2.data.bones),'triangles':sum(x['tris'] for x in sig),'textures_and_triangle_counts_preserved':True,'profile':profile,'root_in_place':True,'floor_z':floor,'solver_target_max_error_m':maxerr,'solver_clamped_targets':clamp,'baseline_feet':baseline['feet'],'new_feet':new['feet'],'new_pose_quality':quality,'roundtrip':ranges,'note':'Analytic actual fitted two-joint solve. In-place treadmill feet cancel virtual forward travel during stance, no absolute world translation; toe roll moves contact within sole. No extra joints invented; preserve original mesh/materials/idle.'}
out.with_suffix('.contact.json').write_text(json.dumps(report,indent=2));out.with_suffix('.contact_frames.json').write_text(json.dumps(new['frames'],indent=2));print('SUCCESS',str(out),json.dumps(report),flush=True)
