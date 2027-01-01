extends StaticBody3D
class_name PineTree
## A snowy pine. Bump into it (or charge it) and it shakes, and snow slides off the branches.

var h := 4.0
var top: Node3D
var shaken_at := -10.0
# the sway: a damped spring the wind pushes (and bumps kick)
var lean := Vector2.ZERO          # radians, tipping towards x / z
var lean_v := Vector2.ZERO
var stiff := 9.0
var phase := 0.0
var drop_t := 0.0
const DECORATIVE_PHYSICS := preload("res://scripts/visual/asset_physics.gd")
const SHED := preload("res://scripts/land/shed.gd")
var coat: ShaderMaterial                 # its own paint, once it's been hit: how much snow's on it
var white := FULL
var coming := []                         # its snow, on the way down: [from, to, how far through, which way they hit it]
const FULL := 0.72


func _init() -> void:
	add_to_group(&"far_rest_props")


func build(at: Vector3, height: float, pine: Material, snow: Material, summit_detail := false) -> PineTree:
	h = height
	position = at
	top = Node3D.new()
	add_child(top)
	var kit := Terrain.pine_kit()                                    # the pack's painted snowy pines, if they're there
	if not kit.is_empty():
		var m := MeshInstance3D.new(); m.mesh = kit[0]
		m.scale = Vector3.ONE * (kit[1] as float) * h
		m.position.y = -h * 0.03                                    # (roots just into the ground)
		m.rotation.y = at.x * 1.7 + at.z
		top.add_child(m)
		if summit_detail:
			upgrade_summit()
		var cs0 := CollisionShape3D.new(); var cyl0 := CylinderShape3D.new(); cyl0.radius = h * 0.12; cyl0.height = h * 0.6
		cs0.shape = cyl0; cs0.position.y = h * 0.3
		add_child(cs0)
		add_to_group("trees")
		stiff = 13.0 / (h * 0.35)
		phase = at.x * 0.37 + at.z * 0.21
		return self
	var trunk := MeshInstance3D.new(); var tm := CylinderMesh.new(); tm.top_radius = 0.12; tm.bottom_radius = 0.2; tm.height = h * 0.35
	var bark := StandardMaterial3D.new(); bark.albedo_color = Color(0.3, 0.2, 0.14)
	tm.material = bark; trunk.mesh = tm; trunk.position.y = h * 0.17
	add_child(trunk)
	for k in 3:
		var c := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = 0.0; cm.bottom_radius = h * (0.38 - k * 0.08); cm.height = h * 0.5; cm.material = pine
		c.mesh = cm; c.position.y = h * (0.3 + k * 0.22)
		top.add_child(c)
		var s := MeshInstance3D.new(); var sm := CylinderMesh.new()
		sm.top_radius = 0.0; sm.bottom_radius = h * (0.2 - k * 0.04); sm.height = h * 0.22; sm.material = snow
		s.mesh = sm; s.position.y = h * (0.44 + k * 0.22)
		top.add_child(s)
	var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = h * 0.12; cyl.height = h * 0.6
	cs.shape = cyl; cs.position.y = h * 0.3
	add_child(cs)
	add_to_group("trees")
	stiff = 13.0 / (h * 0.35)                                     # tall trees sway slower
	phase = at.x * 0.37 + at.z * 0.21
	return self


## Preserve the original tree body, root, height, wind and bump reaction;
## exchange only the rendered canopy for one individual detailed spruce.
func upgrade_summit() -> void:
	if not is_instance_valid(top) or has_meta("summit_conifer"):return
	for old in top.get_children():
		top.remove_child(old);old.queue_free()
	var id:=posmod(int(round(position.x*13.+position.z*7.)),4)
	var model:Mesh=load("res://scripts/summit_conifer.gd").variant(id)
	var mi:=MeshInstance3D.new();mi.mesh=model
	mi.scale=Vector3.ONE*h
	mi.rotation.y=position.x*1.7+position.z
	top.add_child(mi)
	set_meta("summit_conifer",id)
	set_meta("base_triangles",model.get_meta("full_triangles",0))
	set_meta("needle_cards",model.get_meta("individual_cards",0))

func reset_decorative_sway() -> void:
	lean = Vector2.ZERO
	lean_v = Vector2.ZERO
	if is_instance_valid(top):
		top.rotation = Vector3.ZERO


func _process(dt: float) -> void:
	var wind = get_node_or_null("/root/Wind")
	var t := Time.get_ticks_msec() / 1000.0
	if DECORATIVE_PHYSICS.enabled():
		var w: Vector3 = wind.at(global_position) if wind else Vector3.ZERO
		var flutter := 1.0 + 0.25 * sin(t * 2.3 + phase) + 0.15 * sin(t * 5.1 + phase * 2.0)
		var push := Vector2(w.x, w.z) * 0.012 * flutter * (h / 4.0)
		lean_v += (push * stiff - lean * stiff - lean_v * 2.2) * dt
		lean += lean_v * dt
		top.rotation = Vector3(lean.y, 0, -lean.x)
	if not coming.is_empty(): _come_down(dt)
	elif coat and white < FULL and t - shaken_at > 60.0: _whiten(minf(white + dt / 40.0, FULL))      # (and it snows on it again)
	# a strong gust shakes snow off the branches now and then
	drop_t -= dt
	if wind and wind.gust > 0.6 and drop_t <= 0.0 and randf() < 0.01:
		drop_t = 3.0
		var fx := get_tree().get_first_node_in_group("snowfx")
		if fx:
			fx.clump(global_position + Vector3(randf_range(-0.8, 0.8), h * randf_range(0.5, 0.85), randf_range(-0.8, 0.8)))


## Somebody's run into it.
func shake() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - shaken_at < 1.0:
		return
	knock(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.5)


func smash(_charged := false) -> bool: return false
func smash_at(charged: bool, _where: Vector3, normal: Vector3) -> bool: knock(-normal * (1.3 if charged else 0.6)); return not charged      # (flat out into a tree, it's you that stops)
func get_hit(dir: Vector3, hard := 1.0, _who: Node = null) -> void: knock(dir * hard)


## It swings, its snow comes down (some of it; hit it again, or hard, and the rest does), and a twig or two.
func knock(shove: Vector3) -> void:
	shaken_at = Time.get_ticks_msec() / 1000.0
	if DECORATIVE_PHYSICS.enabled(): lean_v += Vector2(shove.x, shove.z) * 2.2
	var at := global_position; SHED.twigs(self, at, _crown(), shove, h / 6.0)
	var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("thud", at + Vector3.UP, -8.0, 0.8)
	load("res://scripts/effects/bits.gd").of(self).burst(at + Vector3.UP * h * 0.45, "needle", Color("3f5f3c"), 9, Vector3.UP, Vector3.ONE * 1.2, 1.5)
	if white < 0.05: return
	if coat == null and top.get_child_count() > 0 and top.get_child(0) is MeshInstance3D:
		var m: MeshInstance3D = top.get_child(0); var paint: Material = m.mesh.surface_get_material(0) if m.mesh else null
		if paint is ShaderMaterial and paint.get_shader_parameter("usual") != null: coat = paint.duplicate(); m.material_override = coat
	if coming.is_empty(): coming = [white, 0.02 if shove.length() > 0.9 or white < FULL * 0.6 else white * 0.45, 0.0, shove]
	else: coming[1] = 0.02


func _crown() -> Vector3: return Vector3(0.12, 0.98, 0.27) * h


func _whiten(much: float) -> void: white = much; if coat: coat.set_shader_parameter("usual", Vector4(0.5, much, 0.0, 0.92))


func _come_down(dt: float) -> void:
	var was: float = coming[2]; coming[2] = minf(was + dt / 0.65, 1.0); _whiten(lerpf(coming[0], coming[1], coming[2])); var much := clampf((coming[0] - coming[1]) * 1.6, 0.05, 1.0); SHED.rain(self, global_position, _crown(), was, coming[2], much)
	if coming[2] >= 1.0: SHED.land(self, global_position, _crown(), much, coming[3]); coming = []
