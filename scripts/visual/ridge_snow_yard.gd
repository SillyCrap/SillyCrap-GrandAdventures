extends Node3D
## Local snow-yard gag, well away from the patrol porch and through trail.
## Two unnamed patrons reuse the rat-kid rig. No gameplay body or extra loot.
const MODEL := "res://assets/models/folk/ratkid.glb"
const CENTER := Vector3(-7.25,0,4.77)
const KEEP := 31.0
const WAKE := 26.0
var land: Node3D
var snowman: Node3D
var patrol_lane: Node3D
var cart_active:=false
var _cart_clear:Array[float]=[0.,0.]
var _kids: Array[Node3D] = []
var _anim: Array[AnimationPlayer] = []
var _clip: Array[StringName] = []
var _clock := 0.0
var _scan := 0.0
var _reset_left := 0.0
var _first := true
var _replica_knocked:=-1

static func install(outpost: Node3D, high: Node3D) -> Node3D:
	var yard := new()
	yard.name = "RidgeSnowYard"
	yard.add_to_group(&"lan_police_state")
	yard.land = high
	outpost.add_child(yard)
	return yard


func _process(dt: float) -> void:
	_scan -= dt
	var main = get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if main!=null and main.guest:
		if snowman!=null:
			_clock=fposmod(_clock+dt,30.)
			for i in _kids.size():_pose(i)
		return
	if _scan <= 0.0:
		_scan = .28
		var close := _near(main,WAKE if snowman==null else KEEP)
		if close and snowman==null:
			_wake()
		elif not close and snowman!=null:
			_sleep()
	if snowman==null:
		return
	if _reset_left > 0.0:
		_reset_left -= dt
	elif snowman.progress < 1.0:
		if can_work():snowman.work(dt*.195)
	elif main:
		_check_contact(main)
	_clock = fposmod(_clock+dt, 30.0)
	for i in _kids.size():
		_pose(i)


func _near(main, reach: float) -> bool:
	if main==null or main.guest:
		return false
	var at := _seat(CENTER)
	for slot in main.players:
		if slot.leaving or not is_instance_valid(slot.pet):
			continue
		if slot.pet.controlled and not slot.pet.puppet and slot.pet.global_position.distance_squared_to(at) < reach*reach:
			return true
	return false


func _wake() -> void:
	var scene := load(MODEL) as PackedScene
	if scene==null:
		return
	for i in 2:
		var kid := scene.instantiate() as Node3D
		var arr := kid.find_children("*","AnimationPlayer",true,false)
		var anim := arr[0] as AnimationPlayer if not arr.is_empty() else null
		if anim==null or not anim.has_animation(&"walk") or not anim.has_animation(&"act"):
			kid.free()
			_sleep()
			return
		kid.name = "YardKid%d" % (i+1)
		kid.scale = Vector3.ONE * (.69 if i==0 else .62)
		for mi: MeshInstance3D in kid.find_children("*","MeshInstance3D",true,false):
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(kid)
		_kids.append(kid)
		_anim.append(anim)
		_clip.append(&"")
	snowman = Snowman.new().build(Vector3.ZERO)
	snowman.name = "YardSnowman"
	# Decorative, shared between views. The hub snowman retains its own body.
	snowman.body.collision_layer = 0
	snowman.body.collision_mask = 0
	for ball in snowman.balls:
		ball.mesh.radial_segments = 16
		ball.mesh.rings = 8
	add_child(snowman)
	snowman.global_position = _seat(CENTER)
	snowman.rotation.y = .62
	# Start part-built so arrival and a screenshot can see what they're shaping.
	snowman.work(.66 if _first else .92)
	_first = false
	_reset_left = 0.0
	for i in _kids.size():
		_pose(i)


func _sleep() -> void:
	for k in _kids:
		remove_child(k)
		k.queue_free()
	_kids.clear()
	_cart_clear=[0.,0.]
	_anim.clear()
	_clip.clear()
	if is_instance_valid(snowman):
		remove_child(snowman)
		snowman.queue_free()
	snowman = null


func _seat(p: Vector3) -> Vector3:
	var w := to_global(p)
	w.y=maxf(land.land_face_y(w.x,w.z),patrol_lane.floor_at(w) if is_instance_valid(patrol_lane) else -INF)+.035
	return w


func _pose(i: int) -> void:
	var cycle := fposmod(_clock + float(i)*2.13, 6.0)
	var work: bool = snowman.progress < 1.0 and _reset_left <= 0.0 and can_work()
	var side := -1.0 if i==0 else 1.0
	var outer := CENTER + Vector3(side*1.64,0,-.35 if i==0 else .62)
	var inner := CENTER + Vector3(side*.79,0,.11 if i==0 else .45)
	var desired: StringName = &"idle"
	var t := .65
	if work:
		t = smoothstep(.55,1.67,cycle)*(1.0-smoothstep(3.77,4.97,cycle))
		if cycle > 1.67 and cycle < 3.77: desired = &"act"
		elif (cycle > .55 and cycle < 1.67) or (cycle > 3.77 and cycle < 4.97): desired = &"walk"
	var kid := _kids[i]
	if is_instance_valid(patrol_lane):
		# Both kids stay on the inner refuge, well inside the wagon track.
		var refuge := Vector3(-149.65 if i==0 else -151.0,0,-525.0)
		var nearer := Vector3(-148.66 if i==0 else -149.02,0,-525.97 if i==0 else -526.03)
		var safe:bool=patrol_lane.rebuild_safe(snowman.global_position)
		_cart_clear[i]=move_toward(_cart_clear[i],1.0 if safe else 0.,.11)
		var world:=refuge.lerp(nearer,t*_cart_clear[i])
		world.y=patrol_lane.floor_at(world)+.035
		kid.global_position=world
	else:
		kid.global_position = _seat(outer.lerp(inner,t))
	var toward := snowman.global_position-kid.global_position
	kid.global_rotation = Vector3(0,atan2(toward.x,toward.z),0)
	if _clip[i]!=desired or (desired==&"act" and not _anim[i].is_playing()):
		_clip[i]=desired
		_anim[i].play(desired,.18,1.03 if i==0 else .90)


func _check_contact(main) -> void:
	for slot in main.players:
		if slot.leaving or not is_instance_valid(slot.pet):
			continue
		var p = slot.pet
		if slot.remote:
			var net=main.get("net")
			if not is_instance_valid(net) or not net.has_method("snow_remote_ready") or not net.snow_remote_ready(slot.slot):continue
		if not p.controlled or p.puppet or p.fainted or p.global_position.distance_squared_to(snowman.global_position) >= 1.83:
			continue
		if p.charging > 0.0 or p.butt > 0.0 or (p.power_t-p.last_action_t < .15):
			snowman.knock_down()
			_reset_left = 1.15
			return


func crush_from_patrol() -> bool:
	if not is_instance_valid(snowman) or snowman.progress<.99 or _reset_left>0.:return false
	snowman.knock_down()
	_reset_left=1.15
	return true


func can_work()->bool:
	return not is_instance_valid(patrol_lane) or not is_instance_valid(snowman) or patrol_lane.rebuild_safe(snowman.global_position)

func police_network_key()->String:
	return "ridge_yard"

func police_network_anchor()->Vector3:
	return _seat(CENTER)

func police_network_state()->Array:
	return [is_instance_valid(snowman),snowman.progress if is_instance_valid(snowman) else 0.,_reset_left,_clock,snowman.knocked if is_instance_valid(snowman) else 0]

func apply_police_network_state(row:Array)->void:
	var main=get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if main==null or not main.guest or row.size()!=5 or not row[0] is bool or not row[4] is int:return
	for i in [1,2,3]:
		if not (row[i] is float or row[i] is int) or not is_finite(float(row[i])):return
	if not row[0]:clear_police_network_state();return
	if snowman==null:_wake()
	if not is_instance_valid(snowman):return
	if _replica_knocked>=0 and int(row[4])>_replica_knocked:snowman.knock_down()
	_replica_knocked=int(row[4])
	snowman.progress=clampf(float(row[1]),0.,1.);snowman._shape()
	_reset_left=clampf(float(row[2]),0.,2.)
	_clock=fposmod(float(row[3]),30.)
	for i in _kids.size():_pose(i)

func clear_police_network_state()->void:
	_replica_knocked=-1
	if snowman!=null:_sleep()
