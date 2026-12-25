#!/usr/bin/env python3
"""Native bpy capture beast contact authoring. Anatomy comes from measured profile.
Actual imported child-head geometry, not generic coordinates or guessed bone tails.
All source models and original gameplay motions stay untouched. Review only.
"""
import bpy,sys,math,json,pathlib,hashlib,argparse,importlib.util,numpy as np
from mathutils import Vector,Quaternion
P=pathlib.Path;ap=argparse.ArgumentParser();ap.add_argument('--anatomy',type=P,required=True);ap.add_argument('--shared-script',type=P,required=True);ap.add_argument('--output',type=P,required=True);ap.add_argument('--gait-gain',type=float,default=1);ap.add_argument('--secondary-gain',type=float,default=1);ap.add_argument('--authentic-native-source',action='store_true',help='Use actual original native source rig weights rather than previous structural derivative');ap.add_argument('--physical-sole-pitch',action='store_true',help='Calibrate heel/toe lower-envelope pitch from actual weighted source sole');ap.add_argument('--ready-pose',type=P,help='Optional native sampled authentic grounded-ready pose for asymmetric sculpt');ap.add_argument('--ready-ground-z',type=float,default=None);ap.add_argument('--repair-weight-seams',action='store_true');args=ap.parse_args(sys.argv[sys.argv.index('--')+1:]);assert .15<=args.gait_gain<=1.35 and .1<=args.secondary_gain<=1.5
READY=json.loads(args.ready_pose.read_text()) if args.ready_pose else None;AN=json.loads(args.anatomy.read_text());SRC=P(AN['original_source'] if args.authentic_native_source else AN['input_candidate']);PROF=P(AN['existing_profile']);ST=float(AN['contact_stance_fraction']);G=args.gait_gain;SG=args.secondary_gain
if args.output.exists():raise FileExistsError(args.output)
S=importlib.util.spec_from_file_location('common_rig',args.shared_script);R=importlib.util.module_from_spec(S);S.loader.exec_module(R);base_pose=R.pose

def digest(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for c in iter(lambda:f.read(2**20),b''):h.update(c)
 return h.hexdigest()

def update():bpy.context.view_layer.update()
def project(v,u):return v-u*v.dot(u)
def set_rot(b,q):
 loc=b.location.copy();scale=b.scale.copy();m=q.to_matrix().to_4x4();m.translation=b.head.copy();b.matrix=m;b.location=loc;b.scale=scale;b.rotation_mode='XYZ';update()
def delta(b,axis,deg):set_rot(b,Quaternion(Vector(axis).normalized(),math.radians(deg))@b.matrix.to_quaternion())
def offset(b,v):b.location=b.bone.matrix_local.to_3x3().inverted()@Vector(v);update()
def align(b,child,wanted):
 cur=child.head-b.head
 if min(cur.length,wanted.length)<1e-6:raise RuntimeError('Degenerate chain '+b.name)
 set_rot(b,cur.normalized().rotation_difference(wanted.normalized())@b.matrix.to_quaternion())

def apply_ready(arm):
 if not READY:return
 for n,r in READY['bones'].items():
  b=arm.pose.bones.get(n)
  if b is None:raise RuntimeError('Missing authentic ready bone '+n)
  b.rotation_mode='XYZ';b.location=r['location'];b.rotation_euler=Quaternion(r['rotation_quaternion']).to_euler('XYZ');b.scale=r['scale']
 update()

def actual_rest(arm,body):
 d=arm.pose.bones if READY else arm.data.bones;hp=lambda n:d[n].head.copy() if READY else d[n].head_local.copy();v=hp(AN['secondary']['head'][-1])-hp('pelvis');v.z=0
 if v.length<.001:raise RuntimeError('No measured anatomical horizontal front')
 forward=v.normalized();lateral=forward.cross(Vector((0,0,1))).normalized();geo={};
 if READY:
  ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=ev.to_mesh();p=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',p);ev.to_mesh_clear()
 else:
  p=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',p)
 p=p.reshape(-1,3)
 for c in AN['chains']:
  u=hp(c['upper']);k=hp(c['lower']);f=hp(c.get('pastern',c['foot']));foot=hp(c['foot']);L=(k-u).length;l=(f-k).length;v=(f-u).normalized();pole=project(k-u,v)
  if pole.length<1e-6:raise RuntimeError('Unmeasured knee plane on '+c['id'])
  groups={gg.index for gg in body.vertex_groups if gg.name in [c['foot'],c.get('distal','__none__')]};ids=np.array([vv.index for vv in body.data.vertices if sum(g.weight for g in vv.groups if g.group in groups)>.35],dtype=int)
  if len(ids)<15:raise RuntimeError('Insufficient authentic sole weights '+c['id'])
  z=p[ids,2];floor=float(np.min(z));sole=ids[z<=floor+.012*max(1,float(np.ptp(p,axis=0).max()))];base_pitch=0.0;pitch_floor=floor
  if args.physical_sole_pitch:
   proj=p[ids]@np.array(forward);cuts=np.quantile(proj,[0,.33,.67,1]);rear=ids[proj<=cuts[1]];front=ids[proj>=cuts[2]];zback=float(p[rear,2].min());zfront=float(p[front,2].min());span=max(.001,float(np.mean(p[front]@np.array(forward))-np.mean(p[rear]@np.array(forward))));base_pitch=max(-12.,min(12.,math.degrees(math.atan2(zback-zfront,span))));quat=Quaternion(lateral,math.radians(base_pitch));rr=np.array([list(quat@(Vector(v)-foot)+foot) for v in p[ids]],dtype=float);pitch_floor=float(rr[:,2].min());print('PHYSICAL_SOLE_PITCH',c['id'],'rear/front',zback,zfront,'correction',base_pitch,'ready floor after rotation',pitch_floor,flush=True)
  geo[c['id']]={'L1':L,'L2':l,'knee_pole':pole.normalized(),'foot':foot,'pastern_offset':foot-f,'rest_floor':pitch_floor,'base_pitch':base_pitch,'sole_ids':sole,'upper':u,'lower':k,'end':f,'foot_rot':d[c['foot']].matrix.to_quaternion() if READY else d[c['foot']].matrix_local.to_quaternion(),'pastern_rot':(d[c['pastern']].matrix.to_quaternion() if READY else d[c['pastern']].matrix_local.to_quaternion()) if c.get('pastern') else None}
 floor=args.ready_ground_z if READY and args.ready_ground_z is not None else min(g['rest_floor'] for g in geo.values());Lmin=min(g['L1']+g['L2'] for g in geo.values())
 print('CAPTURE_REST',AN['id'],'forward',list(forward),'floor',floor,'shortest true leg',Lmin,{k:{'L1':g['L1'],'L2':g['L2'],'floor':g['rest_floor'],'sole_vertices':len(g['sole_ids'])} for k,g in geo.items()},flush=True);return forward,lateral,geo,floor,Lmin

FORWARD=LATERAL=GEOMETRY=FLOOR=LMIN=None

def track(q):
 q=q%1.;half=AN['half_stride_of_leg_length']*LMIN*G;lift=AN['swing_lift_of_leg_length']*LMIN*G
 if q<=ST:return -half+2*half*q/ST,0.,0.,True
 u=(q-ST)/(1-ST);m=2*half*(1-ST)/ST;y=(2*u**3-3*u*u+1)*half+(u**3-2*u*u+u)*m+(-2*u**3+3*u*u)*(-half)+(u**3-u*u)*m;return y,lift*math.sin(math.pi*u)**1.5,7*math.sin(math.pi*u)*G,False

def solve(arm,c,phase):
 b=arm.pose.bones;g=GEOMETRY[c['id']];upper=b[c['upper']];lower=b[c['lower']];foot=b[c['foot']];pastern=b[c['pastern']] if c.get('pastern') else None;q=(phase/(2*math.pi)+c['phase'])%1.;rear,lift,pitch,stance=track(q);rot=Quaternion(LATERAL,math.radians(pitch+g.get('base_pitch',0.)));target=g['foot']-FORWARD*rear+Vector((0,0,FLOOR-g['rest_floor']+lift));end=target-(rot@g['pastern_offset'] if pastern else Vector((0,0,0)));hip=upper.head.copy();v=end-hip;u=v.normalized();L,l=g['L1'],g['L2'];d=max(abs(L-l)+1e-5,min(L+l-1e-5,v.length));step=(L*L-l*l+d*d)/(2*d);knee_height=math.sqrt(max(0,L*L-step*step));pole=project(g['knee_pole'],u)
 if pole.length<1e-6:raise RuntimeError('Knee pole collapsed '+c['id'])
 kn=hip+u*step+pole.normalized()*knee_height;align(upper,lower,kn-hip);align(lower,pastern if pastern else foot,end-lower.head)
 if pastern:set_rot(pastern,rot@g['pastern_rot'])
 set_rot(foot,rot@g['foot_rot'])
 if c.get('distal') and not stance:
  dist=b[c['distal']];u2=(q-ST)/(1-ST);delta(dist,LATERAL,-4*math.sin(math.pi*u2)*G)

def pose(arm,phase,kind,height,roles=None,neutral=None):
 if READY and kind=='walk':apply_ready(arm)
 else:base_pose(arm,phase,'idle' if kind=='walk' else kind,height,roles,neutral);update()
 b=arm.pose.bones
 if kind!='walk':return
 s=math.sin(phase);s2=math.sin(2*phase);c2=math.cos(2*phase)
 # All contact feet share the authentic calibrated sole floor. Mild body squat
 # gives extended stance and lifted recovery; root remains fixed.
 sway=.018*LMIN*G*s;dz=((-0.045 if READY else -.03)+.01*(1-c2))*LMIN*G;offset(b['pelvis'],LATERAL*sway+Vector((0,0,dz)));delta(b['pelvis'],(0,0,1),(.35 if READY else 1.2)*s*G)
 if b.get('chest'):delta(b['chest'],(0,0,1),(-.35 if READY else -1.2)*s*G)
 heads=AN['secondary'].get('head',[])
 for i,n in enumerate(heads):delta(b[n],LATERAL,(1.6/(i+1))*math.sin(2*phase-i*.45)*SG)
 tails=AN['secondary'].get('tail',[])
 # Preserve actual multiple tails and phase lags, not a generic single tail.
 tailgroups={}
 for n in tails:
  key=n.rsplit('_',1)[0] if AN['id']=='phantom_blizzard_fox' else 'tail';tailgroups.setdefault(key,[]).append(n)
 for j,(key,names) in enumerate(sorted(tailgroups.items())):
  for i,n in enumerate(names):delta(b[n],(0,0,1),(2.1/(1+i*.35))*math.sin(phase-i*.3+j*.4)*SG)
 if AN['mode']=='bird_ground':
  for side,sg in [('l',1),('r',-1)]:
   names=AN['secondary']['wings'][side];ph=phase+(0 if side=='l' else math.pi)
   for i,n in enumerate(names):delta(b[n],FORWARD,sg*(6/(1+i*.45))*math.sin(ph-i*.22)*SG)
 elif AN['id']=='tusker_boar_demon_fengxi':
  for i,n in enumerate(AN['secondary'].get('chains',[])):delta(b[n],LATERAL,2.5*math.sin(2*phase-i*.4)*SG)
 for c in AN['chains']:solve(arm,c,phase)
 assert b['root'].location.length<1e-7

def export_native_all_influences(path,arm,meshes):
 # The authentic source has JOINTS_1/WEIGHTS_1, so truncating to four weights
 # is a real deformation regression. Godot already consumes its original 8.
 R.activate(*meshes,arm,active=arm);props=bpy.ops.export_scene.gltf.get_rna_type().properties
 if 'export_all_influences' not in props:raise RuntimeError('Exporter cannot preserve original influence cardinality')
 kw=dict(filepath=str(path),export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_skins=True,export_animations=True,export_nla_strips=True,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_frame_range=False,export_frame_step=1,export_optimize_animation_size=True,export_all_influences=True)
 if 'export_nla_strips' not in props:kw.pop('export_nla_strips')
 if 'export_animation_mode' not in props:kw.pop('export_animation_mode')
 print('AUTHENTIC_EIGHT_WEIGHT_EXPORT',json.dumps(kw,default=str,sort_keys=True),flush=True);bpy.ops.export_scene.gltf(**kw)
 if not path.is_file():raise RuntimeError('Export failed')

def main():
 global FORWARD,LATERAL,GEOMETRY,FLOOR,LMIN
 source_hash=digest(SRC);assert source_hash==(AN['original_sha256'] if args.authentic_native_source else AN['input_sha256']);assert digest(PROF)==AN['existing_profile_sha256'];bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(SRC));arm=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(m.type=='ARMATURE' and m.object==arm for m in o.modifiers)];body=max(meshes,key=lambda m:len(m.data.vertices))
 if args.authentic_native_source:
  pr=json.load(open(PROF));rename=pr.get('rename',{});original=[x.name for x in arm.data.bones];
  for old in original:
   nn=rename.get(old,old.lower().replace('.','_'))
   if old!=nn:
    arm.data.bones[old].name=nn
    for mesh in meshes:
     if mesh.vertex_groups.get(old) and not mesh.vertex_groups.get(nn):mesh.vertex_groups[old].name=nn
  bpy.ops.object.select_all(action='DESELECT');arm.select_set(True);bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT');eb=arm.data.edit_bones;source_root=eb.get('source_root');
  if source_root is None:raise RuntimeError('Original native source root missing')
  rr=eb.new('root');rr.head=(0,0,0);rr.tail=(0,0,.2);rr.use_deform=False;source_root.parent=rr;source_root.use_connect=False;bpy.ops.object.mode_set(mode='OBJECT')
  print('AUTHENTIC_SOURCE_WEIGHT_PRESERVATION',len(original),'native controls plus nondeform root; no rebind',flush=True)
 bones=len(arm.data.bones);assert bones==AN['bones']
 for o in bpy.context.scene.objects:
  if o.animation_data:o.animation_data_clear()
  if o.type=='MESH' and o.data.shape_keys and o.data.shape_keys.animation_data:o.data.shape_keys.animation_data_clear()
 for a in list(bpy.data.actions):bpy.data.actions.remove(a)
 for b in arm.pose.bones:b.rotation_mode='XYZ';b.location=(0,0,0);b.rotation_euler=(0,0,0);b.scale=(1,1,1)
 update()
 if args.repair_weight_seams:
  from types import SimpleNamespace
  names=sorted({c[k] for c in AN['chains'] for k in ['upper','lower','foot','pastern','distal'] if c.get(k)});cfg=SimpleNamespace(weight_smoothing={'iterations':4,'factor':.5,'bones':names,'weld_coincident':True});R.smooth_fitted_weights(cfg,body,{b.name for b in arm.data.bones if b.use_deform})
 if READY:
  apply_ready(arm);deviation=max((arm.pose.bones[n].head-Vector(r['head_world'])).length for n,r in READY['bones'].items());print('READY_POSE_HEAD_PARITY',deviation,flush=True)
  if deviation>.06:raise RuntimeError('Authentic ready pose did not transfer faithfully')
 FORWARD,LATERAL,GEOMETRY,FLOOR,LMIN=actual_rest(arm,body);pr=json.load(open(PROF));height=R.bounds(meshes)[2][2];R.pose=pose;acts=R.make_actions(arm,height,pr['roles'],pr.get('neutral',[]));qa=R.verify_poses(arm,body,acts);print('CAPTURE_POSE_QA',json.dumps(qa,sort_keys=True),flush=True);zeros=sum(sum(not any(g.weight>1e-8 for g in v.groups) for v in m.data.vertices) for m in meshes);assert not zeros
 args.output.parent.mkdir(parents=True,exist_ok=True);(export_native_all_influences if args.authentic_native_source else R.export_glb)(args.output,arm,meshes);roundtrip=R.roundtrip(args.output);assert digest(SRC)==source_hash
 result={'id':AN['id'],'source':str(SRC),'source_sha256':source_hash,'output':str(args.output),'output_sha256':digest(args.output),'bones':bones,'zero_weight_vertices':zeros,'qa':qa,'roundtrip':roundtrip,'actual_forward':list(FORWARD),'floor':FLOOR,'actual_shortest_leg_m':LMIN,'gait_gain':G,'secondary_gain':SG,'ready_pose':str(args.ready_pose) if args.ready_pose else None,'ready_pose_sha256':digest(args.ready_pose) if args.ready_pose else None,'authentic_native_source':args.authentic_native_source,'physical_sole_pitch':args.physical_sole_pitch,'review_only':True,'native_all_frame_reimport_pending':True};args.output.with_suffix('.retake.json').write_text(json.dumps(result,indent=2)+'\n');print('SUCCESS_CAPTURE',json.dumps(result,sort_keys=True),flush=True)
if __name__=='__main__':main()
