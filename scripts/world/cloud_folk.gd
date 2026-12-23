extends Node3D
## Somebody you know, in cloud, over Bee-lantis: grown on their own bones (tools/land/sculpt_cloud.py), so they move the way they do down here.
## The body's one soft lump; round it stand a few hundred wisps that always look your way, and those are what makes the edge of it soft.
## This is one of them and what they can do. Who's there, and when, is cloud_show.gd's business.
const SHAPES := "res://assets/models/clouds/"
const BODY := preload("res://shaders/bee_cloud_folk.gdshader")
const WISP := preload("res://shaders/bee_cloud_wisp.gdshader")
const HOW := preload("res://scripts/visual/how_fine.gd")
## who (a character's model, as in characters.gd): where the bones and the moves come from
const WHO := {"stiffles": "res://assets/models/stiffles.glb", "larry": "res://assets/models/larry.glb", "ralph": "res://assets/models/folk/ralph.glb", "dolphin": "res://assets/models/sky/dolphin_seraphic.glb",
	"carl": "res://assets/models/folk/carl.glb", "belton": "res://assets/models/folk/belton.glb", "alf": "res://assets/models/folk/alf.glb", "casey": "res://assets/models/folk/casey.glb", "cheeks": "res://assets/models/folk/cheeks.glb",
	"walter": "res://assets/models/folk/walter.glb", "ram": "res://assets/models/folk/ram.glb", "gomez": "res://assets/models/folk/gomez.glb", "cat_frantic": "res://assets/models/folk/cat_frantic.glb"}

var who := ""; var big := 9.0             # from the middle of them out, metres
var anim: AnimationPlayer; var skins: Array[MeshInstance3D] = []; var paints: Array[ShaderMaterial] = []
var apart := 1.0; var apart_to := 1.0     # 0: all there. 1: blown to bits, and nothing left of it
var haste := 0.8                          # how much of that a second
var hop := 0.0; var rising := 0.0         # how high off their spot they are, and how fast
var squash := 0.0; var _give := 0.0
var inner: Node3D; var doing := ""


## The piece of a model that's most of it: what a cloud's bones are taken from.
static func main_piece(it: Node) -> MeshInstance3D:
	var best: MeshInstance3D = null; var most := 0
	for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null: continue
		var n := 0; for s in m.mesh.get_surface_count(): n += m.mesh.surface_get_array_index_len(s)
		if n > most: most = n; best = m
	return best


func build(who_: String, big_: float, layer: int) -> Node3D:
	who = who_; big = big_; name = "Cloud of " + who; var mesh: ArrayMesh = load(SHAPES + who + ".res"); var half: float = mesh.get_meta("half"); var mid: Vector3 = mesh.get_meta("mid")
	var it: Node3D = load(WHO[who]).instantiate(); inner = Node3D.new(); add_child(inner); inner.scale = Vector3.ONE * big / half; it.position = -mid; inner.add_child(it)
	var from := main_piece(it); var bones: Skeleton3D = from.get_node(from.skeleton) if not from.skeleton.is_empty() else from.get_parent()
	for wisps in [false, true]:
		var m := MeshInstance3D.new(); m.name = "Wisps" if wisps else "Lump"; m.mesh = load(SHAPES + who + "_wisps.res") if wisps else mesh; m.skin = from.skin; bones.add_child(m); m.skeleton = NodePath("..")
		var p := ShaderMaterial.new(); p.shader = WISP if wisps else BODY; p.set_shader_parameter(&"unit", 1.0 / half); if wisps: p.set_shader_parameter(&"billow", preload("res://assets/textures/weather/smoke_billow.png"))
		m.material_override = p; m.layers = layer; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = half * 1.6; m.lod_bias = 0.5 if HOW.lite else 1.0; skins.append(m); paints.append(p)
	for m: Node in it.find_children("*", "GeometryInstance3D", true, false): if m not in skins: m.free()
	for a: AnimationPlayer in it.find_children("*", "AnimationPlayer", true, false): anim = a
	if who == "ralph": load("res://scripts/visual/ralph_poses.gd").apply(anim, bones)
	_show(); return self


## Do this: a move of theirs, or the nearest thing they've got to it. [round]: over and over.
func act(moves: Array, round := true, fast := 1.0, blend := 0.4) -> float:
	if anim == null: return 0.0
	for m in moves:
		if not anim.has_animation(m): continue
		var a := anim.get_animation(m); if round and a.loop_mode == Animation.LOOP_NONE and doing != m: anim.play(m, blend, fast); anim.queue(m)
		if round: a.loop_mode = Animation.LOOP_LINEAR
		anim.play(m, blend, fast); doing = m; return a.length / fast
	return 0.0


## Blown to bits, or back together again.
func burst(fast := 1.5) -> void: apart_to = 1.0; haste = fast
func gather(fast := 0.45) -> void: apart_to = 0.0; haste = fast
func here() -> bool: return apart < 0.4


## Up they go: so high, in metres.
func jump(high: float) -> void:
	rising = sqrt(2.0 * 14.0 * high); squash -= 0.0; act(["leap", "hop", "air", "special", "act"], false, 1.0, 0.12)


## Where they are and which way they look, in the city's own metres; and the rest of it that goes on by itself.
func put(at: Vector3, way: float, dt: float, nose := 0.0, roll := 0.0) -> void:
	if hop > 0.0 or rising > 0.0:
		hop += rising * dt; rising -= 14.0 * dt
		if hop <= 0.0: hop = 0.0; _give = -minf(absf(rising) * 0.16, 2.2); rising = 0.0; act(["idle", "fly"], true)
	_give += (-70.0 * squash - 7.0 * _give) * dt; squash += _give * dt
	position = at + Vector3.UP * hop; rotation = Vector3(nose, way, roll); scale = Vector3(1.0 - squash * 0.45, 1.0 + squash, 1.0 - squash * 0.45); var was := apart; apart = move_toward(apart, apart_to, dt * haste)
	if apart != was: _show()


func _show() -> void:
	visible = apart < 0.995
	for p in paints: p.set_shader_parameter(&"apart", apart)
	if anim: anim.active = visible
