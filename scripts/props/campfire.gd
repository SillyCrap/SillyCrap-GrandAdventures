extends Area3D
class_name Campfire
## A campfire: a checkpoint. Fall off the mountain and you're back here.

var lit := false
var flame: CPUParticles3D
var light: OmniLight3D


func build(at: Vector3) -> Campfire:
	position = at
	var col := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(3, 3, 4)
	col.shape = b; col.position.y = 1.5
	add_child(col)
	for k in 4:                                                  # logs
		var l := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = 0.09; m.bottom_radius = 0.09; m.height = 1.0
		m.material = Mats.fiber_finish(false)
		l.mesh = m; l.rotation = Vector3(deg_to_rad(80), k * PI / 4.0, 0); l.position.y = 0.1
		add_child(l)
	flame = CPUParticles3D.new()
	flame.amount = 40; flame.lifetime = 0.7; flame.emitting = false
	flame.direction = Vector3.UP; flame.spread = 15; flame.initial_velocity_min = 1.2; flame.initial_velocity_max = 2.2
	flame.gravity = Vector3(0, 1, 0); flame.scale_amount_min = 0.25; flame.scale_amount_max = 0.5
	var fm := SphereMesh.new(); fm.radius = 0.2; fm.height = 0.4
	var fmat := StandardMaterial3D.new(); fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.vertex_color_use_as_albedo = true; fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.material = fmat
	flame.mesh = fm
	var g := Gradient.new(); g.set_color(0, Color(1, 0.85, 0.3, 1)); g.set_color(1, Color(1, 0.2, 0.05, 0))
	flame.color_ramp = g
	flame.position.y = 0.2
	add_child(flame)
	light = OmniLight3D.new(); light.light_color = Color(1, 0.64, 0.33); light.omni_range = 5.7; light.light_energy = 0
	light.omni_attenuation = 1.24 # warm the immediate rocks and logs without bleaching the snow farther away
	light.position.y = 0.8
	add_child(light)
	body_entered.connect(_on_body)
	return self


func light_up() -> void:
	lit = true
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.loop_at("fire_loop", self, -4.0)                         # crackling
	flame.emitting = true
	add_child(Smoke.new().build(Vector3(0, 0.4, 0), "embers"))
	add_child(Smoke.new().build(Vector3(0, 0.9, 0), "incense"))
	var tw := create_tween(); tw.tween_property(light, "light_energy", 2.2, 0.6)
	Game.set_checkpoint(global_position + Vector3(0, 0.5, 0))


func _on_body(b: Node) -> void:
	if b is Pet and not lit:
		light_up()
		(b as Pet).play_sound("hello")
		(b as Pet).event.emit("campfire")
