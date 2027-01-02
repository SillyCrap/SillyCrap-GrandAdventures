extends RefCounted
## One paid second press. Movement belongs to the host. A guest can
## recognize the private pose by its normal animation name, but cannot
## add impulse, reset a fall, or play the launch sound.
const TURN_TIME := .76
const GUST_TIME := .15
const GUST_BOOST := 4.1
const SINK := 2.14
const SPEED := 9.8
const TURN_RATE := 3.5
var coat: bool
var clip: String
var age := -1.
var bank := 0.
var _tuck := 1.
var _fold := 0.
var _floor_probe: KinematicCollision3D


func _init(player: AnimationPlayer, dog: bool) -> void:
	coat = dog
	if dog:_floor_probe = KinematicCollision3D.new()
	var key := "coat_glide" if coat else "chime_turn"
	clip = "sky/"+key
	# Use the rig's airborne silhouette as the base. One sampled pose,
	# no new keys on the shared NPC library, no looping of the takeoff.
	if not coat:_carry_cane(player)
	var source := player.get_animation("air")
	var pose := Animation.new()
	pose.loop_mode = Animation.LOOP_LINEAR
	for i in source.get_track_count():
		var kind := source.track_get_type(i)
		if kind not in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D,Animation.TYPE_SCALE_3D]:continue
		if source.track_get_key_count(i)==0:continue
		var track := pose.add_track(kind)
		pose.track_set_path(track,source.track_get_path(i))
		var mid := source.length*.5
		match kind:
			Animation.TYPE_ROTATION_3D:pose.rotation_track_insert_key(track,0.,source.rotation_track_interpolate(i,mid))
			Animation.TYPE_POSITION_3D:pose.position_track_insert_key(track,0.,source.position_track_interpolate(i,mid))
			Animation.TYPE_SCALE_3D:pose.scale_track_insert_key(track,0.,source.scale_track_interpolate(i,mid))
	var library := AnimationLibrary.new()
	library.add_animation(key,pose)
	player.add_animation_library("sky",library)


# The stock air clip tucks the cane *behind* her spine. Hold her own
# neutral grip through the fall. Correct the base before sampling the
# turn so blends to and from a normal jump never cross the torso.
static func _carry_cane(player: AnimationPlayer) -> void:
	var library := player.get_animation_library(&"").duplicate() as AnimationLibrary
	var source := library.get_animation("air").duplicate() as Animation
	var neutral := library.get_animation("idle")
	for i in source.get_track_count():
		if source.track_get_type(i)!=Animation.TYPE_ROTATION_3D:continue
		var path := source.track_get_path(i)
		if path.get_concatenated_subnames() not in [&"upperarm.R",&"forearm.R",&"hand_cane.R",&"cane.prop"]:continue
		var track := neutral.find_track(path,Animation.TYPE_ROTATION_3D)
		if track<0:continue
		var hold := neutral.rotation_track_interpolate(track,0.)
		for k in source.track_get_key_count(i):source.track_set_key_value(i,k,hold)
	library.remove_animation("air")
	library.add_animation("air",source)
	player.remove_animation_library(&"")
	player.add_animation_library(&"",library)


func clear() -> void:
	age = -1.
	bank = 0.
	_tuck = 1.
	_fold = 0.


func gliding() -> bool:
	return coat and age >= 0.


func spread() -> float:
	# Presentation only. Neither banking nor the final tuck affects speed.
	return _fold if age<0. else smoothstep(.035,.27,age)*_tuck


func fold(dt: float) -> void:
	_fold = move_toward(spread(),0.,dt/.12)
	age = -1.
	bank = move_toward(bank,0.,dt/.12)


func approach(body: CharacterBody3D) -> void:
	# Bring the paws in just ahead of a landing on the actual surface.
	# A test sweep cannot move the body or alter its slide contacts.
	_tuck = 1.
	if body.velocity.y<=0. and body.test_move(body.global_transform,Vector3.DOWN*.42,_floor_probe):
		if _floor_probe.get_normal().y>=cos(body.floor_max_angle):
			_tuck = smoothstep(.015,.41,_floor_probe.get_travel().length())


func begin(body: CharacterBody3D) -> void:
	clear()
	age = 0.
	body._fx("whoosh",-13. if coat else -11.,.84 if coat else 1.27)
	if not coat:
		var sound := body.get_node_or_null("/root/Sfx")
		if sound:
			var sk: Skeleton3D = body.rig.sk
			var hook := sk.find_bone(&"chime.hang")
			var at := sk.to_global(sk.get_bone_global_pose(hook).origin)
			sound.play_stream(Folk.voice("chime"),at,-9.,1.16)


func present(current: String, dt: float) -> void:
	if coat and current=="air" and (gliding() or _fold>0.):
		fold(dt)
		return
	if current != clip:
		clear()
		return
	if age<0.:
		clear()
		age = 0.
	else:
		age += dt


func step(body: CharacterBody3D, stick: Vector3, held: bool, dt: float) -> void:
	if age < 0.:
		if _fold>0.:fold(dt)
		return
	if coat:
		if not held:
			fold(dt)
			return
		var turn := 0.
		if stick.length_squared() > .04:
			var angle: float = body.facing.signed_angle_to(stick.normalized(),Vector3.UP)
			turn = clampf(angle,-TURN_RATE*dt,TURN_RATE*dt)
			body.facing = body.facing.rotated(Vector3.UP,turn).normalized()
		bank = lerpf(bank,turn/(TURN_RATE*dt),1.-exp(-9.*dt))
	else:
		# Integrate only the elapsed part of the pulse, including the last
		# partial tick. Holding jump cannot sustain or repeat the gust.
		var portion := clampf(GUST_TIME-age,0.,dt)
		body.velocity.y += GUST_BOOST*portion/GUST_TIME
	age += dt
	if not coat and age >= TURN_TIME:clear()
