extends Node3D
## Two penguins share the Summit Camp fire. All scenery: they don't affect
## collisions, the ferry, the campfire trigger, or any checkpoint.
const MODEL := "res://assets/models/folk/walter.glb"
const NEST := [
	[Vector2(1.44,-.28),Vector2(1.03,-1.30)],
	[Vector2(1.61,.32),Vector2(1.30,-.84)],
]
var ready_pair := false
var active := false
var distance_limit := 38.
var clock := 0.0
var warmers: Array[Node3D] = []
var clips: Array[AnimationPlayer] = []
var names: Array[String] = ["",""]
var seats: PackedVector3Array
var _poll := 0.0
var _game
var _fire

func _ready() -> void:
	name = "SummitFlipperWarmers"
	_fire = get_parent()
	hide()
	set_process(false)
	var tree := get_tree()
	await tree.physics_frame
	await tree.physics_frame
	if not is_inside_tree() or not is_instance_valid(_fire):
		return
	_game = tree.root.get_node_or_null("Main")
	if not is_instance_valid(_game): return
	distance_limit = 24.0 if OS.has_feature("mobile") or _game.force_mobile_budget else 38.0
	var space := get_world_3d().direct_space_state
	for pick: Array in NEST:
		var surveyed := PackedVector3Array()
		for delta: Vector2 in pick:
			var foot := _seat(space,delta)
			if foot.is_finite(): surveyed.append(foot)
		if surveyed.size()==2:
			seats = surveyed
			ready_pair = true
			set_process(true)
			return


func _seat(space: PhysicsDirectSpaceState3D,delta: Vector2) -> Vector3:
	var from := to_global(Vector3(delta.x,0,delta.y))
	var result := Vector3.INF
	for rim: Vector2 in [Vector2.ZERO,Vector2(.21,0),Vector2(-.21,0),Vector2(0,.21),Vector2(0,-.21)]:
		var at := from + Vector3(rim.x,0,rim.y)
		var down := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.43,at-Vector3.UP*.42,1)
		var hit := space.intersect_ray(down)
		if hit.is_empty() or hit.normal.y < .96:
			return Vector3.INF
		var eye := PhysicsRayQueryParameters3D.create(hit.position+Vector3.UP*.10,hit.position+Vector3.UP*1.3,1)
		eye.hit_from_inside = true
		if not space.intersect_ray(eye).is_empty(): return Vector3.INF
		if rim == Vector2.ZERO: result = to_local(hit.position+Vector3.UP*.016)
	return result


func _arrive() -> void:
	var scene := load(MODEL) as PackedScene
	if scene == null:
		return
	for i in 2:
		var bird := scene.instantiate() as Node3D
		bird.name = "SnowboundPenguin%d" % (i+1)
		bird.position = seats[i]
		bird.scale = Vector3.ONE*(.73 if i==0 else .61)
		bird.rotation.y = atan2(-seats[i].x,-seats[i].z)
		add_child(bird)
		warmers.append(bird)
		for mesh in bird.find_children("*","GeometryInstance3D",true,false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.visibility_range_end = distance_limit+6.0
		for anim in bird.find_children("*","AnimationPlayer",true,false):
			if anim.has_animation("idle"):
				clips.append(anim)
				break


func _process(dt: float) -> void:
	_poll -= dt
	if _poll <= 0.:
		_poll = .24
		var near := false
		for seat in _game.players:
			if not seat.leaving and is_instance_valid(seat.pet) and seat.pet.global_position.distance_squared_to(global_position)<pow(distance_limit+(8.0 if active else 0.0),2):
				near = true
				break
		if active != near:
			if near and warmers.is_empty():
				_arrive()
			active = near and warmers.size()==2
			visible = active
			for clip in clips:
				clip.active = active
			if not near:
				clips.clear()
				for bird:Node3D in warmers:bird.free()
				warmers.clear()
	if not active: return
	clock += dt
	for i in mini(2,clips.size()):
		var phase := fposmod(clock + (2.05*i),6.40)
		var want := "idle"
		if phase > 4.75 and phase < 6.15:
			want = "brush"
		elif _fire.lit and phase < 2.08:
			want = "crouch"
		# Their warm-up follows the already-lit fire, never ignites it.
		var lean := .12*sin(phase*2.5+.6) if _fire.lit and want=="crouch" else 0.0
		warmers[i].rotation.x = lerpf(warmers[i].rotation.x,lean,1.-exp(-dt*7.0))
		if want != names[i] and clips[i].has_animation(want):
			names[i] = want
			clips[i].play(want,.17)
