extends Node3D
## The monks' forest: puts it into the game, on its own piece of ground (monk_land.gd). high_mountain.gd puts this up. (docs/monk-forest.md)
## What's where: monk_halls.gd (halls, pagoda, gallery, bridge, walls), monk_grove.gd (the bath, what's carved, flags, lanterns, honey), monk_folk.gd (who lives here).

const LAND := preload("res://scripts/world/monk_land.gd")
const TREES := preload("res://scripts/land/old_trees.gd")
const PARTS := ["res://scripts/world/monk_halls.gd", "res://scripts/world/monk_grove.gd"]
var land: Node3D
var meditation_guru: Node3D              # the big one under the trees (monk_forest_guru.gd): there's only one of him
var made := {}

# Native far-scene follows the original authored mobile skyline. Cold only
# ordinary local saved/fresh interest, never an unsigned physical package.
const FINE := preload("res://scripts/visual/how_fine.gd")
const VISTA_PATH := "res://assets/land/monk_forest_mobile_vista.scn"
const VISTA_SHA := "52b13e62e6c6351f2a99aa7a788bb64eea1e4a4f8c01568bc20bb080d16ddde3"
const VISTA_PLAN := "bded92c14b8310b3afc18934d443e3e86e478707529039baa1b2f3a59194d5a7"
const PREFETCH_LEAD := 235.0
const ASSEMBLY_LEAD := 310.0
const ASSEMBLY := preload("res://scripts/world/monk_house_assembly.gd")
const ADMIT_LEAD := 185.0
const VISTA_INPUTS := {
	"res://scripts/world/monk_halls.gd":"8429a1c07a45da959e4c8012978c711207994faf8167439612e2861fd5ae3fcd",
	"res://scripts/world/monk_grove.gd":"69a440ce3ec6213c2d9f4b32ee65302504838af691b17814c8de92bd893a5a79",
	"res://assets/models/old_trees/elder.res":"d77ad470c8507ab4211c75c613baf5356200e75f9b3bfa50e74da5490ec05c6a",
	"res://assets/models/old_trees/gate.res":"9ee2aba86e9ca5e092e79723f02722f848dc29d647c63175bc9a29de03a49fe7",
	"res://assets/models/old_trees/grandfather.res":"9f231b070570cca9eae51d60a614966cc2a9b929779c2dc89b021b609ce15c37",
	"res://assets/models/old_trees/leaner.res":"e00bfdef499de3eb269646ee98fd1d84548da9e23f8be9580ff03f9cb2525524"
}
var _resident := true
var _vista:Node3D
var _stage:Node3D
var _todo:Array=[]
var _part:=0
var _poll:=0.0
var _step_pending:=false
var _assembly:ASSEMBLY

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
	if not node is Node3D or node.get_script()!=null or node.get_child_count()==0 or node.get_meta("schema",0)!=1 or not node.get_meta("lite",false) or not node.get_meta("plain",false) or node.get_meta("land_file","")!=FileAccess.get_sha256(LAND.FILE) or node.get_meta("land","")!=var_to_bytes([g.w,g.d,g.from,g.step,g.h]).hex_encode().sha256_text() or node.get_meta("old","")!=var_to_bytes(LAND.OLD).hex_encode().sha256_text():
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
	name="MonkForest"
	land=source.shell(fixed) if source!=null else null
	if source!=null and not is_instance_valid(land):
		source.release(fixed.id);_vista.free();_vista=null
		return build(level,true,high)
	if not is_instance_valid(land):land=LAND.put_up();add_child(land);load("res://scripts/land_cover.gd").beneath(land)
	else:add_child(land)
	_old_ones()
	meditation_guru=load("res://scripts/world/monk_forest_guru.gd").build(self)
	if meditation_guru:add_child(meditation_guru);made["Guru"]=meditation_guru
	add_child(_vista)
	if source==null or not source.full_choice(fixed):
		_assembly=ASSEMBLY.new()
		_assembly.admit_source()
	_resident=false
	return self

func _begin_stage()->void:
	if is_instance_valid(_stage):return
	_stage=load("res://scripts/world/monk_place.gd").new()
	_stage.made=made.duplicate()
	_part=0
	_todo=load(PARTS[_part]).steps(_stage,LAND.ground_y,_stage.made,_assembly.build if _assembly else Callable())

func _one_step()->bool:
	if _todo.is_empty():
		_part+=1
		if _part>=PARTS.size():return true
		_todo=load(PARTS[_part]).steps(_stage,LAND.ground_y,_stage.made)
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
	if _assembly:
		if _interest(host,ASSEMBLY_LEAD):_assembly.prefetch(get_tree())
		elif not is_instance_valid(_stage):_assembly.cancel_prefetch()
	var urgent=not FINE.lite or not FINE.plain_materials() or _interest(host,ADMIT_LEAD)
	if not urgent and not is_instance_valid(_stage) and not _interest(host,PREFETCH_LEAD):return
	_step_pending=true
	_advance.call_deferred(host,urgent)

func _advance(host:Node,urgent:bool)->void:
	_step_pending=false
	if _resident or not is_instance_valid(host) or not is_inside_tree():return
	if _assembly:_assembly.poll()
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
	if _assembly:_assembly.close();_assembly=null
	if is_instance_valid(host.folk):host.folk.install_monk_folk(self)

func _exit_tree()->void:
	if _assembly:_assembly.close();_assembly=null
	_todo.clear()
	if is_instance_valid(_stage):_stage.free();_stage=null



## [whole]: with the ground. [high]: the mountain it's on.
func build(_level, whole := true, _high = null) -> Node3D:
	name = "MonkForest"
	if whole: land = LAND.put_up(); add_child(land); load("res://scripts/land_cover.gd").beneath(land)
	_old_ones()
	for path in PARTS: for q in load(path).steps(self, LAND.ground_y, made): q[1].call()
	meditation_guru = load("res://scripts/world/monk_forest_guru.gd").build(self); if meditation_guru: add_child(meditation_guru); made["Guru"] = meditation_guru
	return self


func land_face_y(x: float, z: float) -> float: return LAND.ground_y(x, z)
func is_resident() -> bool: return _resident


## The big trees. The one over the yard has bees in it.
func _old_ones() -> void:
	made["trees"] = []
	for i in LAND.OLD.size():
		var o: Array = LAND.OLD[i]; var p: Vector2 = o[1]; var y := INF
		for k in 8: var q := p + Vector2(2.6 * float(o[4]), 0.0).rotated(k * TAU / 8.0); y = minf(y, LAND.ground_y(q.x, q.y))
		var t := TREES.put(self, o[0], Transform3D(Basis(Vector3.UP, deg_to_rad(o[2])).scaled(Vector3.ONE * float(o[4])), Vector3(p.x, y - 0.06, p.y)), o[3], 1.0 if o[0] == "grandfather" else 0.0); t.name = "Old%d" % (i + 1); made.trees.append(t)


static func on(p: Vector2, up := 0.02) -> Vector3: return Vector3(p.x, LAND.ground_y(p.x, p.y) + up, p.y)
