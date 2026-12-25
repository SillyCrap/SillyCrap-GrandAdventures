"""Native fitted biped gait, exact original geometry/rig/idle preserved.
Actual child-head and weighted sole alignment; no direct glTF edits."""
import bpy,sys,json,math,hashlib,runpy,numpy as np
from mathutils import Vector,Quaternion,Matrix
from pathlib import Path
A=sys.argv[sys.argv.index('--')+1:];inp,out,common,profile_path=map(Path,A);P=json.loads(profile_path.read_text());name=P['character'];R=runpy.run_path(str(common));assert inp.resolve()!=out.resolve();out.parent.mkdir(parents=True,exist_ok=True)
def sha(p):return hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
assert sha(inp)==P['source_sha256']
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
original=sig(meshes);b=arm.data.bones;grp={g.index:g.name for g in body.vertex_groups};M=arm.matrix_world.inverted()@body.matrix_world;coords=np.array([tuple(M@v.co) for v in body.data.vertices]);legs={};arms={}
for side,key in [('l','left'),('r','right')]:
 bm=P['bone_map'][key];u,k,a,to=[bm[x] for x in ['hip','knee','ankle','toe']];H,K,A0=[b[n].head_local.copy() for n in [u,k,a]];ray=(A0-H).normalized();pole=K-(H+ray*(K-H).dot(ray));assert pole.length>1e-6
 gn=P['measured_limbs'][side]['sole_weight_groups'];ids=[v.index for v in body.data.vertices if sum(g.weight for g in v.groups if grp.get(g.group) in gn)>.45];assert ids;vid=np.array(ids)[np.argsort(coords[ids,2])[:max(6,len(ids)//8)]];sv=coords[vid];support=[]
 for j in vid:
  v=body.data.vertices[int(j)];support.append((Vector(coords[j]),[(grp[g.group],g.weight) for g in v.groups if grp.get(g.group) in b and g.weight>1e-7]))
 full=[]
 for j in ids:
  v=body.data.vertices[int(j)];full.append((Vector(coords[j]),[(grp[g.group],g.weight) for g in v.groups if grp.get(g.group) in b and g.weight>1e-7]))
 D0=Vector(P['sole_plane'][side]['direction']);L0=Vector(P['sole_plane'][side]['lateral']);ss=P['sole_plane'][side]['slope'];normal=Vector((0,0,1))-D0*ss[0]-L0*ss[1];plane=normal.normalized().rotation_difference(Vector((0,0,1)))
 local=np.array([[(c-A0).dot(D0),(c-A0).dot(L0)] for c,_ in full]);cuts=np.quantile(local[:,0],[.28,.64]);latcut=float(np.median(local[:,1]));zones=[np.where(local[:,0]<=cuts[0])[0],np.where((local[:,0]>cuts[0])&(local[:,0]<=cuts[1]))[0],np.where(local[:,0]>cuts[1])[0],np.where(local[:,1]<=latcut)[0],np.where(local[:,1]>latcut)[0]]
 legs[side]={'full_support':full,'axis':L0,'dir':D0,'plane':plane,'zones':zones,'correction':[0.,0.,0.],'u':u,'k':k,'a':a,'to':to,'H':H,'K':K,'A':A0,'l1':(K-H).length,'l2':(A0-K).length,'pole':pole.normalized(),'offset':P['phase_offset'][side],'ids':vid,'all_ids':np.array(ids),'support':support,'sole_offsets':sv-np.array(A0),'sole_center':sv.mean(0),'floor':float(sv[:,2].min())}
 sh,el,wr=[bm[x] for x in ['shoulder','elbow','hand']]
 S0,E,W=[b[n].head_local.copy() for n in [sh,el,wr]]
 arms[side]={'sh':sh,'el':el,'wr':wr,'L1':(E-S0).length,'L2':(W-E).length}
floor=min(v['floor'] for v in legs.values());S=P['stance_fraction'];amp=P['half_stride_m'];lift=P['swing_lift_m']
def update():bpy.context.view_layer.update()
def Q(axis,deg):return Quaternion(Vector(axis),math.radians(deg))
def rotate_world(pb,axis,angle):
 if pb is None:return
 h=pb.head.copy();pb.matrix=Matrix.Translation(h)@Q(axis,angle).to_matrix().to_4x4()@Matrix.Translation(-h)@pb.matrix
def align(pb,child,wanted):
 h=pb.head.copy();current=child.head-h
 assert min(current.length,wanted.length)>1e-6
 q=current.rotation_difference(wanted);pb.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@pb.matrix;update()
def track(leg,p):
 q=(p+leg['offset'])%1
 if q<S:
  t=q/S;y=-amp+2*amp*t;z=0.;push=max(0,(q-(S-.07))/.07);pitch=7*math.sin(math.pi*push/2);toe=-3*math.sin(math.pi*push/2)
 else:
  t=(q-S)/(1-S);y=amp*(1-2*t*t*(3-2*t))+(2*amp/S)*(1-S)*(2*t**3-3*t*t+t);z=lift*math.sin(math.pi*t)**1.35
  pitch=5*(1-t)*math.cos(math.pi*t)+3*math.sin(2*math.pi*t);toe=5*math.sin(math.pi*t)
 A0=leg['A'].copy();A0.y+=y;A0.z=floor-float(np.min(leg['sole_offsets']@np.array(Q((1,0,0),pitch).to_matrix()).T,axis=0)[2])+z
 desired=leg['sole_center'].copy();desired[1]+=y
 return A0,pitch,toe,q,z,desired,y
def solve_leg(l,target,pitch,toe):
 pb=arm.pose.bones;up=pb[l['u']];kn=pb[l['k']];ft=pb[l['a']];H=up.head.copy();dv=target-H;dist=dv.length;a1,a2=l['l1'],l['l2'];safe=min(max(dist,abs(a1-a2)+1e-5),a1+a2-1e-5);d=dv.normalized();F=H+d*safe;pole=l['pole']-d*l['pole'].dot(d);pole.normalize();along=(a1*a1-a2*a2+safe*safe)/(2*safe);K=H+d*along+pole*math.sqrt(max(0,a1*a1-along*along));align(up,kn,K-H);align(kn,ft,F-kn.head)
 # Actual independent ankle and toe controls; no calculated bone-tail targets.
 cx,cy,ct=l['correction'];rot=(Q(l['dir'],cy)@Q(l['axis'],pitch+cx)@l['plane']).to_matrix()@b[l['a']].matrix_local.to_3x3();ft.matrix=Matrix.Translation(ft.head)@rot.to_4x4();update()
 to=pb[l['to']];# reset toe's world orientation relative to current parent before incremental roll
 toe_rest=ft.matrix.to_quaternion() @ b[l['a']].matrix_local.to_quaternion().inverted() @ b[l['to']].matrix_local.to_quaternion()
 to.matrix=Matrix.Translation(to.head)@(Q(l['axis'],toe+l['correction'][2])@toe_rest).to_matrix().to_4x4();update()
 return abs(safe-dist)>1e-6
def transformed_support(l,group):
 mats={n:arm.pose.bones[n].matrix@b[n].matrix_local.inverted() for c,w in group for n,_ in w};pts=[]
 for c,w in group:
  v=Vector((0,0,0));total=0
  for n,ww in w:v+=(mats[n]@c)*ww;total+=ww
  pts.append(tuple(v/max(total,1e-8)))
 return np.array(pts)
def actual_sole(l):
 marker=transformed_support(l,l['support']);full=transformed_support(l,l['full_support']);return np.array([marker[:,0].mean(),marker[:,1].mean(),full[:,2].min()])
def flat_cost(l):
 full=transformed_support(l,l['full_support']);zz=full[:,2];low=np.array([zz[ids].min() for ids in l['zones']]);return float(np.sum((low-low.min())**2)),low
# Calibrate per-foot toe fan, pitch and roll against five actual native support
# zones (heel/mid/toe + two lateral halves), not a single lowest vertex.
def calibrate(l):
 best=1e9
 for step in [8.,4.,2.]:
  for axis in range(3):
   old=l['correction'][axis];score=[]
   for delta in [-step,0.,step]:
    l['correction'][axis]=old+delta;solve_leg(l,l['A'],0.,0.);cost,z=flat_cost(l);score.append((cost,abs(old+delta),old+delta))
   l['correction'][axis]=min(score)[2]
 solve_leg(l,l['A'],0.,0.);cost,z=flat_cost(l);print('WHOLE_SOLE_CALIBRATION',l['a'],l['correction'],(z-z.min()).tolist(),flush=True)
def arm_motion(side,p,y):
 aa=arms[side];pb=arm.pose.bones;up=pb[aa['sh']];fore=pb[aa['el']];wr=pb[aa['wr']]
 # Actual asymmetrical original upper/forearm child-head vectors are the
 # reference, so a longer original arm never mirrors or stretches.
 u0=(fore.head-up.head).normalized();f0=(wr.head-fore.head).normalized()
 angle=-y/max(amp,1e-6)*P['shoulder_counter_swing_deg'][side]
 swing=Q((1,0,0),angle);u=(swing@u0).normalized()
 # Maintain original anatomical elbow plane; modest bias to forward plane
 # establishes visible elbow bending instead of whole rigid arm swings.
 pole0=f0-u0*f0.dot(u0);pole=swing@pole0;pole-=u*pole.dot(u);fwd=Vector((0,-1,0))-u*Vector((0,-1,0)).dot(u)
 if pole.length<1e-5:pole=fwd.copy()
 pole.normalize()
 if fwd.length>1e-5:
  fwd.normalize();pole=(pole*.83+fwd*.17).normalized()
 low,high=P['elbow_flex_target_ranges_deg'][side];q=(p+legs[side]['offset'])%1
 # Inertia timing differs heavy Belton vs alert Gomez, neither mirrors arms.
 phase_shift=.22 if name=='belton' else .10
 flex=low+(high-low)*(.5+.5*math.cos(2*math.pi*(q+phase_shift)))
 align(up,fore,u*aa['L1']);direction=(u*math.cos(math.radians(flex))+pole*math.sin(math.radians(flex))).normalized();align(fore,wr,direction*aa['L2'])
 # Existing wrist/paw geometry stays bound; no finger or gear scale/offset.
def reset():
 for pb in arm.pose.bones:pb.rotation_mode='QUATERNION';pb.rotation_quaternion=(1,0,0,0);pb.location=(0,0,0);pb.scale=(1,1,1)
def audit(act,contact):
 ad.action=act;rec={k:[] for k in legs};root=0
 for f in range(1,31):
  scene.frame_set(f);update();pb=arm.pose.bones;p=0 if f==30 else (f-1)/29;root=max(root,pb['root'].location.length)
  ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();v=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',v);v=v.reshape(-1,3);ev.to_mesh_clear()
  for k,l in legs.items():
   aa=arms[k];q=np.array([tuple(M@Vector(x)) for x in v[l['ids']]]);full=np.array([tuple(M@Vector(x)) for x in v[l['all_ids']]]);H=pb[l['u']].head;K=pb[l['k']].head;A0=pb[l['a']].head;S0=pb[aa['sh']].head;E=pb[aa['el']].head;W=pb[aa['wr']].head
   rec[k].append({'knee':math.degrees((K-H).angle(A0-K)),'elbow':math.degrees((E-S0).angle(W-E)),'sole_z':float(full[:,2].min())-floor,'sole_y':float(q[:,1].mean()),'sole_x':float(q[:,0].mean()),'stance':(p+l['offset'])%1<S})
 ad.action=None;result={}
 for k,rows in rec.items():
  st=[v for v in rows if v['stance']];sw=[v for v in rows if not v['stance']];runs=[];cur=[];speed=2*amp/S
  for i,v in enumerate(rows):
   if v['stance']:cur.append(v['sole_y']-speed*i/29)
   elif cur:runs.append(cur);cur=[]
  if cur:runs.append(cur)
  result[k]={'knee_flex_deg':[min(v['knee'] for v in rows),max(v['knee'] for v in rows)],'elbow_flex_deg':[min(v['elbow'] for v in rows),max(v['elbow'] for v in rows)],'sole_floor_error_m':[min(v['sole_z'] for v in rows),max(v['sole_z'] for v in rows)],'max_stance_floor_error_m':max(abs(v['sole_z']) for v in st),'max_swing_clearance_m':max(v['sole_z'] for v in sw),'stance_virtual_y_drift_m':max(max(x)-min(x) for x in runs) if contact else None,'stance_lateral_drift_m':max(v['sole_x'] for v in st)-min(v['sole_x'] for v in st),'root_translation_m':root}
 return result
for tr in ad.nla_tracks:tr.mute=True
baseline=audit(oldwalk,False);reset();update();
for l in legs.values():calibrate(l)
new=bpy.data.actions.new('walk_contact');new.use_fake_user=True;ad.action=new
clamp=0;maxerr=0
left_side=1 if legs['l']['H'].x>0 else -1
for f in range(1,31):
 p=0 if f==30 else (f-1)/29;phi=2*math.pi*p;reset();pb=arm.pose.bones;pel=pb['hips'];side=left_side*P['pelvis_lateral_weight_shift_m']*math.cos(phi-math.pi*S);delta=Vector((side,0,-P['pelvis_crouch_m']+P['pelvis_bounce_m']*(1-math.cos(2*phi))*.5));pel.location=pel.bone.matrix_local.to_3x3().inverted()@delta;update()
 rotate_world(pel,(0,0,1),(1.8 if name=='belton' else 2.3)*math.sin(phi));update()
 rotate_world(pb.get('spine'),(0,1,0),(-1.0 if name=='belton' else -1.4)*math.sin(phi));update()
 rotate_world(pb.get('chest'),(0,0,1),(-2.0 if name=='belton' else -3.0)*math.sin(phi));update()
 rotate_world(pb.get('head'),(0,0,1),(.8 if name=='belton' else 1.3)*math.sin(phi));update()
 rotate_world(pb.get('tail'),(0,0,1),(2.0 if name=='belton' else 4.2)*math.sin(phi+.3));update()
 for k,l in legs.items():
  A0,pitch,toe,q,z,desired,y=track(l,p);want=desired.copy();want[2]=floor+z;clamped=False
  # Exact source-weighted support marker correction in x/y/z. This keeps
  # physical stance despite the source's asymmetric broad foot offsets.
  for _ in range(8):
   clamped=solve_leg(l,A0,pitch,toe);actual=actual_sole(l);err=want-actual
   if max(abs(err))<.0003:break
   A0+=Vector(err)
  clamp+=int(clamped);maxerr=max(maxerr,float(max(abs(err))))
  arm_motion(k,p,y)
 for bone in pb:bone.keyframe_insert(data_path='location',frame=f,group=bone.name);bone.keyframe_insert(data_path='rotation_quaternion',frame=f,group=bone.name)
for fc in R['action_curves'](new):
 for k in fc.keyframe_points:k.interpolation='BEZIER';k.handle_left_type='AUTO_CLAMPED';k.handle_right_type='AUTO_CLAMPED'
 fc.update();assert abs(fc.evaluate(1)-fc.evaluate(30))<1e-5,fc.data_path
print('SOLVER',clamp,maxerr,flush=True);after=audit(new,True);print('BEFORE_REAL_JOINTS',json.dumps(baseline),flush=True);print('AFTER_REAL_JOINTS',json.dumps(after),flush=True);quality=R['verify_poses'](arm,body,[(oldidle,60),(new,30)])
assert all(v['root_translation_m']<1e-6 and v['elbow_flex_deg'][1]-v['elbow_flex_deg'][0]>15 for v in after.values())
assert max(v['max_stance_floor_error_m'] for v in after.values())<.015
assert max(v['stance_virtual_y_drift_m'] for v in after.values())<.02
assert sig(meshes)==original
ad.action=None
for t in list(ad.nla_tracks):ad.nla_tracks.remove(t)
oldidle.name='idle';new.name='walk'
for k,a in [('idle',oldidle),('walk',new)]:
 tr=ad.nla_tracks.new();tr.name=k;tr.strips.new(k,1,a);tr.mute=False
scene.frame_set(1);R['export_glb'](out,arm,meshes);ranges=R['roundtrip'](out)
a2=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE');ms2=[o for o in bpy.context.scene.objects if o.type=='MESH' and any(md.type=='ARMATURE' for md in o.modifiers)];assert content(sig(ms2))==content(original)
report={'source':str(inp),'source_sha256':sha(inp),'output_sha256':sha(out),'bones':len(a2.data.bones),'triangles':sum(x['triangles'] for x in original),'all_original_triangle_texture_content':True,'profile':P,'solver_clamped_targets':clamp,'solver_marker_max_error_m':maxerr,'before':baseline,'after':after,'pose_quality':quality,'roundtrip':ranges,'status':'review candidate only; original source idle, legacy attack, gear, face unchanged; new walk independent'}
out.with_suffix('.biped_contact.json').write_text(json.dumps(report,indent=2));print('SUCCESS',str(out),json.dumps(report),flush=True)
