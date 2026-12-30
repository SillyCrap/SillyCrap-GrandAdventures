extends StaticBody3D
## A lantern on a post, waiting for somebody's wish. Butt it, or lean on it, and it goes: up over the roofs with a slip of paper under it, and whoever's standing about can read what it says.
##   add_child(load("res://scripts/props/wish_post.gd").new().build(at, turn, place, which))
## The next one's lit a few seconds later: they've got plenty. "Every wish, it turned out, was for more lanterns." (pass_lights.gd)
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const LANTERNS := preload("res://scripts/props/sky_lanterns.gd")
const WISHES := ["MORE LANTERNS", "I WISH THAT BELL WOULD STOP", "MORE HAY", "SNOW. NO. LESS SNOW.", "A HAT THAT STAYS ON", "MORE LANTERNS", "TO BE A DOLPHIN. JUST TUESDAYS", "WHATEVER HE'S HAVING", "HONEY. THE SMOKING KIND", "THAT THE LLAMA STOPS FARTING", "MORE WISHES", "MORE LANTERNS", "A DOOR THAT SHUTS", "MY MOTHER-IN-LAW, BUT FURTHER", "NOTHING. JUST LOOKING.", "MORE LANTERNS PLEASE", "LEGS THAT MATCH", "TO SEE WHAT HAPPENS"]
const WAIT := 6.0
var sent := 0; var up := []; var _t := 99.0; var _which := 0; var _here: MeshInstance3D; var _shaken := -9.0
signal wished(text: String)


func build(at: Vector3, turn: float, place := {}, which := 0) -> Node3D:
	name = "WishPost%d" % which; _which = which; position = at; rotation.y = turn; add_child(MAKER.own("wish post", {"style": "teahouse", "seed": 2, "place": place, "age": 0.3}, _post, 50.0)); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.5, 1.5, 0.5); c.shape = b; c.position.y = 0.75; add_child(c)
	_here = _lantern(which); _here.position = Vector3(0, 1.52, 0); add_child(_here); return self


static func _post(s, _r, _look, _p) -> void:
	s.stand(Vector3(0.40, 0.16, 0.40), Vector3(0, -0.04, 0), "quoin"); s.post(Vector3(0, 0.1, 0), 0.95, 0.055, "red_paint", 8); s.box(Vector3(0.42, 0.05, 0.42), Vector3(0, 1.06, 0), "trim"); for k in 4: var a := TAU * (k + 0.5) / 4.0; s.beam(Vector3(sin(a) * 0.24, 1.08, cos(a) * 0.24), Vector3(sin(a) * 0.27, 1.27, cos(a) * 0.27), 0.022, 0.022, "gold")
	s.box(Vector3(0.34, 0.20, 0.03), Vector3(0, 0.74, 0.075), "paper"); s.box(Vector3(0.20, 0.015, 0.035), Vector3(0, 0.77, 0.076), "dark"); s.box(Vector3(0.14, 0.015, 0.035), Vector3(-0.02, 0.72, 0.076), "dark")      # (a slip, and somewhere to write it)


static func _lantern(i: int) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = LANTERNS.belly(); var skin := ShaderMaterial.new(); if LANTERNS._paper_shader == null: LANTERNS._paper_shader = Shader.new(); LANTERNS._paper_shader.code = LANTERNS.PAPER_SHADER
	skin.shader = LANTERNS._paper_shader; skin.set_shader_parameter("dye", LANTERNS.TINTS[i % 4][0]); skin.set_shader_parameter("flame", LANTERNS.TINTS[i % 4][1]); m.material_override = skin; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 160.0; return m


func smash(_charged := false) -> bool: return false
func smash_at(charged: bool, _where: Vector3, _normal: Vector3) -> bool: wish(); return not charged
func get_hit(_dir: Vector3, _hard := 1.0, _who: Node = null) -> void: wish()
func shake() -> void: if Time.get_ticks_msec() / 1000.0 - _shaken > 0.5: _shaken = Time.get_ticks_msec() / 1000.0; wish()


func wish() -> bool:
	if _t < WAIT: return false
	_t = 0.0; var text: String = WISHES[(_which * 5 + sent) % WISHES.size()]; sent += 1; _here.visible = false; var n := _lantern(_which + sent - 1); add_child(n); n.position = _here.position; var slip := MeshInstance3D.new(); var card := QuadMesh.new(); card.size = Vector2(0.30 + 0.072 * text.length(), 0.26); slip.mesh = card
	var paper := StandardMaterial3D.new(); paper.albedo_color = Color("f1e3c0"); paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; paper.cull_mode = BaseMaterial3D.CULL_DISABLED; paper.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; slip.material_override = paper; slip.position = Vector3(0, -0.62, 0); slip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(slip)
	var l := Label3D.new(); l.text = text; l.font_size = 48; l.pixel_size = 0.0028; l.outline_size = 0; l.modulate = Color("4a2413"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.render_priority = 2; l.position = slip.position; l.visibility_range_end = 40.0; n.add_child(l)
	up.append([n, 0.0]); var s := get_node_or_null("/root/Sfx"); if s: s.play("pop", global_position + Vector3.UP * 1.5, -10.0, 1.3); s.play("whoosh", global_position + Vector3.UP * 1.5, -16.0, 1.5)
	wished.emit(text); return true


func _process(dt: float) -> void:
	if _t < WAIT: _t += dt; if _t >= WAIT: _here.visible = true; _here.scale = Vector3.ONE
	for i in range(up.size() - 1, -1, -1):
		var n: MeshInstance3D = up[i][0]; up[i][1] += dt; var t: float = up[i][1]; var w := get_node_or_null("/root/Wind"); var blow: Vector3 = w.at(n.global_position) if w else Vector3.ZERO; var to := Vector3(blow.x, 0, blow.z) * 0.35 * smoothstep(4.0, 12.0, t) + Vector3.UP * lerpf(0.35, 1.35, smoothstep(0.0, 5.0, t)); n.global_position += to * dt; n.rotation = Vector3(0.06 * sin(t * 1.4), t * 0.12, 0.06 * cos(t * 1.1))
		if t > 40.0: n.queue_free(); up.remove_at(i)
