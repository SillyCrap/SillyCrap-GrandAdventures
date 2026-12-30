extends Node3D
## A single occupied clock for the whole room, even with five local views.
const Clock := preload("res://scripts/slug_encounter.gd")
const Slug := preload("res://scripts/honey_slug.gd")
const TRACK := [Vector3(-.5,.15,-5.45),Vector3(-1.15,.15,-6.55),Vector3(-.72,.15,-8.30),
	Vector3(.47,.15,-9.48),Vector3(1.73,.15,-9.37),Vector3(2.35,.15,-8.86)]
const PATROL := [Vector3(2.35,.15,-8.86),Vector3(1.50,.15,-10.04),Vector3(.16,.15,-9.23),
	Vector3(-.03,.15,-7.49),Vector3(.78,.15,-6.86),Vector3(1.98,.15,-7.06),Vector3(2.35,.15,-8.86)]
var clock := Clock.new()
var actor := Node3D.new()
var small := Slug.new()
var big := Slug.new()
var ring: Node3D
var origin: Vector3
var glow := OmniLight3D.new()
var sparks := CPUParticles3D.new()
var cue := AudioStreamPlayer3D.new()
var patrol_time := 0.
var occupied := false
var awards := 0
var playing_cue := false
var save_interval := 0.
var _model_wanted := false
var _far_seconds := 0.
const MODEL_ENTER := 105.0
const MODEL_EXIT := 125.0


func build(token: Node3D) -> Node3D:
	name = "RingKeeper"
	ring = token
	origin = ring.position
	add_child(actor)
	actor.add_child(small)
	actor.add_child(big)
	actor.add_child(glow)
	glow.position.y=.92
	glow.omni_range=5.
	glow.light_color=Color("fff5c6")
	glow.shadow_enabled=false
	sparks.amount=74
	sparks.one_shot=true
	sparks.emitting=false
	sparks.explosiveness=.83
	sparks.lifetime=1.65
	sparks.position.y=.78
	sparks.direction=Vector3.UP
	sparks.spread=84.
	sparks.gravity=Vector3.DOWN*2.8
	sparks.initial_velocity_min=1.4
	sparks.initial_velocity_max=4.7
	var spark := SphereMesh.new()
	spark.radius=.035
	spark.height=.17
	spark.radial_segments=5
	spark.rings=2
	var light := StandardMaterial3D.new()
	light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color=Color(3.,2.7,1.7)
	spark.material=light
	sparks.mesh=spark
	actor.add_child(sparks)
	cue.position=origin
	cue.max_distance=82.
	cue.unit_size=22.
	cue.volume_db=-6.
	cue.stream=preload("res://assets/sfx/slug/ring_showdown.ogg")
	add_child(cue)
	restore({})
	return self


func restore(state: Dictionary) -> void:
	clock.load_state(state)
	Characters.set_slug(clock.unlocked)
	cue.stop()
	playing_cue=false
	_pose(0.)


func _physics_process(dt: float) -> void:
	var game = get_tree().root.get_node_or_null("Main")
	if not game:return
	_update_model_residency(game,dt)
	if game.guest:return
	var count := 0
	for seat in game.players:
		var pet = seat.pet
		if seat.leaving or not is_instance_valid(pet) or not pet.controlled or pet.puppet or pet.fainted or pet.has_meta("passing"):
			continue
		var at := to_local(pet.global_position)
		if at.y> -2. and at.y<30. and absf(at.x)<33. and at.z> -57.5 and at.z<20.5:
			count+=1
	if count==0:
		if occupied:
			occupied=false
			cue.stream_paused=true
			if save_interval>0.:
				SaveGame.save(game)
				save_interval=0.
		return
	if not occupied and not clock.unlocked:
		for seat in game.players:
			if is_instance_valid(seat.pet) and to_local(seat.pet.global_position).length()<62.:
				Narrator.tell(self,"slug",seat.pet)
				break
	occupied=true
	if not clock.unlocked:
		save_interval+=dt
	if clock.advance(dt,count):
		awards+=1
		Characters.set_slug(true)
		Narrator.tell(self,"slug_won")
		game._flash("Super Slug unlocked!  •  Pause to play")
		SaveGame.save(game)
		save_interval=0.
	elif save_interval>=60.:
		SaveGame.save(game)
		save_interval=0.
	var pos := clock.music_position()
	if pos>=0.:
		cue.stream_paused=false
		if not playing_cue:
			cue.play(pos)
			playing_cue=true
	elif playing_cue:
		cue.stop()
		playing_cue=false
	_pose(dt)


## Keep authentic visuals close to actual player/camera positions. A cold
## cavern still has its original geometry, ring, save and occupied clock.
func _update_model_residency(game:Node,dt:float)->void:
	var reach:=MODEL_EXIT if _model_wanted else MODEL_ENTER
	var at:=actor.global_position
	var wanted:=false
	for seat in game.players:
		if seat.leaving:continue
		if is_instance_valid(seat.pet) and seat.pet.global_position.distance_to(at)<reach:wanted=true
		if "vp" in seat and is_instance_valid(seat.vp):
			var cam:Camera3D=seat.vp.get_camera_3d()
			if is_instance_valid(cam) and cam.global_position.distance_to(at)<reach:wanted=true
	if wanted:
		_far_seconds=0.
		_model_wanted=true
		_ensure_form()
	elif _model_wanted:
		_far_seconds+=dt
		if _far_seconds>=4.0:
			_model_wanted=false
			small.unload_visual()
			big.unload_visual()

func _ensure_form()->void:
	if not _model_wanted:return
	if clock.reveal_fraction()<.5:
		if not is_instance_valid(small.actual):small.build(false)
		if is_instance_valid(big.actual):big.unload_visual()
	else:
		if not is_instance_valid(big.actual):big.build(true)
		if is_instance_valid(small.actual):small.unload_visual()


func _pose(dt: float) -> void:
	var start := Clock.ARRIVAL_SECONDS-Clock.COUNTDOWN_SECONDS
	var run := clampf((clock.watched_seconds-start)/Clock.COUNTDOWN_SECONDS,0.,1.)
	var t := minf(clock.watched_seconds/start,1.)*.875+.125*run
	var r := clock.reveal_fraction()
	var flex := 0.
	var path := TRACK
	if clock.unlocked:
		patrol_time=fposmod(patrol_time+dt,22.)
		t=minf(patrol_time/17.,1.)
		path=PATROL
		flex=sin(clampf((patrol_time-17.)/5.,0.,1.)*PI)
	var along := t*(path.size()-1)
	var i := mini(floori(along),path.size()-2)
	var delta: Vector3 = path[i+1]-path[i]
	actor.position=path[i]+delta*(along-i)
	if flex>.0:
		delta=Vector3(-.6,0,.8)
	actor.rotation.y=lerp_angle(actor.rotation.y,atan2(delta.x,delta.z),minf(1.,dt*7.) if dt else 1.)
	ring.visible=r<.58
	ring.position=origin.lerp(actor.position+Vector3.UP*.67,smoothstep(.0,.58,r))
	var flash := sin(PI*r)
	glow.light_energy=.34+run*(1.-r)*1.5+flash*8.
	if r>=.5 and r<.72 and not big.visible:
		sparks.restart()
	_ensure_form()
	small.visible=r<.5
	big.visible=not small.visible
	small.scale=Vector3.ONE*(.57+.31*r)
	big.scale=Vector3.ONE*(.67+.33*r+.29*flash)
	if big.visible:
		big.pose(dt,1.-flex,flex)
		# The transformation sting keeps its original timing and mix.
		big.idle_flex_voice(dt,flex,occupied and clock.unlocked and clock.music_position()<0.0)
	else:
		small.pose(dt,.27+run*.66)
