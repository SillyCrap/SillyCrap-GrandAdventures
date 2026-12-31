extends StaticBody3D
## Isolated actual native contact actor. Not installed by Main/campaign.
## Genuine source motion and physical player contact for one local owner.
## No capture grant or persistence. Actual story activation remains closed.
const MOTION=preload("res://scripts/story/niu_capture_motion_contract.gd")
const SEQUENCE=preload("res://scripts/story/niu_capture_battle_sequence.gd")
const BASE="res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/"
const LIBRARY=BASE+"motion_review/niu_combat_motion_review.tres"
const MANIFEST=BASE+"motion_review/niu_review_motion_manifest.json"
const CONTACT=BASE+"locomotion/niu_contact_fixture.json"
const DEVICE="res://assets/models/dimension_capture/device/equipped/jade_chrono_talisman_equipped.gltf"
const MIRROR_SITE=preload("res://scripts/story/niu_mirror_lantern_site.gd")
const PHASE_STEP=preload("res://scripts/story/niu_phase_step.gd")
const HEALTH_SOURCE=&"niu_native_battle_review"
var owner_pet:Pet
var owner_slot:int=0
var main:Node
var ground:StaticBody3D
var lease:RefCounted
var verify_lease:Callable
var sequence:RefCounted
var model:Node3D
var anim:AnimationPlayer
var skeleton:Skeleton3D
var skin:Skin
var vertices:PackedVector3Array
var weights:PackedFloat32Array
var joints:PackedInt32Array
var weight_stride:int=0
var left_paw:PackedInt32Array
var roles:Dictionary={}
var motion:String=""
var generation:int=0
var age:float=0.
var cursor:int=0
var active:bool=false
var hit_goal:int=0
var player_health:int=3
var _stamp_at:Vector3=Vector3.INF
var _ring:MeshInstance3D
var _ring_material:StandardMaterial3D
var _ring_max:float=0.
var _push:float=0.
var _device:Node3D
var _last_paw_gap:float=INF
var _physical_strikes:int=0
var _actual_pet_contacts:int=0
var _marker_count:int=0
var _contact_started:float=-1.
var _contact_finished:float=-1.
var _stamp_checked:bool=false
var _break_receipts:Dictionary={}
var _actual_breakaways:int=0
var private_render_mask:int=0
var phase_step:RefCounted
var campaign_authorized=false
var _awarded=false
var _native_audio_events:int=0
var _sealed_receipt:RefCounted
var _sealed_generation:int=0
var _sealed_sequence_generation:int=0

## Native contract requires actual owner/slot/lease and private fixture.
## Test balances are explicit, not fixed or promoted in campaign.
func setup_review(main_:Node,p:Pet,slot:int,lease_:RefCounted,authority:Callable,native_ground:StaticBody3D,goal:int,radius:float,push:float)->bool:
	if not OS.is_debug_build():return false
	return _setup_native(main_,p,slot,lease_,authority,native_ground,goal,radius,push,false)

func setup_campaign(main_:Node,p:Pet,slot:int,lease_:RefCounted,authority:Callable,native_ground:StaticBody3D,goal:int,radius:float,push:float)->bool:
	if not MIRROR_SITE.CAMPAIGN_MOUNT_READY or not is_instance_valid(main_):return false
	var runtime=main_.get_node_or_null("MartyDisturbanceRuntime")
	if not is_instance_valid(runtime) or not is_instance_valid(runtime.mirror) or not runtime.mirror.authorizes_campaign_actor(self,p,slot,lease_):return false
	return _setup_native(main_,p,slot,lease_,authority,native_ground,goal,radius,push,true)

func _setup_native(main_:Node,p:Pet,slot:int,lease_:RefCounted,authority:Callable,native_ground:StaticBody3D,goal:int,radius:float,push:float,as_campaign:bool)->bool:
	if not is_inside_tree() or not is_instance_valid(main_) or not is_instance_valid(p) or not is_instance_valid(native_ground) or not is_instance_valid(lease_) or not authority.is_valid() or slot<1 or slot>5 or goal<=0 or radius<=.3 or radius>4. or push<=0. or push>5.4:return false
	main=main_;owner_pet=p;owner_slot=slot;lease=lease_;verify_lease=authority;ground=native_ground;hit_goal=goal;_ring_max=radius;_push=push;campaign_authorized=as_campaign
	if not _authority(owner_pet,lease):return false
	var pack=load(MOTION.CURRENT_SOURCE) as PackedScene
	if pack==null:return false
	model=pack.instantiate() as Node3D;add_child(model)
	anim=model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	skeleton=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var lib=load(LIBRARY) as AnimationLibrary
	if lib==null:return false
	anim.add_animation_library("NiuhuReview",lib)
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var audit:Dictionary=MOTION.inspect(model,manifest)
	if not audit.ready:return false
	roles=audit.roles
	sequence=SEQUENCE.new()
	if campaign_authorized:
		if not sequence.arm_native_campaign(owner_pet,lease,_authority,hit_goal,model,manifest):return false
	elif not sequence.arm_native_review(owner_pet,lease,_authority,hit_goal,model,manifest):return false
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CONTACT))
	var mesh=model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	skin=mesh.skin
	var arrays=mesh.mesh.surface_get_arrays(0)
	vertices=arrays[Mesh.ARRAY_VERTEX];weights=arrays[Mesh.ARRAY_WEIGHTS];joints=arrays[Mesh.ARRAY_BONES]
	weight_stride=weights.size()/vertices.size()
	if not _map_paw(data.contacts[1]):return false
	var floor_hit=_floor(global_position)
	if floor_hit.is_empty() or floor_hit.normal.y<.98 or not _source_reserve_clear(floor_hit.position):return false
	global_position=floor_hit.position
	model.position.y=-float(data.ground_y)
	# Same compact native torso fitting as existing independent practice
	# actor. Broad source reserve is an admission bound, not a damage box.
	var bounds: AABB=mesh.get_aabb()
	var shape=CapsuleShape3D.new();shape.radius=clampf(minf(bounds.size.x,bounds.size.z)*.4,.34,.72)
	shape.height=maxf(clampf(bounds.size.y*.94,.7,2.3),shape.radius*2.)
	var collision=CollisionShape3D.new();collision.shape=shape;collision.position.y=shape.height*.5+.01;add_child(collision)
	collision_layer=1;collision_mask=0
	_pose("ready",float(roles.ready.seconds))
	_ring=MeshInstance3D.new();_ring.name="NiuhuReviewGroundStampRing"
	var ring_mesh=TorusMesh.new();ring_mesh.inner_radius=.94;ring_mesh.outer_radius=1.;ring_mesh.rings=36;ring_mesh.ring_segments=8;_ring.mesh=ring_mesh
	_ring_material=StandardMaterial3D.new();_ring_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;_ring_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.albedo_color=Color(.27,.95,.58,.45);_ring_material.emission_enabled=true;_ring_material.emission=Color(.25,.9,.58);_ring.material_override=_ring_material
	add_child(_ring);_ring.visible=false
	preload("res://scripts/visual/beast_follow_through.gd").attach(skeleton,anim,"niu_hu_crushing_chasm",roles)
	active=true;add_to_group("niu_native_battle_body_check");return true

func _authority(p:Node,token:RefCounted)->bool:
	if not is_instance_valid(main) or not is_instance_valid(p) or not p is Pet or p!=owner_pet or token!=lease or not verify_lease.is_valid() or not verify_lease.call(p,token):return false
	if get_tree().root.get_node_or_null("Main")!=main or main.in_cutscene or (is_instance_valid(main.get("net")) and main.net.mode!=0):return false
	if campaign_authorized:
		var runtime=main.get_node_or_null("MartyDisturbanceRuntime")
		if not MIRROR_SITE.CAMPAIGN_MOUNT_READY or not is_instance_valid(runtime) or not is_instance_valid(runtime.mirror) or not runtime.mirror.authorizes_campaign_actor(self,p,owner_slot,token):return false
	var local=main.player(owner_slot)
	return local!=null and local.pet==p and not local.remote and not local.leaving and not main.guest and main.state==1 and Game.wallet_owner(p)==owner_slot and p.controlled and not p.puppet and not p.fainted and not p.roster_dormant and not p.death_active and p.can_return_to_checkpoint()

func _floor(at:Vector3)->Dictionary:
	var q=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at-Vector3.UP*.65,1,[get_rid(),owner_pet.get_rid()])
	var result=get_world_3d().direct_space_state.intersect_ray(q)
	return result if not result.is_empty() and result.collider==ground else {}

## Actual conservative source envelope must fit before any live body
## is installed. Do not exclude owner/passive Pet or other world objects.
func _source_reserve_clear(floor:Vector3)->bool:
	var space=get_world_3d().direct_space_state
	var highest:float=floor.y
	for i:int in 8:
		var angle:float=float(i)*TAU/8.
		var p:Vector3=floor+Vector3(cos(angle),0.,sin(angle))*1.912606
		var f=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.5,p-Vector3.UP*.5,1,[get_rid()]))
		if f.is_empty() or f.collider!=ground or f.normal.y<.96:return false
		highest=maxf(highest,f.position.y)
	if highest-floor.y>.09:return false
	var q=PhysicsShapeQueryParameters3D.new();var shape=CylinderShape3D.new();shape.radius=1.912606;shape.height=2.009409;q.shape=shape;q.collision_mask=1|8|(1<<22);q.exclude=[get_rid()]
	q.transform=Transform3D(Basis.IDENTITY,Vector3(floor.x,highest+shape.height*.5+.018,floor.z))
	return space.intersect_shape(q,1).is_empty()

func _point_key(p:Vector3)->Vector3i:return Vector3i(round(p.x*10000),round(p.y*10000),round(p.z*10000))
func _map_paw(points:Array)->bool:
	var grid:Dictionary={}
	for i:int in vertices.size():
		var k=_point_key(vertices[i]);if not grid.has(k):grid[k]=[]
		grid[k].append(i)
	for row:Array in points:
		var p=Vector3(row[0],row[1],row[2]);var k=_point_key(p);var best=-1;var error=.0000000025
		for x:int in range(-1,2):
			for y:int in range(-1,2):
				for z:int in range(-1,2):
					for index:int in grid.get(k+Vector3i(x,y,z),[]):
						var distance=vertices[index].distance_squared_to(p)
						if distance<error:error=distance;best=index
		if best<0:return false
		left_paw.append(best)
	return not left_paw.is_empty() and weight_stride==8
func _weighted_paw()->Dictionary:
	var matrices:Array[Transform3D]=[]
	for i:int in skin.get_bind_count():
		var bone:int=skin.get_bind_bone(i)
		if bone<0:bone=skeleton.find_bone(skin.get_bind_name(i))
		matrices.append(skeleton.get_bone_global_pose(bone)*skin.get_bind_pose(i))
	var center=Vector3.ZERO;var low=Vector3(0.,INF,0.)
	for i:int in left_paw:
		var target=Vector3.ZERO
		for k:int in weight_stride:
			var w:float=weights[i*weight_stride+k]
			if w>.0000001:target+=matrices[joints[i*weight_stride+k]]*vertices[i]*w
		var world=skeleton.to_global(target);center+=world
		if world.y<low.y:low=world
	return {"center":center/left_paw.size(),"low":low}

func _pose(role:String,time:float)->void:
	var key:String=roles[role].clip
	anim.play(key);anim.seek(time,true);anim.pause();skeleton.force_update_all_bone_transforms()
func _play(role:String,token:int)->void:
	motion=role;generation=token;cursor=0;age=0.;_pose(role,0.)
	if role!="attack":_ring.visible=false
	if role!="stabilize":_clear_device()
func enable_engaging_review()->bool:
	if not OS.is_debug_build() or campaign_authorized:return false
	return _enable_phase()
func enable_campaign_phase()->bool:
	if not campaign_authorized or not MIRROR_SITE.CAMPAIGN_MOUNT_READY or not _authority(owner_pet,lease):return false
	return _enable_phase()
func _enable_phase()->bool:
	if not active or phase_step!=null:return false
	var step=PHASE_STEP.new()
	if not step.setup(self):return false
	phase_step=step;return true
func begin_phase_step_review()->bool:
	return phase_step!=null and phase_step.begin()
func begin_attack_review()->bool:
	if not active or not _authority(owner_pet,lease) or (phase_step!=null and phase_step.busy()):return false
	var token:int=sequence.begin_attack(owner_pet,lease)
	if token<=0:return false
	_stamp_at=Vector3.INF;_stamp_checked=false;_last_paw_gap=INF;_break_receipts.clear();_contact_started=-1.;_contact_finished=-1.
	_play("attack",token);return true

## Private visual lease only; keeps dynamic ring/device/actor invisible
## to unrelated local seats. Collision layers remain independent.
func _apply_private_layer(node:Node)->void:
	if node is VisualInstance3D:node.layers=private_render_mask
	if node is Light3D:node.light_cull_mask=private_render_mask|1
	for child in node.get_children():_apply_private_layer(child)
func set_review_render_mask(mask:int)->bool:
	if mask not in [1<<10,1<<11,1<<12,1<<13,1<<14]:return false
	private_render_mask=mask;_apply_private_layer(self);return true

func _clear_device()->void:
	if is_instance_valid(_device):_device.queue_free();_device=null
func _device_bounds(node:Node,parent:Transform3D)->AABB:
	var at=parent*(node as Node3D).transform if node is Node3D else parent
	var box=AABB()
	if node is MeshInstance3D and node.mesh!=null:box=at*node.get_aabb()
	for child in node.get_children():
		var other=_device_bounds(child,at)
		if not other.has_volume():continue
		box=box.merge(other) if box.has_volume() else other
	return box
func _show_device()->bool:
	var pack=load(DEVICE) as PackedScene
	if pack==null:return false
	var actual=pack.instantiate() as Node3D
	if actual==null:return false
	var bounds=_device_bounds(actual,Transform3D.IDENTITY)
	if not bounds.has_volume():actual.free();return false
	_device=Node3D.new();_device.name="NativeOwnedReviewTalisman"
	var scale_=0.38/bounds.size.length()
	actual.scale*=scale_;actual.position-=bounds.get_center()*scale_
	_device.add_child(actual);add_child(_device)
	_device.global_position=owner_pet.global_position+Vector3.UP*1.3
	if private_render_mask!=0:_apply_private_layer(_device)
	return true
func _line_clear(a:Vector3,b:Vector3)->bool:
	var q=PhysicsRayQueryParameters3D.create(a,b,1|8,[get_rid(),owner_pet.get_rid(),ground.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func _device_near()->bool:
	if not _authority(owner_pet,lease) or not Game.marty_disturbance.row(owner_slot).has_talisman:return false
	var distance=owner_pet.global_position.distance_to(global_position)
	if distance>2.75 or absf(owner_pet.global_position.y-global_position.y)>.6:return false
	return _line_clear(owner_pet.global_position+Vector3.UP*.7,global_position+Vector3.UP*.7)
func use_talisman_review(p:Pet)->bool:
	if not active or p!=owner_pet or not _device_near() or not _authority(p,lease):return false
	if sequence.snapshot().phase!=SEQUENCE.Phase.YIELDED:return false
	if not _show_device():return false
	var token:int=sequence.request_stabilize(p,lease,true,true)
	if token<=0:_clear_device();return false
	_play("stabilize",token)
	return true

## Pet's ordinary real slide handler requires get_hit for its native
## route. Generic NPC damage requests can never injure this actor.
func get_hit(_direction:Vector3,_force:float,_source:Node=null)->void:pass
func _real_slide(p:Pet)->bool:
	for i:int in p.get_slide_collision_count():
		var h=p.get_slide_collision(i)
		for k:int in h.get_collision_count():
			if h.get_collider(k)==self:return true
	return false
## Only the real active owner in the exact authorized encounter can use
## Super Slug's existing native X body-check, never any ordinary world NPC.
func can_body_check(p:Pet)->bool:
	return active and is_instance_valid(p) and p.who=="super_slug" and _authority(p,lease) and not p.menu_input_blocked and sequence.snapshot().phase in [SEQUENCE.Phase.READY,SEQUENCE.Phase.ATTACK] and p.global_position.distance_to(global_position)<5. and _line_clear(p.global_position+Vector3.UP*.4,global_position+Vector3.UP*.4)

## The existing Pet callbacks emit inside the actual per-move physics
## query. Independently re-read that exact native overlap/query and its
## per-target witness. An arbitrary get_hit or a stale animation never
## grants another damage epoch.
func _native_query_hits(q:PhysicsShapeQueryParameters3D)->bool:
	if q==null or not q.shape is SphereShape3D or not q.transform.origin.is_finite() or q.shape.radius<=0. or q.shape.radius>.48:return false
	for row:Dictionary in get_world_3d().direct_space_state.intersect_shape(q,32):
		if row.collider==self:return true
	return false
func _actual_sweep(p:Pet)->bool:
	if p.snow_ram_kind=="roster":
		var mv=p.moves
		if not mv.sweep_live or mv.evading or mv.clip.is_empty() or not mv.allowed(p) or not mv.contacts.has(get_rid()) or not (mv._query is PhysicsShapeQueryParameters3D):return false
		if not _native_query_hits(mv._query):return false
		return _line_clear(p.global_position+Vector3.UP*.65,mv._query.transform.origin)
	if p.snow_ram_kind=="bottle" and p.who=="casey" and is_instance_valid(p._casey_bottle) and p._casey_contacts.has(get_instance_id()):
		var k:float=p._casey_arc/p.CASEY_SWING_TIME
		if k<.17 or k>.76 or not p._casey_hit_shape is SphereShape3D:return false
		var at:Vector3=p._casey_bottle.strike_point(k)
		var q=PhysicsShapeQueryParameters3D.new();q.shape=p._casey_hit_shape;q.transform=Transform3D(Basis.IDENTITY,at);q.exclude=[p.get_rid()]
		return _native_query_hits(q) and _line_clear(p.global_position+Vector3.UP*.65,at)
	return false
func accept_player_ram(p:Node,facing:Vector3,force:float,epoch:int)->bool:
	if not active or not p is Pet or not _authority(p,lease) or p.menu_input_blocked or epoch!=p.snow_ram_epoch or epoch<=0 or not is_finite(force) or force<.89 or force>1.41 or not facing.is_finite():return false
	var deliberate=false
	match p.snow_ram_kind:
		"charge":deliberate=p.charging>0.
		"butt":deliberate=p.butt>0.
		"scoot":deliberate=p.scooting
		"glide":deliberate=p.glide>0.
		"slug_check":deliberate=p.who=="super_slug" and p.power_t<p._snow_slug_ram_until
	var swept=p.snow_ram_kind in ["roster","bottle"]
	if swept:
		if not _actual_sweep(p):return false
	elif not deliberate or not _real_slide(p):return false
	var delta=(global_position-p.global_position).slide(Vector3.UP)
	if delta.length()>(3.3 if p.snow_ram_kind=="bottle" else 2.65) or delta.length()<.01 or facing.slide(Vector3.UP).normalized().dot(delta.normalized())<.25:return false
	if not _line_clear(p.global_position+Vector3.UP*.65,global_position+Vector3.UP*.65):return false
	var token:int=sequence.accept_player_contact(p,lease,epoch,true)
	if token<=0:return false
	_actual_pet_contacts+=1
	if phase_step!=null:phase_step.cancel()
	_play("yield" if sequence.snapshot().phase==SEQUENCE.Phase.YIELDING else "recoil",token)
	return true

func _draw_ring(at:Vector3,radius:float,color:Color)->void:
	_ring.global_position=at+Vector3.UP*.045
	_ring.scale=Vector3(radius,.12,radius);_ring_material.albedo_color=color;_ring.visible=true
## Actual source marker cues use existing original local game effects.
## Spatial reach/low volume; no global Sub bus or sound on fake hit.
func _source_sound(name:String,at:Vector3,db:float,pitch:float)->void:
	if not campaign_authorized:return
	var sfx=get_node_or_null("/root/Sfx")
	if not is_instance_valid(sfx) or sfx.streams.get(name,[]).is_empty():return
	var next:int=sfx.next
	sfx.play_near(name,at,20.,db,pitch)
	if sfx.next!=next:_native_audio_events+=1
func _impact_contact()->void:
	var paw=_weighted_paw();var floor=_floor(paw.low)
	if floor.is_empty():return
	_last_paw_gap=absf(paw.low.y-floor.position.y)
	if _last_paw_gap>.025:return
	_stamp_at=Vector3(paw.center.x,floor.position.y,paw.center.z);_stamp_checked=true
	_contact_started=age
	_source_sound("boom",_stamp_at+Vector3.UP*.18,-12.,.80)
func _wave_contact(radius:float)->void:
	if not _stamp_checked or not _authority(owner_pet,lease) or owner_pet.menu_input_blocked:return
	# Native low, expanding physical overlap (actual players on ground).
	# The candidate radius and push are explicitly review parameters.
	# No hand-picked player transform or proximity-only health mutation.
	var q=PhysicsShapeQueryParameters3D.new();var shape=CylinderShape3D.new();shape.radius=radius;shape.height=.40;q.shape=shape;q.collision_mask=owner_pet.collision_layer;q.exclude=[get_rid(),ground.get_rid()]
	q.transform=Transform3D(Basis.IDENTITY,_stamp_at+Vector3.UP*.20)
	var found=false
	for row:Dictionary in get_world_3d().direct_space_state.intersect_shape(q,32):
		if row.collider==owner_pet:found=true;break
	if not found or not _line_clear(_stamp_at+Vector3.UP*.25,owner_pet.global_position+Vector3.UP*.25):return
	if not sequence.accept_beast_contact(owner_pet,lease,generation,true):return
	var direction=(owner_pet.global_position-_stamp_at).slide(Vector3.UP).normalized()
	if direction.length_squared()<.001:direction=Vector3.FORWARD
	var remaining:int=player_health-1
	if remaining<=0:
		if not owner_pet.die(direction*_push,true,"niu_mirror_review"):return
		player_health=0;_physical_strikes+=1;abort_review();return
	player_health=remaining;_physical_strikes+=1
	owner_pet.set_injury_health(remaining,HEALTH_SOURCE);owner_pet.gusted(direction,_push)
## An actual authored stamped contact can disturb only the current
## mirror's known copied breakaway structures. A real low overlap MUST
## touch their native collider and a native unobstructed ray must hit
## the same body. No caller-selected building ID or ordinary-world edits.
func _wave_breakaway(radius:float)->void:
	if not _stamp_checked or not _authority(owner_pet,lease) or not sequence.snapshot().contact_open:return
	var room=ground.get_parent()
	if not is_instance_valid(room) or room.get_script()!=MIRROR_SITE or room.native_ground!=ground:return
	var query=PhysicsShapeQueryParameters3D.new();var shape=CylinderShape3D.new();shape.radius=radius;shape.height=.40;query.shape=shape;query.collision_mask=1|8;query.exclude=[get_rid(),ground.get_rid(),owner_pet.get_rid()]
	query.transform=Transform3D(Basis.IDENTITY,_stamp_at+Vector3.UP*.20)
	var space=get_world_3d().direct_space_state
	for row:Dictionary in space.intersect_shape(query,32):
		var body=row.collider as StaticBody3D
		if not is_instance_valid(body):continue
		var house:Node=body
		while house!=null and house.get_parent()!=room:house=house.get_parent()
		if house==null or not String(house.name) in MIRROR_SITE.REVIEW_BREAKABLE or _break_receipts.has(house.name):continue
		# A root origin can sit outside a collider, so try actual native
		# collision child centres, never a guessed world landmark.
		var target_hit=false
		for shape_node in body.find_children("*","CollisionShape3D",true,false):
			if not shape_node is CollisionShape3D:continue
			var toward:Vector3=shape_node.global_position
			var f:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(_stamp_at+Vector3.UP*.22,Vector3(toward.x,_stamp_at.y+.22,toward.z),1|8,[get_rid(),ground.get_rid(),owner_pet.get_rid()]))
			if not f.is_empty() and f.collider==body:target_hit=true;break
		if not target_hit:continue
		_break_receipts[house.name]=house
		_break_confirmed.call_deferred(room,house,generation)
func _break_confirmed(room:Node,house:Node,token:int)->void:
	if not active or token!=generation or not _stamp_checked or not _authority(owner_pet,lease) or not is_instance_valid(room) or not is_instance_valid(house) or house.get_parent()!=room or room!=ground.get_parent() or _break_receipts.get(house.name)!=house:return
	var id:String=house.name
	var debris:Node3D=room.campaign_break_building(id,self,house,token) if campaign_authorized else room.review_break_building(id)
	if is_instance_valid(debris):_actual_breakaways+=1

func authorizes_campaign_break(room:Node,house:Node,token:int)->bool:
	return campaign_authorized and active and token==generation and _stamp_checked and _authority(owner_pet,lease) and is_instance_valid(room) and is_instance_valid(house) and room==ground.get_parent() and house.get_parent()==room and _break_receipts.get(house.name)==house
## Opaque receipt exists only after exact native seal event with current
## owner/device/reach/LOS and live realm lease. No arbitrary ID or slot.
func _make_niu_receipt()->void:
	if not active or not _authority(owner_pet,lease) or not _device_near() or not sequence.snapshot().complete_review or _sealed_receipt!=null:return
	_sealed_receipt=RefCounted.new();_sealed_generation=generation;_sealed_sequence_generation=int(sequence.snapshot().generation)
	# Debug native review never writes the actual Game ledger.
	if campaign_authorized and MIRROR_SITE.CAMPAIGN_MOUNT_READY:
		if Game.marty_disturbance.record_verified_niu(self,owner_pet,lease,_sealed_receipt):
			_awarded=true;Game.wallet_changed.emit(owner_slot)
			var guide_runtime=main.get_node_or_null("MartyDisturbanceRuntime")
			if is_instance_valid(guide_runtime):guide_runtime._note(owner_pet,"Niu Hu stabilized. Four disturbances remain. Return through the dimensional tear.")
func sealed_receipt_for_disposable_fixture()->RefCounted:
	return _sealed_receipt if OS.is_debug_build() and not campaign_authorized else null
func is_campaign_receipt_authorized(p:Node,token_lease:RefCounted)->bool:
	return campaign_authorized and MIRROR_SITE.CAMPAIGN_MOUNT_READY and active and not _awarded and _authority(p,token_lease) and sequence.snapshot().complete_review and _device_near()
func consume_verified_niu_receipt(p:Node,token_lease:RefCounted,token:RefCounted)->String:
	if not active or not is_instance_valid(token) or token!=_sealed_receipt or generation!=_sealed_generation or int(sequence.snapshot().generation)!=_sealed_sequence_generation or not sequence.snapshot().complete_review or not _authority(p,token_lease) or not _device_near():return ""
	_sealed_receipt=null
	return "niu_hu_crushing_chasm"

func _marker(name:String)->void:
	match name:
		"telegraph":
			var foot=_weighted_paw();var f=_floor(Vector3(foot.center.x,global_position.y,foot.center.z))
			if not f.is_empty():_draw_ring(f.position,_ring_max,Color(.66,.25,.85,.32))
		"contact_on":_impact_contact()
		"contact_off":
			if _stamp_checked:_wave_contact(_ring_max);_wave_breakaway(_ring_max)
			_contact_finished=age;_ring.visible=false
	var valid_device:bool=_device_near() if motion=="stabilize" else false
	if not sequence.accept_marker(owner_pet,lease,generation,name,valid_device):
		if motion=="stabilize" and sequence.snapshot().phase==SEQUENCE.Phase.YIELDED:
			_pose("yield",float(roles.yield.seconds));motion="";_clear_device()
		return
	_marker_count+=1
	if name=="seal_complete":_make_niu_receipt()
	if name in ["recover","settle","yield_hold","seal_complete"]:
		motion="";_ring.visible=false;_clear_device()
func _physics_process(dt:float)->void:
	if not active:return
	if not _authority(owner_pet,lease):abort_review();return
	if phase_step!=null:phase_step.tick(dt)
	if motion.is_empty():return
	var role:String=motion
	var row:Dictionary=roles[role]
	var target:float=minf(age+dt,float(row.seconds))
	# Evaluate exact native animation position BEFORE authoring each event.
	# Do not trigger damage from a guessed animation name or elapsed task.
	while motion==role and cursor<row.markers.size() and float(row.markers[cursor][1])<=target+.000001:
		var mark:Array=row.markers[cursor];cursor+=1
		age=float(mark[1]);_pose(role,age);_marker(mark[0])
	if motion!=role:return
	age=target;_pose(role,age)
	if is_instance_valid(_device):_device.global_position=owner_pet.global_position+Vector3.UP*1.3;_device.rotate_y(dt*2.)
	if role=="attack" and _stamp_checked and sequence.snapshot().contact_open:
		var progress=clampf((age-_contact_started)/.16,0.,1.)
		var radius=lerpf(.24,_ring_max,progress)
		_draw_ring(_stamp_at,radius,Color(.22,.95,.58,.75));_wave_contact(radius);_wave_breakaway(radius)

func abort_review()->void:
	if not active:return
	if phase_step!=null:phase_step.cancel()
	sequence.abort(owner_pet,lease);active=false;motion="";collision_layer=0;_sealed_receipt=null;_break_receipts.clear();_clear_device()
	if is_instance_valid(_ring):_ring.visible=false
	if is_instance_valid(owner_pet):owner_pet.clear_injury_health(HEALTH_SOURCE)
func snapshot()->Dictionary:
	return {"sequence":sequence.snapshot() if sequence!=null else {},"owner_hp":player_health,"actual_beast_hits":_physical_strikes,"actual_pet_contacts":_actual_pet_contacts,"actual_breakaways":_actual_breakaways,"native_markers":_marker_count,"real_stamp_gap":_last_paw_gap,"stamp_origin":_stamp_at,"role":motion,"age":age,"active":active,"device_visible":is_instance_valid(_device),"awarded":_awarded,"native_audio_events":_native_audio_events}
