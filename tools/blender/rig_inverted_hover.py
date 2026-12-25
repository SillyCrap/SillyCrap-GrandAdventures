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
  ad.action=act;start=None;last=None;worst=0;unique=np.zeros(len(e),bool);growthmax=0;movement=0;q=[];zs=[];head_gaps=[];roots=[]
  for f in sorted(set([1,end]+list(range(1,end+1,max(1,end//12))))):
   sc.frame_set(f);bpy.context.view_layer.update();ev=m.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=ev.to_mesh();pts=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',pts);pts=pts.reshape(-1,3);ev.to_mesh_clear();assert np.isfinite(pts).all();length=np.linalg.norm(pts[e[:,0]]-pts[e[:,1]],axis=1);g=length-L;rr=length/L;bad=(rr>2)&(g>.01);unique|=bad;worst=max(worst,int(bad.sum()));growthmax=max(growthmax,float(g.max()));q.append(float(np.percentile(rr,99)));w=world(pts,ev.matrix_world);zs.append(float(w[:,2].min()));head=(a.matrix_world@a.pose.bones['head'].head).z;foot=min((a.matrix_world@a.pose.bones[n].head).z for n in ['foot_l','foot_r']);head_gaps.append(float(foot-head));root=a.matrix_world@a.pose.bones['root'].head;roots.append(tuple(root));
   if start is None:start=w.copy()
   movement=max(movement,float(np.max(np.linalg.norm(w-start,axis=1))))
   if f==end:last=w.copy()
  rs=np.asarray(roots);loop=float(np.max(np.linalg.norm(last-start,axis=1)));horizontal=float(np.ptp(rs[:,:2],axis=0).max());bob=float(np.ptp(rs[:,2]));d={'frames_checked':len(roots),'minimum_head_below_both_feet_m':min(head_gaps),'minimum_ground_clearance_m':min(zs),'root_horizontal_drift_m':horizontal,'root_vertical_hover_travel_m':bob,'loop_position_error_m':loop,'peak_vertex_movement_m':movement,'severe_edges_peak':worst,'severe_edges_unique':int(unique.sum()),'max_edge_growth_m':growthmax,'max_edge_ratio_p99':max(q)};assert loop<1e-5 and horizontal<1e-5 and bob>height*.008 and min(head_gaps)>height*.25 and min(zs)>height*.08 and movement>height*.015;report[act.name.split('_Armature')[0]]=d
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
 s=math.sin(phi);c=math.cos(phi);s2=math.sin(2*phi);amp=1 if kind=='idle' else 1.4
 for b in a.pose.bones:b.location=(0,0,0);b.rotation_mode='XYZ';b.rotation_euler=(0,0,0);b.scale=(1,1,1)
 def rr(name,roll=0,pitch=0,yaw=0):
  if name not in axes:return
  X=axes[name]@Vector((1,0,0));Y=axes[name]@Vector((0,-1,0));Z=axes[name]@Vector((0,0,1));a.pose.bones[name].rotation_euler=(Quaternion(Z,math.radians(yaw))@Quaternion(Y,math.radians(roll))@Quaternion(X,math.radians(pitch))).to_euler('XYZ')
 a.pose.bones['root'].location=axes['root']@Vector((0,0,height*(.018 if kind=='idle' else .032)*s))
 rr('root',2.8*amp*s,1.2*amp*math.sin(phi+.3),1.3*amp*c);rr('spine',.4*s,1.15*amp*s2);rr('chest',.6*amp*s,1.0*amp*math.sin(phi+.25));rr('neck',.8*amp*s,1.0*amp*c);rr('head',1.1*amp*s,-1.5*amp*c,.8*s)
 for side,sign in [('l',1),('r',-1)]:
  # Floating limbs curl/unfurl together; there is no ground cycle or contact.
  rr('thigh_'+side,.6*sign*s,1.7*amp*s);rr('shin_'+side,0,-1.1*amp*s);rr('foot_'+side,.5*sign*c,.75*amp*s)
  rr('upperarm_'+side,1.6*amp*sign*s,1.0*amp*c);rr('forearm_'+side,.6*sign*c,-1.15*amp*s);rr('wrist_'+side,.6*sign*s,.55*c);rr('ear_'+side,1.9*sign*math.sin(phi+.4),1.0*s)
 # Rigid guitar itself is not animated relative to its original root attachment.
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
report={'source_candidate_sha256':hashlib.file_digest(src.open('rb'),'sha256').hexdigest(),'output_sha256':hashlib.file_digest(out.open('rb'),'sha256').hexdigest(),'bone_count':24,'source_triangles':sig['triangles'],'roundtrip_triangles':sig2['triangles'],'zero_weight_vertices':0,'texture_pixels_identical':True,'native_mesh_coordinates_uv_unchanged':True,'canonical_intent':'upside down, entirely airborne, idle breathing and hover travel (walk compatibility), no human/animal footfall cycle','source_upright_head_minus_feet_m':source_head-source_foot,'inverted_rest_feet_minus_head_m':foot-head,'source_height_m':height,'ground_reference_z':0,'whole_rig_transform_matrix':[list(row) for row in T],'roundtrip_actions':ranges,'native_pose_quality':pre,'emitted_pose_quality':post,'production_ready':False};out.with_suffix('.hover.json').write_text(json.dumps(report,indent=2)+'\n');print('HOVER_EXPORT_SUCCESS',json.dumps(report),flush=True)
