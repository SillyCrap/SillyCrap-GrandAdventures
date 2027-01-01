extends Node
## Whatever hangs (lanterns, flags, washing, curtains, ropes) swings when somebody goes by, and swings back. This keeps
## up to eight swings going, wherever the pets are moving, and tells building.gdshader about them; the shader does the
## rest. poke() sets one off from anywhere (a blow, a bang, a landing).

const MOST := 8
static var materials: Array[ShaderMaterial] = []      # everything made with building.gdshader
static var _me: Node

var at := PackedVector3Array()
var off := PackedVector3Array()
var speed := PackedVector3Array()
var bodies: Array[Vector4] = []                         # who's pushing past: where, and how wide they are
var _look := 0.0
var who := {}                                          # pet -> [its swing, till when]
var _next := 0
var _still := true
var _next_slide := 40.0


# Native scenes bypass BuildingMaker's original cached material creation.
# Register the same existing building shader when an actual scene enters.
# Fresh subresources are separate; shared ones survive until their last owner.
static var _packed_materials:Dictionary={}

static func register_native_scene(owner:Node3D)->void:
	if owner.is_inside_tree():_register_native_materials(owner)
	else:owner.tree_entered.connect(_register_native_materials.bind(owner),CONNECT_ONE_SHOT)

static func _register_native_materials(owner:Node3D)->void:
	var found:Array[ShaderMaterial]=[]
	for mesh:MeshInstance3D in owner.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null:continue
		for i in mesh.mesh.get_surface_count():
			var m:=mesh.get_active_material(i) as ShaderMaterial
			if m!=null and m.shader!=null and m.shader.resource_path=="res://shaders/building.gdshader" and not found.has(m):found.append(m)
	for m in found:
		if _packed_materials.has(m):_packed_materials[m].count+=1
		else:
			var added:=not materials.has(m)
			_packed_materials[m]={"count":1,"added":added}
			if added:materials.append(m)
	if not found.is_empty():owner.tree_exiting.connect(_release_native_materials.bind(found),CONNECT_ONE_SHOT)

static func _release_native_materials(found:Array[ShaderMaterial])->void:
	for m in found:
		if not _packed_materials.has(m):continue
		var row:Dictionary=_packed_materials[m]
		row.count-=1
		if row.count==0:
			if row.added:materials.erase(m)
			_packed_materials.erase(m)


static func wake(tree: SceneTree) -> void:
	if not is_instance_valid(_me):
		_me = new(); _me.name = "Stir"; tree.root.add_child.call_deferred(_me)


static func poke(where: Vector3, shove: Vector3) -> void:
	if is_instance_valid(_me):
		var i: int = _me._take(); _me.at[i] = where; _me.speed[i] += shove * 6.0; _me._still = false


func _init() -> void:
	for i in MOST:
		bodies.append(Vector4.ZERO); at.append(Vector3.ZERO); off.append(Vector3.ZERO); speed.append(Vector3.ZERO)


func _take() -> int:                                   # the next one that's nearly still, or just the next
	for k in MOST:
		var i := (_next + k) % MOST
		if off[i].length() < 0.03 and speed[i].length() < 0.2:
			_next = i + 1
			off[i] = Vector3.ZERO; speed[i] = Vector3.ZERO
			return i
	_next = (_next + 1) % MOST
	return _next


## Every so often, somewhere near by, a roof's had enough and lets a slab of snow go by itself. (A trickle first.)
func _creak(dt: float) -> void:
	_next_slide -= dt
	if _next_slide > 0.0:
		return
	_next_slide = randf_range(28.0, 70.0)
	var near := []
	for b in get_tree().get_nodes_in_group("breakable_building"):
		for p in get_tree().get_nodes_in_group("pet"):
			if p is Node3D and b.global_position.distance_to(p.global_position) < 26.0:
				near.append(b)
				break
	if near.is_empty():
		return
	var b = near.pick_random(); var q: Dictionary = b.ready_to_go()
	if not q.is_empty():
		var fx := get_tree().get_first_node_in_group("snowfx")
		if fx: fx.puff(b.to_global(q.eave), 0.35)
		b.slide(q, 0.7)


## Bells and wind chimes, wherever a pet's near enough to hear: a ting now and then in a breeze, a proper jangle in a gust.
const NOTES := [1.0, 1.125, 1.25, 1.5, 1.6875, 2.0]          # (all of one scale, so any of them go together)
const SYNTH := preload("res://scripts/synth.gd")
var _next_ting := 3.0

func _tinkle(dt: float) -> void:
	_next_ting -= dt
	if _next_ting > 0.0:
		return
	_next_ting = 1.5
	var could := []
	for b in _near:
		if is_instance_valid(b) and not b.bells.is_empty(): could.append(b)
	var wind = get_tree().root.get_node_or_null("Wind")
	if could.is_empty() or wind == null:
		return
	var b = could.pick_random(); var q: Dictionary = b.bells.pick_random(); var here: Vector3 = b.to_global(q.box.get_center())
	var blow: float = wind.at(here).length() / maxf(wind.exposure(here), 0.1)          # (a chime hangs where there's a draught, and it takes very little: in a sheltered town they go with the lulls and gusts too)
	_next_ting = clampf(16.0 / pow(maxf(blow, 0.6), 1.45), 0.16, 12.0) * randf_range(0.5, 1.5)
	if blow > 1.2 and (b.state.is_empty() or b.state[q.id] < 0.9): ring(b, q, clampf(blow / 14.0, 0.08, 0.6))


## Ring one: 0 a ting, 1 somebody's walked into it.
static func ring(b: Node3D, q: Dictionary, hard: float) -> void:
	var sfx = b.get_tree().root.get_node_or_null("Sfx") if b.is_inside_tree() else null
	if sfx == null: return
	var at := b.to_global(q.box.get_center()); var i: int = q.id
	if q.rings == "bell": sfx.play_near("bell", at, 24.0, -27.0 + hard * 20.0, 1.7 * NOTES[i % 3])
	else: sfx.play_stream(SYNTH.chime(620.0 * NOTES[randi() % NOTES.size()]), at, -26.0 + hard * 17.0, randf_range(0.99, 1.01), "Ambience", 24.0, 3.0)
	b.rung += 1


var _near := []                                         # the buildings anybody's near, looked up now and then
var _when := -100

func _anything_near(where: Vector3) -> bool:
	var now := Engine.get_physics_frames()
	if now - _when > 40 or now < _when:
		_when = now; _near = []
		for b in get_tree().get_nodes_in_group("breakable_building"):
			for p in get_tree().get_nodes_in_group("pet"):
				if p is Node3D and b.global_position.distance_to(p.global_position) < 30.0:
					_near.append(b)
					break
	for b in _near:
		if is_instance_valid(b) and b.global_position.distance_to(where) < 16.0: return true
	return false


func _brush(where: Vector3, wide: float) -> void:
	for b in _near:
		if is_instance_valid(b) and b._bushes and b.global_position.distance_to(where) < 16.0: b.brushed(b.to_local(where), wide)


func _physics_process(dt: float) -> void:
	if materials.is_empty():
		return
	_creak(dt); _tinkle(dt)
	var now := Time.get_ticks_msec()
	_look += dt; var look := _look > 0.15; var k := 0
	if look: _look = 0.0
	for i in MOST: bodies[i].w = 0.0
	for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk"):
		if not p is CharacterBody3D or k >= MOST: continue
		var v: Vector3 = p.velocity; var tall: float = p.body_h if "body_h" in p else p.height if "height" in p else 1.2
		if not _anything_near(p.global_position): continue
		bodies[k] = Vector4(p.global_position.x, p.global_position.y + tall * 0.5, p.global_position.z, tall * 0.36); k += 1; _still = false
		if not p.is_on_floor() and "jump_v" in p:
			for b in _near:
				if is_instance_valid(b) and not b.panes.is_empty(): b.help_through(p, tall * 0.9, dt)
		if look and v.length() > 0.8: _brush(p.global_position + Vector3.UP * tall * 0.5, tall * 0.36)
		if v.length() < 1.6:
			who.erase(p)
			continue
		if not who.has(p) or now > who[p][1]:              # (a fresh one every so often: the last goes on swinging where it was)
			who[p] = [_take(), now + 420]
		var i: int = who[p][0]; at[i] = p.global_position + Vector3.UP * 0.9; speed[i] += v.limit_length(12.0) * 3.4 * dt; _still = false
	if _still:
		return
	var most := 0.0
	for i in MOST:
		speed[i] += (-off[i] * 38.0 - speed[i] * 1.9) * dt; off[i] = (off[i] + speed[i] * dt).limit_length(0.9)
		most = maxf(most, off[i].length() + speed[i].length() * 0.1)
	if most < 0.01 and k == 0:
		_still = true
	for m in materials:
		m.set_shader_parameter("stirred", not _still)
		if not _still: m.set_shader_parameter("bodies", PackedVector4Array(bodies)); m.set_shader_parameter("stirs", at); m.set_shader_parameter("shoves", off)
