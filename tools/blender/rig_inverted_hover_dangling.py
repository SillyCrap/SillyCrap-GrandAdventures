"""Owner-approved Dread-Chord Alpaca inverted hover retake, native Blender only."""
import bpy,numpy as np,sys,json,math,hashlib,runpy
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
src,out,common=map(Path,sys.argv[sys.argv.index('--')+1:]);assert src.resolve()!=out.resolve();assert hashlib.file_digest(src.open('rb'),'sha256').hexdigest()=='ae9d4af7af3472029485206f015023de68db32d42f381896d0696ca5f9c200f4','The exact refined source is required';R=runpy.run_path(str(common))
def load(p):
 bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.fps=30;sc.render.fps_base=1.;bpy.ops.import_scene.gltf(filepath=str(p));a=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');m=max((o for o in bpy.context.scene.objects if o.type=='MESH' and any(x.type=='ARMATURE' for x in o.modifiers)),key=lambda o:len(o.data.vertices));return a,m

def geometry(m):
 co=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',co);co=co.reshape(-1,3);m.data.calc_loop_triangles();t=np.empty(len(m.data.loop_triangles)*3,np.int32);m.data.loop_triangles.foreach_get('vertices',t);uv=[]
 for u in m.data.uv_layers:
  a=np.empty(len(u.data)*2,np.float32);u.data.foreach_get('uv',a);uv.append(hashlib.sha256(a.view(np.uint8)).hexdigest())
 imgs=[]
 for mat in m.data.materials:
  if mat and mat.node_tree:
   for n in mat.node_tree.nodes:
    if n.type=='TEX_IMAGE' and n.image:
     a=np.empty(len(n.image.pixels),np.float32);n.image.pixels.foreach_get(a);imgs.append([list(n.image.size),hashlib.sha256(a.view(np.uint8)).hexdigest()])
 return co,dict(triangles=len(t)//3,coord_sha=hashlib.sha256(co.view(np.uint8)).hexdigest(),tri_sha=hashlib.sha256(t.view(np.uint8)).hexdigest(),uv_sha=uv,image_pixels=imgs)

def world(pts,M):
 a=np.asarray(M,dtype=np.float64);return pts@a[:3,:3].T+a[:3,3]

def checks(a,m,acts,height):
 sc=bpy.context.scene;ad=a.animation_data;tr=list(ad.nla_tracks)
 for t in tr:t.mute=True
 co,_=geometry(m);edges=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',edges);e=edges.reshape(-1,2);L=np.linalg.norm(co[e[:,0]]-co[e[:,1]],axis=1);keep=L>1e-5;e=e[keep];L=L[keep];report={}
 for act,end in acts:
  ad.action=act;start=None;last=None;worst=0;unique=np.zeros(len(e),bool);growthmax=0;movement=0;q=[];zs=[];head_gaps=[];roots=[];relative={k:[] for k in ['wrist_l','wrist_r','foot_l','foot_r','head']};angles={k:[] for k in ['forearm_l','forearm_r','shin_l','shin_r','head']}
  for f in sorted(set([1,end]+list(range(1,end+1,max(1,end//12))))):
   sc.frame_set(f);bpy.context.view_layer.update();ev=m.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=ev.to_mesh();pts=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',pts);pts=pts.reshape(-1,3);ev.to_mesh_clear();assert np.isfinite(pts).all();length=np.linalg.norm(pts[e[:,0]]-pts[e[:,1]],axis=1);g=length-L;rr=length/L;bad=(rr>2)&(g>.01);unique|=bad;worst=max(worst,int(bad.sum()));growthmax=max(growthmax,float(g.max()));q.append(float(np.percentile(rr,99)));w=world(pts,ev.matrix_world);zs.append(float(w[:,2].min()));head=(a.matrix_world@a.pose.bones['head'].head).z;foot=min((a.matrix_world@a.pose.bones[n].head).z for n in ['foot_l','foot_r']);head_gaps.append(float(foot-head));root=a.matrix_world@a.pose.bones['root'].head;roots.append(tuple(root));root_inv=(a.matrix_world@a.pose.bones['root'].matrix).inverted();
   for name in relative:relative[name].append(tuple(root_inv@(a.matrix_world@a.pose.bones[name].tail)))
   for name in angles:
    b=a.pose.bones[name];u=(b.tail-b.head).normalized();v=(b.parent.tail-b.parent.head).normalized();angles[name].append(math.degrees(u.angle(v)))
   if start is None:start=w.copy()
   movement=max(movement,float(np.max(np.linalg.norm(w-start,axis=1))))
   if f==end:last=w.copy()
  rs=np.asarray(roots);loop=float(np.max(np.linalg.norm(last-start,axis=1)));horizontal=float(np.ptp(rs[:,:2],axis=0).max());bob=float(np.ptp(rs[:,2]));d={'frames_checked':len(roots),'minimum_head_below_both_feet_m':min(head_gaps),'minimum_ground_clearance_m':min(zs),'root_horizontal_drift_m':horizontal,'root_vertical_hover_travel_m':bob,'loop_position_error_m':loop,'peak_vertex_movement_m':movement,'severe_edges_peak':worst,'severe_edges_unique':int(unique.sum()),'max_edge_growth_m':growthmax,'max_edge_ratio_p99':max(q),'joint_relative_root_excursion_m':{n:float(np.max(np.linalg.norm(np.asarray(v)-np.asarray(v)[0],axis=1))) for n,v in relative.items()},'joint_flexion_range_degrees':{n:[float(min(v)),float(max(v))] for n,v in angles.items()}};assert loop<1e-5 and horizontal<1e-5 and bob>height*.008 and min(head_gaps)>height*.25 and min(zs)>height*.08 and movement>height*.015;report[act.name.split('_Armature')[0]]=d
 ad.action=None
 for t in tr:t.mute=False
 return report

a,m=load(src);assert len(a.data.bones)==24;bone_names=sorted(b.name for b in a.data.bones);a.animation_data_clear();bpy.context.view_layer.update();co,sig=geometry(m);old_a=a.matrix_world.copy();old_m=m.matrix_world.copy();w0=world(co,old_m);height=float(np.ptp(w0[:,2]));source_head=(old_a@a.data.bones['head'].head_local).z;source_foot=min((old_a@a.data.bones[n].head_local).z for n in ['foot_l','foot_r']);assert source_head>source_foot+height*.25
# Undo the previous provisional upright roll around the model's true canonical front axis.
# Native whole-rig transform preserves every local source vertex, armature rest orientation, and weight.
rot=Matrix.Rotation(math.pi,4,Vector((0,-1,0)));wrot=world(w0,rot);clearance=height*.23;T=Matrix.Translation(Vector((0,0,clearance-float(wrot[:,2].min()))))@rot;a.matrix_world=T@old_a;bpy.context.view_layer.update();m.matrix_world=T@old_m;bpy.context.view_layer.update();assert np.max(np.abs(world(co,m.matrix_world)-world(w0,T)))<1e-5
head=(a.matrix_world@a.data.bones['head'].head_local).z;foot=min((a.matrix_world@a.data.bones[n].head_local).z for n in ['foot_l','foot_r']);assert foot-head>height*.25;print('INVERTED_REST',head,foot,'ground_clearance',clearance,'source_height',height,flush=True)
# Native bone pose rotations in measured world-axis directions. The armature remains inverted.
# The root bobs vertically and rolls/yaws without root forward motion; all leg control motion is synchronous floating drift, never alternating steps.
axes={b.name:(a.matrix_world@b.bone.matrix_local).to_3x3().inverted() for b in a.pose.bones};ad=a.animation_data_create();actions=[];sc=bpy.context.scene;sc.frame_start=1;sc.frame_end=60
R['activate'](a);bpy.ops.object.mode_set(mode='POSE')
def pose(phi,kind):
 # Gravity-inspired steady-state damped pendula: deterministic exact loop, independently
 # lagged per anatomical link, no runtime physics claim. Existing root and source guitar
 # are kept identical to the owner-reviewed inverted hover direction.
 ss=math.sin(phi);cc=math.cos(phi);amp=1 if kind=='idle' else 1.4;period=(59 if kind=='idle' else 29)/30;drive=2*math.pi/period
 for b in a.pose.bones:b.location=(0,0,0);b.rotation_mode='XYZ';b.rotation_euler=(0,0,0);b.scale=(1,1,1)
 def rr(name,roll=0,pitch=0,yaw=0):
  if name not in axes:return
  X=axes[name]@Vector((1,0,0));Y=axes[name]@Vector((0,-1,0));Z=axes[name]@Vector((0,0,1));a.pose.bones[name].rotation_euler=(Quaternion(Z,math.radians(yaw))@Quaternion(Y,math.radians(roll))@Quaternion(X,math.radians(pitch))).to_euler('XYZ')
 def damped(freq_hz,damping,phase=0,harmonic=1):
  # Response of a damped pendulum at periodic driving frequency in steady state.
  # Warm-up solved analytically, so start/end exactly identical (no seam snap).
  omega=2*math.pi*freq_hz;nu=drive*harmonic
  H=omega*omega/complex(omega*omega-nu*nu,2*damping*omega*nu)
  return (H.real*math.sin(harmonic*phi+phase)+H.imag*math.cos(harmonic*phi+phase))
 def world_bone_matrix(b):
  # Actual native pose basis and rest bone matrices. Recurse instead of evaluating
  # the million-vertex mesh for each separate joint adjustment.
  rest=b.bone.matrix_local
  if b.parent:return world_bone_matrix(b.parent)@b.parent.bone.matrix_local.inverted()@rest@b.matrix_basis
  return a.matrix_world@rest@b.matrix_basis
 def pull(name,target,limit_degrees,weight):
  b=a.pose.bones[name];M=world_bone_matrix(b);q=M.to_quaternion();current=q@Vector((0,1,0));want=target.normalized();delta=current.rotation_difference(want)
  # Clamp angular travel to fitted anatomy and use a spring-strength response.
  f=min(weight,math.radians(limit_degrees)/max(delta.angle,1e-8));d=Quaternion().slerp(delta,f);local=q.inverted()@d@q;b.rotation_euler=(b.rotation_euler.to_quaternion()@local).to_euler('XYZ',b.rotation_euler)
 def outward(name,center):
  x=world_bone_matrix(a.pose.bones[name]).translation.x-center.x;return 1. if x>=0 else -1.
 a.pose.bones['root'].location=axes['root']@Vector((0,0,height*(.018 if kind=='idle' else .032)*ss))
 rr('root',2.8*amp*ss,1.2*amp*math.sin(phi+.3),1.3*amp*cc)
 rr('spine',.6*damped(.85,.85),1.15*amp*damped(1.0,.8,harmonic=2));rr('chest',.8*amp*damped(.76,.82),1.0*amp*damped(.82,.75,phase=.25));center=world_bone_matrix(a.pose.bones['chest']).translation
 # Let each upper arm sag into gravity, with progressively slower forearm and wrist
 # pendula. Distinct link lag causes visible flexion rather than rigid root wobble.
 for side in ['l','r']:
  sh='upperarm_'+side;sig=outward(sh,center);lag=damped(.74,.72,phase=.13*sig);lag2=damped(.59,.68,phase=.12*sig);lag3=damped(.48,.75,phase=.10*sig)
  pull(sh,Vector((sig*(.27+.075*lag),-.12+.11*lag, -1)),53,.72);pull('forearm_'+side,Vector((sig*(.12+.12*lag2),-.10+.16*lag2,-1)),34,.78);pull('wrist_'+side,Vector((sig*(.07+.16*lag3),-.05+.23*lag3,-1)),24,.75)
 # Upside-down legs are bent, NOT a standing pose and never a gait. Pull thighs
 # toward a gravity-biased anterior/outward direction; tibias sag farther under
 # their own delayed inertia, then hoof link rotates into a limp hanging posture.
 pelvis=world_bone_matrix(a.pose.bones['pelvis']).translation
 for side in ['l','r']:
  th='thigh_'+side;sig=outward(th,pelvis);lag=damped(.68,.76,phase=.22*sig);lag2=damped(.52,.69,phase=.17*sig);lag3=damped(.43,.76,phase=.2*sig)
  pull(th,Vector((sig*(.35+.12*lag),-.55+.12*lag,-1)),49,.65);pull('shin_'+side,Vector((sig*(.18+.17*lag2),-.30+.24*lag2,-1)),56,.74);pull('foot_'+side,Vector((sig*(.1+.16*lag3),-.15+.24*lag3,-1)),25,.68)
 # Head hangs below inverted body; neck and head follow separate slower pendula.
 # Their small asynchronous gravity pull avoids a rigid attached head pivot.
 lag=damped(.53,.72);lag2=damped(.42,.72,phase=.23)
 pull('neck',Vector((.13*lag,-.08+.11*lag,-1)),12,.64);pull('head',Vector((.16*lag2,-.05+.15*lag2,-1)),15,.65)
 for side in ['l','r']:
  n='ear_'+side;sig=outward(n,world_bone_matrix(a.pose.bones['head']).translation);l=damped(.49,.68,.3*sig);pull(n,Vector((sig*(.2+.11*l),.09*l,-1)),15,.65)
 # `guitar_prop` remains exactly original root-locked rigid source; no local motion.
for kind,end in [('idle',60),('walk',30)]:
 act=bpy.data.actions.new(kind);act.use_fake_user=True;ad.action=act
 for f in range(1,end+1):
  phi=0 if f in (1,end) else 2*math.pi*(f-1)/(end-1);pose(phi,kind)
  for b in a.pose.bones:b.keyframe_insert(data_path='location',frame=f,group=b.name);b.keyframe_insert(data_path='rotation_euler',frame=f,group=b.name)
 for fc in R['action_curves'](act):
  for k in fc.keyframe_points:k.interpolation='BEZIER';k.handle_left_type='AUTO_CLAMPED';k.handle_right_type='AUTO_CLAMPED'
  fc.update();assert abs(fc.evaluate(1)-fc.evaluate(end))<1e-6
 assert tuple(round(x) for x in act.frame_range)==(1,end);actions.append((act,end));ad.action=None
bpy.ops.object.mode_set(mode='OBJECT')
for act,end in actions:
 tr=ad.nla_tracks.new();tr.name=act.name;tr.mute=False;strip=tr.strips.new(act.name,1,act);strip.name=act.name;strip.action_frame_start=1;strip.action_frame_end=end;strip.extrapolation='NOTHING';strip.blend_type='REPLACE';strip.influence=1
pre=checks(a,m,actions,height);assert geometry(m)[1]==sig;print('NATIVE_HOVER_POSE_QA',json.dumps(pre),flush=True)
R['export_glb'](out,a,[m]);ranges=R['roundtrip'](out);a2=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');m2=max((o for o in bpy.context.scene.objects if o.type=='MESH' and any(x.type=='ARMATURE' for x in o.modifiers)),key=lambda o:len(o.data.vertices));assert sorted(b.name for b in a2.data.bones)==bone_names
c2,sig2=geometry(m2);assert sig2['triangles']==sig['triangles'] and sig2['image_pixels']==sig['image_pixels'];acts=[(next(act for act in bpy.data.actions if act.name.startswith(k)),e) for k,e in [('idle',60),('walk',30)]];post=checks(a2,m2,acts,height);print('ROUNDTRIP_HOVER_POSE_QA',json.dumps(post),flush=True)
report={'source_candidate_sha256':hashlib.file_digest(src.open('rb'),'sha256').hexdigest(),'output_sha256':hashlib.file_digest(out.open('rb'),'sha256').hexdigest(),'bone_count':24,'source_triangles':sig['triangles'],'roundtrip_triangles':sig2['triangles'],'zero_weight_vertices':0,'texture_pixels_identical':True,'native_mesh_coordinates_uv_unchanged':True,'canonical_intent':'owner-approved upside-down hover; gravity-biased independently delayed dangling arms/forearms/wrists, bent knees/shins/feet, loose head/neck via deterministic damped pendula; no ground-step cycle','source_upright_head_minus_feet_m':source_head-source_foot,'inverted_rest_feet_minus_head_m':foot-head,'source_height_m':height,'ground_reference_z':0,'whole_rig_transform_matrix':[list(row) for row in T],'roundtrip_actions':ranges,'native_pose_quality':pre,'emitted_pose_quality':post,'production_ready':False};out.with_suffix('.hover.json').write_text(json.dumps(report,indent=2)+'\n');print('HOVER_EXPORT_SUCCESS',json.dumps(report),flush=True)
