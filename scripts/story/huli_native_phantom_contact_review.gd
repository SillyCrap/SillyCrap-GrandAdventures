extends StaticBody3D
## Detached original Huli Jing five-source-plume outgoing review only.
## No campaign, exact Monk site, receipt or general-purpose actor.
const SOURCE="res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/rig/phantom_blizzard_fox_rig.gltf"
const LIBRARY="res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/motion_review/huli_jing_phantom_combat_motion_review.tres"
const MANIFEST="res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/motion_review/huli_jing_phantom_motion_manifest.json"
const READY="Phantom Blizzard Fox — Idle Plume Drift"
const HEALTH_SOURCE=&"huli_native_phantom_contact_review"
const SURFACE_RADIUS=.065
const MAX_SWEEP_STEP=.025
const PAWS=["fore.L","fore.R","hind.L","hind.R"]
var scope:Node
var floor_body:StaticBody3D
var owner_pet:Pet
var owner_slot:int
var lease:RefCounted
var verify_lease:Callable
var model:Node3D
var anim:AnimationPlayer
var sk:Skeleton3D
var skin:Skin
var verts:PackedVector3Array
var weights:PackedFloat32Array
var joints:PackedInt32Array
var stride:int
var roles:Dictionary={}
var patches:Dictionary={}
var soles:Dictionary={}
var original_paw_levels:Dictionary={}
var source_envelope:PackedInt32Array
var last_hover_gap=INF
const STATIONARY_HOVER_LIFT=.18
const MIN_NATIVE_HOVER_GAP=.07
var _previous:Dictionary={}
var _cues:Array[MeshInstance3D]=[]
var _torso:CollisionShape3D
var active=false
var motion=""
var age=0.
var generation=0
var marker_cursor=0
var contact_open=false
var used_contact=false
var player_health=3
var actual_strikes=0
var native_query_hits=0
var actual_ignored_nonowner_hits=0
var actual_los_rejections=0
var actual_markers:Array[String]=[]
var last_contact=Vector3.INF
var last_patch=""
var last_attacked_role=""
var last_owner_airborne=false
var last_owner_floor_gap=0.
var last_anatomy:Array=[]
var last_obstruction:Dictionary={}
var last_foot_gaps:Dictionary={}
var audio_events=0
var setup_failure=""
func setup_review(owner_scope:Node,ground:StaticBody3D,p:Pet,slot:int,token:RefCounted,valid:Callable)->bool:
 if not OS.is_debug_build() or not is_inside_tree() or get_tree().root.get_node_or_null("Main")!=null or not is_instance_valid(owner_scope) or owner_scope.get_script()==null or get_parent()!=owner_scope or get_tree().root.get_node_or_null("HuliNativePhantomScope")!=owner_scope or not is_instance_valid(ground) or ground!=owner_scope.get_node_or_null("DisposableNativeFoxFloor") or not is_instance_valid(p) or token==null or slot<1 or slot>5 or not valid.is_valid():return false
 scope=owner_scope;floor_body=ground;owner_pet=p;owner_slot=slot;lease=token;verify_lease=valid
 if not _authority(p,token):setup_failure="authority";return false
 var pack=load(SOURCE) as PackedScene
 if pack==null:setup_failure="source";return false
 model=pack.instantiate() as Node3D;add_child(model)
 sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;anim=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var mi=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 if sk==null or anim==null or mi==null or sk.get_bone_count()!=45 or anim.get_animation_list().size()!=2 or not anim.has_animation(READY):setup_failure="native rig/clips";return false
 var lib=load(LIBRARY) as AnimationLibrary
 if lib==null or lib.get_animation_list().size()!=5:setup_failure="authored library";return false
 anim.add_animation_library("HuliReview",lib)
 var manifest=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
 if not manifest is Dictionary or manifest.model_id!="phantom_blizzard_fox" or manifest.owner_name!="Huli Jing" or manifest.source_native!=SOURCE or manifest.library!=LIBRARY or manifest.location_selected or manifest.grounded_gait or manifest.production_combat_ready or not _valid_roles(manifest.roles):setup_failure="exact manifest/roles";return false
 roles=manifest.roles;skin=mi.skin
 var data=mi.mesh.surface_get_arrays(0);verts=data[Mesh.ARRAY_VERTEX];weights=data[Mesh.ARRAY_WEIGHTS];joints=data[Mesh.ARRAY_BONES];stride=weights.size()/verts.size()
 if stride!=8 or data[Mesh.ARRAY_INDEX].size()/3!=179998:setup_failure="source mesh counts";return false
 _pose(READY,0.)
 for name in PAWS:
  var ids=_cohort([name+"_paw",name+"_claws"],.45)
  print("HULI ORIGINAL PAW COHORT ",name," ",ids.size())
  if ids.size()<150:setup_failure="paw cohort "+name;return false
  var points=_weighted_points(ids);var low=INF
  for point in points:low=minf(low,point.y)
  var candidates=PackedInt32Array()
  for i in ids.size():
   if points[i].y<low+.025:candidates.append(ids[i])
  soles[name]=_bin(candidates,.018,true)
  original_paw_levels[name]=low
  print("HULI ORIGINAL PAW SOLE ",name," min ",low," count ",soles[name].size())
  if soles[name].size()<6:setup_failure="paw sole "+name;return false
 # The source mesh has five sculpted plumes, not the concept's nine.
 # Only the genuinely authored right distal plume is dangerous; all other
 # plume geometry is rendered and counterbalances but cannot invent a hit.
 patches["bite_jaw"]=_bin(_cohort(["jaw"],.45),.040,false)
 patches["right_plume"]=_bin(_cohort(["tail_right_high_02","tail_right_high_03","tail_right_high_04"],.45),.045,false)
 patches["other_plume"]=_bin(_cohort(["tail_outer_high_02","tail_outer_high_03","tail_outer_high_04"],.45),.045,false)
 print("HULI ORIGINAL SOURCE CONTACTS ",patches.bite_jaw.size()," ",patches.right_plume.size()," ",patches.other_plume.size())
 if patches.bite_jaw.size()<10 or patches.right_plume.size()<20 or patches.other_plume.size()<20:setup_failure="source contact cohorts";return false
 # The original source pose is deliberately asymmetrical: it is not a
 # four-paw planar gait and must not be warped into one for this review.
 var levels: Array=original_paw_levels.values()
 if levels.size()!=4 or levels.max()-levels.min()<.20:setup_failure="original native nonplanar stance not corroborated "+str(original_paw_levels);return false
 var all_ids=PackedInt32Array();all_ids.resize(verts.size())
 for i in verts.size():all_ids[i]=i
 source_envelope=_bin(all_ids,.075,true)
 if source_envelope.size()<300:setup_failure="actual weighted source envelope";return false
 var min_y=INF
 for point in _weighted_points(all_ids):min_y=minf(min_y,point.y)
 var f=_native_floor(global_position)
 if f.is_empty():setup_failure="original native floor";return false
 model.position.y+=f.position.y-min_y+STATIONARY_HOVER_LIFT
 if not _native_hover_clear():setup_failure="native hover silhouette "+str(last_hover_gap);return false
 print("HULI NATIVE ORIGINAL NONPLANAR PAWS ",original_paw_levels," weighted complete source base min ",min_y," envelope ",source_envelope.size()," minimum actual stationary gap ",last_hover_gap)
 var center=_center(_weighted_points(_bin(_cohort(["pelvis","chest"],.55),.10,false)))
 var body=BoxShape3D.new();body.size=Vector3(.48,.52,.50)
 _torso=CollisionShape3D.new();_torso.name="OriginalFoxCentralBodyReview";_torso.shape=body;add_child(_torso);_torso.global_position=center
 collision_layer=1;collision_mask=0
 for i in 2:
  var sphere=SphereMesh.new();sphere.radius=.065;sphere.height=.13
  var cue=MeshInstance3D.new();cue.name="OriginalWeightedFoxCue%d"%i;cue.mesh=sphere
  var mat=StandardMaterial3D.new();mat.albedo_color=Color("#80f6b9") if i==0 else Color("#bd65f2");mat.emission_enabled=true;mat.emission=mat.albedo_color;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  cue.material_override=mat;cue.visible=false;add_child(cue);_cues.append(cue)
 preload("res://scripts/visual/beast_follow_through.gd").attach(sk,anim,"phantom_blizzard_fox",roles)
 active=true;return true
func _valid_roles(rows:Variant)->bool:
 if not rows is Dictionary or rows.size()!=5:return false
 for role in ["bite","sweep"]:
  var row:Dictionary=rows.get(role,{})
  if not row.has("clip") or not row.has("duration") or not row.has("markers") or not anim.has_animation(row.clip):return false
  var clip=anim.get_animation(row.clip)
  if absf(clip.length-float(row.duration))>.0001 or row.markers.size()!=6:return false
  var expected=["telegraph","commit","contact_on","contact_peak","contact_off","recover"];var prior=-1.
  for i in expected.size():
   var m=row.markers[i];var t=float(m[1])
   if m[0]!=expected[i] or not is_finite(t) or t<=prior or t>clip.length+.0001:return false
   prior=t
 return true
func _authority(p:Node,token:RefCounted)->bool:
 if not OS.is_debug_build() or not is_inside_tree() or get_tree().root.get_node_or_null("Main")!=null or not is_instance_valid(scope) or get_parent()!=scope or scope!=get_tree().root.get_node_or_null("HuliNativePhantomScope") or not is_instance_valid(p) or not p is Pet or p!=owner_pet or token==null or token!=lease or not verify_lease.is_valid() or not verify_lease.call(p,token) or not scope.has_method("player"):return false
 var seat=scope.player(owner_slot)
 return seat!=null and seat.pet==p and not seat.remote and not seat.leaving and p.controlled and not p.puppet and not p.fainted and not p.death_active and not p.roster_dormant
func _pose(name:String,t:float)->void:
 anim.stop();sk.reset_bone_poses();anim.play(name);anim.seek(t,true);anim.pause();sk.force_update_all_bone_transforms()
func _cohort(names:Array,threshold:float)->PackedInt32Array:
 var wanted={}
 for i in skin.get_bind_count():
  var bone=skin.get_bind_bone(i)
  if bone<0:bone=sk.find_bone(skin.get_bind_name(i))
  if sk.get_bone_name(bone) in names:wanted[i]=true
 var out=PackedInt32Array()
 for i in verts.size():
  var amount=0.
  for k in stride:
   if wanted.has(joints[i*stride+k]):amount+=weights[i*stride+k]
  if amount>=threshold:out.append(i)
 return out
func _bin(ids:PackedInt32Array,cell:float,low:bool)->PackedInt32Array:
 var bins={}
 for id in ids:
  var p=verts[id];var key=Vector3i(floor(p.x/cell),floor(p.y/cell),floor(p.z/cell))
  if not bins.has(key) or (low and p.y<verts[bins[key]].y):bins[key]=id
 var out=PackedInt32Array()
 for id in bins.values():out.append(id)
 return out
func _weighted_points(ids:PackedInt32Array)->PackedVector3Array:
 var spans:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var bone=skin.get_bind_bone(i)
  if bone<0:bone=sk.find_bone(skin.get_bind_name(i))
  spans.append(sk.get_bone_global_pose(bone)*skin.get_bind_pose(i))
 var out=PackedVector3Array()
 for id in ids:
  var p=Vector3.ZERO
  for k in stride:
   var w=weights[id*stride+k]
   if w>.0000001:p+=(spans[joints[id*stride+k]]*verts[id])*w
  out.append(sk.to_global(p))
 return out
func native_surface(name:String)->PackedVector3Array:
 return _weighted_points(patches[name]) if patches.has(name) else PackedVector3Array()
func _role_patches(role:String)->Array:
 return ["bite_jaw"] if role=="bite" else ["right_plume"] if role=="sweep" else []
func _role_surface(role:String)->Dictionary:
 var out={}
 for key in _role_patches(role):out[key]=native_surface(key)
 return out
func _floor_exclusions()->Array[RID]:
 var out:Array[RID]=[get_rid()]
 for seat in scope.players:
  if is_instance_valid(seat.pet) and seat.pet is Pet:out.append(seat.pet.get_rid())
 return out
func _native_floor(at:Vector3,exclusions:Array[RID]=[])->Dictionary:
 var ignored=_floor_exclusions() if exclusions.is_empty() else exclusions
 var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,global_position.y+2.5,at.z),Vector3(at.x,global_position.y-1.5,at.z),1,ignored))
 return hit if not hit.is_empty() and hit.collider==floor_body and hit.normal.y>=.9 else {}
func _native_hover_clear()->bool:
 last_hover_gap=INF;last_foot_gaps.clear();var excluded=_floor_exclusions()
 for name in soles:
  var low=INF
  for point in _weighted_points(soles[name]):
   var hit=_native_floor(point,excluded)
   if hit.is_empty():return false
   low=minf(low,point.y-hit.position.y)
  last_foot_gaps[name]=low
  if low<MIN_NATIVE_HOVER_GAP:return false
 # Wide representative original weighted surface checks, not just paws.
 # The native disposable floor is exact and the stationary pose never
 # travels. No flight, gait, or ordinary world placement is asserted.
 for point in _weighted_points(source_envelope):
  var hit=_native_floor(point,excluded)
  if hit.is_empty():last_hover_gap=-INF;return false
  last_hover_gap=minf(last_hover_gap,point.y-hit.position.y)
 return is_finite(last_hover_gap) and last_hover_gap>=MIN_NATIVE_HOVER_GAP

func _line_block(a:Vector3,b:Vector3)->Dictionary:
 if a.distance_squared_to(b)<.00000001:return {}
 var q=PhysicsRayQueryParameters3D.create(a,b,1|8,[get_rid(),floor_body.get_rid(),owner_pet.get_rid()]);q.hit_from_inside=true
 return get_world_3d().direct_space_state.intersect_ray(q)
func _anatomy_clear(name:String,surface:Vector3,owner_center:Vector3)->bool:
 var chain:Array[Vector3]=[]
 var names=["chest","neck","head","jaw"] if name=="bite_jaw" else ["chest","spine","pelvis","tail_right_high_01","tail_right_high_02","tail_right_high_03","tail_right_high_04"]
 for n in names:
  var bone=sk.find_bone(n)
  if bone<0:return false
  chain.append(sk.to_global(sk.get_bone_global_pose(bone).origin))
 chain.append(surface);chain.append(owner_center);last_anatomy=Array(chain)
 for i in chain.size()-1:
  var hit=_line_block(chain[i],chain[i+1])
  if hit.is_empty():continue
  last_obstruction={"segment":i,"from":chain[i],"to":chain[i+1],"hit":hit.position,"collider":str(hit.collider.get_path())};return false
 return true
func begin_attack_review(role:String,p:Pet,token:RefCounted)->bool:
 if role not in ["sweep","bite"] or not active or motion!="" or not _authority(p,token) or p.menu_input_blocked or not _native_hover_clear() or (p.global_position-global_position).slide(Vector3.UP).length()>4.:return false
 generation+=1;motion=role;age=0.;marker_cursor=0;contact_open=false;used_contact=false;actual_markers.clear();_pose(roles[role].clip,0.);_previous=_role_surface(role)
 return true
func _center(points:PackedVector3Array)->Vector3:
 var at=Vector3.ZERO
 for p in points:at+=p
 return at/maxi(points.size(),1)
func _sound(name:String,at:Vector3)->void:
 var s=get_node_or_null("/root/Sfx")
 if is_instance_valid(s) and not s.streams.get(name,[]).is_empty():
  var before=s.next;s.play_near(name,at,12.,-14.,.9)
  if s.next!=before:audio_events+=1
func _physics_process(dt:float)->void:
 if not active:return
 if not _authority(owner_pet,lease):abort_review();return
 if motion=="":return
 var role=motion;var row=roles[role]
 age=minf(age+dt,float(row.duration));_pose(row.clip,age);var now=_role_surface(role)
 if not _native_hover_clear():abort_review();return
 while marker_cursor<row.markers.size() and age+.00001>=float(row.markers[marker_cursor][1]):
  var name:String=row.markers[marker_cursor][0];marker_cursor+=1;actual_markers.append(name)
  match name:
   "telegraph":_sound("whoosh",_center(now[now.keys()[0]]))
   "contact_on":contact_open=_native_hover_clear();_previous=now
   "contact_off":contact_open=false
   "recover":motion="";contact_open=false
 var keys=now.keys()
 for i in _cues.size():
  if i<keys.size():_cues[i].global_position=_center(now[keys[i]])
  _cues[i].visible=i<keys.size() and motion!="" and age>=float(row.markers[0][1]) and age<float(row.markers[4][1])
 if contact_open and not used_contact and not owner_pet.menu_input_blocked and _native_hover_clear():_sweep(role,now)
 _previous=now
func _sweep(role:String,now:Dictionary)->void:
 var shape=SphereShape3D.new();shape.radius=SURFACE_RADIUS
 var q=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=owner_pet.collision_layer;q.exclude=[get_rid(),floor_body.get_rid()]
 var space=get_world_3d().direct_space_state
 for name in _role_patches(role):
  var a:PackedVector3Array=now[name];var b:PackedVector3Array=_previous.get(name,a)
  if a.size()!=b.size():continue
  for id in a.size():
   var n=maxi(1,ceili(a[id].distance_to(b[id])/MAX_SWEEP_STEP))
   for k in n+1:
    var at=b[id].lerp(a[id],float(k)/n);q.transform=Transform3D(Basis.IDENTITY,at)
    for hit in space.intersect_shape(q,32):
     if hit.collider!=owner_pet:
      if hit.collider is Pet:actual_ignored_nonowner_hits+=1
      continue
     native_query_hits+=1
     if not _anatomy_clear(name,at,owner_pet.col.global_position):actual_los_rejections+=1;continue
     if not contact_open or used_contact or not _authority(owner_pet,lease):return
     var direction=(owner_pet.global_position-at).slide(Vector3.UP).normalized()
     if direction.length_squared()<.001:direction=Vector3.BACK
     var floor=_native_floor(owner_pet.global_position)
     last_owner_airborne=not owner_pet.is_on_floor();last_owner_floor_gap=owner_pet.global_position.y-floor.position.y if not floor.is_empty() else -INF
     var remaining=player_health-1
     if remaining<=0:
      if not owner_pet.die(direction*1.8,true,"huli_native_phantom_contact_review"):return
     else:owner_pet.set_injury_health(remaining,HEALTH_SOURCE);owner_pet.gusted(direction,1.8)
     player_health=remaining;used_contact=true;actual_strikes+=1;last_contact=at;last_patch=name;last_attacked_role=role;_sound("thud",at)
     if remaining<=0:abort_review()
     return
func abort_review()->void:
 active=false;motion="";contact_open=false;used_contact=false;_previous.clear();collision_layer=0;collision_mask=0
 if is_instance_valid(owner_pet):owner_pet.clear_injury_health(HEALTH_SOURCE)
 for cue in _cues:
  if is_instance_valid(cue):cue.visible=false
