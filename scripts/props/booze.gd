extends Node3D
class_name Booze
## Casey's beer bottle, on a rope from his mouth. It drags along behind him over the snow; every so often he
## yanks the rope, the bottle flips up end over end, lands in his mouth, and he tips it back. Glug glug glug.

var owner_npc: Node3D
var bottle: Node3D
var rope: ImmediateMesh
var rope_mat: StandardMaterial3D
var trick := ""                     # "", "flip" (in the air), "drink" (bottoms up)
var trick_t := 0.0
var from := Vector3.ZERO
var next_trick := 8.0
var t := 0.0
var drinks := 0
var vel := Vector3.ZERO


func build(npc: Node3D) -> Booze:
	owner_npc = npc
	top_level = true
	name = "Booze"
	bottle = Node3D.new()
	add_child(bottle)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.35, 0.18, 0.05, 0.85); glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1; glass.metallic_specular = 0.9
	var body := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.07; bm.bottom_radius = 0.075; bm.height = 0.26
	bm.material = glass; body.mesh = bm; body.position.y = 0.13
	bottle.add_child(body)
	var neck := MeshInstance3D.new(); var nm := CylinderMesh.new(); nm.top_radius = 0.025; nm.bottom_radius = 0.065; nm.height = 0.14
	nm.material = glass; neck.mesh = nm; neck.position.y = 0.33
	bottle.add_child(neck)
	var label := MeshInstance3D.new(); var lm := CylinderMesh.new(); lm.top_radius = 0.077; lm.bottom_radius = 0.077; lm.height = 0.1
	var lmat := StandardMaterial3D.new(); lmat.albedo_color = Color(0.95, 0.85, 0.4); lm.material = lmat
	label.mesh = lm; label.position.y = 0.12
	bottle.add_child(label)
	rope = ImmediateMesh.new()
	rope_mat = StandardMaterial3D.new(); rope_mat.albedo_color = Color(0.55, 0.42, 0.25)
	rope_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rmi := MeshInstance3D.new(); rmi.mesh = rope
	rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rmi)
	return self


## Where his mouth is (the model faces +Z; the head's out front and up).
func mouth() -> Vector3:
	var n = owner_npc
	var sit: bool = n.state == "sit"
	var local := Vector3(0, (0.86 if sit else 0.68) * n.height, (0.5 if sit else 0.58) * n.height)
	return n.model_root.global_transform * local


func _ground_spot() -> Vector3:
	var n = owner_npc
	var back := Vector3(sin(n.facing), 0, cos(n.facing))
	return n.global_position - back * (n.height * 0.75 + 0.5) + Vector3(0, 0.07, 0)


func flip() -> void:
	trick = "flip"; trick_t = 0.0
	from = bottle.global_position
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("whoosh", from, -8.0, 1.5)


func _process(dt: float) -> void:
	t += dt
	if owner_npc == null or not is_instance_valid(owner_npc) or not owner_npc.visible:
		visible = false
		return
	visible = true
	var m := mouth()
	match trick:
		"":
			# dragged along behind: a springy follow over the snow, lying on its side
			var spot := _ground_spot()
			vel = vel.lerp((spot - bottle.global_position) * 4.0, minf(1.0, dt * 6.0))
			bottle.global_position += vel * dt
			bottle.global_position.y = spot.y + absf(sin(t * 7.0)) * minf(vel.length() * 0.02, 0.05)   # bumping along
			var d := m - bottle.global_position; d.y = 0
			if d.length() > 0.01:
				bottle.global_transform.basis = Basis.looking_at(-d.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5)
			if t > next_trick and owner_npc.state in ["sit", "walk", "idle"]:
				next_trick = t + randf_range(12.0, 22.0)
				flip()
		"flip":
			trick_t += dt / 1.1
			var k := minf(trick_t, 1.0)
			var p := from.lerp(m, k) + Vector3.UP * sin(k * PI) * 2.2       # up, over, and down into his mouth
			bottle.global_position = p
			bottle.rotation = Vector3(k * TAU * 2.5, t, 0)                  # end over end
			if trick_t >= 1.0:
				trick = "drink"; trick_t = 0.0
				drinks += 1
				var s = get_node_or_null("/root/Sfx")
				if s:
					s.play("pop", m, -6.0, 1.4)
				if owner_npc.has_method("say"):
					owner_npc.say("*glug glug glug*")
				if randf() < 0.4:                                           # now and then it mellows out the whole street
					Specials.use(owner_npc, get_tree().root.get_node_or_null("Main"), "drink")
		"drink":
			trick_t += dt
			bottle.global_position = m + Vector3.UP * 0.05
			var fwd := Vector3(sin(owner_npc.facing), 0, cos(owner_npc.facing))
			bottle.global_transform.basis = Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.75)   # bottoms up
			if fmod(trick_t, 0.45) < dt:
				var s2 = get_node_or_null("/root/Sfx")
				if s2:
					s2.play_stream(Folk.voice("glug"), m, -8.0, randf_range(0.8, 1.0))
			if trick_t > 1.6:
				trick = ""
				vel = Vector3.ZERO
				if owner_npc.has_method("say"):
					owner_npc.say(Folk.pick(["Ahhhh.", "*BUUURP*", "That's the stuff.", "Hic! ...Ahh."]))
	# the rope: mouth to bottle neck, sagging
	var neck: Vector3 = bottle.global_transform * Vector3(0, 0.4, 0)
	rope.clear_surfaces()
	if trick == "drink":
		return
	rope.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, rope_mat)
	for i in 13:
		var k2 := i / 12.0
		var p2 := m.lerp(neck, k2) - Vector3(0, sin(k2 * PI) * 0.25, 0)
		rope.surface_add_vertex(p2)
	rope.surface_end()
