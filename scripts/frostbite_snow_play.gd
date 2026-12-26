extends Node3D
## Two young penguins play catch beside the monastery. Scenic only:
## no body, gameplay effect, network actor ID, or interaction.
const MODEL := "res://assets/models/folk/walter.glb"
const POCKETS := [
	[Vector2(-70.35,-763.30),Vector2(-67.75,-763.95)],
	[Vector2(-69.0,-762.30),Vector2(-66.5,-763.05)],
]
const TURN := 2.48
const SEND := .82
const CATCH := 1.50
var actors: Array[Node3D] = []
var feet: Array[Vector3] = []
var anims: Array[AnimationPlayer] = []
var active := false
var ready_yard := false
var catches := 0
var thrower := 0
var time := 0.0
var range_update := 0.0
var ball: MeshInstance3D
var puff: CPUParticles3D
var _game
var _caught := false
var _radius := 41.0

func _ready() -> void:
	name = "FrostbiteSnowballYard"
	hide()
	set_process(false)
	var tree := get_tree()
	await tree.physics_frame
	await tree.physics_frame
	if not is_inside_tree():
		return
	_game = tree.root.get_node_or_null("Main")
	if not is_instance_valid(_game):
		return
	_radius = 26.0 if OS.has_feature("mobile") or _game.force_mobile_budget else 41.0
	var space := get_world_3d().direct_space_state
	for pair: Array in POCKETS:
		var surveyed := _fit(space,pair[0],pair[1])
		if surveyed.size() == 2:
			for at: Vector3 in surveyed:
				feet.append(to_local(at))
			break
	if feet.size() != 2:
		return
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color("#e4f2f8")
	snow.roughness = .96
	ball = MeshInstance3D.new()
	ball.name = "SharedSnowball"
	ball.mesh = _snow_mesh(.115,12,5,snow)
	ball.visibility_range_end = _radius+8.
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	_make_puff(snow)
	ready_yard = true
	set_process(true)


func _wake_cast()->void:
	if not actors.is_empty():return
	var scene:=load(MODEL) as PackedScene
	if scene==null:return
	for i in 2:
		var child := scene.instantiate() as Node3D
		child.name = "SnowballChick%d" % (i+1)
		child.position = feet[i]
		child.scale = Vector3.ONE * (.62 if i == 0 else .53)
		var d := feet[1-i]-feet[i]
		child.rotation.y = atan2(d.x,d.z)
		add_child(child)
		actors.append(child)
		for mesh in child.find_children("*","GeometryInstance3D",true,false):
			mesh.visibility_range_end = _radius+8.0
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for player in child.find_children("*","AnimationPlayer",true,false):
			for clip: StringName in [&"idle",&"Idle",&"stand",&"sit"]:
				if player.has_animation(clip):
					player.play(clip)
					anims.append(player)
					break
			player.active = false

func _release_cast()->void:
	anims.clear()
	for actor:Node3D in actors:actor.free()
	actors.clear()


static func _fit(space: PhysicsDirectSpaceState3D,a: Vector2,b: Vector2) -> PackedVector3Array:
	var first := Vector3.INF
	var last := Vector3.INF
	var low := INF
	var high := -INF
	for u in 7:
		var spot := a.lerp(b,float(u)/6.)
		for dz: float in [-.32,0.,.32]:
			var q := Vector3(spot.x,preload("res://scripts/frostbite_monastery_plan.gd").Y,spot.y+dz)
			var floor := PhysicsRayQueryParameters3D.create(q+Vector3.UP*.72,q-Vector3.UP*.76,1)
			var hit := space.intersect_ray(floor)
			if hit.is_empty() or hit.normal.y < .94:
				return PackedVector3Array()
			var at: Vector3 = hit.position
			low = minf(low,at.y)
			high = maxf(high,at.y)
			var air := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.10,at+Vector3.UP*1.74,1)
			air.hit_from_inside = true
			if not space.intersect_ray(air).is_empty():
				return PackedVector3Array()
			if dz == 0.0 and u == 0: first = at+Vector3.UP*.018
			if dz == 0.0 and u == 6: last = at+Vector3.UP*.018
	return PackedVector3Array([first,last]) if high-low <= .22 else PackedVector3Array()


static func _snow_mesh(r: float,seg: int,rings: int,snow: Material) -> SphereMesh:
	var result := SphereMesh.new()
	result.radius = r
	result.height = r*2.
	result.radial_segments = seg
	result.rings = rings
	result.material = snow
	return result


func _make_puff(snow: StandardMaterial3D) -> void:
	puff = CPUParticles3D.new()
	puff.name = "CatchPowder"
	puff.amount = 7
	puff.lifetime = .36
	puff.one_shot = true
	puff.explosiveness = 1.0
	puff.emitting = false
	puff.direction = Vector3.UP
	puff.spread = 82.
	puff.initial_velocity_min = .24
	puff.initial_velocity_max = 1.1
	puff.gravity = Vector3(0,-5.5,0)
	puff.mesh = _snow_mesh(.031,5,2,snow)
	puff.visibility_range_end = _radius+8.
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puff)


func _process(dt: float) -> void:
	range_update -= dt
	if range_update <= 0.:
		range_update = .22
		var near := false
		var anchor := to_global((feet[0]+feet[1])*.5)
		for pl in _game.players:
			if not pl.leaving and is_instance_valid(pl.pet) and pl.pet.global_position.distance_squared_to(anchor)<=pow(_radius+(7.0 if active else 0.0),2):
				near = true
				break
		if active != near:
			if near:_wake_cast()
			active=near and actors.size()==2
			visible=active
			for anim in anims:
				anim.active = near
			if not near:
				puff.emitting = false
				_release_cast()
	if active:
		_animate(dt)


func _animate(dt: float) -> void:
	var before := time
	time += dt
	if time >= TURN:
		time = fmod(time,TURN)
		thrower = 1-thrower
		_caught = false
		before = 0.0
		for anim in anims: anim.play("idle",.12)
	var receiver := 1-thrower
	if before < SEND and time >= SEND and anims.size()==2 and anims[thrower].has_animation("flap"):
		anims[thrower].play("flap",.12,1.7)
	var aim := (feet[receiver]-feet[thrower]).slide(Vector3.UP).normalized()
	var start := feet[thrower]+aim*.29 + Vector3.UP*.36
	var end := feet[receiver]-aim*.29 + Vector3.UP*.34
	var u := clampf((time-SEND)/(CATCH-SEND),0.,1.)
	ball.position = start.lerp(end,u) + Vector3.UP * (4.*u*(1.-u)*.87)
	for i in 2:
		var tossing := i == thrower
		var cue := SEND if tossing else CATCH
		var load_up := smoothstep(cue-.43,cue-.04,time)*(1.-smoothstep(cue-.04,cue+.16,time))
		var recover := smoothstep(cue-.02,cue+.15,time)*(1.-smoothstep(cue+.15,cue+.44,time))
		actors[i].position = feet[i] + Vector3.UP*(.075 if tossing else .045)*recover
		actors[i].rotation.x = .30*load_up - .21*recover
		actors[i].rotation.z = (.12 if i == 0 else -.12) * recover
	if time >= CATCH and not _caught:
		_caught = true
		catches += 1
		if anims.size()==2 and anims[receiver].has_animation("brush"):
			anims[receiver].play("brush",.10,1.45)
		puff.position = end
		puff.restart()
		puff.emitting = true
