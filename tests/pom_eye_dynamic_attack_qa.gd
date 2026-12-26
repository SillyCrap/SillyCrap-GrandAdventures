extends SceneTree
## Real actor capsule and native imported model. Integrates with the production
## random director in the companion snow_enemy_{encounter,baked_terrain}_qa.
var ENEMY:Script
var checks:=0
var fail:=0
var camera:Camera3D
var movie:=false
var frame_no:=0
var main:Node3D
var world:Node3D
var movie_actor:Node3D
var movie_player:Node3D
var sole_indices:Array[PackedInt32Array]=[]
var foot_mesh:MeshInstance3D
var foot_sk:Skeleton3D
var foot_v:PackedVector3Array
var foot_j:PackedInt32Array
var foot_w:PackedFloat32Array
var foot_stride:=4
var secondary_audit:bool=false
var secondary_audit_times:Array[float]=[.067,.15,.25,.40,.52,.70,.85]
var secondary_audit_rows:Array[Dictionary]=[]
var source_inds:PackedInt32Array
var source_shapes:Array=[]
var active_source_shapes:Array=[]
var active_source_weights:Array[float]=[]
var source_relative:=false
var clearance_rows:Array[Dictionary]=[]
var clearance_times:Array[float]=[.23,.33,.43,.466,.50,.56]
func surface_bins(mesh:MeshInstance3D,sk:Skeleton3D,origin:Vector3,axis:Vector3,own:bool,region:int)->Dictionary:
 var arrays:=mesh.mesh.surface_get_arrays(0);var positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var jj:PackedInt32Array=arrays[Mesh.ARRAY_BONES];var ww:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS];var step:=ww.size()/positions.size();var mats:Array[Transform3D]=[];var names:Array[String]=[]
 sk.force_update_all_bone_transforms()
 for bind in mesh.skin.get_bind_count():
  var b:=mesh.skin.get_bind_bone(bind)
  if b<0:b=sk.find_bone(mesh.skin.get_bind_name(bind))
  mats.append(sk.get_bone_global_pose(b)*mesh.skin.get_bind_pose(bind));names.append(sk.get_bone_name(b))
 var across:=axis.cross(Vector3.UP).normalized();var bins:Dictionary={}
 if own:refresh_source_morphs()
 for i in range(0,positions.size(),2):
  var v:=positions[i]
  if own:
   var best:=0
   for k in range(1,step):
    if ww[i*step+k]>ww[i*step+best]:best=k
   var bone:=names[jj[i*step+best]]
   if region==0 and bone not in ["body","head","root"]:continue
   if region==1 and not (bone.begins_with("claw.") or bone.begins_with("upper_paw.")):continue
  if own and region==0 and (v.z<.49 or v.y<.36 or absf(v.x)>.38):continue
  if own and region==1 and v.z<.55:continue
  if own:v=corrected_source_vertex(i)
  var local:=Vector3.ZERO
  for k in step:
   if ww[i*step+k]>1e-8:local+=(mats[jj[i*step+k]]*v)*ww[i*step+k]
  var world:=mesh.to_global(local);var delta:=world-origin;var lateral:=delta.dot(across)
  if absf(lateral)>.42 or delta.y<.10 or delta.y>1.18:continue
  var key:=Vector2i(roundi(lateral/.025),roundi(delta.y/.025));var along:=delta.dot(axis)
  if not bins.has(key):bins[key]=along
  elif own:bins[key]=maxf(bins[key],along)
  else:bins[key]=minf(bins[key],along)
 return bins
func clearance_sample(e:Node3D,p:Node3D,t:float)->void:
 var target_mesh:MeshInstance3D
 for item in p.model_root.find_children("*","MeshInstance3D",true,false):
  if item.skin!=null:target_mesh=item;break
 if not is_instance_valid(target_mesh):return
 var target_rig:=target_mesh.get_node_or_null(target_mesh.skeleton) as Skeleton3D
 if not is_instance_valid(target_rig):return
 var d:Vector3=(p.global_position-e.global_position).slide(Vector3.UP).normalized();var org:Vector3=e.global_position
 var p_bins:=surface_bins(target_mesh,target_rig,org,d,false,0);var face_bins:=surface_bins(foot_mesh,foot_sk,org,d,true,0);var claw_bins:=surface_bins(foot_mesh,foot_sk,org,d,true,1)
 var gap:=100.;var claw_gap:=100.;var overlap:=0;var matching:=0
 for k in face_bins:
  if not p_bins.has(k):continue
  var diff:float=p_bins[k]-face_bins[k];gap=minf(gap,diff);matching+=1
  if diff<-.015:overlap+=1
 for k in claw_bins:
  if p_bins.has(k):claw_gap=minf(claw_gap,p_bins[k]-claw_bins[k])
 clearance_rows.append({"t":t,"face_gap":gap,"face_overlap_bins":overlap,"matching":matching,"claw_gap":claw_gap});print("ACTUAL_SOURCE_CLEARANCE ",clearance_rows.back())

func refresh_source_morphs()->void:
 active_source_shapes.clear();active_source_weights.clear()
 source_relative=foot_mesh.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE
 for j in source_shapes.size():
  var w:=foot_mesh.get_blend_shape_value(j)
  if absf(w)<.000001:continue
  active_source_shapes.append(source_shapes[j][Mesh.ARRAY_VERTEX]);active_source_weights.append(w)
func corrected_source_vertex(i:int)->Vector3:
 var p:=foot_v[i]
 for j in active_source_shapes.size():
  var q:PackedVector3Array=active_source_shapes[j]
  p+=(q[i] if source_relative else q[i]-foot_v[i])*active_source_weights[j]
 return p
func audit_secondary_pose()->void:
 if not secondary_audit or secondary_audit_times.is_empty() or not is_instance_valid(movie_actor) or movie_actor.eye_attack_at<0.:return
 var t:float=movie_actor.clock-movie_actor.eye_attack_at
 if t<secondary_audit_times[0]:return
 secondary_audit_times.pop_front();refresh_source_morphs()
 var mats:Array[Transform3D]=[]
 for i in foot_mesh.skin.get_bind_count():
  var b:=foot_mesh.skin.get_bind_bone(i)
  if b<0:b=foot_sk.find_bone(foot_mesh.skin.get_bind_name(i))
  mats.append(foot_sk.get_bone_global_pose(b)*foot_mesh.skin.get_bind_pose(i))
 var posed:=PackedVector3Array();posed.resize(foot_v.size())
 for i in foot_v.size():
  var p:=Vector3.ZERO;var source_p:=corrected_source_vertex(i)
  for k in foot_stride:
   if foot_w[i*foot_stride+k]>1e-8:p+=(mats[foot_j[i*foot_stride+k]]*source_p)*foot_w[i*foot_stride+k]
  posed[i]=p
 var peak:=0.;var severe:=0
 for i in range(0,source_inds.size(),3):
  for k in 3:
   var a:=source_inds[i+k];var b:=source_inds[i+(k+1)%3];var l:=foot_v[a].distance_to(foot_v[b]);if l<.002:continue
   var ratio:=posed[a].distance_to(posed[b])/l;peak=maxf(peak,ratio);if ratio>1.6:severe+=1
 secondary_audit_rows.append({"t":t,"peak":peak,"severe":severe})
 print("SECONDARY_SOURCE_NATIVE ",secondary_audit_rows.back())
func map_feet(e:Node3D)->void:
 foot_mesh=e.mesh_root.find_children("*","MeshInstance3D",true,false)[0]
 foot_sk=e.mesh_root.find_children("*","Skeleton3D",true,false)[0]
 var a:=foot_mesh.mesh.surface_get_arrays(0)
 source_shapes=foot_mesh.mesh.surface_get_blend_shape_arrays(0);source_inds=a[Mesh.ARRAY_INDEX];foot_v=a[Mesh.ARRAY_VERTEX];foot_j=a[Mesh.ARRAY_BONES];foot_w=a[Mesh.ARRAY_WEIGHTS];foot_stride=foot_w.size()/foot_v.size()
 for side in ["L","R"]:
  var foot:=foot_sk.find_bone("foot."+side);var toe:=foot_sk.find_bone("toe."+side);var binds:=PackedInt32Array()
  for i in foot_mesh.skin.get_bind_count():
   var b:=foot_mesh.skin.get_bind_bone(i)
   if b<0:b=foot_sk.find_bone(foot_mesh.skin.get_bind_name(i))
   if b==foot or b==toe:binds.append(i)
  var pts:=PackedInt32Array()
  for i in foot_v.size():
   var highest:=0
   for k in range(1,foot_stride):
    if foot_w[i*foot_stride+k]>foot_w[i*foot_stride+highest]:highest=k
   if binds.has(foot_j[i*foot_stride+highest]) and foot_v[i].y<.065:pts.append(i)
  sole_indices.append(pts)
func feet(e:Node3D)->Dictionary:
 foot_sk.force_update_all_bone_transforms();refresh_source_morphs()
 var mats:Array[Transform3D]=[]
 for i in foot_mesh.skin.get_bind_count():
  var b:=foot_mesh.skin.get_bind_bone(i)
  if b<0:b=foot_sk.find_bone(foot_mesh.skin.get_bind_name(i))
  mats.append(foot_sk.get_bone_global_pose(b)*foot_mesh.skin.get_bind_pose(i))
 var lows:Array[float]=[];var spans:Array[float]=[];var toes:Array[Vector3]=[]
 for f in 2:
  var low:=100.;var average:=Vector3.ZERO
  for i in sole_indices[f]:
   var p:=Vector3.ZERO;var source_p:=corrected_source_vertex(i)
   for k in foot_stride:p+=(mats[foot_j[i*foot_stride+k]]*source_p)*foot_w[i*foot_stride+k]
   var world:=foot_mesh.to_global(p);low=minf(low,world.y);average+=world
  lows.append(low)
  average/=float(sole_indices[f].size());toes.append(average)
  var hip:=foot_sk.find_bone("hip."+(["L","R"][f] as String));var center:=foot_sk.to_global(foot_sk.get_bone_global_pose(hip).origin)
  spans.append(center.y-low)
 var angles:Array[float]=[]
 for side in ["L","R"]:
  var idx:=foot_sk.find_bone("toe."+side);angles.append(foot_sk.get_bone_pose_rotation(idx).angle_to(Quaternion.IDENTITY) if idx>=0 else 0.)
 var bending:Array[float]=[];var pelvis_y:=foot_sk.to_global(foot_sk.get_bone_global_pose(foot_sk.find_bone("body")).origin).y-e.global_position.y
 for side in ["L","R"]:
  var h:=foot_sk.find_bone("hip."+side);var k:=foot_sk.find_bone("hock."+side);var a:=foot_sk.find_bone("foot."+side)
  if k>=0:
   var H:=foot_sk.get_bone_global_pose(h).origin;var K:=foot_sk.get_bone_global_pose(k).origin;var A:=foot_sk.get_bone_global_pose(a).origin
   bending.append(rad_to_deg((H-K).angle_to(A-K)))
 return {"lows":lows,"spans":spans,"toes":toes,"toe_angles":angles,"knees":bending,"pelvis":pelvis_y}

class Controller:
 extends Node3D
 var player:Node3D
 var markers:Array[float]=[]
 var strike_distances:Array[float]=[]
 var strikes:=0
 var blocked:=false
 var min_x:=-6.
 var max_x:=6.
 func _playing()->bool:return true
 func closest_target(_id:String,_at:Vector3)->Node3D:return player
 func safe_movement(actor:Node3D,aim:Vector3)->bool:
  if blocked:return false
  var at:Vector3=actor.global_position+aim.normalized()*.70
  if at.x<min_x or at.x>max_x or absf(at.z)>6.:return false
  var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at-Vector3.UP*2.,1,[actor.get_rid()])
  var ground:=get_world_3d().direct_space_state.intersect_ray(q)
  return not ground.is_empty() and ground.normal.y>.84
 func accept_enemy_strike(actor:Node3D,target:Node3D,_d:Vector3,_force:float)->bool:
  markers.append(actor.clock-actor.eye_attack_at)
  strike_distances.append(actor.global_position.distance_to(target.global_position))
  strikes+=1
  return actor.global_position.distance_to(target.global_position)<=actor.reach+.15
 func accept_player_ram(_actor,_source,_direction,_force,_epoch):return false

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String)->void:
 if ok:checks+=1
 else:fail+=1
 print(("PASS " if ok else "FAIL ")+label)

func frame()->void:
 await physics_frame
 if movie and frame_no<240 and (OS.has_environment("POM_LEG_SLOW") or frame_no%2==0):
  if is_instance_valid(movie_actor) and is_instance_valid(movie_player):
   var at:=movie_actor.global_position.lerp(movie_player.global_position,.46)+Vector3.UP*.62
   var distance:=movie_actor.global_position.distance_to(movie_player.global_position)
   camera.size=maxf(2.65,distance*.75+1.05)
   if OS.has_environment("POM_LEG_CLOSE"):
    at=movie_actor.global_position+Vector3.UP*.58;camera.size=1.85
    camera.look_at_from_position(at+Vector3(3.6,1.05,2.35),at)
   else:camera.look_at_from_position(at+Vector3(4.5,1.8,1.0),at)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("POM_DYNAMIC_SHOTS")+"/frame_%04d.png"%(frame_no if OS.has_environment("POM_LEG_SLOW") else frame_no/2))
 frame_no+=1

func make_target(parent:Node3D)->Node3D:
 var p:Node3D=load("res://scripts/pet.gd").new()
 p.setup("stiffles","p1_")
 p.position=Vector3(0.,.025,4.6)
 p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
 parent.add_child(p)
 return p

func make_floor(parent:Node3D)->void:
 var ground:=StaticBody3D.new();ground.name="Ground";parent.add_child(ground)
 var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(18.,1.,18.);shape.shape=box;shape.position.y=-.5;ground.add_child(shape)
 var snow:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(60.,60.);snow.mesh=plane
 var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#8a9eaf");mat.roughness=.95;snow.material_override=mat;parent.add_child(snow)

func create_enemy(c:Controller)->Node3D:
 var e:Node3D=ENEMY.new().build(c,"snow_east_approach",Vector3.ZERO,false,1)
 c.add_child(e);e.ready_at=INF;return e

func ready_scratch(e:Node3D,player:Node3D)->void:
 # The new medium roll is tested separately. Approach normally to the
 # original scratch range while leaving only the readiness timer closed.
 for i in 200:
  await frame()
  if e.emerge_left<=0. and e.is_on_floor() and e.global_position.distance_to(player.global_position)<=2.05:
   e.ready_at=e.clock
   return

func run()->void:
 ENEMY=load("res://scripts/snow_enemy.gd")
 movie=not OS.get_environment("POM_DYNAMIC_SHOTS").is_empty()
 for key in ["left","right","up","down","sprint","jump","action","signature","interact"]:
  if not InputMap.has_action("p1_"+key):InputMap.add_action("p1_"+key)
 main=Node3D.new();root.add_child(main);world=Node3D.new();main.add_child(world);make_floor(world)
 var c:=Controller.new();world.add_child(c)
 var player:=make_target(world);c.player=player
 if movie:
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#597188");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#d6e8ff");env.environment.ambient_light_energy=.32;world.add_child(env)
  var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-50,-35,0);light.light_energy=.7;light.shadow_enabled=true;world.add_child(light)
  camera=Camera3D.new();world.add_child(camera);camera.position=Vector3(4.7,2.45,6.85);camera.look_at(Vector3(0,.62,2.5));camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=5.0;camera.current=true
 var e:=create_enemy(c)
 movie_actor=e;movie_player=player;map_feet(e)
 secondary_audit=OS.has_environment("POM_SECONDARY_AUDIT")
 if secondary_audit:e.eye_secondary.modification_processed.connect(audit_secondary_pose)
 var samples:Array=[]
 var rise:=0.;var travel:=0.;var min_scale:=1.;var max_scale:=1.;var launch:=Vector3.ZERO
 var actual_strike:=false;var attack_seen:=false;var follow:=false;var landed:=false
 await ready_scratch(e,player)
 for i in 235:
  await frame()
  if e.eye_attack_at>=0.:
   if OS.has_environment("POM_CLEARANCE_AUDIT") and not clearance_times.is_empty() and e.clock-e.eye_attack_at>=clearance_times[0]:
    clearance_sample(e,player,e.clock-e.eye_attack_at);clearance_times.pop_front()
   var f:=feet(e);f["t"]=e.clock-e.eye_attack_at;f["root_y"]=e.global_position.y;f["floor"]=e.is_on_floor();f["anim_t"]=e.anim.current_animation_position;f["secondary"]=e.eye_secondary.angles.duplicate() if is_instance_valid(e.eye_secondary) else [];samples.append(f)
   if not attack_seen:launch=e.global_position;attack_seen=true;print("launch d=",e.global_position.distance_to(player.global_position))
   rise=maxf(rise,e.global_position.y-launch.y)
   travel=maxf(travel,e.global_position.slide(Vector3.UP).distance_to(launch.slide(Vector3.UP)))
   min_scale=minf(min_scale,e.mesh_root.scale.y/e.scale_visual)
   max_scale=maxf(max_scale,e.mesh_root.scale.y/e.scale_visual)
   if e.windup_until<=0. and e.clock-e.eye_attack_at>.55 and e.clock-e.eye_attack_at<.85 and e.anim.current_animation=="attack":follow=true
   if e.clock-e.eye_attack_at>.42 and e.is_on_floor():landed=true
  if c.strikes>0:actual_strike=true
  if actual_strike and e.clock>e.eye_finish_at+.1:break
 check(attack_seen and e.eye_leap_fired,"genuine attack triggered the native real capsule hop")
 check(rise>.17 and rise<.40,"real collision body visible ballistic hop")
 check(travel>.30 and travel<1.3,"bounded directional lunge, no teleport")
 check(absf(min_scale-1.)<.005 and absf(max_scale-1.)<.005,"no root scaling during actual multi-link leg powered spring")
 check(actual_strike and c.strikes==1 and absf(c.markers[0]-.48)<.035,"exact one damage marker at .48 seconds")
 check(not c.strike_distances.is_empty() and c.strike_distances[0]>=.98 and c.strike_distances[0]<=1.30,"braked physical pounce leaves body clearance and original claw reach")
 check(follow,"second claw and follow-through finish after damage marker")
 check(landed,"actual body lands after physical hop")
 print("LEG_SAMPLES ",JSON.stringify(samples))
 var prep:=0;var air:=0;var after:=0;var min_span:=1.;var max_span:=0.;var ground_near:=0;var max_sole_floor_gap:=0.;var toe_peak:=0.;var spring_peak:=0.;var tip_peak:=0.;var tail_first_peak_t:=0.;var tail_tip_peak_t:=0.;var ear_peak:=0.;var whip_peak:=0.;var retained_lag_frames:=0;var late_tip:=1.;var knee_min:=180.;var knee_max:=0.;var load_pelvis:=1.;var push_pelvis:=0.;var neutral_pelvis:=float(samples[0].pelvis);var catch_pelvis:=1.;var knee_min_l:=180.;var knee_min_r:=180.;var knee_max_l:=0.;var knee_max_r:=0.
 for row in samples:
  var t:float=row.t;
  if row.knees.size()==2:
   knee_min=minf(knee_min,row.knees.min());knee_max=maxf(knee_max,row.knees.max());knee_min_l=minf(knee_min_l,row.knees[0]);knee_min_r=minf(knee_min_r,row.knees[1]);knee_max_l=maxf(knee_max_l,row.knees[0]);knee_max_r=maxf(knee_max_r,row.knees[1])
   if t<.145:load_pelvis=minf(load_pelvis,row.pelvis)
   if t>=.145 and t<.28:push_pelvis=maxf(push_pelvis,row.pelvis)
   if t>.46 and t<.59 and row.floor:catch_pelvis=minf(catch_pelvis,row.pelvis)
  if row.secondary.size()==8:
   if row.secondary[0].length()>spring_peak:spring_peak=row.secondary[0].length();tail_first_peak_t=t
   if row.secondary[3].length()>tip_peak:tip_peak=row.secondary[3].length();tail_tip_peak_t=t
   if t>.24 and t<.70 and row.secondary[3].length()>row.secondary[0].length()+.065:retained_lag_frames+=1
   if t>.70:late_tip=minf(late_tip,row.secondary[3].length())
   ear_peak=maxf(ear_peak,maxf(row.secondary[4].length(),row.secondary[5].length()));whip_peak=maxf(whip_peak,maxf(row.secondary[6].length(),row.secondary[7].length()))
  toe_peak=maxf(toe_peak,row.toe_angles.max());var low:float=row.lows.min();var span:float=(row.spans[0]+row.spans[1])*.5
  if t<.145:
   prep+=1;min_span=minf(min_span,span)
   if absf(low)<.045:ground_near+=1
  if t>=.145 and t<.28:max_span=maxf(max_span,span)
  if not row.floor and row.root_y>.12 and low>.09:air+=1
  if t>.45 and t<.76 and row.floor:
   after+=1;max_sole_floor_gap=maxf(max_sole_floor_gap,absf(low))
 if OS.has_environment("POM_CLEARANCE_AUDIT"):
  var overlap_total:=0;var gap_min:=100.;var good_samples:=0
  for row in clearance_rows:
   overlap_total+=int(row.face_overlap_bins);gap_min=minf(gap_min,row.face_gap)
   if row.matching>3:good_samples+=1
  check(clearance_rows.size()==6 and good_samples>=4 and overlap_total==0 and gap_min>-.012,"actual source face versus target muzzle nonpenetrating separation across airborne/strike/catch "+str([good_samples,overlap_total,gap_min]))
 if secondary_audit:
  var severe_total:=0
  for row in secondary_audit_rows:severe_total+=int(row.severe)
  check(secondary_audit_rows.size()>=6 and severe_total==0,"actual native weighted source pose edges under real secondary physics")
  secondary_audit=false
 check(spring_peak>.07 and tip_peak>.06 and retained_lag_frames>=6 and late_tip<tip_peak*.60 and ear_peak>.025 and whip_peak>.015,"actual weighted tail/ear/whisker inertia and delayed tip follow-through "+str([spring_peak,tip_peak,retained_lag_frames,late_tip,ear_peak,whip_peak]))
 check(knee_max_l-knee_min_l>35. and knee_max_r-knee_min_r>40.,"actual independent two-link hock fold/extension ranges "+str([knee_min_l,knee_max_l,knee_min_r,knee_max_r]))
 check(neutral_pelvis-load_pelvis>.032,"actual grounded weighted pelvis dips below neutral before launch "+str([neutral_pelvis,load_pelvis]))
 check(neutral_pelvis-catch_pelvis>.025,"actual weighted pelvis settles into bent landing "+str([neutral_pelvis,catch_pelvis]))
 check(push_pelvis-load_pelvis>.055,"actual weighted center of mass load and push-off "+str([load_pelvis,push_pelvis]))
 check(toe_peak>.24,"actual independent toe hinge rotation during physical spring "+str(toe_peak))
 check(prep>=3 and ground_near>=2,"actual weighted soles planted during anticipation")
 check(max_span-min_span>.025,"actual hip-to-sole vertical extension at push-off "+str([min_span,max_span]))
 check(air>=5,"actual weighted soles visibly airborne only during ballistic flight")
 check(after>=8 and max_sole_floor_gap<.065,"actual weighted sole touchdown/follow-through near snow surface "+str(max_sole_floor_gap))
 print("DYNAMIC_NATIVE rise=",rise," travel=",travel," squash=",min_scale," extension=",max_scale," markers=",c.markers," strike_distance=",c.strike_distances)
 if movie:
  quit(1 if fail else 0);return
 # Dodge away during the same real .48s windup, no retargeting/extra damage.
 e.queue_free();await physics_frame; c.strikes=0;c.markers.clear();c.strike_distances.clear();player.global_position=Vector3(0,0.025,4.6);player.velocity=Vector3.ZERO
 e=create_enemy(c);await ready_scratch(e,player);var dodged:=false
 for i in 220:
  await physics_frame
  if e.eye_attack_at>=0. and not dodged and e.clock-e.eye_attack_at>.11:
   player.global_position=Vector3(4.,.025,3.);player.velocity=Vector3.ZERO;dodged=true
  if dodged and e.clock-e.eye_attack_at>.75:break
 check(dodged and c.strikes==0,"moving out of range during visible anticipation dodges safely")
 # A ram in flight must cancel the marker and fall to ground, not freeze.
 e.queue_free();await physics_frame;player.global_position=Vector3(0,.025,4.6);player.velocity=Vector3.ZERO
 e=create_enemy(c);await ready_scratch(e,player);var defeated_air:=false
 for i in 220:
  await physics_frame
  if e.eye_airborne and e.global_position.y>.12:
   defeated_air=true;e.defeat(Vector3.FORWARD);break
 var lifted:float=e.global_position.y
 for i in 70:await physics_frame
 check(defeated_air and lifted>.12 and e.global_position.y<.055 and e.is_on_floor(),"defeat midair cancels strike and settles actual body")
 check(c.strikes==0,"interrupted airborne defeat creates no late damage")
 print("POM_EYE_DYNAMIC_QA PASS=",checks," FAIL=",fail)
 quit(1 if fail else 0)

