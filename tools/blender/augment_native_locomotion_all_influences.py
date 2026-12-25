"""Append a character-specific native locomotion Action; preserve every authored original clip and fitted mesh."""
import bpy,numpy as np,sys,math,json,hashlib,runpy,struct
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
src,out,common=map(Path,sys.argv[sys.argv.index('--')+1:]);R=runpy.run_path(str(common));assert src.resolve()!=out.resolve();data=json.loads(src.read_text());orig_names=[x['name'] for x in data['animations']];mold='moldfang' in src.name;serpent='serpent_queen' in src.name;assert mold or serpent

def sha(p):
 with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def load(path,fps=120):
 bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.fps=fps;sc.render.fps_base=1;bpy.ops.import_scene.gltf(filepath=str(path));a=next(o for o in sc.objects if o.type=='ARMATURE');m=max((o for o in sc.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)),key=lambda o:len(o.data.vertices));return a,m

def geom(m):
 co=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',co);m.data.calc_loop_triangles();t=np.empty(len(m.data.loop_triangles)*3,np.int32);m.data.loop_triangles.foreach_get('vertices',t);uv=[]
 for u in m.data.uv_layers:
  a=np.empty(len(u.data)*2,np.float32);u.data.foreach_get('uv',a);uv.append(hashlib.sha256(a.view(np.uint8)).hexdigest())
 imgs=[]
 for mat in m.data.materials:
  if mat and mat.node_tree:
   for n in mat.node_tree.nodes:
    if n.type=='TEX_IMAGE' and n.image:
     a=np.empty(len(n.image.pixels),np.float32);n.image.pixels.foreach_get(a);imgs.append([list(n.image.size),hashlib.sha256(a.view(np.uint8)).hexdigest()])
 return co.reshape(-1,3),{'vertices':len(co)//3,'triangles':len(t)//3,'vertex_sha':hashlib.sha256(co.view(np.uint8)).hexdigest(),'triangle_sha':hashlib.sha256(t.view(np.uint8)).hexdigest(),'uv_sha':uv,'texture_pixels':imgs}
def weight_sha(m):
 h=hashlib.sha256();names={g.index:g.name for g in m.vertex_groups}
 for v in m.data.vertices:
  for g in sorted(v.groups,key=lambda x:x.group):h.update(names[g.group].encode()+b'\0'+struct.pack('<f',g.weight))
  h.update(b'\xff')
 return h.hexdigest()
def actual(a,m):
 bpy.context.view_layer.update();ob=m.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=ob.to_mesh();p=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',p);p=p.reshape(-1,3);ob.to_mesh_clear();M=np.asarray(ob.matrix_world,dtype=np.float64);return p,p@M[:3,:3].T+M[:3,3]
def action_for(name):
 acts=[x for x in bpy.data.actions if x.name==name or x.name.startswith(name+'_')];assert len(acts)==1,(name,[x.name for x in bpy.data.actions]);return acts[0]
def set_frame(sc,f):
 i=math.floor(float(f));sc.frame_set(i,subframe=float(f)-i);bpy.context.view_layer.update()
def original_poses(a,actions,m):
 ad=a.animation_data;sc=bpy.context.scene;co,_=geom(m);ee=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',ee);e=ee.reshape(-1,2);L=np.linalg.norm(co[e[:,0]]-co[e[:,1]],axis=1);keep=L>1e-5;e=e[keep];L=L[keep]
 for tr in ad.nla_tracks:tr.mute=True
 report={}
 for name,act in actions:
  ad.action=act;start,end=map(float,act.frame_range);samples=[];severe=0;unique=np.zeros(len(e),bool);gmax=0
  for q in [0,.125,.25,.375,.5,.625,.75,.875,1]:
   set_frame(sc,start+(end-start)*q);samples.append(np.array([np.asarray(a.matrix_world@b.matrix,dtype=np.float64) for b in sorted(a.pose.bones,key=lambda x:x.name)]));p,_=actual(a,m);ln=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);grow=ln-L;mask=(ln/L>2)&(grow>.01);severe=max(severe,int(mask.sum()));unique|=mask;gmax=max(gmax,float(grow.max()))
  report[name]={'range':[start,end],'samples':np.asarray(samples),'sampled_severe_peak':severe,'sampled_severe_unique':int(unique.sum()),'max_edge_growth_m':gmax}
 ad.action=None;return report

def local_weighted_mask(m,groups,low_frac=.20):
 ids={g.index for g in m.vertex_groups if g.name in groups};assert ids,groups;sel=[]
 for v in m.data.vertices:
  if any(g.group in ids and g.weight>.32 for g in v.groups):sel.append(v.index)
 assert len(sel)>10,(groups,len(sel));sel=np.array(sel,np.int32);c=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',c);c=c.reshape(-1,3);M=np.asarray(m.matrix_world,dtype=np.float64);p=c@M[:3,:3].T+M[:3,3];z=p[sel,2];idx=sel[z<=np.quantile(z,low_frac)];assert len(idx)>5;return idx

a,m=load(src);sc=bpy.context.scene;ad=a.animation_data;bone_names=sorted(b.name for b in a.data.bones);expected_names=sorted(data['nodes'][i]['name'] for i in data['skins'][0]['joints']);assert bone_names==expected_names;coords,sig=geom(m);weights=weight_sha(m);assert all(any(g.weight>1e-7 for g in v.groups) for v in m.data.vertices);original=[(name,action_for(name)) for name in orig_names];orig_pose=original_poses(a,original,m);print('ORIGINAL_BASELINE_ACTIONS',{k:{x:y for x,y in v.items() if x!='samples'} for k,v in orig_pose.items()},flush=True)
for tr in ad.nla_tracks:tr.mute=True
idle=next(x for name,x in original if name=='Idle');ad.action=idle;set_frame(sc,idle.frame_range[0]);base={}
for b in a.pose.bones:base[b.name]=(b.location.copy(),b.rotation_quaternion.copy() if b.rotation_mode=='QUATERNION' else b.rotation_euler.to_quaternion(),b.scale.copy())
_,idle_world=actual(a,m);height=float(np.ptp(idle_world[:,2]));body_center=np.mean(idle_world,axis=0);base_matrices={b.name:(a.matrix_world@b.matrix).copy() for b in a.pose.bones};root0=(a.matrix_world@a.pose.bones['Root'].matrix).translation.copy();print('IDLE_GROUND',float(idle_world[:,2].min()),'height',height,flush=True)
if mold:
 foot_masks={s:local_weighted_mask(m,['Foot.'+s],.16) for s in ['L','R']};ankles={s:base_matrices['Foot.'+s].translation.copy() for s in ['L','R']};footq={s:base_matrices['Foot.'+s].to_quaternion() for s in ['L','R']};foot_ground={s:float(np.quantile(idle_world[foot_masks[s],2],.05)) for s in ['L','R']};print('SOURCE_FOOT_BASELINE',foot_ground,flush=True)
else:
 coil_mask=local_weighted_mask(m,['CoiledBody','RisingCoil','TailCurl1'],.16);coil_ground=float(np.quantile(idle_world[coil_mask,2],.05));print('SOURCE_COIL_BASELINE',coil_ground,flush=True)
# Posed transforms use real fitted rest and local matrix_basis, not guessed skeleton coordinates.
def bm(b):
 if b.parent:return bm(b.parent)@b.parent.bone.matrix_local.inverted()@b.bone.matrix_local@b.matrix_basis
 return a.matrix_world@b.bone.matrix_local@b.matrix_basis
def restore():
 for b in a.pose.bones:
  p,q,s=base[b.name];b.location=p;b.rotation_mode='QUATERNION';b.rotation_quaternion=q;b.scale=s

def rotate(n,x=0,y=0,z=0):
 b=a.pose.bones[n];q=bm(b).to_quaternion();d=Quaternion((0,0,1),math.radians(z))@Quaternion((0,1,0),math.radians(y))@Quaternion((1,0,0),math.radians(x));b.rotation_quaternion=(b.rotation_quaternion@q.inverted()@d@q).normalized()
def offset(n,w):
 b=a.pose.bones[n];basis=(bm(b.parent)@b.parent.bone.matrix_local.inverted()@b.bone.matrix_local if b.parent else a.matrix_world@b.bone.matrix_local).to_3x3();b.location+=basis.inverted()@Vector(w)
def aim(n,target):
 b=a.pose.bones[n];M=bm(b);q=M.to_quaternion();u=q@Vector((0,1,0));d=u.rotation_difference(target.normalized());b.rotation_quaternion=(b.rotation_quaternion@q.inverted()@d@q).normalized()
def set_world_rotation(n,target):
 b=a.pose.bones[n];q=bm(b).to_quaternion();b.rotation_quaternion=(b.rotation_quaternion@q.inverted()@target).normalized()
def foot_ik(side,target,q):
 t=a.pose.bones['Thigh.'+side];s=a.pose.bones['Shin.'+side];hip=bm(t).translation;current_knee=bm(s).translation;L1=t.bone.length;L2=s.bone.length;v=target-hip;dist=v.length;axis=v.normalized();d=max(abs(L1-L2)+.001,min(L1+L2-.001,dist));k=(current_knee-hip);perp=k-axis*k.dot(axis)
 if perp.length<1e-6:perp=Vector((0,-1,0))-axis*Vector((0,-1,0)).dot(axis)
 perp.normalize();along=(L1*L1-L2*L2+d*d)/(2*d);h=math.sqrt(max(0,L1*L1-along*along));knee=hip+axis*along+perp*h;ankle=hip+axis*d;aim(t.name,knee-hip);aim(s.name,ankle-bm(s).translation);set_world_rotation('Foot.'+side,q)
def profile(u):
 phi=2*math.pi*u;S=math.sin(phi);C=math.cos(phi);restore()
 if mold:
  # Actual crouched biped: opposing planted/recovery trajectories, solved knees,
  # free hip sway, tail delay. Preserve original asymmetric combat posture/SporePack.
  offset('Pelvis',(height*.008*S,0,height*(.003+.004*math.cos(2*phi))));rotate('Pelvis',1.4*math.sin(2*phi),.9*S,0);rotate('Spine',-1.0*math.sin(2*phi),-1.0*S,-1.2*S);rotate('Chest',.8*math.sin(2*phi),-.7*S,-1.8*S);rotate('Neck',-.9*math.sin(2*phi),.5*S,.6*S);rotate('Head',.7*math.sin(2*phi),.5*S,.7*S)
  for s,phase in [('L',0),('R',.5)]:
   x=(u+phase)%1;stance=x<.58;stride=height*.033;lift=height*.033
   if stance:t=x/.58;y=stride*(2*t-1);z=0;pitch=0
   else:t=(x-.58)/.42;ease=t*t*(3-2*t);y=stride*(1-2*ease);z=lift*math.sin(math.pi*t)**2;pitch=5.2*math.sin(2*math.pi*t)
   target=ankles[s]+Vector((0,y,z-foot_ground[s]+.012));foot_ik(s,target,Quaternion((1,0,0),math.radians(pitch))@footq[s]);sign=1 if s=='L' else -1;rotate('UpperArm.'+s,4.4*sign*S,0,1.4*sign*C);rotate('Forearm.'+s,-2.0*sign*S,.7*sign*C,0);rotate('Hand.'+s,1.1*sign*C,0,0);rotate('Ear.'+s,.7*C,0,1.4*sign*math.sin(phi-.5))
  for i,n in enumerate(['TailBase','TailMid1','TailMid2','TailMid3','TailTip']):rotate(n,.7*math.sin(phi-i*.48),0,(2.8+i*.5)*math.sin(phi-i*.52))
 else:
  # Grounded serpent locomotion: low base coil yaws in-plane and the traveling
  # wave progresses through rising torso/tail. No fabricated legs or forward root.
  rotate('CoiledBody',0,0,3.2*S);rotate('RisingCoil',1.4*math.sin(phi-.5),2.0*math.sin(phi-.45),4.6*math.sin(phi-.5));rotate('Abdomen',1.0*math.sin(phi-.9),2.3*math.sin(phi-.9),3.4*math.sin(phi-.9));rotate('Waist',1.0*math.sin(phi-1.4),2.0*math.sin(phi-1.4),2.7*math.sin(phi-1.4));rotate('Chest',-1.6*math.sin(phi-1.0),-1.7*math.sin(phi-1.0),-4.4*math.sin(phi-.8));rotate('Neck',-.8*S,-1.2*math.sin(phi-.8),-2.2*math.sin(phi-.5));rotate('Head',.8*math.sin(phi-.9),-.6*C,-1.7*math.sin(phi-.4))
  for i,n in enumerate(['TailCurl1','TailCurl2','TailTip']):rotate(n,1.2*math.sin(phi-i*.55),0,(4.7+i*.8)*math.sin(phi-i*.7))
  for side,sign in [('L',1),('R',-1)]:
   rotate('UpperArm.'+side,1.8*sign*S,.6*C,1.0*sign*C);rotate('Forearm.'+side,-1.2*sign*S,.6*C,0);rotate('Hand.'+side,.6*C,0,0)
   for j in range(1,5):
    n=f'Serpent{j}.{side}';p=phi-j*.64+(0 if side=='L' else .8);rotate(n,1.5*math.sin(p),.9*math.cos(p),2.1*sign*math.sin(p));rotate(n+'Head',.8*math.sin(p-.4),.5*C,1.3*sign*math.sin(p-.4))
   rotate('CrownCurl.'+side,.9*C,0,1.4*sign*math.sin(phi-.8));rotate('CrownHead.'+side,.7*S,0,1.0*sign*C)
# Preserve original action data and use a new explicit native in-place locomotion clip.
ad.action=None
for tr in list(ad.nla_tracks):ad.nla_tracks.remove(tr)
for name,act in original:act.name=name;act.use_fake_user=True
walk=bpy.data.actions.new('walk');walk.use_fake_user=True;ad.action=walk;prev={}
for f in range(1,31):
 u=0.0 if f in (1,30) else (f-1)/29;profile(u);key_frame=4+4*(f-1)
 for b in a.pose.bones:
  q=b.rotation_quaternion.copy()
  if b.name in prev and prev[b.name].dot(q)<0:q.negate();b.rotation_quaternion=q
  prev[b.name]=q;b.keyframe_insert(data_path='location',frame=key_frame,group=b.name);b.keyframe_insert(data_path='rotation_quaternion',frame=key_frame,group=b.name);b.keyframe_insert(data_path='scale',frame=key_frame,group=b.name)
for fc in R['action_curves'](walk):
 for k in fc.keyframe_points:k.interpolation='BEZIER';k.handle_left_type='AUTO_CLAMPED';k.handle_right_type='AUTO_CLAMPED'
 fc.update();assert abs(fc.evaluate(4)-fc.evaluate(120))<1e-5
ad.action=None
for name,act in original+[('walk',walk)]:
 st,ed=map(float,act.frame_range);tr=ad.nla_tracks.new();tr.name=name;tr.mute=False;strip=tr.strips.new(name,math.floor(st),act);strip.name=name;strip.action_frame_start=st;strip.action_frame_end=ed;strip.extrapolation='NOTHING';strip.blend_type='REPLACE';strip.influence=1

def gait_qa(a,m,walk,masktype):
 ad=a.animation_data;sc=bpy.context.scene
 for tr in ad.nla_tracks:tr.mute=True
 ad.action=walk;co,_=geom(m);edges=np.empty(len(m.data.edges)*2,np.int32);m.data.edges.foreach_get('vertices',edges);e=edges.reshape(-1,2);L=np.linalg.norm(co[e[:,0]]-co[e[:,1]],axis=1);keep=L>1e-5;e=e[keep];L=L[keep];unique=np.zeros(len(e),bool);root=[];start=None;last=None;max_move=0;severe=0;growmax=0;ground={k:[] for k in (['L','R'] if mold else ['coil'])};bend={k:[] for k in (['L','R'] if mold else ['CoiledBody','RisingCoil','Waist','TailTip'])}
 if mold: masks={s:local_weighted_mask(m,['Foot.'+s],.16) for s in ['L','R']}
 else:masks={'coil':local_weighted_mask(m,['CoiledBody','RisingCoil','TailCurl1'],.16)}
 for f in range(1,31):
  set_frame(sc,float(walk.frame_range[0])+(f-1)*(sc.render.fps/30));p,w=actual(a,m);assert np.isfinite(p).all();l=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1);g=l-L;bad=(l/L>2)&(g>.01);unique|=bad;severe=max(severe,int(bad.sum()));growmax=max(growmax,float(g.max()));root.append(tuple((a.matrix_world@a.pose.bones['Root'].matrix).translation));
  if start is None:start=w.copy()
  max_move=max(max_move,float(np.max(np.linalg.norm(w-start,axis=1))));
  if f==30:last=w.copy()
  for k,mask in masks.items():ground[k].append(float(np.quantile(w[mask,2],.05)))
  if mold:
   for s in ['L','R']:
    t=a.pose.bones['Thigh.'+s];b=a.pose.bones['Shin.'+s];bend[s].append(math.degrees((t.tail-t.head).angle(b.tail-b.head)))
  else:
   for n in bend:bend[n].append(tuple((a.matrix_world@a.pose.bones[n].tail)))
 rs=np.asarray(root);loop=float(np.max(np.linalg.norm(last-start,axis=1)));drift=float(np.ptp(rs[:,:2],axis=0).max());assert loop<1e-5 and drift<1e-5 and max_move>.01
 d={'frames_checked':30,'loop_world_error_m':loop,'root_horizontal_drift_m':drift,'peak_vertex_motion_m':max_move,'severe_peak':severe,'severe_unique':int(unique.sum()),'max_edge_growth_m':growmax,'support_q05_z_m':{k:[min(v),max(v)] for k,v in ground.items()}}
 if mold:d['measured_knee_bend_range_deg']={s:[min(v),max(v)] for s,v in bend.items()};d['stance_swing_contact_samples_m']=ground
 else:d['coil_tail_pendulum_travel_m']={k:float(np.max(np.linalg.norm(np.asarray(v)-np.asarray(v)[0],axis=1))) for k,v in bend.items()}
 ad.action=None
 for tr in ad.nla_tracks:tr.mute=False
 return d
pre=gait_qa(a,m,walk,'foot' if mold else 'coil');print('NEW_NATIVE_LOCOMOTION_QA',json.dumps(pre),flush=True);assert geom(m)[1]==sig and weight_sha(m)==weights
# Keep original action channels directly exportable rather than forcing unnecessary re-sampling.
R['activate'](m,a,active=a);props=bpy.ops.export_scene.gltf.get_rna_type().properties;kw=dict(filepath=str(out),export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_skins=True,export_animations=True,export_nla_strips=True,export_animation_mode='NLA_TRACKS',export_force_sampling=False,export_frame_range=False,export_frame_step=1,export_optimize_animation_size=False,export_all_influences=True)
assert 'export_all_influences' in props, 'Native exporter cannot preserve all fitted source influences';
for k in list(kw):
 if k not in props:kw.pop(k)
bpy.ops.export_scene.gltf(**kw);assert out.is_file()
# Fresh native import and independent old action-pose comparison.
with out.open('rb') as f:f.read(12);n,t=struct.unpack('<II',f.read(8));metadata=json.loads(f.read(n))
assert set(x['name'] for x in metadata['animations'])==set(orig_names+['walk']);assert 'JOINTS_1' in metadata['meshes'][0]['primitives'][0]['attributes'] and 'WEIGHTS_1' in metadata['meshes'][0]['primitives'][0]['attributes'],'Native output dropped source 8-weight stream';
def timing(meta,anim):
 return [min(meta['accessors'][s['input']]['min'][0] for s in anim['samplers']),max(meta['accessors'][s['input']]['max'][0] for s in anim['samplers'])]
original_times={x['name']:timing(data,x) for x in data['animations']};final_times={x['name']:timing(metadata,x) for x in metadata['animations']};assert all(np.max(np.abs(np.asarray(original_times[n])-final_times[n]))<1e-6 for n in orig_names);assert np.max(np.abs(np.asarray(final_times['walk'])-[1/30,1]))<1e-6
a2,m2=load(out,30);assert sorted(b.name for b in a2.data.bones)==bone_names;_,sig2=geom(m2);assert sig2['triangles']==sig['triangles'] and sig2['texture_pixels']==sig['texture_pixels'];assert all(any(g.weight>1e-7 for g in v.groups) for v in m2.data.vertices);aorig=[(n,action_for(n)) for n in orig_names];fresh_orig=original_poses(a2,aorig,m2);oldqa={}
for n in orig_names:
 x=orig_pose[n];y=fresh_orig[n];diff=np.abs(x['samples']-y['samples']);dur=abs((x['range'][1]-x['range'][0])/120-(y['range'][1]-y['range'][0])/30);head=float(np.max(np.linalg.norm(x['samples'][...,:3,3]-y['samples'][...,:3,3],axis=-1)));oldqa[n]={'source_range_30fps':[v/4 for v in x['range']],'emitted_range_30fps':y['range'],'duration_delta_seconds':dur,'maximum_sampled_bone_transform_delta':float(diff.max()),'maximum_sampled_joint_head_delta_m':head,'within_5mm_joint_and_1frame_duration':head<.005 and dur<1/30+1e-5,'source_sampled_severe_unique':x['sampled_severe_unique'],'emitted_sampled_severe_unique':y['sampled_severe_unique'],'source_sampled_severe_peak':x['sampled_severe_peak'],'emitted_sampled_severe_peak':y['sampled_severe_peak']}
post=gait_qa(a2,m2,action_for('walk'),'foot' if mold else 'coil');report={'source_sha256':sha(src),'source_dependencies':{x['uri']:sha(src.parent/x['uri']) for x in data.get('buffers',[])+data.get('images',[]) if 'uri' in x and not x['uri'].startswith('data:')},'output_sha256':sha(out),'source_vertices':sig['vertices'],'emitted_vertices':sig2['vertices'],'source_triangles':sig['triangles'],'emitted_triangles':sig2['triangles'],'bone_count':len(bone_names),'original_bone_names_preserved':True,'zero_unweighted_vertices':0,'original_pre_export_mesh_uv_weights_exact':True,'native_all_source_influences_exported':True,'original_animation_accessor_times_seconds':original_times,'emitted_animation_accessor_times_seconds':final_times,'original_animation_endpoint_times_exact':True,'original_texture_pixels_identical':True,'preserved_original_actions':oldqa,'authoring_timebase_fps':120,'new_walk_native_keys_120fps':[4,120],'final_walk_target_30fps':[1,30],'added_action':'walk','locomotion_type':'crouched biped with two-bone ankle IK, alternating support and swing/tail lag' if mold else 'ground-hugging serpentine coiled travel wave and independent serpent head follow-through, no fabricated feet','native_locomotion':pre,'emitted_locomotion':post,'production_ready':False};out.with_suffix('.locomotion.json').write_text(json.dumps(report,indent=2)+'\n');print('SUCCESS_NATIVE_APPEND',json.dumps(report),flush=True)
