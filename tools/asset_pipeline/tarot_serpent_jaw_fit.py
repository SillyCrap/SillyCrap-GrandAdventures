import bpy,numpy as np,math,json,hashlib,os
from mathutils import Vector
SRC="serpent-strike-fix/tarot_02_venom_coil_serpent_queen_editable.blend"
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(SRC))
obj=next(o for o in bpy.context.scene.objects if o.type=="MESH");arm=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
for tr in arm.animation_data.nla_tracks:tr.mute=True
arm.animation_data.action=None
scene=bpy.context.scene;N=len(obj.data.vertices)
v=np.empty((N,3),np.float32);obj.data.vertices.foreach_get("co",v.ravel());e=np.empty((len(obj.data.edges),2),np.int32);obj.data.edges.foreach_get("vertices",e.ravel())
base=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);valid=base>.002
heads=json.load(open("jaw-intake/head_hinges.json"));m=np.load("jaw-intake/masks.npz")
old_names=[b.name for b in arm.data.bones]
old_bones={b.name:(b.parent.name if b.parent else "",tuple(b.head_local),tuple(b.tail_local),tuple(tuple(r) for r in b.matrix_local)) for b in arm.data.bones}
actions={a.name:[(f.data_path,f.array_index,[(tuple(k.co),tuple(k.handle_left),tuple(k.handle_right),k.interpolation) for k in f.keyframe_points]) for f in a.fcurves] for a in bpy.data.actions}
def zero():
 for b in arm.pose.bones:
  b.rotation_mode="XYZ";b.rotation_euler=(0,0,0);b.location=(0,0,0);b.scale=(1,1,1)
def evalpos():
 bpy.context.view_layer.update()
 ev=obj.evaluated_get(bpy.context.evaluated_depsgraph_get());me=ev.to_mesh();p=np.empty_like(v);me.vertices.foreach_get("co",p.ravel());ev.to_mesh_clear();return p
def evaluate(p):
 r=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1)/np.maximum(base,1e-8);bad=np.flatnonzero((r>1.6)&valid)
 return {"p99":float(np.quantile(r[valid],.99)),"above_1_6":len(bad),"max":float(r[valid].max()),"edges":bad.tolist()}
# Exact old pose arrays prior to addition. 12 samples including endpoint and peak.
old_poses={}
for n in actions:
 act=bpy.data.actions[n];arm.animation_data.action=act
 for f in [1,int(act.frame_range[1]/3),int(act.frame_range[1]/2),int(act.frame_range[1])]:
  zero();scene.frame_set(f);old_poses[(n,f)]=evalpos()
arm.animation_data.action=None;zero();scene.frame_set(1)
# Add only six jaw controls from measured cheek/hinge and lower lip landmarks.
bpy.ops.object.select_all(action="DESELECT");arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.mode_set(mode="EDIT")
jaw_names={}
for name,h in heads.items():
 n="Serpent"+name[1]+"."+name[0]+"Jaw"
 jaw_names[name]=n
 bone=arm.data.edit_bones.new(n);bone.head=h["hinge"];bone.tail=h["tip"];bone.parent=arm.data.edit_bones[h["parent"]]
 # Local X along the actual width of mouth hinge, perpendicular to jaw-opening plane.
 y=(bone.tail-bone.head).normalized();side=y.cross(Vector((0,0,1))).normalized()
 if side.length<.01:raise ValueError(name)
 z=side.cross(y).normalized();bone.align_roll(z)
 bone.use_deform=True
bpy.ops.object.mode_set(mode="OBJECT")
for n,before in old_bones.items():
 b=arm.data.bones[n];after=(b.parent.name if b.parent else "",tuple(b.head_local),tuple(b.tail_local),tuple(tuple(r) for r in b.matrix_local))
 assert before==after,n
# Parent-only transfer: old clips see exactly the same skin matrix because the
# new jaw child is at rest. Preserve all existing non-parent influences.
original=[{g.group:g.weight for g in vert.groups} for vert in obj.data.vertices]
stats=[];targeted=set()
for name,mask in zip(m["names"],m["masks"]):
 h=heads[name];parent=obj.vertex_groups[h["parent"]];child=obj.vertex_groups.new(name=jaw_names[name])
 changed=[]
 for vi in np.flatnonzero(mask>.015):
  if int(vi) in targeted:raise ValueError("jaw mask overlap")
  vw=original[vi];pweight=vw.get(parent.index,0)
  if pweight<=.0001:continue
  # A full transfer preserves the existing eight-influence limit. Fractional
  # transfer only when the source row has a free native weight slot.
  frac=float(mask[vi])
  if len(vw)>=8:
   frac=1.0 if frac>=.44 else 0.0
  if frac<.025:continue
  if frac>.975: frac=1.0
  amount=pweight*frac
  if frac==1.0:parent.remove([int(vi)])
  else:parent.add([int(vi)],pweight-amount,"REPLACE")
  child.add([int(vi)],amount,"REPLACE")
  targeted.add(int(vi));changed.append(int(vi))
  assert len(obj.data.vertices[vi].groups)<=8
 stats.append({"head":name,"jaw":child.name,"parent":parent.name,"weighted_rows":len(changed),"max_weight":float(max([next(g.weight for g in obj.data.vertices[i].groups if g.group==child.index) for i in changed]))})
# Ensure old pose parity and strict edge-strain non-regression.
parity=[]
for (n,f),p0 in old_poses.items():
 arm.animation_data.action=bpy.data.actions[n];zero();scene.frame_set(f);p1=evalpos();a=evaluate(p0);b=evaluate(p1)
 max_diff=float(np.linalg.norm(p1-p0,axis=1).max())
 newbad=len(set(b["edges"])-set(a["edges"]))
 parity.append({"clip":n,"frame":f,"max_displacement_delta":max_diff,"before_strain":a["above_1_6"],"after_strain":b["above_1_6"],"new_severe":newbad})
 assert max_diff<1e-5 and newbad==0,(n,f,max_diff,newbad)
arm.animation_data.action=None;zero();scene.frame_set(1)
rest=evalpos()
# Choose measured safe per-jaw angle from restrained trial set. Test both signs,
# no newly severe edges at authored rest. This is preview-only, not extreme rig.
angles={}
for name,jaw in jaw_names.items():
 selected=[i for i in targeted if any(g.group==obj.vertex_groups[jaw].index for g in obj.data.vertices[i].groups)]
 # Evaluate both signs. Choose max <=4 degrees with zero >1.6 strain.
 accepted=0.0;best=None
 for magnitude in (1.,1.5,2.,2.5,3.,3.5,4.):
  records=[]
  for sign in (-1,1):
   zero();arm.pose.bones[jaw].rotation_euler.x=math.radians(magnitude*sign);p=evalpos();r=evaluate(p);r.pop("edges");r["tip_displacement"]=float(np.linalg.norm(p[selected]-rest[selected],axis=1).max());r["sign"]=sign;records.append(r)
  if all(r["above_1_6"]==0 for r in records):accepted=magnitude;best=records
  else:break
 if accepted<1: raise ValueError("No safe expression "+name)
 angles[name]=accepted
 print("JAW SAFE",name,selected and len(selected),accepted,best,flush=True)
 stats[list(heads).index(name)]["safe_angle_deg"]=accepted
 stats[list(heads).index(name)]["individual_pose_tests"]=best
# A staggered true fan expression acting on the six new controls only.
act=bpy.data.actions.new("Snake_Jaw_Fan_Expression_Preview");arm.animation_data.action=act
for k,(name,jaw) in enumerate(jaw_names.items()):
 b=arm.pose.bones[jaw];b.rotation_mode="XYZ"
 amp=angles[name]*.75
 for f,amount in [(1,0),(8+k,0),(14+k,amp),(21+k,-amp*.65),(29+k,0),(42,0)]:
  b.rotation_euler=(math.radians(amount),0,0);b.keyframe_insert(data_path="rotation_euler",frame=f,group=jaw)
# Test full preview across all frames. Reduce all jaw action keys uniformly
# only if overlapping expression introduces a severe edge.
def motion_probe():
 rows=[]
 for f in range(1,43):
  zero();scene.frame_set(f);p=evalpos();r=evaluate(p);r.pop("edges");r["frame"]=f;r["max_motion"]=float(np.linalg.norm(p-rest,axis=1).max());rows.append(r)
 return rows
rows=motion_probe()
if max(r["above_1_6"] for r in rows)>0:
 for fc in act.fcurves:
  for key in fc.keyframe_points:
   key.co.y*=.65;key.handle_left.y*=.65;key.handle_right.y*=.65
 rows=motion_probe()
assert max(r["above_1_6"] for r in rows)==0
print("ALL PREVIEW",max(x["max"] for x in rows),max(x["max_motion"] for x in rows),flush=True)
# Old 3 clips should retain precisely every original fcurve and key.
for n,data in actions.items():
 a=bpy.data.actions[n];now=[(f.data_path,f.array_index,[(tuple(k.co),tuple(k.handle_left),tuple(k.handle_right),k.interpolation) for k in f.keyframe_points]) for f in a.fcurves];assert now==data,n
track=arm.animation_data.nla_tracks.new();track.name=act.name;strip=track.strips.new(act.name,1,act);track.mute=True;arm.animation_data.action=None
zero();scene.frame_set(1)
for tr in arm.animation_data.nla_tracks:tr.mute=False
bpy.ops.object.select_all(action="DESELECT");obj.select_set(True);arm.select_set(True);bpy.context.view_layer.objects.active=arm
root="jaw-intake/tarot_02_venom_coil_serpent_queen"
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(root+"_editable.blend"),compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(root+".glb"),export_format="GLB",use_selection=True,export_yup=True,export_extras=True,export_animation_mode="ACTIONS",export_animations=True,export_all_influences=True,export_materials="EXPORT",export_image_format="AUTO")
open("jaw-intake/jaw_metrics.json","w").write(json.dumps({"old_bones":len(old_names),"new_bones":len(arm.data.bones),"weight_rows":len(targeted),"jaw_stats":stats,"old_motion_parity":parity,"preview_frames":rows},indent=2))
# Local textured rest and expression closeups for visual comparison. Existing
# action keys unchanged, only jaw preview is sampled here.
for tr in arm.animation_data.nla_tracks:tr.mute=True
arm.animation_data.action=act
scene.render.engine="BLENDER_WORKBENCH";scene.display.shading.light="STUDIO";scene.display.shading.color_type="TEXTURE";scene.display.shading.show_cavity=True;scene.render.resolution_x=1200;scene.render.resolution_y=900;scene.render.resolution_percentage=100
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type="ORTHO";cam.data.ortho_scale=1.25;scene.camera=cam
target=Vector((0,-.05,1.54))
for label,dr in [("front",(0,-1,0)),("left",(1,-.4,0)),("right",(-1,-.4,0))]:
 cam.location=target+Vector(dr).normalized()*3;cam.rotation_euler=(target-cam.location).to_track_quat("-Z","Y").to_euler()
 for f in [1,16,23]:
  zero();scene.frame_set(f);scene.render.filepath=os.path.abspath("jaw-intake/posed-"+label+"-"+str(f)+".png");bpy.ops.render.render(write_still=True)
