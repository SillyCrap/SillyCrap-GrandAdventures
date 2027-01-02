extends Node3D
## One fruit, one owning view and one physical seed. Not a timed Powers buff.
const Acting := preload("res://scripts/visual/jui_acting.gd")
const RANGE := 28.
const SPEED := 26.
const RADIUS := .038
const SOLID := 1 | 8 | (1 << 22) # ground, structures and dungeon solids
var main
var pet
var camera: Camera3D
var remote_owner:=false
var launch_serial:=0
var _waiting_ray_since:=-1
var sight: Sight
var age := 0.
var fire_at := Acting.FIRE
var requested := false
var fired := false
var direction := Vector3.ZERO
var travel := 0.
var seed: ShapeCast3D
var _receiver: Object
var _done := false


class Sight:
	extends Control
	var left := 1.
	var action_hint := "SPIT"

	func _draw() -> void:
		var c := size*.5
		var r := clampf(size.y*.029,10.,23.)
		var ink := Color("371b27")
		var gold := Color("ffb533")
		draw_arc(c,r,-PI*.5,PI*1.5,48,ink,5.,true)
		draw_arc(c,r,-PI*.5,PI*(2.*left-.5),48,gold,3.,true)
		for i in 4:
			var axis := Vector2.RIGHT.rotated(i*PI*.5)
			draw_line(c+axis*r*.6,c+axis*r*1.23,ink,5.,true)
			draw_line(c+axis*r*.6,c+axis*r*1.23,Color.WHITE,2.,true)
		draw_circle(c,3.,ink)
		draw_circle(c,1.7,Color.WHITE)
		var font := ThemeDB.fallback_font
		var pos := c+Vector2(-85.,r+21.)
		draw_string_outline(font,pos,action_hint,HORIZONTAL_ALIGNMENT_CENTER,170.,14,4,ink)
		draw_string(font,pos,action_hint,HORIZONTAL_ALIGNMENT_CENTER,170.,14,Color.WHITE)


# Stock offline path and same-build resident authoritative host only.
static func offline(world) -> bool:
	if not is_instance_valid(world) or world.get("guest")!=false or not world.has_method("player"):return false
	var net=world.get("net")
	return net==null or net.mode==0


static func available(world)->bool:
	if offline(world):return true
	if not is_instance_valid(world) or world.get("guest")!=false:return false
	var n=world.get("net")
	return n is Node and n.has_method("spicy_host_ready") and n.spicy_host_ready()

static func _seat(world,p,permit_stale_remote:=false):
	if not available(world) or not world.is_playing() or world.get("in_cutscene")==true:return null
	if not is_instance_valid(p) or not p.is_inside_tree() or p.get_tree().paused or p.is_queued_for_deletion():return null
	if not p.controlled or p.bubble_visit or p.dozing or p.pancake or p.menu_input_blocked or not p.can_return_to_checkpoint() or p.power!="":return null
	if p.has_meta("opening_lan_hold") or p.has_meta("two_spoons_custody") or p._on_ride_surface(p):return null
	if not is_instance_valid(p.face_pose) or not Acting.PROFILES.has(p.who) or p.face_pose._protected():return null
	for s in world.players:
		if s.pet!=p or s.leaving:continue
		if world.has_method("ferry_input_blocked") and world.ferry_input_blocked(s.slot):return null
		if world.player(s.slot)!=s or (world.has_method("menu_for") and world.menu_for(s.slot)!=null):return null
		if s.remote:
			var n=world.get("net")
			if not n is Node or not n.has_method("spicy_remote_lease_valid") or not n.spicy_remote_lease_valid(p):return null
			if not permit_stale_remote and not n.spicy_remote_ray(p).is_normalized():return null
			return s
		if not is_instance_valid(s.get("view")) or not s.view.is_visible_in_tree():return null
		if not s.view.size.is_finite() or minf(s.view.size.x,s.view.size.y)<=0.:return null
		if not is_instance_valid(s.get("cam")) or not is_instance_valid(s.get("vp")):return null
		if not s.cam.active or s.cam.menu_input_blocked or s.cam.target!=p:return null
		var c:Camera3D=s.cam.cam
		if not is_instance_valid(c) or not c.is_inside_tree() or not c.is_current() or c.get_viewport()!=s.vp:return null
		if not c.global_transform.is_finite() or c.get_world_3d()!=p.get_world_3d():return null
		var screen:Vector2=s.vp.get_visible_rect().size
		if minf(screen.x,screen.y)<=0. or not c.project_ray_normal(screen*.5).is_normalized():return null
		return s
	return null


static func start(p,world) -> bool:
	var seat=_seat(world,p)
	if seat==null or p.has_node("SpicyJui") or p.charging>0. or p.winding:return false
	var shot=load("res://scripts/spicy_jui.gd").new()
	shot.name="SpicyJui"
	shot.main=world
	shot.pet=p
	shot.remote_owner=seat.remote
	shot.launch_serial=Time.get_ticks_usec()
	if not seat.remote:shot.camera=seat.cam.cam
	p.add_child(shot)
	if not seat.remote:
		shot.sight=make_sight(seat.view,world,seat)
		shot.sight.hide()
	p.face_pose.chew(true,true)
	preload("res://scripts/jui_foley.gd").eating(p,p.face_pose,true)
	return true


static func make_sight(view:Control,world=null,seat=null)->Sight:
	var result:=Sight.new()
	var label:=preload("res://scripts/ui/context_interaction_prompt.gd").seat_binding_label(world,seat,"action")
	if not label.is_empty():result.action_hint=label+" · SPIT"
	result.name="SpicyAim"
	result.mouse_filter=Control.MOUSE_FILTER_IGNORE
	view.add_child(result,true)
	result.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return result

func steer(inp: Dictionary) -> Dictionary:
	if _done or fired:return inp
	if age>=Acting.AIM and inp.get("action",false):requested=true
	inp.action=false
	inp.action_held=false
	inp.signature=false
	# Footwork is additive on the skeleton. Preserve jump, glide, flight
	# and airborne steering. Never move the collision body to fake a step.
	if pet.is_on_floor():inp.move=Vector3.ZERO
	return inp


func _physics_process(dt:float) -> void:
	if _done:return
	var seat=_seat(main,pet,remote_owner and not fired)
	if seat==null or seat.remote!=remote_owner or (not remote_owner and (seat.cam.cam!=camera or (not fired and (not is_instance_valid(sight) or sight.get_parent()!=seat.view)))):
		cancel()
		return
	# Loading the hot berry's guest visual rig can delay input briefly.
	# Pause the authoritative aim clock without firing from stale data;
	# a real menu/leave/swap or prolonged absence cancels immediately/soon.
	if remote_owner and not fired and not main.net.spicy_remote_ray(pet).is_normalized():
		if _waiting_ray_since<0:_waiting_ray_since=Time.get_ticks_msec()
		if Time.get_ticks_msec()-_waiting_ray_since>1500:cancel()
		return
	_waiting_ray_since=-1
	age+=dt
	var face=pet.face_pose
	face.heat_clock=age
	if not fired:
		if face.action!="spicy" or not is_instance_valid(face.snack) or not face.snack.visible:
			cancel()
			return
		var ray:Vector3
		var origin:Vector3
		if remote_owner:
			# Host-owned mouth origin; the remote peer only supplies a bounded
			# viewing direction. Never accept a target, position or hit RPC.
			ray=main.net.spicy_remote_ray(pet)
			origin=face.snack.last_lip
		else:
			var center:Vector2=camera.get_viewport().get_visible_rect().size*.5
			ray=camera.project_ray_normal(center)
			origin=camera.project_ray_origin(center)
		var flat:=ray.slide(Vector3.UP)
		if flat.length_squared()>.0001:
			face.aim_yaw=atan2(flat.x,flat.z)
			if pet.is_on_floor():pet.facing=flat.normalized()
		face.aim_pitch=clampf(asin(clampf(ray.y,-1.,1.)),-.54,.54)
		if requested:fire_at=minf(fire_at,age+.095)
		face.spit_at=fire_at
		if is_instance_valid(sight):
			sight.visible=age>=Acting.AIM
			sight.left=clampf((fire_at-age)/(Acting.FIRE-Acting.AIM),0.,1.)
			sight.queue_redraw()
		if age>=fire_at:_launch(origin,ray,face.snack.last_lip)
		return
	if age>=fire_at+Acting.RECOVER:face.stop_spicy()
	if is_instance_valid(seed):_fly(dt)
	if not is_instance_valid(seed) and age>=fire_at+Acting.RECOVER:cancel()


func _launch(origin:Vector3,ray:Vector3,mouth:Vector3) -> void:
	if not mouth.is_finite() or not origin.is_finite() or not ray.is_normalized():
		cancel()
		return
	fired=true
	_remove_sight()
	# Crosshair selects a point, never a target. The sweep starts at the
	# posed mouth, so a low wall can block a clear over-shoulder view.
	var goal:=origin+ray*(RANGE+origin.distance_to(mouth))
	var q:=PhysicsRayQueryParameters3D.create(origin,goal,SOLID,[pet.get_rid()])
	q.hit_from_inside=true
	var hit:=get_world_3d().direct_space_state.intersect_ray(q)
	if hit:goal=hit.position
	direction=mouth.direction_to(goal)
	if direction.dot(ray)<=0.:return
	seed=ShapeCast3D.new()
	var hull:=SphereShape3D.new()
	hull.radius=RADIUS
	seed.shape=hull
	seed.enabled=false
	seed.exclude_parent=false
	seed.collision_mask=SOLID
	seed.add_exception(pet)
	seed.top_level=true
	add_child(seed)
	seed.global_position=mouth
	make_seed_art(seed,direction)
	if not preload("res://scripts/jui_foley.gd").seed_spit(mouth):
		Sfx.play("whoosh",mouth,-4.,1.65)


# Reusable visual model; only the authoritative owner creates ShapeCast.
static func make_seed_art(parent:Node3D, direction:Vector3)->Node3D:
	# A toasted kernel with a hot gold streak, scaled independently of the cast.
	var art:=Node3D.new()
	parent.add_child(art)
	art.look_at(parent.global_position+direction,Vector3.RIGHT if absf(direction.y)>.99 else Vector3.UP)
	for i in 2:
		var part:=MeshInstance3D.new()
		var ball:=SphereMesh.new()
		ball.radial_segments=10
		ball.rings=5
		part.mesh=ball
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color("602718") if i==0 else Color("ffad2a")
		if i==1:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		part.material_override=mat
		part.scale=Vector3(.11,.078,.163) if i==0 else Vector3(.053,.044,.34)
		part.position.z=0. if i==0 else .20
		art.add_child(part)
	return art

func network_row()->Array:
	if _done or not is_instance_valid(pet) or launch_serial<=0:return []
	var f=pet.face_pose
	var point:Vector3=seed.global_position if is_instance_valid(seed) else Vector3.ZERO
	return [pet.char_name,launch_serial,age,fire_at,f.aim_yaw,f.aim_pitch,fired,is_instance_valid(seed),point,direction]

func _fly(dt:float) -> void:
	var step:=minf(SPEED*dt,RANGE-travel)
	seed.target_position=direction*step
	seed.force_shapecast_update()
	if seed.is_colliding():
		# ShapeCast reports the first time of impact. A solid wins ties.
		var body=seed.get_collider(0)
		if seed.get_collision_count()==1 and body is Node and body.is_in_group("snow_ambush_enemy"):
			var director=body.get("controller")
			if is_instance_valid(director) and director.has_method("accept_player_seed"):
				_receiver=body
				director.accept_player_seed(body,self)
				_receiver=null
		Sfx.play("pop",seed.get_collision_point(0),-3.,1.4)
	else:
		seed.global_position+=direction*step
		travel+=step
		if travel<RANGE and age-fire_at<RANGE/SPEED+.05:return
	seed.queue_free()
	seed=null


# The encounter may redeem this exact swept contact once, synchronously.
func claim(actor,director) -> bool:
	if _done or not fired or actor==null or _receiver!=actor or actor.controller!=director:return false
	if get_parent()!=pet or pet.get_node_or_null("SpicyJui")!=self or _seat(main,pet)==null:return false
	_receiver=null
	return true


func _remove_sight() -> void:
	if is_instance_valid(sight):
		sight.hide()
		sight.queue_free()
		sight=null


func _cleanup() -> void:
	if _done:return
	_done=true
	_remove_sight()
	if is_instance_valid(pet) and is_instance_valid(pet.face_pose):pet.face_pose.stop_spicy()


func cancel() -> void:
	_cleanup()
	queue_free()


func _notification(what:int) -> void:
	if what==NOTIFICATION_PAUSED and is_inside_tree():cancel()


func _exit_tree() -> void:
	_cleanup()
