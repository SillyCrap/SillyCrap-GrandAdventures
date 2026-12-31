extends StaticBody3D
## Actual native original Fengxi grounded tusk contact in its detached
## authentic tabletop city. Detached scope or explicitly gated actual
## native Main review, or verified resident-local personal campaign lease. No character unlock or economic reward.
const SOURCE="res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/rig/tusker_boar_demon_fengxi_rig.gltf"
const LIBRARY="res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/motion_review/fengxi_grounded_motion_review.tres"
const MANIFEST="res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/motion_review/fengxi_review_motion_manifest.json"
const ROOM="res://scripts/story/fengxi_tabletop_mirror_review.gd"
const READY="Tusker Boar Demon Fengxi — Idle Snort"
const DEVICE="res://assets/models/dimension_capture/device/equipped/jade_chrono_talisman_equipped.gltf"
const DEVICE_REACH=2.30
const HEALTH_SOURCE=&"fengxi_native_tusk_contact_review"
const SURFACE_BIN=.05
const SURFACE_RADIUS=.045
const MAX_SWEEP_STEP=.025
const MAX_HOOF_GAP=.035
const LIVE_REVIEW="res://scripts/story/fengxi_native_live_battle_review.gd"
var live_runtime:Node
var campaign_authorized=false
var _awarded=false
var _sealed_receipt:RefCounted
var _sealed_generation=-1
var _sealed_wallet:Node
var source_native_size:Vector3
var owner_pet:Pet
var owner_slot:int=0
var scope:Node
var room:Node3D
var ground:StaticBody3D
var lease:RefCounted
var verify_lease:Callable
var model:Node3D
var anim:AnimationPlayer
var sk:Skeleton3D
var skin:Skin
var v:PackedVector3Array
var w:PackedFloat32Array
var j:PackedInt32Array
var stride=0
var roles:Dictionary={}
var hoof_patches:Dictionary={}
var tusk_patches:Dictionary={}
var _previous_surface:Dictionary={}
var _cue:Array[MeshInstance3D]=[]
var active=false
var motion=""
var age=0.
var generation=0
var marker_cursor=0
var contact_open=false
var used_contact=false
var player_health=3
var actual_strikes=0
var actual_native_query_hits=0
var actual_los_rejections=0
var actual_ignored_nonowner_hits=0
var actual_markers:Array[String]=[]
var last_contact=Vector3.INF
var last_tusk=""
var last_anatomy:Array=[]
var last_obstruction:Dictionary={}
var last_support_gap=INF
var source_audio_events=0
var _torso:CollisionShape3D
var remaining_contacts:int=0
var actual_player_contacts:int=0
var last_player_epoch:int=-1
var last_player_kind=""
var rejected_foreign_rams:int=0
var yielded=false
var complete_review=false
var device_visual:Node3D
var device_wallet:Node
var _seal_seen=false
var _response_markers:Array[String]=[]

func setup_review(owner_scope:Node,site:Node3D,p:Pet,slot:int,token:RefCounted,verify:Callable,goal:int=2)->bool:
	if not OS.is_debug_build() or not is_inside_tree() or not is_instance_valid(owner_scope) or owner_scope.get_script()==null or owner_scope.get_script().resource_path=="res://scripts/main.gd" or not is_instance_valid(site) or site.get_script()==null or site.get_script().resource_path!=ROOM or not is_instance_valid(site.native_ground) or not is_instance_valid(p) or slot<1 or slot>5 or not is_instance_valid(token) or not verify.is_valid() or goal<1 or goal>10:return false
	return _setup_body(owner_scope,site,p,slot,token,verify,goal)

# Separate explicit review authorization. Detached setup above rejects
# actual Main; a campaign must use the independently authorized setup.
func setup_live_review(runtime:Node,site:Node3D,p:Pet,slot:int,token:RefCounted)->bool:
	if not OS.is_debug_build() or not is_inside_tree() or not is_instance_valid(runtime) or runtime.get_script()==null or runtime.get_script().resource_path!=LIVE_REVIEW or not is_instance_valid(runtime.main) or not is_instance_valid(site) or site.get_script()==null or site.get_script().resource_path!=ROOM or not is_instance_valid(site.native_ground) or not is_instance_valid(p) or slot<1 or slot>5 or token==null:return false
	live_runtime=runtime
	if not runtime.visit.review or runtime.visit._campaign_visit():return false
	return _setup_body(runtime.main,site,p,slot,token,runtime.verify_native_owner,6)

func setup_campaign(runtime:Node,site:Node3D,p:Pet,slot:int,token:RefCounted)->bool:
	if not is_inside_tree() or not is_instance_valid(runtime) or runtime.get_script()==null or runtime.get_script().resource_path!=LIVE_REVIEW or not is_instance_valid(runtime.main) or not is_instance_valid(site) or site.get_script()==null or site.get_script().resource_path!=ROOM or not site.CAMPAIGN_MOUNT_READY or not is_instance_valid(site.native_ground) or not is_instance_valid(p) or slot<1 or slot>5 or token==null:return false
	if not runtime.visit.campaign_available() or not runtime.visit._campaign_visit() or not runtime.authorizes_native_actor(self,p,slot,token):return false
	campaign_authorized=true;live_runtime=runtime
	return _setup_body(runtime.main,site,p,slot,token,runtime.verify_native_owner,6)

func _setup_body(owner_scope:Node,site:Node3D,p:Pet,slot:int,token:RefCounted,verify:Callable,goal:int)->bool:
	remaining_contacts=goal
	scope=owner_scope;room=site;ground=site.native_ground;owner_pet=p;owner_slot=slot;lease=token;verify_lease=verify
	if not _authority(p,token) or get_parent()!=room:return false
	var pack=load(SOURCE) as PackedScene
	if pack==null:return false
	model=pack.instantiate() as Node3D;add_child(model)
	anim=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	sk=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var mi=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	if anim==null or sk==null or mi==null or sk.get_bone_count()!=39 or not anim.has_animation(READY) or anim.get_animation_list().size()!=2:return false
	var lib=load(LIBRARY) as AnimationLibrary
	if lib==null or lib.get_animation_list().size()!=4:return false
	anim.add_animation_library("FengxiReview",lib)
	var manifest=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not manifest is Dictionary or manifest.model_id!="tusker_boar_demon_fengxi" or manifest.source_native!=SOURCE or manifest.library!=LIBRARY or manifest.production_combat_ready or manifest.locomotion_ready or not _valid_roles(manifest.roles):return false
	roles=manifest.roles
	skin=mi.skin;var data=mi.mesh.surface_get_arrays(0)
	v=data[Mesh.ARRAY_VERTEX];w=data[Mesh.ARRAY_WEIGHTS];j=data[Mesh.ARRAY_BONES];stride=w.size()/v.size()
	if stride!=8 or data[Mesh.ARRAY_INDEX].size()/3!=179823:return false
	_pose(READY,0.)
	if not _map_native_surfaces():return false
	source_native_size=mi.get_aabb().size
	var floor=_floor_xz(global_position)
	if floor.is_empty() or not _source_reserve_clear(floor.position,source_native_size):return false
	global_position=floor.position
	if not _seat_native_hooves():return false
	var box=BoxShape3D.new();box.size=Vector3(.74,1.13,1.16)
	_torso=CollisionShape3D.new();_torso.name="NativeFengxiTorsoCollision";_torso.shape=box;_torso.position=Vector3(0.,.585,-.14);add_child(_torso)
	collision_layer=1;collision_mask=0
	for i in 2:
		var sphere=SphereMesh.new();sphere.radius=.085;sphere.height=.17;sphere.radial_segments=16;sphere.rings=10
		var n=MeshInstance3D.new();n.name="ActualNativeTuskTelegraph%d"%i;n.mesh=sphere
		var mat=StandardMaterial3D.new();mat.albedo_color=Color("#aa58e6") if i==0 else Color("#77edb3");mat.emission_enabled=true;mat.emission=mat.albedo_color;mat.emission_energy_multiplier=1.2;mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		n.material_override=mat;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n.visible=false;add_child(n);_cue.append(n)
	preload("res://scripts/visual/beast_follow_through.gd").attach(sk,anim,"tusker_boar_demon_fengxi",roles)
	active=true;add_to_group("fengxi_native_battle_body_check");return true

func _valid_roles(rows:Variant)->bool:
	if not rows is Dictionary or rows.size()!=4:return false
	var expected={"attack":["telegraph","commit","contact_on","contact_peak","contact_off","recover"],"recoil":["impact_recoil","recover"],"yield":["bow_begin","bow_settled","yielded"],"stabilize":["connection","breath_peak","review_seal","review_finish"]}
	for name in expected:
		var row=rows.get(name,{})
		if not row is Dictionary or not row.has("clip") or not row.has("duration") or not row.has("markers") or not anim.has_animation(row.clip) or row.markers.size()!=expected[name].size():return false
		var clip=anim.get_animation(row.clip);var last=-1.
		if absf(clip.length-float(row.duration))>.0001:return false
		for i in row.markers.size():
			var marker=row.markers[i]
			if not marker is Array or marker.size()!=2 or marker[0]!=expected[name][i] or not (marker[1] is float or marker[1] is int) or not is_finite(float(marker[1])) or float(marker[1])<=last or float(marker[1])>clip.length+.00001:return false
			var at=float(marker[1]);var keyed=false
			for tr in clip.get_track_count():
				if clip.track_get_type(tr)!=Animation.TYPE_ROTATION_3D or clip.track_get_key_count(tr)<3:continue
				for k in clip.track_get_key_count(tr):
					if absf(clip.track_get_key_time(tr,k)-at)<.0001:keyed=true;break
				if keyed:break
			if not keyed:return false
			last=at
	return true

func _authority(p:Node,token:RefCounted)->bool:
	if not is_instance_valid(scope) or not is_instance_valid(room) or not is_instance_valid(p) or not p is Pet or p!=owner_pet or token!=lease or not verify_lease.is_valid() or not verify_lease.call(p,token):return false
	if campaign_authorized:
		if not room.CAMPAIGN_MOUNT_READY or not is_instance_valid(live_runtime) or not live_runtime.visit._campaign_visit() or not live_runtime.visit.campaign_available():return false
	elif not OS.is_debug_build():return false
	if get_parent()!=room or not scope.has_method("player") or scope.get_script()==null:return false
	if is_instance_valid(live_runtime):
		if scope.get_script().resource_path!="res://scripts/main.gd" or get_tree().root.get_node_or_null("Main")!=scope or not live_runtime.authorizes_native_actor(self,p,owner_slot,token):return false
	elif campaign_authorized or scope.get_script().resource_path=="res://scripts/main.gd" or get_tree().root.get_node_or_null("FengxiNativeReviewScope")!=scope:return false
	var pl=scope.player(owner_slot)
	return pl!=null and pl.pet==p and not pl.remote and not pl.leaving and p.controlled and not p.puppet and not p.fainted and not p.roster_dormant and not p.death_active and p.can_return_to_checkpoint()

func _pose(name:String,t:float)->void:
	anim.play(name);anim.seek(t,true);anim.pause();sk.force_update_all_bone_transforms()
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
			var weight=w[id*stride+k]
			if weight>.0000001:p+=(spans[j[id*stride+k]]*v[id])*weight
		out.append(sk.to_global(p))
	return out
func _cohort(name:String,min_weight:float)->PackedInt32Array:
	var binds={}
	for i in skin.get_bind_count():
		var bone=skin.get_bind_bone(i)
		if bone<0:bone=sk.find_bone(skin.get_bind_name(i))
		if sk.get_bone_name(bone)==name:binds[i]=true
	var out=PackedInt32Array()
	for id in v.size():
		var weight=0.
		for k in stride:
			if binds.has(j[id*stride+k]):weight+=w[id*stride+k]
		if weight>=min_weight:out.append(id)
	return out
func _map_native_surfaces()->bool:
	for name in ["fore_hoof.L","fore_hoof.R","hind_hoof.L","hind_hoof.R"]:
		var ids=_cohort(name,.35)
		if ids.size()<200:return false
		var ys=PackedFloat32Array()
		for id in ids:ys.append(v[id].y)
		ys.sort();var band=ys[int(floor(ys.size()*.04))];var low=PackedInt32Array()
		for id in ids:
			if v[id].y<=band+.05:low.append(id)
		if low.size()<100:return false
		var chosen=PackedInt32Array()
		for i in mini(120,low.size()):chosen.append(low[int(i*float(low.size()-1)/maxi(1,mini(120,low.size())-1))])
		hoof_patches[name]=chosen
	for name in ["tusk.L","tusk.R"]:
		var ids=_cohort(name,.55)
		if ids.size()<100:return false
		var bins={}
		for id in ids:
			var p=v[id];var key=Vector3i(floor(p.x/SURFACE_BIN),floor(p.y/SURFACE_BIN),floor(p.z/SURFACE_BIN))
			if not bins.has(key):bins[key]=id
		var chosen=PackedInt32Array()
		for id in bins.values():chosen.append(id)
		# The actual source deliberately has asymmetric tusks. The
		# original weighted GLTF right tip occupies only nine 5cm bins
		# (left 132); never fabricate a mirrored collision surface.
		if chosen.size()<6 or chosen.size()>400:return false
		tusk_patches[name]=chosen
	return true

func _floor_xz(p:Vector3)->Dictionary:
	var q=PhysicsRayQueryParameters3D.create(Vector3(p.x,global_position.y+1.2,p.z),Vector3(p.x,global_position.y-1.2,p.z),1,[get_rid(),owner_pet.get_rid()])
	var hit=get_world_3d().direct_space_state.intersect_ray(q)
	return hit if not hit.is_empty() and hit.collider==ground and hit.normal.y>=.78 else {}
func _source_reserve_clear(floor:Vector3,size:Vector3)->bool:
	var width=Vector2(size.x,size.z).length()+.12;var height=size.y+.12;var half=width*.5
	var max_y=floor.y;var min_y=floor.y
	for off:Vector2 in [Vector2(-half,-half),Vector2(half,-half),Vector2(-half,half),Vector2(half,half),Vector2(-half,0),Vector2(half,0),Vector2(0,-half),Vector2(0,half)]:
		var hit=_floor_xz(floor+Vector3(off.x,0,off.y))
		if hit.is_empty():return false
		max_y=maxf(max_y,hit.position.y);min_y=minf(min_y,hit.position.y)
	if max_y-min_y>.30 or max_y-floor.y>.18:return false
	var box=BoxShape3D.new();box.size=Vector3(width,height,width)
	var q=PhysicsShapeQueryParameters3D.new();q.shape=box;q.collision_mask=1|8;q.exclude=[get_rid()];q.transform=Transform3D(Basis.IDENTITY,Vector3(floor.x,max_y+height*.5+.045,floor.z))
	return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func _hoof_support_points()->Array[Vector3]:
	var points:Array[Vector3]=[]
	for ids in hoof_patches.values():
		var rows=Array(_weighted_points(ids));rows.sort_custom(func(a,b):return a.y<b.y)
		points.append(rows[int(floor(rows.size()*.04))])
	return points
func _seat_native_hooves()->bool:
	model.position.y=0.;var needed=-INF
	for p in _hoof_support_points():
		var hit=_floor_xz(p)
		if hit.is_empty():return false
		needed=maxf(needed,hit.position.y-p.y)
	if not is_finite(needed) or needed<.40 or needed>.95:return false
	model.position.y=needed+.003
	return _native_grounded()
func _native_grounded()->bool:
	last_support_gap=0.
	for p in _hoof_support_points():
		var f=_floor_xz(p)
		if f.is_empty():last_support_gap=INF;return false
		last_support_gap=maxf(last_support_gap,absf(p.y-f.position.y))
	return last_support_gap<=MAX_HOOF_GAP
# Actual live-review native full-yaw body and weighted four-hoof seating
# for an explicitly visible dimensional reorientation (not locomotion).
# No hit is associated with this transform and every commit is rechecked.
func native_heading_for(target:Vector3,base:Vector3)->float:
	if not is_instance_valid(sk):return NAN
	var head=sk.find_bone("head")
	if head<0:return NAN
	var old=(sk.to_global(sk.get_bone_global_pose(head).origin)-global_position).slide(Vector3.UP)
	var aim=(target-base).slide(Vector3.UP)
	if old.length_squared()<.0001 or aim.length_squared()<.0001:return NAN
	old=old.normalized();aim=aim.normalized()
	return rotation.y+atan2(old.cross(aim).dot(Vector3.UP),old.dot(aim))
func native_phase_fit(at:Vector3)->Dictionary:
	if not is_instance_valid(live_runtime) or not active or motion!="" or yielded or complete_review or not _authority(owner_pet,lease) or not at.is_finite():return {}
	var local=room.to_local(at);var center=room.to_local(room.native_arena.global_position)
	if Vector2(local.x-center.x,local.z-center.z).length()>4.6:return {}
	var f=_floor_xz(at)
	if f.is_empty() or not _source_reserve_clear(f.position,source_native_size):return {}
	return {"at":f.position}
func native_phase_reseat(at:Vector3,yaw:float)->bool:
	if not is_finite(yaw):return false
	var fit=native_phase_fit(at)
	if fit.is_empty():return false
	var before=global_transform;var old_model=model.position
	global_position=fit.at;rotation.y=yaw
	_pose(READY,0.)
	if not _seat_native_hooves():
		global_transform=before;model.position=old_model;_native_grounded();return false
	reset_physics_interpolation()
	return true

func native_tusk_surfaces()->Dictionary:
	var out={}
	for name in tusk_patches:out[name]=_weighted_points(tusk_patches[name])
	return out
func _center(points:PackedVector3Array)->Vector3:
	var at=Vector3.ZERO
	for p in points:at+=p
	return at/maxi(1,points.size())
func _line_block(from:Vector3,to:Vector3)->Dictionary:
	if from.distance_squared_to(to)<.00000001:return {}
	var q=PhysicsRayQueryParameters3D.create(from,to,1|8,[get_rid(),ground.get_rid(),owner_pet.get_rid()])
	q.hit_from_inside=true
	return get_world_3d().direct_space_state.intersect_ray(q)
func _native_anatomy_clear(name:String,surface:Vector3,owner_center:Vector3)->bool:
	# Physically trace the actual original skeleton's chest/neck/head and
	# individual tusk origin through its current weighted source surface.
	# A real external wall can sit behind the tusk root, so checking only
	# the protruding tip would incorrectly allow a real through-wall hit.
	var chain:Array[Vector3]=[]
	for bone_name in ["chest","neck","head",name]:
		var bone=sk.find_bone(bone_name)
		if bone<0:return false
		chain.append(sk.to_global(sk.get_bone_global_pose(bone).origin))
	chain.append(surface);chain.append(owner_center);last_anatomy=Array(chain)
	for i in chain.size()-1:
		var hit=_line_block(chain[i],chain[i+1])
		if hit.is_empty():continue
		last_obstruction={"segment":i,"from":chain[i],"to":chain[i+1],"hit":hit.position,"collider":str(hit.collider.get_path())}
		return false
	return true
func begin_review_attack(p:Pet,token:RefCounted)->bool:
	if not active or motion!="" or yielded or complete_review or remaining_contacts<=0 or not _authority(p,token) or p.menu_input_blocked or not _native_grounded() or p.global_position.distance_to(global_position)>4.:return false
	generation+=1;motion="attack";age=0.;marker_cursor=0;used_contact=false;contact_open=false;actual_markers.clear();_previous_surface=native_tusk_surfaces()
	_pose(roles.attack.clip,0.);return true
func _sound(name:String,at:Vector3)->void:
	var f=get_node_or_null("/root/Sfx")
	if is_instance_valid(f) and not f.streams.get(name,[]).is_empty():
		var before=f.next;f.play_near(name,at,12.,-14.,.85)
		if f.next!=before:source_audio_events+=1
func _physics_process(dt:float)->void:
	if not active:return
	if not _authority(owner_pet,lease):abort_review();return
	if motion in ["recoil","yield","stabilize"]:
		_tick_response(dt);return
	if motion!="attack":return
	age=minf(age+dt,float(roles.attack.duration));_pose(roles.attack.clip,age)
	var surface=native_tusk_surfaces()
	while marker_cursor<roles.attack.markers.size() and age+.00001>=float(roles.attack.markers[marker_cursor][1]):
		var name:String=roles.attack.markers[marker_cursor][0];marker_cursor+=1;actual_markers.append(name)
		match name:
			"telegraph":_sound("whoosh",_center(surface["tusk.L"]))
			"contact_on":
				contact_open=_native_grounded();_previous_surface=surface
			"contact_off":contact_open=false
			"recover":motion="";contact_open=false
	for i in _cue.size():
		var name=["tusk.L","tusk.R"][i];_cue[i].global_position=_center(surface[name])
		_cue[i].visible=motion=="attack" and age>=.15 and age<1.18
	if contact_open and not used_contact and not owner_pet.menu_input_blocked and _native_grounded():_swept_native_contact(surface)
	_previous_surface=surface
func _swept_native_contact(now:Dictionary)->void:
	# Only real weighted points on actual original tusk surfaces, with a
	# 4.5cm native shape tolerance covering a 5cm source sampling bin.
	# Subdivide between consecutive animation frames; no radial blast.
	var q=PhysicsShapeQueryParameters3D.new();var shape=SphereShape3D.new();shape.radius=SURFACE_RADIUS;q.shape=shape
	q.collision_mask=owner_pet.collision_layer;q.exclude=[get_rid(),ground.get_rid()]
	var space=get_world_3d().direct_space_state
	for name in ["tusk.L","tusk.R"]:
		var points:PackedVector3Array=now[name];var before:PackedVector3Array=_previous_surface.get(name,points)
		if before.size()!=points.size():continue
		for id in points.size():
			var steps=maxi(1,ceili(before[id].distance_to(points[id])/MAX_SWEEP_STEP))
			for k in steps+1:
				var at=before[id].lerp(points[id],float(k)/steps);q.transform=Transform3D(Basis.IDENTITY,at)
				for row in space.intersect_shape(q,32):
					if row.collider!=owner_pet:
						if row.collider is Pet:actual_ignored_nonowner_hits+=1
						continue
					actual_native_query_hits+=1
					var center=owner_pet.col.global_position
					if not _native_anatomy_clear(name,at,center):actual_los_rejections+=1;continue
					if not contact_open or used_contact or not _authority(owner_pet,lease):return
					var direction=(owner_pet.global_position-at).slide(Vector3.UP).normalized()
					if direction.length_squared()<.001:direction=Vector3.BACK
					var remaining=player_health-1
					if remaining<=0:
						# No detached fake checkpoint or wallet. Scope may
						# review physical hit/death only, no save/return.
						if not owner_pet.die(direction*1.8,true,"fengxi_native_contact_review"):return
					else:
						owner_pet.set_injury_health(remaining,HEALTH_SOURCE);owner_pet.gusted(direction,1.8)
					player_health=remaining;used_contact=true;actual_strikes+=1;last_contact=at;last_tusk=name
					_sound("thud",at)
					if remaining<=0:abort_review()
					return
func abort_review()->void:
	_clear_fengxi_receipt()
	if is_instance_valid(live_runtime) and is_instance_valid(owner_pet):owner_pet.clear_injury_health(HEALTH_SOURCE)
	if is_in_group("fengxi_native_battle_body_check"):remove_from_group("fengxi_native_battle_body_check")
	active=false;motion="";contact_open=false;used_contact=false;_previous_surface.clear();_clear_device()
	collision_layer=0;collision_mask=0
	for n in _cue:
		if is_instance_valid(n):n.visible=false
func snapshot()->Dictionary:
	return {"active":active,"motion":motion,"age":age,"generation":generation,"contact_open":contact_open,"player_health":player_health,"actual_strikes":actual_strikes,"actual_native_query_hits":actual_native_query_hits,"actual_los_rejections":actual_los_rejections,"actual_ignored_nonowner_hits":actual_ignored_nonowner_hits,"markers":actual_markers.duplicate(),"last_contact":last_contact,"last_tusk":last_tusk,"last_anatomy":last_anatomy.duplicate(),"last_obstruction":last_obstruction.duplicate(),"support_gap":last_support_gap,"source_audio_events":source_audio_events,"actual_player_contacts":actual_player_contacts,"remaining_contacts":remaining_contacts,"last_player_epoch":last_player_epoch,"last_player_kind":last_player_kind,"rejected_foreign_rams":rejected_foreign_rams,"yielded":yielded,"complete_review":complete_review,"device_visible":is_instance_valid(device_visual),"response_markers":_response_markers.duplicate(),"awarded":_awarded}

## Existing Pet native slide contact dispatch calls get_hit-bearing bodies.
## This entry point is intentionally harmless; only actual deliberate ram
## epoch and re-read real body slide can accept a review contact.
func get_hit(_dir:Vector3,_force:float,_from:Node=null)->void:pass
func _native_player_slide(p:Pet)->bool:
	for i in p.get_slide_collision_count():
		var hit=p.get_slide_collision(i)
		for k in hit.get_collision_count():
			if hit.get_collider(k)==self:return true
	return false
## Only the real currently leased native boar encounter permits existing
## ungloved Slug's short X body-check. No world NPC, generic hit, or foreign
## player can acquire that move from this review.
func can_body_check(p:Pet)->bool:
	return active and _authority(p,lease) and p.who=="super_slug" and not p.menu_input_blocked and not yielded and not complete_review and remaining_contacts>0 and motion in ["","attack"] and p.global_position.distance_to(global_position)<5. and _line_block(p.global_position+Vector3.UP*.4,global_position+Vector3.UP*.4).is_empty()

# The existing native roster and bottle callbacks carry the actual
# per-target overlap evidence and source move epoch. Re-read their exact
# collision sphere in this current world; no invented generic damage.
func _native_query_hits(q:PhysicsShapeQueryParameters3D)->bool:
	if q==null or not q.shape is SphereShape3D or not q.transform.origin.is_finite() or q.shape.radius<=0. or q.shape.radius>.48:return false
	for row:Dictionary in get_world_3d().direct_space_state.intersect_shape(q,32):
		if row.collider==self:return true
	return false
func _actual_native_sweep(p:Pet)->bool:
	if p.snow_ram_kind=="roster":
		var mv=p.moves
		if not mv.sweep_live or mv.evading or mv.clip.is_empty() or not mv.allowed(p) or not mv.contacts.has(get_rid()) or not (mv._query is PhysicsShapeQueryParameters3D):return false
		return _native_query_hits(mv._query) and _line_block(p.global_position+Vector3.UP*.65,mv._query.transform.origin).is_empty()
	if p.snow_ram_kind=="bottle" and p.who=="casey" and is_instance_valid(p._casey_bottle) and p._casey_contacts.has(get_instance_id()):
		var k:float=p._casey_arc/p.CASEY_SWING_TIME
		if k<.17 or k>.76 or not p._casey_hit_shape is SphereShape3D:return false
		var at:Vector3=p._casey_bottle.strike_point(k)
		var q=PhysicsShapeQueryParameters3D.new();q.shape=p._casey_hit_shape;q.transform=Transform3D(Basis.IDENTITY,at);q.exclude=[p.get_rid()]
		return _native_query_hits(q) and _line_block(p.global_position+Vector3.UP*.65,at).is_empty()
	return false

func accept_player_ram(p:Node,facing:Vector3,force:float,epoch:int)->bool:
	if not active or not p is Pet or not _authority(p,lease):
		if active and p is Pet and p!=owner_pet and _native_player_slide(p):rejected_foreign_rams+=1
		return false
	if yielded or complete_review or remaining_contacts<=0 or motion not in ["","attack"] or p.menu_input_blocked or epoch<=last_player_epoch or epoch<=0 or epoch!=p.snow_ram_epoch or not is_finite(force) or force<.89 or force>1.41 or not facing.is_finite():return false
	var deliberate=false
	match p.snow_ram_kind:
		"charge":deliberate=p.who=="stiffles" and p.charging>0.
		"butt":deliberate=p.who=="stiffles" and p.butt>0.
		"scoot":deliberate=p.who=="larry" and p.scooting
		"glide":deliberate=p.who=="larry" and p.glide>0.
		"slug_check":deliberate=p.who=="super_slug" and p.power_t<p._snow_slug_ram_until
	var swept=p.snow_ram_kind in ["roster","bottle"]
	if swept:
		if not _actual_native_sweep(p):return false
	elif not deliberate or not _native_player_slide(p):return false
	var delta=(global_position-p.global_position).slide(Vector3.UP)
	var limit:float=3.3 if p.snow_ram_kind=="bottle" else 2.65 if swept else 2.45
	if delta.length()>limit or delta.length()<.01 or facing.slide(Vector3.UP).normalized().dot(delta.normalized())<.25:return false
	if not _line_block(p.col.global_position,_torso.global_position).is_empty():return false
	last_player_epoch=epoch;last_player_kind=p.snow_ram_kind;actual_player_contacts+=1;remaining_contacts-=1
	_begin_response("yield" if remaining_contacts==0 else "recoil")
	return true
func _begin_response(role:String)->void:
	generation+=1;motion=role;age=0.;marker_cursor=0;contact_open=false;used_contact=false;_previous_surface.clear();_response_markers.clear()
	for n in _cue:
		if is_instance_valid(n):n.visible=false
	_pose(roles[role].clip,0.)
func _owned_review_device(wallet:Node)->bool:
	if not is_instance_valid(wallet) or wallet.get_script()==null or wallet.get_script().resource_path!="res://scripts/game.gd":return false
	if is_instance_valid(live_runtime):
		# Personal entitlement belongs only to the exact current Main
		# encounter lease; review reads it, campaign seals independently.
		if wallet!=get_tree().root.get_node_or_null("Game") or not _authority(owner_pet,lease):return false
	elif wallet.is_inside_tree() or wallet==get_tree().root.get_node_or_null("Game"):return false
	return wallet.marty_disturbance.row(owner_slot).stage>0 and wallet.marty_disturbance.row(owner_slot).has_talisman
func _native_device_reach(p:Pet,wallet:Node,initial_inventory:=false)->bool:
	if not _authority(p,lease) or (p.menu_input_blocked and not (initial_inventory and is_instance_valid(live_runtime))) or not _owned_review_device(wallet) or not _native_grounded():return false
	var head=sk.find_bone("head")
	if head<0:return false
	var native_at=sk.to_global(sk.get_bone_global_pose(head).origin)
	return p.col.global_position.distance_to(native_at)<=DEVICE_REACH and _line_block(p.col.global_position,native_at).is_empty()
func use_talisman_review(p:Pet,token:RefCounted,wallet:Node,initial_inventory:=false)->bool:
	if not active or not yielded or complete_review or motion!="" or not _authority(p,token) or not _native_device_reach(p,wallet,initial_inventory):return false
	var pack=load(DEVICE) as PackedScene
	if pack==null:return false
	device_visual=pack.instantiate() as Node3D
	if device_visual==null or device_visual.find_children("*","MeshInstance3D",true,false).is_empty():
		if is_instance_valid(device_visual):device_visual.free()
		device_visual=null;return false
	device_visual.name="ActualOriginalFengxiReviewTalisman";room.add_child(device_visual)
	for body in device_visual.find_children("*","CollisionObject3D",true,false):body.collision_layer=0;body.collision_mask=0
	if is_instance_valid(live_runtime):room.apply_review_layer(device_visual)
	device_wallet=wallet;_seal_seen=false;_update_device_visual();_begin_response("stabilize");return true
func _update_device_visual()->void:
	if not is_instance_valid(device_visual):return
	var head=sk.to_global(sk.get_bone_global_pose(sk.find_bone("head")).origin)
	device_visual.global_position=owner_pet.col.global_position.lerp(head,.45)+Vector3.UP*.22
	device_visual.rotation.y=age*.8
func _clear_device()->void:
	if is_instance_valid(device_visual):device_visual.queue_free()
	device_visual=null;device_wallet=null;_seal_seen=false
func _clear_fengxi_receipt()->void:
	_sealed_receipt=null;_sealed_generation=-1;_sealed_wallet=null
func sealed_fengxi_receipt_for_disposable_fixture(wallet:Node)->RefCounted:
	return _sealed_receipt if OS.is_debug_build() and not campaign_authorized and not is_instance_valid(live_runtime) and wallet==_sealed_wallet and is_instance_valid(wallet) and not wallet.is_inside_tree() else null
func is_fengxi_campaign_receipt_authorized(p:Node,token_lease:RefCounted)->bool:
	return campaign_authorized and is_instance_valid(room) and room.CAMPAIGN_MOUNT_READY and active and not _awarded and complete_review and _authority(p,token_lease) and _sealed_wallet==get_tree().root.get_node_or_null("Game") and _native_device_reach(owner_pet,_sealed_wallet)
func consume_verified_fengxi_receipt(p:Node,token_lease:RefCounted,token:RefCounted,wallet:Node)->String:
	if not active or not complete_review or not is_instance_valid(token) or token!=_sealed_receipt or generation!=_sealed_generation or wallet!=_sealed_wallet or _response_markers!=["connection","breath_peak","review_seal","review_finish"] or not _authority(p,token_lease) or not _native_device_reach(p,wallet):return ""
	_clear_fengxi_receipt()
	return "tusker_boar_demon_fengxi"

func _cancel_review_stabilize()->void:
	_clear_fengxi_receipt()
	generation+=1;motion="";age=0.;marker_cursor=0;_seal_seen=false;_clear_device();_pose(roles.yield.clip,float(roles.yield.duration))
func _tick_response(dt:float)->void:
	var role=motion;var row:Dictionary=roles[role]
	age=minf(age+dt,float(row.duration));_pose(row.clip,age)
	if role=="stabilize":
		if not _native_device_reach(owner_pet,device_wallet):_cancel_review_stabilize();return
		_update_device_visual()
	while marker_cursor<row.markers.size() and age+.00001>=float(row.markers[marker_cursor][1]):
		var marker:String=row.markers[marker_cursor][0];marker_cursor+=1;_response_markers.append(marker)
		match role:
			"recoil":
				if marker=="recover":motion="";return
			"yield":
				if marker=="yielded":yielded=true;motion="";return
			"stabilize":
				if not _native_device_reach(owner_pet,device_wallet):_cancel_review_stabilize();return
				if marker=="review_seal" and is_instance_valid(device_visual):_seal_seen=true
				if marker=="review_finish":
					if not _seal_seen:_cancel_review_stabilize();return
					# Exact final native marker. Detached fixture can bind an
					# opaque token to the actual detached wallet used in the
					# complete physical sequence; native Main REVIEW cannot
					# mint a token for the live Game. Production remains
					# closed by its independent actor+public source gates.
					complete_review=true;motion=""
					if not is_instance_valid(live_runtime) or campaign_authorized:
						_sealed_receipt=RefCounted.new();_sealed_generation=generation;_sealed_wallet=device_wallet
					if campaign_authorized:
						if not room.CAMPAIGN_MOUNT_READY or not Game.marty_disturbance.record_verified_fengxi(self,owner_pet,lease,_sealed_receipt):
							complete_review=false;_cancel_review_stabilize();return
						_awarded=true;Game.wallet_changed.emit(owner_slot)
					_clear_device();return
