extends Node3D
## Scenic loop: no collisions or player state changes. Do not spawn on the main trail.
signal beat_changed(value: String)
const PASS_X := 4.46
const ENTRY := Vector3(PASS_X,-0.87,0.44)
const SNOW := Vector3(PASS_X,-0.82,3.40)
const STOP := Vector3(PASS_X,-0.87,4.92)
const RETURN_X := PASS_X+2.8
var beat := ""
var station: Node3D
var wagon: Node3D
var snowman: Node3D
var officer: Node3D
var mule: Node3D
var kids: Array[Node3D] = []
var tw: Tween
var terrain_sampler: Callable
func _exit_tree() -> void:
	if tw: tw.kill()
func _cast(key: String, goal: Node3D, size: float) -> Node3D:
	var url := "res://assets/models/folk/%s.glb" % key
	if not ResourceLoader.exists(url): return null
	var model := (load(url) as PackedScene).instantiate() as Node3D
	if not model: return null
	goal.add_child(model)
	model.scale = Vector3.ONE*size
	return model
func stage(parent: Node3D) -> void:
	station = parent
	wagon = parent.get("wagon")
	snowman = parent.get("snowman")
	wagon.position=ENTRY
	wagon.rotation.y=0.0
	snowman.position=SNOW
	officer=_cast("badger",wagon,0.85)
	if officer:
		officer.position=Vector3(0,1.04,1.44) if parent.uses_authored_wagon else Vector3(0,0.53,0.73)
	mule=_cast("yak",wagon,0.96)
	if mule:
		mule.position=Vector3(0,0.025,3.7) if parent.uses_authored_wagon else Vector3(0,0.02,1.52)
	for i in 2:
		var kid := _cast("ratkid",self,0.69 if i==0 else 0.61)
		if kid:
			kid.position=Vector3(PASS_X+(1.05 if i==0 else 1.56),-0.83,2.89 + i*0.91)
			kid.rotation.y=-PI/2.0
			kids.append(kid)
	_run.call_deferred()
func _mark(value: String) -> void:
	beat=value
	beat_changed.emit(value)
func _crunch() -> void:
	_mark("snowman_flat")
	snowman.scale=Vector3(1.25,0.12,1.05)
func _run() -> void:
	if not is_instance_valid(wagon) or not is_instance_valid(snowman): return
	tw=create_tween().set_loops().set_pause_mode(Tween.TWEEN_PAUSE_BOUND)
	tw.tween_callback(func():
		_mark("approach")
		wagon.position=ENTRY
		wagon.rotation.y=0.0)
	tw.tween_property(wagon,"position:z",SNOW.z,2.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(_crunch)
	tw.tween_property(wagon,"position:z",STOP.z,1.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _mark("honey_stop"))
	if officer:
		tw.tween_property(officer,"rotation:x",0.29,0.36)
		tw.tween_interval(0.58)
		tw.tween_property(officer,"rotation:x",0.0,0.32)
	else: tw.tween_interval(1.26)
	tw.tween_callback(func(): _mark("look_around"))
	if officer:
		tw.tween_property(officer,"rotation:y",-0.84,0.39)
		tw.tween_property(officer,"rotation:y",0.75,0.55)
		tw.tween_property(officer,"rotation:y",0.0,0.32)
	else: tw.tween_interval(1.26)
	tw.tween_property(wagon,"position:z",STOP.z+2.3,1.25)
	tw.tween_callback(func(): _mark("kids_rebuild"))
	for kid in kids:
		tw.tween_property(kid,"rotation:x",0.36,0.27)
	tw.tween_property(snowman,"scale",Vector3.ONE,1.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for kid in kids:
		tw.tween_property(kid,"rotation:x",0.0,0.25)
	tw.tween_interval(0.65)
	tw.tween_property(wagon,"rotation:y",PI*0.5,0.37)
	tw.tween_property(wagon,"position:x",RETURN_X,1.05)
	tw.tween_property(wagon,"rotation:y",PI,0.38)
	tw.tween_property(wagon,"position:z",ENTRY.z,2.85)
	tw.tween_property(wagon,"rotation:y",PI*1.5,0.38)
	tw.tween_property(wagon,"position:x",PASS_X,1.08)
	tw.tween_property(wagon,"rotation:y",TAU,0.38)

func _process(_dt: float) -> void:
	if not terrain_sampler.is_valid(): return
	for visual in [wagon,snowman]+kids:
		if not is_instance_valid(visual): continue
		var world: Vector3=visual.global_position
		world.y=float(terrain_sampler.call(world.x,world.z))+0.025
		visual.global_position=world
