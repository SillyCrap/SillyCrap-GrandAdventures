extends Node3D
## Can you get on? A post at the end of a passenger gangway, with a fire bowl on top. Red smoke and the upper, red lantern: wait.
## Green smoke and the lower, green one: there's a dolphin in and she'll take you. The green one blinks when she's about to go,
## and a bell rings each time it changes. (Which lantern is lit says the same as the colour, for anybody who can't tell red from green.)
##
##   SIGNAL.on(parent, at, saddle)              a post at [at] (its arm along +X), for the berth whose saddle's at [saddle]; both as [parent] sees them
##   SIGNAL.beside(parent, berth)               the same, but it finds itself a clear spot by the gangway. [berth] is the saddle, +Z the way the dolphin faces
##
## harbour.gd puts one at every berth. There's nothing to connect: it asks whatever's in the group "dolphin" whether it
## boards(there), as DolphinFerry does. So for a ride of your own: join that group, and have a func boards(at: Vector3) -> bool.

const HEARD := 42.0
const TOP := 3.72                         # the fire bowl, and the lanterns (harbour.gd draws the post)
const LAMPS := {false: Vector3(0.52, 3.02, 0), true: Vector3(0.52, 2.46, 0)}
const TINT := {false: Color("d8402c"), true: Color("3fb56a")}
const LAST_CALL := 3.5

var saddle := Vector3.ZERO                # in the parent's space
var open := false
var changes := 0                          # (tests)
var smoke: SmokePlume                      # (props/smoke_plume.gd)
var _globes := {}
var _glow: OmniLight3D
var _since := randf() * 0.2
var _clock := 0.0
var _call := INF                          # seconds till she goes
var _seek := false
var _known := false


static func on(parent: Node3D, at: Transform3D, saddle_: Vector3, order := {}, post := true) -> Node3D:
	var it = load("res://scripts/buildings/berth_signal.gd").new(); it.name = "BerthSignal"; it.saddle = saddle_; it.transform = at
	if post: it.add_child(load("res://scripts/buildings/building_maker.gd").piece("dock", "signal", Vector3(0.6, 4.0, 0.6), order.merged({"style": "dock", "seed": 1}), 90.0))
	it._make(); it.add_to_group("berth_signal"); parent.add_child(it, true)
	if int(order.get("fare",0))>0:it._fare_plaque(int(order.fare))
	return it


static func beside(parent: Node3D, berth: Transform3D, order := {}) -> Node3D:
	var it := on(parent, berth, berth.origin, order); it._seek = true; it.visible = false
	return it


func _fare_plaque(price:int)->void:
	# Two-sided wooden ticket plaque on the existing post, no obstruction.
	var plaque:=MeshInstance3D.new()
	var timber:=BoxMesh.new();timber.size=Vector3(1.12,.48,.10)
	timber.material=Mats.dark_wood();plaque.mesh=timber
	plaque.position=Vector3(0,1.74,0);plaque.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plaque)
	for side in [-1.,1.]:
		var label:=Label3D.new();label.text="%d GOLD\nPER PLAYER"%price
		label.position=Vector3(0,1.74,side*.057);label.rotation.y=0. if side>0. else PI
		label.font_size=28;label.pixel_size=.0035;label.outline_size=3
		label.modulate=Color("#f9d890");label.double_sided=false;label.visibility_range_end=36.
		add_child(label)

func _make() -> void:
	for k in [false, true]:
		var g := MeshInstance3D.new(); var ball := SphereMesh.new(); ball.radius = 0.155; ball.height = 0.33; ball.radial_segments = 14; ball.rings = 7; g.mesh = ball; g.position = LAMPS[k]; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 130.0
		var m := StandardMaterial3D.new(); m.emission_enabled = true; m.emission = TINT[k]; m.roughness = 0.6; g.material_override = m; add_child(g); _globes[k] = g
	smoke = SmokePlume.new().build(Vector3(0, TOP, 0), "signal"); smoke.tint = TINT[false]; add_child(smoke)
	_glow = OmniLight3D.new(); _glow.omni_range = 5.0; _glow.light_energy = 0.9; _glow.shadow_enabled = false; _glow.distance_fade_enabled = true; _glow.distance_fade_begin = 28.0; _glow.distance_fade_length = 12.0; add_child(_glow)
	_light(1.0)


func _process(dt: float) -> void:
	_clock += dt; _since += dt; _call -= dt
	if _since > 0.2: _since = 0.0; _look()
	if open and _call < LAST_CALL: _light(1.0 if fposmod(_clock * 2.6, 1.0) < 0.55 else 0.12)


func _look() -> void:
	if _seek or not is_inside_tree(): return
	var near := INF
	for p in get_tree().get_nodes_in_group("pet"):
		if p is Node3D: near = minf(near, p.global_position.distance_to(global_position))
	var there: Vector3 = (get_parent() as Node3D).global_transform * saddle; var now := false; var was := _call; _call = INF
	for d in get_tree().get_nodes_in_group("dolphin"):
		if d.has_method("boards") and d.boards(there): now = true; _call = minf(_call, d.goes_in() if d.has_method("goes_in") else INF)
	if now != open or not _known:
		open = now
		if _known:
			changes += 1; smoke.surge(2.2); var sfx = get_tree().root.get_node_or_null("Sfx")
			if sfx and near < HEARD: sfx.play_near("bell", global_transform * Vector3(0, TOP, 0), HEARD, -7.0, 1.3 if open else 0.8)
		_known = true; smoke.tint = TINT[open]; _light(1.0)
	elif open and was < LAST_CALL and _call >= LAST_CALL: _light(1.0)


func _light(k: float) -> void:
	for q in _globes:
		var m: StandardMaterial3D = _globes[q].material_override; var on_: float = k if q == open else 0.0
		m.albedo_color = TINT[q].darkened(0.62).lerp(TINT[q], on_); m.emission_energy_multiplier = 0.62 * on_
	_glow.position = LAMPS[open] + Vector3(0, 0, 0.35); _glow.light_color = TINT[open]; _glow.light_energy = 0.9 * k


## Somewhere to stand: boards underfoot, nothing in the way, out at the side and as near the saddle as it can get.
func _physics_process(_dt: float) -> void:
	if not _seek:
		set_physics_process(false); return
	if Engine.get_physics_frames() % 12 != 0: return
	set_meta("tries", int(get_meta("tries", 0)) + 1); var berth := transform if not has_meta("berth") else get_meta("berth") as Transform3D; set_meta("berth", berth); var whole := (get_parent() as Node3D).global_transform * berth
	var space := get_world_3d().direct_space_state; var room := BoxShape3D.new(); room.size = Vector3(0.62, 3.3, 0.62); var mine: Array[RID] = []
	for b in find_children("*", "CollisionObject3D", true, false): mine.append(b.get_rid())
	for z in [-3.7, -4.4, -5.2, -6.0, -7.0, -8.2]:
		for x in [5.0, -5.0, 4.4, -4.4, 3.8, -3.8, 3.2, -3.2, 2.7, -2.7]:
			var p := whole * Vector3(x, 0, z); var clear := true; var foot := INF
			for c in [Vector3.ZERO, Vector3(0.25, 0, 0.25), Vector3(-0.25, 0, -0.25), Vector3(0.25, 0, -0.25), Vector3(-0.25, 0, 0.25)]:
				var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + c + Vector3(0, 1.0, 0), p + c - Vector3(0, 0.7, 0), 1, mine))
				if under.is_empty() or foot < INF and absf(under.position.y - foot) > 0.12: clear = false; break
				foot = under.position.y
			if not clear or absf(foot - whole.origin.y) > 0.5: continue
			var q := PhysicsShapeQueryParameters3D.new(); q.shape = room; q.collision_mask = 1; q.exclude = mine; q.transform = Transform3D(whole.basis, Vector3(p.x, foot + 1.85, p.z))
			if space.intersect_shape(q, 1): continue
			global_transform = Transform3D(whole.basis * Basis(Vector3.UP, 0.0 if x > 0.0 else PI), Vector3(p.x, foot, p.z)); visible = true; _seek = false; set_meta("spot", Vector3(x, foot - whole.origin.y, z))
			return
	if get_meta("tries") > 25: push_warning("Berth signal: nowhere to stand by the saddle at %s" % whole.origin); queue_free()
