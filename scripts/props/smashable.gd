extends StaticBody3D
class_name Smashable
## Things to break: clay flower pots and blue-and-white porcelain vases round town. A head-butt, a charge,
## a gloved punch or a giant's stride smashes them: shards fly, the plant tumbles out, and now and then
## there's a gold nugget in the bottom. A while later one of the townsfolk wanders over and pulls a new one
## out from behind their back (and if nobody's about for ages, it turns up anyway).

const MATERIAL_AUDIO := preload("res://scripts/ambient/material_break_audio.gd")
const RESPAWN := 180.0                   # (only if nobody's come to replace it by then)
static var smashed_total := 0        # (tests)

var kind := "pot"                    # pot, vase
var height := 0.6
var looks: Node3D
var col: CollisionShape3D
var broken := false
var back_in := 0.0
var wait := 0.0                      # till someone's sent to replace it
var replacer: Node3D = null          # who's coming with a new one
var replaced := 0                    # times someone's put a new one out (tests)


func build(at: Vector3, kind_ := "pot", scale_ := 1.0) -> Smashable:
	kind = kind_
	position = at
	name = "Smashable"
	add_to_group("smashable")
	looks = Node3D.new()
	add_child(looks)
	looks.scale = Vector3.ONE * scale_
	match kind:
		"vase":
			height = 0.95 * scale_
			_vase()
		_:
			height = 0.55 * scale_
			_pot()
	col = CollisionShape3D.new()
	var sh := CylinderShape3D.new(); sh.radius = 0.28 * scale_; sh.height = height
	col.shape = sh; col.position.y = height * 0.5
	add_child(col)
	return self


static func _mat(c: Color, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough
	return m


func _pot() -> void:
	var clay := _mat(Color(0.72, 0.36, 0.22))
	var body := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.radial_segments = 20; cm.rings = 0
	cm.top_radius = 0.3; cm.bottom_radius = 0.2; cm.height = 0.42; cm.material = clay
	body.mesh = cm; body.position.y = 0.21; looks.add_child(body)
	var rim := MeshInstance3D.new(); var rm := TorusMesh.new(); rm.rings = 24; rm.ring_segments = 8; rm.inner_radius = 0.26; rm.outer_radius = 0.33; rm.material = clay
	rim.mesh = rm; rim.position.y = 0.42; looks.add_child(rim)
	# a winter plant in it: a little round evergreen, a dusting of snow, sometimes a red flower or two
	var leaf := _mat(Color(0.15, 0.4, 0.22))
	var bush := MeshInstance3D.new(); var bm := SphereMesh.new(); bm.radial_segments = 16; bm.rings = 7; bm.radius = 0.26; bm.height = 0.42; bm.material = leaf
	bush.mesh = bm; bush.position.y = 0.58; looks.add_child(bush)
	var cap := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radial_segments = 16; sm.rings = 6; sm.radius = 0.2; sm.height = 0.14; sm.material = _mat(Color(0.92, 0.94, 1.0))
	cap.mesh = sm; cap.position.y = 0.74; looks.add_child(cap)
	if randf() < 0.6:
		for k in randi_range(1, 3):
			var f := MeshInstance3D.new(); var fm := SphereMesh.new(); fm.radial_segments = 10; fm.rings = 4; fm.radius = 0.05; fm.height = 0.08
			fm.material = _mat(Color(0.85, 0.08, 0.15), 0.5)
			f.mesh = fm
			var a := randf() * TAU
			f.position = Vector3(cos(a) * 0.22, 0.6, sin(a) * 0.22)
			looks.add_child(f)


func _vase() -> void:
	var white := _mat(Color(0.94, 0.95, 1.0), 0.25)
	var blue := _mat(Color(0.15, 0.25, 0.7), 0.25)
	var parts := [[0.0, 0.16, 0.22, 0.12, white], [0.12, 0.3, 0.16, 0.38, white], [0.5, 0.24, 0.12, 0.12, blue],
		[0.62, 0.12, 0.1, 0.18, white], [0.8, 0.1, 0.13, 0.1, blue]]
	for p in parts:                                                     # bulb, belly, a blue band, neck, lip
		var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.radial_segments = 20; cm.rings = 0
		cm.bottom_radius = p[1]; cm.top_radius = p[2]; cm.height = p[3]; cm.material = p[4]
		m.mesh = cm; m.position.y = p[0] + p[3] * 0.5
		looks.add_child(m)


## Smashed (by a head-butt, a charge, a punch, a giant): shards everywhere.
func smash(_charge := false) -> bool:
	if broken:
		return false
	broken = true
	smashed_total += 1
	back_in = RESPAWN
	wait = randf_range(12.0, 25.0)
	replacer = null
	col.disabled = true
	looks.visible = false
	var parent := get_parent()
	var cols := [Color(0.72, 0.36, 0.22), Color(0.15, 0.4, 0.22)] if kind == "pot" else [Color(0.94, 0.95, 1.0), Color(0.15, 0.25, 0.7)]
	for k in 12:
		var c := RigidBody3D.new(); c.add_to_group("falls_in"); c.set_meta(&"size", 0.14)
		var mi := MeshInstance3D.new(); var m := BoxMesh.new()
		m.size = Vector3(randf_range(0.06, 0.16), randf_range(0.03, 0.06), randf_range(0.06, 0.14))
		m.material = _mat(cols[k % 2])
		mi.mesh = m; c.add_child(mi)
		var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = m.size; cs.shape = b; c.add_child(cs)
		c.collision_layer = 0; c.collision_mask = 1
		c.add_to_group("open_water_debris")
		parent.add_child(c)
		c.global_position = global_position + Vector3(randf_range(-0.2, 0.2), randf_range(0.1, height), randf_range(-0.2, 0.2))
		c.linear_velocity = Vector3(randf_range(-3, 3), randf_range(2, 5), randf_range(-3, 3))
		c.angular_velocity = Vector3(randf(), randf(), randf()) * 10.0
		var tw := c.create_tween(); tw.tween_interval(2.5); tw.tween_callback(c.queue_free)
	var s = get_node_or_null("/root/Sfx")
	if s:
		MATERIAL_AUDIO.play(s,global_position,"clay",-3.0,1.25 if kind=="vase" else .8,.2)
	var fx := get_tree().get_first_node_in_group("snowfx")
	if fx:
		fx.puff(global_position + Vector3.UP * 0.2, 0.5)
	if randf() < 0.25:                                                  # something in the bottom!
		var n := GoldNugget.new().build(global_position + Vector3(0, 0.3, 0))
		parent.add_child(n)
	return true


func _physics_process(dt: float) -> void:
	if not broken:
		return
	wait -= dt
	back_in -= dt
	if back_in <= 0.0:                                                  # nobody came: it turns up anyway
		_restore()
		looks.scale = Vector3.ONE * 0.01
		var tw := create_tween()
		tw.tween_property(looks, "scale", Vector3.ONE * _size(), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Waiting for someone to bring a new one?
func wants_replacing() -> bool:
	return broken and wait <= 0.0 and (replacer == null or not is_instance_valid(replacer))


## [who] pulls a new one out from behind their back and sets it down: up and over, plonk.
func put_back(who: Node3D) -> void:
	if not broken:
		return
	var h: float = who.get("height") if who.get("height") != null else 1.0
	var face: float = who.get("facing") if who.get("facing") != null else 0.0
	var behind: Vector3 = who.global_position - Vector3(sin(face), 0, cos(face)) * 0.35 + Vector3.UP * h * 0.5
	_restore()
	replaced += 1
	var home := global_position
	looks.global_position = behind
	looks.scale = Vector3.ONE * _size() * 0.85
	var top := behind.lerp(home, 0.5) + Vector3.UP * (h * 0.7 + 0.4)
	var tw := create_tween()
	tw.tween_property(looks, "global_position", top, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(looks, "global_position", home, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(looks, "scale", Vector3.ONE * _size(), 0.22)
	tw.tween_callback(func():
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.play("pop", global_position, -6.0, 0.9))


func _restore() -> void:
	broken = false
	replacer = null
	col.disabled = false
	looks.visible = true
	looks.position = Vector3.ZERO


func _size() -> float:
	return height / (0.95 if kind == "vase" else 0.55)
