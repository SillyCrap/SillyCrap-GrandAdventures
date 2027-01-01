extends Node3D
## The saddle: puts Lantern Pass (docs/lantern-pass.md) and Wind-Bell Fortress into the game, on their own piece of ground (saddle_land.gd). high_mountain.gd puts this up.
## What's where: lantern_pass.gd (the town), wind_bell.gd (the fort), pass_lights.gd (the lanterns, the ferry, the tea house that went up).

const LAND := preload("res://scripts/world/saddle_land.gd")
const ROCK := "res://assets/models/saddle/"
const PARTS := ["res://scripts/world/lantern_pass.gd", "res://scripts/world/wind_bell.gd", "res://scripts/world/pass_lights.gd", "res://scripts/world/pass_yard.gd"]
var land: Node3D
var made := {}

# Native far-scene follows the original authored mobile skyline. Cold only
# ordinary local saved/fresh interest, never an unsigned physical package.
const FINE := preload("res://scripts/visual/how_fine.gd")
const VISTA_PATH := "res://assets/land/saddle_mobile_vista.scn"
const VISTA_SHA := "b1eb7e74ede95281d3d2c53739e2af141ed6583b2ea90fa3bf61c88c50342454"
const VISTA_PLAN := "3702bf77b2c541f152ef40367b37f41498764213388ea0f34b8c5a857fbe49de"
const PREFETCH_LEAD := 235.0
const ADMIT_LEAD := 185.0
const VISTA_INPUTS := {
	"res://scripts/world/saddle_land.gd":"0a4e82fe58bda49dbcd8a86786eba42853001ce67c60f2e4b378e7c471f162b6",
	"res://scripts/world/lantern_pass.gd":"a96ac5efa4be1c374f79e7bd962c479d00ce01cca2908b650a2bad9c5d7025c7",
	"res://scripts/world/wind_bell.gd":"ac8298e8b2676130bb843641e08ce2c411f3fdff59ca5d03a4a65ecdb64f9291",
	"res://scripts/world/pass_lights.gd":"b0f432c208b3666c7d7a789edc0606a93743c3ba0c97e60e039c54b59382ad84",
	"res://scripts/world/pass_yard.gd":"04fc9f88692008cae33eebabcaa34b8a634a3d1f15e082c791c13a3efc6ead77",
	"res://assets/models/saddle/crag_light.res":"1840ce1214e00b00e25630c4c57184abcddf1eb3a50f1f44b436baac8912ff73",
	"res://assets/models/saddle/crag_solid.res":"3839ede26d6ca2fada41fb27b46fcef56357de16f7ab2d24de084eb4a1676346"
}
var _resident := true
var _vista:Node3D
var _stage:Node3D
var _todo:Array=[]
var _part:=0
var _poll:=0.0
var _step_pending:=false

static func _near(at:Vector3,lead:float)->bool:
	return at.is_finite() and LAND.BOX.grow(lead).has_point(Vector2(at.x,at.z))

static func may_defer(interest:Dictionary)->bool:
	if not FINE.lite or not FINE.plain_materials():return false
	if not interest.get("fresh_local",false) and not interest.get("ordinary_continue",false):return false
	var points:Variant=interest.get("points")
	if not points is PackedVector3Array and not points is Array:return false
	if points.is_empty():return false
	for at in points:
		if not at is Vector3 or not at.is_finite() or _near(at,PREFETCH_LEAD):return false
	return true

static func _vista_inputs_match()->bool:
	for path in VISTA_INPUTS:
		if path.ends_with(".gd") and not FileAccess.file_exists(path):continue
		if FileAccess.get_sha256(path)!=VISTA_INPUTS[path]:return false
	var plan:Array=[]
	for path in PARTS:
		var constants=load(path).get_script_constant_map()
		var keys=constants.keys().map(func(k):return String(k));keys.sort()
		for key in keys:
			if typeof(constants[key])!=TYPE_OBJECT:plan.append([key,constants[key]])
	return JSON.stringify(plan,"",true,true).sha256_text()==VISTA_PLAN

func _vista_preflight()->bool:
	return _vista_inputs_match() and ResourceLoader.exists(VISTA_PATH,"PackedScene") and FileAccess.get_sha256(VISTA_PATH)==VISTA_SHA
func _load_vista(packed:PackedScene=null)->Node3D:
	if not _vista_preflight():return null
	var scene=packed if packed!=null else ResourceLoader.load(VISTA_PATH,"PackedScene")
	if not scene is PackedScene:return null
	var node=scene.instantiate()
	var g=LAND.land().g
	if not node is Node3D or node.get_script()!=null or node.get_child_count()==0 or node.get_meta("schema",0)!=1 or not node.get_meta("lite",false) or not node.get_meta("plain",false) or node.get_meta("land_file","")!=FileAccess.get_sha256(LAND.FILE) or node.get_meta("land","")!=var_to_bytes([g.w,g.d,g.from,g.step,g.h]).hex_encode().sha256_text():
		if is_instance_valid(node):node.free()
		return null
	for child in node.get_children():
		if (not child is MeshInstance3D and not child is MultiMeshInstance3D) or child.get_child_count()!=0 or child.get_script()!=null:
			node.free();return null
	return node

func prepare(level,high,interest:Dictionary,fixed:Dictionary={})->Node3D:
	var source=load("res://scripts/world/bound_fixed_land_qa.gd") if not fixed.is_empty() else null
	if fixed.is_empty() and not may_defer(interest):return build(level,true,high)
	if source!=null and source.full_choice(fixed):_vista=source.skyline(fixed)
	elif source!=null and fixed.get("defer_far",false)==true and source.FAR_FLAG in OS.get_cmdline_user_args():
		if _vista_preflight():
			_vista=Node3D.new();_vista.name="OriginalVistaPendingSourceQA";_vista.set_meta("source_qa_far_deferred",true)
	else:_vista=_load_vista()
	if not is_instance_valid(_vista):
		if source!=null:source.release(fixed.id)
		return build(level,true,high)
	name="Saddle"
	land=source.shell(fixed) if source!=null else null
	if source!=null and not is_instance_valid(land):
		source.release(fixed.id);_vista.free();_vista=null
		return build(level,true,high)
	if not is_instance_valid(land):land=LAND.put_up();add_child(land);load("res://scripts/land_cover.gd").beneath(land)
	else:add_child(land)
	_crag()
	# Original far-moving transport and the sign lower down stay live.
	var lights=load(PARTS[2])
	lights._ferry(self,LAND.ground_y,made)
	lights._tea(self,LAND.ground_y,made)
	if high:made["MovedUp"]=load(PARTS[3]).moved(self,Vector3(-73.4,high.land_face_y(-73.4,-406.6),-406.6),1.35)
	add_child(_vista)
	_resident=false
	return self

func _begin_stage()->void:
	if is_instance_valid(_stage):return
	_stage=load("res://scripts/world/saddle_place.gd").new()
	_stage.made=made.duplicate()
	_part=0
	_stage_part()

func _stage_part()->void:
	_todo=load(PARTS[_part]).steps(_stage,LAND.ground_y,_stage.made)
	if _part==2:_todo=_todo.filter(func(q):return not q[0] in ["Ferry","TeaHouse"])

func is_resident()->bool:return _resident

func _one_step()->bool:
	if _todo.is_empty():
		_part+=1
		if _part>=PARTS.size():return true
		_stage_part()
	if not _todo.is_empty():_todo.pop_front()[1].call()
	return false

func _interest(host:Node,lead:float)->bool:
	for pet in host.all_pets():
		if is_instance_valid(pet) and not pet.roster_dormant and _near(pet.global_position,lead):return true
	for camera in load("res://scripts/world/sky_point_interest.gd").cameras(host):
		if _near(camera.global_position,lead):return true
	return false

func _process(dt:float)->void:
	if _resident or _step_pending or has_meta("source_qa_fixed_managed"):return
	_poll-=dt
	if _poll>0 and not is_instance_valid(_stage):return
	_poll=.2
	var host=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host) or not host.is_playing():return
	var urgent=not FINE.lite or not FINE.plain_materials() or _interest(host,ADMIT_LEAD)
	if not urgent and not is_instance_valid(_stage) and not _interest(host,PREFETCH_LEAD):return
	_step_pending=true
	_advance.call_deferred(host,urgent)

func _advance(host:Node,urgent:bool)->void:
	_step_pending=false
	if _resident or not is_instance_valid(host) or not is_inside_tree():return
	_begin_stage()
	var finished:=_one_step()
	while urgent and not finished:finished=_one_step()
	if not finished:return
	load("res://scripts/world_budget.gd").tidy(_stage,FINE.lite)
	for child in _stage.get_children():
		_stage.remove_child(child);add_child(child)
	made.merge(_stage.made,true)
	_stage.free();_stage=null;_todo.clear()
	_vista.hide();_vista.queue_free();_vista=null
	_resident=true
	if is_instance_valid(host.folk):host.folk.install_saddle_folk(self)

func _exit_tree()->void:
	_todo.clear()
	if is_instance_valid(_stage):_stage.free();_stage=null



## [whole]: with the ground. [high]: the mountain it's on, for what's been left behind lower down.
func build(_level, whole := true, high = null) -> Node3D:
	name = "Saddle"
	if whole: land = LAND.put_up(); add_child(land); load("res://scripts/land_cover.gd").beneath(land)
	_crag()
	for path in PARTS: for q in load(path).steps(self, LAND.ground_y, made): q[1].call()
	if high: made["MovedUp"] = load(PARTS[3]).moved(self, Vector3(-73.4, high.land_face_y(-73.4, -406.6), -406.6), 1.35)
	return self


## What the fort stands on (tools/land/sculpt_saddle.py): the same stone as the ground, and part of it.
func _crag() -> void:
	var fine = load("res://scripts/visual/how_fine.gd"); var stone: ShaderMaterial = load("res://scripts/land/skin.gd").material(LAND.HOW, "", false, {"climate": true}); load("res://scripts/land/tread.gd").tell(stone)
	var body := StaticBody3D.new(); body.name = "Ground_crag"; body.add_to_group("land"); add_child(body); made["Crag"] = body; var c := CollisionShape3D.new(); c.shape = load(ROCK + "crag_solid.res"); body.add_child(c)
	for light: bool in ([true] if fine.lite else [false, true]):
		for q in load(ROCK + ("crag_light.res" if light else "crag.res")).get_meta("blocks"):
			var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = stone; body.add_child(m)
			if fine.lite: continue
			if light: m.visibility_range_begin = 110.0
			else: m.visibility_range_end = 110.0


static func on(p: Vector2, up := 0.02) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)
