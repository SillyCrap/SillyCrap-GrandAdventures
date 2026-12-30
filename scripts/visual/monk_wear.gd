extends RefCounted
## The monks are Stiffles' and Larry's kin with the hat, the bell, the goggles, the scarf and the bags off, and a robe on (the owner, Dec 30). dress(who) does it to anybody whose model is
## "goat" or "llama", every time his model's put up; put(model) does it to a bare model. Made by tools/art/dress_monks.py + .gd; on the old bones, so they can do whatever they could before.
##   how: {"order": one of ORDERS, "coat": 0..3, "wet": 0..1, "beads": true}

const MADE := {"goat": "res://assets/models/monks/goat.res", "llama": "res://assets/models/monks/llama.res"}
const SKINS := "res://assets/models/monks/%s_robe%s.webp"
const ORDERS := {                                                # [the robe, the shirt under it]: another colour and how much of it. As made it's saffron over wine
	"brother": [Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0)],
	"novice": [Vector4(0.86, 0.76, 0.58, 0.92), Vector4(0.80, 0.42, 0.10, 0.95)],       # undyed. They've got to earn it
	"teacher": [Vector4(0.50, 0.10, 0.11, 0.95), Vector4(0.88, 0.50, 0.10, 0.95)],      # the other way round
	"pilgrim": [Vector4(0.27, 0.42, 0.62, 0.92), Vector4(0.62, 0.52, 0.38, 0.9)]}       # came in what they had
const COATS := [Color(1, 1, 1), Color(0.80, 0.76, 0.74), Color(1.10, 1.03, 0.94), Color(0.92, 0.80, 0.68)]
const BROWS := {"goat": {"browmesh_L": Vector3(0.012, -0.016, -0.034), "browmesh_R": Vector3(-0.004, -0.034, 0.050)}}
static var _worn := {}


static func kind_of(model: Node3D) -> String:
	if model.find_child("stiffles_rig", true, false): return "goat"
	return "llama" if model.find_child("larry_rig", true, false) else ""


static func dress(who, how := {}) -> void: who.on_visual_ready(func(m: Node3D): put(m, how))


static func put(model: Node3D, how := {}) -> MeshInstance3D:
	var kind := kind_of(model); if kind == "": return null
	for n in ["StifflesBrassBell", "LarryDetachedScarf"]: var off := model.find_child(n, true, false) as Node3D; if off: off.visible = false
	for n: String in BROWS.get(kind, {}):                        # (they stood where the brim of the hat hid them)
		var brow := model.find_child(n, true, false) as Node3D; if brow == null or brow.has_meta("monk"): continue
		var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]; brow.set_meta("monk", true); brow.position += sk.get_bone_global_rest(sk.find_bone(n.replace("browmesh", "brow"))).basis.inverse() * BROWS[kind][n]
	var body: MeshInstance3D
	for m: MeshInstance3D in model.find_children("Meshy*", "MeshInstance3D", true, false): if m.skin: body = m; break
	if body == null: return null
	if body.has_meta("monk"): return body
	var old := []; for i in body.mesh.get_surface_count(): old.append(body.get_active_material(i))
	var coat: int = posmod(int(how.get("coat", 0)), COATS.size()); var mesh: ArrayMesh = load(MADE[kind]); body.mesh = mesh; body.set_meta("monk", true)
	for i in mesh.get_surface_count():
		var called := mesh.surface_get_name(i)
		match called:
			"Body": body.set_surface_override_material(i, _coat(old[0], kind, coat))
			"Fur": body.set_surface_override_material(i, _fur(coat))
			"Beads": body.set_surface_override_material(i, _beads())
			"Robe": body.set_surface_override_material(i, _robe(kind, str(how.get("order", "brother")), float(how.get("wet", 0.0))))
			_: if called.begins_with("Old"): body.set_surface_override_material(i, old[int(called.substr(3))])
	return body


static func _coat(was: Material, kind: String, coat: int) -> Material:
	if coat == 0 or not was is BaseMaterial3D: return was
	var key := "coat %s %d" % [kind, coat]
	if not _worn.has(key): var m := was.duplicate() as BaseMaterial3D; m.albedo_color = COATS[coat]; m.set_meta("toon", true); _worn[key] = m
	return _worn[key]


static func _toon(m: StandardMaterial3D) -> StandardMaterial3D:
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON; m.specular_mode = BaseMaterial3D.SPECULAR_TOON; m.rim_enabled = true; m.rim = 0.35; m.rim_tint = 0.6; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.set_meta("toon", true); return m


static func _fur(coat: int) -> Material:
	var key := "fur %d" % coat
	if not _worn.has(key): var m := _toon(StandardMaterial3D.new()); m.albedo_color = COATS[coat]; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.95; _worn[key] = m
	return _worn[key]


static func _beads() -> Material:
	if not _worn.has("beads"): var m := _toon(StandardMaterial3D.new()); m.roughness = 0.42; _worn["beads"] = m
	return _worn["beads"]


static func _robe(kind: String, order: String, wet: float) -> Material:
	var key := "robe %s %s %.1f" % [kind, order, wet]
	if not _worn.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/monk_robe.gdshader"); m.set_shader_parameter("skin", load(SKINS % [kind, ""])); m.set_shader_parameter("relief", load(SKINS % [kind, "_n"])); m.set_shader_parameter("wet", wet); m.set_shader_parameter("swing", 1.0 - wet)
		m.set_shader_parameter("outer", ORDERS[order][0]); m.set_shader_parameter("shirt", ORDERS[order][1]); _worn[key] = m
	return _worn[key]
