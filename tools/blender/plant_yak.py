"""Native character-specific fitted hoof/sole locomotion; no production edits."""
import bpy,sys,json,math,hashlib,runpy,numpy as np
from mathutils import Vector,Quaternion,Matrix
from pathlib import Path
A=sys.argv[sys.argv.index('--')+1:];inp,out,common,profile_path=map(Path,A);P=json.loads(profile_path.read_text());name=P['character'];R=runpy.run_path(str(common))
assert inp.resolve()!=out.resolve();out.parent.mkdir(parents=True,exist_ok=True)
def sha(p):return hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
assert sha(inp)==P['candidate_sha256']
bpy.ops.wm.read_factory_settings(use_empty=True);scene=bpy.context.scene;scene.render.fps=30;bpy.ops.import_scene.gltf(filepath=str(inp));arm=next(o for o in scene.objects if o.type=='ARMATURE');meshes=[o for o in scene.objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)];body=max(meshes,key=lambda x:len(x.data.vertices));ad=arm.animation_data;oldidle=next(a for a in bpy.data.actions if a.name.startswith('idle'));oldwalk=next(a for a in bpy.data.actions if a.name.startswith('walk'))
def sig(ms):
 rows=[]
 for m in ms:
  m.data.calc_loop_triangles();pts=np.empty(len(m.data.vertices)*3,np.float32);m.data.vertices.foreach_get('co',pts);imgs=[]
  for mat in m.data.materials:
   if mat and mat.node_tree:
    for nd in mat.node_tree.nodes:
     if nd.type=='TEX_IMAGE' and nd.image:
      px=np.empty(len(nd.image.pixels),np.float32);nd.image.pixels.foreach_get(px);imgs.append((tuple(nd.image.size),hashlib.sha256(px.tobytes()).hexdigest()))
  rows.append({'mesh':m.name,'triangles':len(m.data.loop_triangles),'points':hashlib.sha256(pts.tobytes()).hexdigest(),'texture_pixels':imgs})
 return rows
def content(s):return sorted((v['triangles'],tuple(sorted(v['texture_pixels']))) for v in s)
original=sig(meshes);bones=arm.data.bones;grp={g.index:g.name for g in body.vertex_groups};M=arm.matrix_world.inverted()@body.matrix_world
coords=np.array([tuple(M@v.co) for v in body.data.vertices]);legs={}
for k,x in P['existing_legs'].items():
 u,lo,ft,ho=x['upper'],x['lower'],x['fetlock'],x['hoof'];H=bones[u].head_local.copy();K=bones[lo].head_local.copy();gn=x['distal_weight_group'];ids=[v.index for v in body.data.vertices if any(grp.get(g.group)==gn and g.weight>.45 for g in v.groups)];vid=np.array(ids)[np.argsort(coords[ids,2])[:max(6,len(ids)//8)]];sv=coords[vid]
 A=bones[ho].head_local.copy() if ho else bones[ft].head_local.copy() if ft else Vector(sv.mean(0));F=bones[ft].head_local.copy() if ft else A.copy();ray=(F-H).normalized();pole=K-(H+ray*((K-H).dot(ray)));assert pole.length>1e-6
 support=[]
 for i in vid:
  v=body.data.vertices[int(i)];c=Vector(coords[i]);weights=[(grp[g.group],g.weight) for g in v.groups if grp.get(g.group) in bones and g.weight>1e-7];support.append((c,weights))
 legs[k]={'u':u,'k':lo,'ft':ft,'ho':ho,'H':H,'K':K,'F':F,'A':A,'l1':(K-H).length,'l2':(F-K).length,'pole':pole.normalized(),'phase':P['phase_offset'][k],'ids':vid,'support':support,'sole_offsets':sv-np.array(A),'floor':float(sv[:,2].min()),'sole_center':sv.mean(0),'marker_local':bones[lo].matrix_local.inverted()@A}
floor=min(x['floor'] for x in legs.values());S=P['stance_fraction'];amp=P['stride_half_amplitude_m'];lift=P['swing_clearance_m']
def update():bpy.context.view_layer.update()
def Q(axis,deg):return Quaternion(Vector(axis),math.radians(deg))
def rotate_world(pb,ax,deg):
 if pb is None:return
 h=pb.head.copy();pb.matrix=Matrix.Translation(h)@Q(ax,deg).to_matrix().to_4x4()@Matrix.Translation(-h)@pb.matrix
def set_direction(pb,current,wanted):
 h=pb.head.copy();q=(current-h).rotation_difference(wanted-h);pb.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@pb.matrix
def targets(leg,p):
 phase=(p+leg['phase'])%1
 if phase<S:
  t=phase/S;y=-amp+2*amp*t;z=0.;push=max(0,(phase-(S-.15))/.15);pitch=-8*math.sin(math.pi*push/2)
  fetlock=5*math.sin(math.pi*t)+4*math.sin(math.pi*push/2)
 else:
  t=(phase-S)/(1-S);y=amp*(1-2*t*t*(3-2*t))+(2*amp/S)*(1-S)*(2*t**3-3*t*t+t);z=lift*math.sin(math.pi*t)**1.35;pitch=-8*(1-t)*math.cos(math.pi*t)+4*math.sin(2*math.pi*t)
  fetlock=-11*math.sin(math.pi*t)
 A=leg['A'].copy();A.y+=y
 if leg['ho'] or leg['ft']:A.z=floor-float(np.min(leg['sole_offsets']@np.array(Q((1,0,0),pitch).to_matrix()).T,axis=0)[2])+z
 else:A.z=floor-float(leg['sole_offsets'][:,2].min())+z
 return A,pitch,fetlock,phase,z
def solve_two(leg,target):
 pb=arm.pose.bones;u=pb[leg['u']];k=pb[leg['k']];H=u.head.copy();d=target-H;dist=d.length;a,b=leg['l1'],leg['l2'];safe=min(max(dist,abs(a-b)+1e-5),a+b-1e-5);v=d.normalized();end=H+v*safe;pole=leg['pole']-v*leg['pole'].dot(v);pole.normalize();along=(a*a-b*b+safe*safe)/(2*safe);want=H+v*along+pole*math.sqrt(max(0,a*a-along*along))
 set_direction(u,k.head.copy(),want);update()
 prev=pb[leg['ft']].head.copy() if leg['ft'] else k.matrix@leg['marker_local']
 set_direction(k,prev,end);update()
 return abs(safe-dist)>1e-6
def solve(leg,target,pitch,fet):
 pb=arm.pose.bones
 if leg['ho']:
  # Separate fitted fetlock: solve actual upper/lower to fetlock target
  # after articulating the original fetlock→hoof offset, not a fictitious tail.
  relative=Q((1,0,0),fet)@(leg['A']-leg['F']);F=target-relative;clamp=solve_two(leg,F)
  f=pb[leg['ft']];h=pb[leg['ho']];set_direction(f,h.head.copy(),target);update()
  rot=Q((1,0,0),pitch).to_matrix()@bones[leg['ho']].matrix_local.to_3x3();h.matrix=Matrix.Translation(h.head)@rot.to_4x4();update()
  return clamp
 clamp=solve_two(leg,target)
 if leg['ft']:
  f=pb[leg['ft']];rot=Q((1,0,0),pitch).to_matrix()@bones[leg['ft']].matrix_local.to_3x3();f.matrix=Matrix.Translation(f.head)@rot.to_4x4();update()
 return clamp
def actual_sole(leg):
 # Exact LBS evaluation of original measured sole support vertices.
 mats={n:arm.pose.bones[n].matrix@bones[n].matrix_local.inverted() for c,w in leg['support'] for n,_ in w}
 q=[]
 for c,w in leg['support']:
  v=Vector((0,0,0));total=0
  for n,ww in w:v+=(mats[n]@c)*ww;total+=ww
  q.append(v/max(total,1e-8))
 return min(x.z for x in q),float(sum(x.y for x in q)/len(q))
def reset():
 for b in arm.pose.bones:b.rotation_mode='QUATERNION';b.rotation_quaternion=(1,0,0,0);b.location=(0,0,0);b.scale=(1,1,1)
def audit(act,contact):
 ad.action=act;rec={k:[] for k in legs};root=0
 for f in range(1,31):
  scene.frame_set(f);update();pb=arm.pose.bones;p=0 if f==30 else (f-1)/29;root=max(root,pb['root'].location.length)
  ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();v=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',v);v=v.reshape(-1,3);ev.to_mesh_clear()
  for k,l in legs.items():
   q=np.array([tuple(M@Vector(x)) for x in v[l['ids']]]);H=pb[l['u']].head;K=pb[l['k']].head;F=pb[l['ft']].head if l['ft'] else Vector(q.mean(0));A=pb[l['ho']].head if l['ho'] else F
   rec[k].append({'knee':math.degrees((K-H).angle(F-K)),'fetlock':math.degrees((F-K).angle(A-F)) if l['ho'] else None,'sole_z':float(q[:,2].min())-floor,'sole_y':float(q[:,1].mean()),'stance':(p+l['phase'])%1<S})
 ad.action=None;res={}
 for k,rows in rec.items():
  st=[v for v in rows if v['stance']];sw=[v for v in rows if not v['stance']];rr=[];run=[];speed=2*amp/S
  for i,v in enumerate(rows):
   if v['stance']:run.append(v['sole_y']-speed*i/29)
   elif run:rr.append(run);run=[]
  if run:rr.append(run)
  res[k]={'knee_flex_deg':[min(x['knee'] for x in rows),max(x['knee'] for x in rows)],'fetlock_flex_deg':[min(x['fetlock'] for x in rows),max(x['fetlock'] for x in rows)] if rows[0]['fetlock'] is not None else None,'sole_floor_error_m':[min(x['sole_z'] for x in rows),max(x['sole_z'] for x in rows)],'max_stance_floor_error_m':max(abs(x['sole_z']) for x in st),'max_swing_clearance_m':max(x['sole_z'] for x in sw),'stance_virtual_y_drift_m':max(max(x)-min(x) for x in rr) if contact else None,'root_translation_m':root}
 return res
for t in ad.nla_tracks:t.mute=True
baseline=audit(oldwalk,False);new=bpy.data.actions.new('walk_contact');new.use_fake_user=True;ad.action=new
clamp=0;sole_solver_max=0
for f in range(1,31):
 p=0 if f==30 else (f-1)/29;phi=2*math.pi*p;reset();pb=arm.pose.bones;pel=pb['hips'];delta=Vector((P['side_sway_m']*math.sin(phi),0,-P['body_crouch_m']+P['body_bounce_m']*(1-math.cos(4*phi))*.5));pel.location=pel.bone.matrix_local.to_3x3().inverted()@delta;update()
 rotate_world(pel,(0,1,0),(.55 if name=='carl' else .6)*math.sin(phi));update()
 rotate_world(pb.get('chest'),(0,0,1),-.6*math.sin(phi));update()
 rotate_world(pb.get('neck'),(1,0,0),(.85 if name=='carl' else 1.2)*math.sin(2*phi));update()
 rotate_world(pb.get('head'),(1,0,0),-.7*math.sin(2*phi));update()
 rotate_world(pb.get('tail'),(0,0,1),(2.5 if name=='carl' else 3.8)*math.sin(phi+.3));update()
 for bname in ('carl_bell_neck_swing','carl_bell_chest_swing','casey_npc_tail_mid','casey_npc_tail_tip','carl_tail_mid','carl_tail_tip'):
  if pb.get(bname):rotate_world(pb[bname],(1,0,0),1.4*math.sin(phi+.6));update()
 for k,l in legs.items():
  A,pitch,fet,phase,z=targets(l,p);clamped=False;desired_y=float(l['sole_center'][1]+A.y-l['A'].y)
  # Carl's true lower terminus contains the sole; correct actual skin marker
  # drift in sagittal direction as lower rotation changes the sole centroid.
  for _ in range(28 if not l['ho'] else 4):
   clamped=solve(l,A,pitch,fet);actual_z,actual_y=actual_sole(l);err=floor+z-actual_z;ey=desired_y-actual_y if not l['ho'] else 0.
   if max(abs(err),abs(ey))<.0003:break
   A.z+=err*.65;A.y+=ey*.65
  sole_solver_max=max(sole_solver_max,abs(err));clamp+=int(clamped)
 for b in pb:b.keyframe_insert(data_path='location',frame=f,group=b.name);b.keyframe_insert(data_path='rotation_quaternion',frame=f,group=b.name)
for fc in R['action_curves'](new):
 for k in fc.keyframe_points:k.interpolation='BEZIER';k.handle_left_type='AUTO_CLAMPED';k.handle_right_type='AUTO_CLAMPED'
 fc.update();assert abs(fc.evaluate(1)-fc.evaluate(30))<1e-5,fc.data_path
print('CONTACT_SOLVER',clamp,sole_solver_max,flush=True)
after=audit(new,True);print('BEFORE_REAL_FOOT',json.dumps(baseline),flush=True);print('AFTER_REAL_FOOT',json.dumps(after),flush=True);quality=R['verify_poses'](arm,body,[(oldidle,60),(new,30)])
assert all(x['root_translation_m']<1e-6 for x in after.values())
assert max(x['max_stance_floor_error_m'] for x in after.values())<.018,'stance contact unsafe'
assert min(x['max_swing_clearance_m'] for x in after.values())>.020,'swing insufficient'
assert sig(meshes)==original
ad.action=None
for t in list(ad.nla_tracks):ad.nla_tracks.remove(t)
oldidle.name='idle';new.name='walk'
for k,a in [('idle',oldidle),('walk',new)]:
 tr=ad.nla_tracks.new();tr.name=k;tr.strips.new(k,1,a);tr.mute=False
scene.frame_set(1);R['export_glb'](out,arm,meshes);ranges=R['roundtrip'](out)
arm2=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');ms2=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)];assert content(sig(ms2))==content(original)
report={'source':str(inp),'source_sha256':sha(inp),'output_sha256':sha(out),'bones':len(arm2.data.bones),'triangles':sum(x['triangles'] for x in original),'source_textures_and_triangles_preserved':True,'profile':P,'solver_clamped_targets':clamp,'solver_max_marker_error_m':sole_solver_max,'before_feet':baseline,'after_feet':after,'pose_quality':quality,'roundtrip':ranges,'status':'review candidate; preserve all production attacks/unique sprint and jump assets; no independent hoof claim when absent'}
out.with_suffix('.contact.json').write_text(json.dumps(report,indent=2));print('SUCCESS',str(out),json.dumps(report),flush=True)
