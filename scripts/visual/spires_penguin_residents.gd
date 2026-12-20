extends Node3D
## Two local residents take turns on the original model's idle/waddle and
## flap clips. This is visual life only, never a Pet, NPC collider or ride.
const MODEL := "res://assets/models/folk/walter.glb"
const ENTER := 36.0
const EXIT := 42.0
const LEG := 13.6
const WALK_BEGIN := 2.0
const AIR_BEGIN := 4.24
const AIR_END := 9.84
const WALK_END := 12.12
const SHOULDER := .73
var launch: Marker3D
var landing: Marker3D
var _scan := 0.0
var _time := 0.0
var _birds: Array[Node3D] = []
var _anims: Array[AnimationPlayer] = []
var _clips: Array[StringName] = []
var _library: AnimationLibrary

static func install(town: Node3D) -> Node3D:
	var a := town.get_node_or_null("WestHoneyMarket/WindLaunchPoint") as Marker3D
	var b := town.get_node_or_null("WalterFlightLookout/WindLandingPoint") as Marker3D
	if not a or not b:
		return null
	var life := new()
	life.name="SpiresPenguinResidents"
	life.launch=a
	life.landing=b
	town.add_child(life)
	return life

func _process(dt: float) -> void:
	_scan -= dt
	if _scan <= 0.0:
		_scan = .34
		_poll()
	if _birds.is_empty():
		return
	_time = fposmod(_time+dt, LEG*2.0)
	for i in _birds.size():
		_pose(i)

func _poll() -> void:
	var main := get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	var close := _near_local_seat(main.players if main else [], EXIT if not _birds.is_empty() else ENTER)
	if close and _birds.is_empty():
		_wake()
	elif not close and not _birds.is_empty():
		_sleep()

func _near_local_seat(players: Array, reach: float) -> bool:
	var a := launch.global_position
	var b := landing.global_position
	for seat in players:
		if seat.remote or seat.leaving or not is_instance_valid(seat.pet):
			continue
		var pet: Node3D = seat.pet
		if not pet.controlled or pet.puppet or pet.roster_dormant or not pet.is_visible_in_tree():
			continue
		var p := pet.global_position
		if p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,a,b)) <= reach*reach:
			return true
	return false

func _wake() -> void:
	# Runtime load, not a world/level preloaded resident PackedScene.
	var scene := load(MODEL) as PackedScene
	if not scene:
		return
	for i in 2:
		var bird := scene.instantiate() as Node3D
		if not bird:
			_sleep()
			return
		var found := bird.find_children("*","AnimationPlayer",true,false)
		var anim: AnimationPlayer = found[0] if not found.is_empty() else null
		if anim == null or not anim.has_animation("walk") or not anim.has_animation("flap") or not anim.has_animation("idle"):
			bird.free()
			_sleep()
			return
		if _library == null:
			_library = anim.get_animation_library(&"").duplicate() as AnimationLibrary
			# Loop private copies: leave Walter, the hub flock and the
			# playable rig's original import animation endpoints alone.
			for key: StringName in [&"walk",&"flap",&"idle"]:
				var source := load("res://animations/walk/walter.res") as Animation if key == &"walk" else _library.get_animation(key)
				var copy := source.duplicate() as Animation
				copy.loop_mode=Animation.LOOP_LINEAR
				_library.remove_animation(key)
				_library.add_animation(key,copy)
		anim.remove_animation_library(&"")
		anim.add_animation_library(&"",_library)
		bird.name = "CliffFlightPenguin%d" % (i+1)
		bird.scale = Vector3.ONE * (.80 if i==0 else .71)
		for mesh: MeshInstance3D in bird.find_children("*","MeshInstance3D",true,false):
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bird)
		_birds.append(bird)
		_anims.append(anim)
		_clips.append(&"")
	for i in _birds.size():
		_pose(i)

func _sleep() -> void:
	for bird in _birds:
		remove_child(bird)
		bird.queue_free()
	_birds.clear()
	_anims.clear()
	_clips.clear()
	_library=null

func _pose(i: int) -> void:
	var time := fposmod(_time+(0.0 if i==0 else 7.08),LEG*2.0)
	var reverse := (int(time/LEG)+i)%2 == 1
	var t := fmod(time,LEG)
	var a := (landing if reverse else launch).global_position
	var b := (launch if reverse else landing).global_position
	var forward := (b-a).slide(Vector3.UP).normalized()
	var west_east := (landing.global_position-launch.global_position).slide(Vector3.UP).normalized()
	var outer := west_east.cross(Vector3.UP)
	var shoulder := SHOULDER if i==0 else .59
	var lane := outer*shoulder
	var clip: StringName = &"idle"
	var position_ := a+lane
	var heading := forward
	var nose_pitch := 0.0
	if t < AIR_BEGIN:
		var progress := clampf((t-WALK_BEGIN)/(AIR_BEGIN-WALK_BEGIN),0.0,1.0)
		position_ = a + lane - forward*(1.86*(1.0-progress))
		position_.y += (.10 if reverse else -.43)*(1.0-progress)
		if t >= WALK_BEGIN:
			clip=&"walk"
		else:
			var turn:=smoothstep(.15,1.45,t)
			heading=forward.lerp(-outer,(1.0-turn)*.73).normalized()
	elif t < AIR_END:
		clip=&"flap"
		var progress: float = (t-AIR_BEGIN)/(AIR_END-AIR_BEGIN)
		var spread := 1.52 if i==0 else .62
		position_ = _arc(a+lane,b+lane,forward,outer*spread,progress)
		var ahead := _arc(a+lane,b+lane,forward,outer*spread,minf(1.0,progress+.025))
		var look := ahead-position_
		if look.length_squared()>.0001:
			heading=look.slide(Vector3.UP).normalized()
			nose_pitch=-asin(clampf(look.normalized().y,-.42,.42)) * .54
		nose_pitch += (sin(progress*PI)*.61) + sin(t*13.2+i)*.035
	else:
		var progress := clampf((t-AIR_END)/(WALK_END-AIR_END),0.0,1.0)
		position_=b+lane+forward*(1.86*progress)
		position_.y += (-.43 if reverse else .10)*progress
		if t < WALK_END:
			clip=&"walk"
		else:
			var turn := smoothstep(WALK_END,LEG,t)
			heading=forward.lerp(-forward,smoothstep(.35,.91,turn))+outer*sin(turn*PI)*.85
			heading=heading.normalized()
	var bird := _birds[i]
	bird.global_position = position_+Vector3.UP*.027
	bird.global_rotation=Vector3(nose_pitch,atan2(heading.x,heading.z),0.0)
	if clip!=_clips[i]:
		_clips[i]=clip
		_anims[i].play(clip,.14,1.12 if clip==&"flap" else .90 if clip==&"walk" else .77)

static func _arc(a: Vector3,b: Vector3,heading: Vector3,side: Vector3,t: float) -> Vector3:
	# Keep the first/last few meters above the timber lips; then use a
	# lower line out over the real cut, to the side of the player task.
	var p1 := a+heading*9.0+Vector3.UP*1.48+side
	var p2 := b-heading*8.9+Vector3.UP*1.42+side
	var u := 1.0-t
	return a*u*u*u+p1*3.0*u*u*t+p2*3.0*u*t*t+b*t*t*t-Vector3.UP*(3.8*pow(sin(PI*t),3.0))
