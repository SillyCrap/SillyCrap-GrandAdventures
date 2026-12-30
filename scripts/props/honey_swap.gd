extends Node3D
## Somebody changes character (the owner: "a little plop sound where the old character pops out, a little honey drop pops up, and a new
## one pops in"). All over in under a second, and the new one can be steered from the start: the drop goes where they go.
##   HoneySwap.swap(HoneySwap.stand_in(old), new)     ask for the stand-in before [old] is moved or freed
##   HoneySwap.swap(null, somebody, 0.2)              just the drop and the popping in (or [new] null: just the popping out)

const LIQUID := preload("res://scripts/liquid/liquid.gd")
const SIZE := 0.24                                # the drop's radius
const OUT := 0.17                                 # the old one's gone
const HOP := 0.09                                 # the drop's on its way up
const POP := 0.50                                 # and here's the new one
const DONE := 0.84

var who: Pet
var old: Node3D                                   # what's left of the last one, for a moment
var drop: MeshInstance3D
var _t := 0.0
var _did := 0
var _tall := 1.0
var _at := Vector3.ZERO
var _ui_plop_played:=false
var _one := false                                 # there's somebody to come


## The way [p] looks right now: only the look of them, so [p] can go.
static func stand_in(p: Pet) -> Node3D:
	if not is_instance_valid(p) or not p.is_inside_tree() or not p.visible or p.fainted or p.roster_dormant: return null
	var holder := Node3D.new(); holder.name = "HoneySwapOld"; holder.top_level = true; p.get_parent().add_child(holder); holder.global_position = p.global_position
	var look: Node3D = p.model_root.duplicate(0)
	for body in look.find_children("*", "PhysicalBoneSimulator3D", true, false) + look.find_children("*", "CollisionObject3D", true, false) + look.find_children("*", "AudioStreamPlayer3D", true, false) + look.find_children("*", "AnimationPlayer", true, false): if is_instance_valid(body): body.free()
	holder.add_child(look); look.transform = Transform3D(p.global_basis, Vector3.ZERO) * p.model_root.transform; return holder


static func swap(old_: Node3D, new_: Pet, after := 0.0, ui_plop_played := false) -> Node3D:
	if old_ == null and new_ == null: return null
	var me = new(); me.name = "HoneySwap"; me.old = old_; me.who = new_; me._t = -after; me._ui_plop_played = ui_plop_played
	if new_: new_.model_root.visible = false
	(new_ if new_ else old_).get_parent().add_child(me); return me


func _ready() -> void:
	top_level = true; _one = who != null; _at = old.global_position if old else who.global_position; global_position = _at; _tall = maxf(who.body_h, 0.8) if who else 1.0
	drop = LIQUID.blob(SIZE); drop.visible = false; add_child(drop)


func _process(dt: float) -> void:
	_t += dt
	if _t < 0.0: return
	var here := _one and is_instance_valid(who)
	if _did == 0:
		_did = 1
		if not _ui_plop_played:_sound("honey_ploop", 1.5, -6.0)
	if is_instance_valid(old):                                          # a breath in, and gone: down into a plop of honey
		var k := clampf(_t / OUT, 0.0, 1.0); var thin := (1.0 + 0.7 * k) * (1.0 - k * k); old.scale = Vector3(thin * (1.0 + 0.3 * k), maxf(thin * (1.0 - 0.35 * k), 0.01), thin * (1.0 + 0.3 * k)).maxf(0.01)
		if k >= 1.0: LIQUID.splash(old.global_position + Vector3.UP * 0.15, 0.35, "honey", true); old.queue_free(); old = null
	if not here:
		if not is_instance_valid(old): queue_free()
		return
	if _t < POP:                                                        # up hops the drop, over to wherever they are by now, and down
		var k := clampf((_t - HOP) / (POP - HOP), 0.0, 1.0); drop.visible = _t > HOP
		global_position = _at.lerp(who.global_position, smoothstep(0.0, 1.0, k)); var high := _tall * 0.45 * k + 4.0 * k * (1.0 - k) * _tall * 0.95; var speed := absf(1.0 - 2.0 * k); var fat := minf(1.0, 0.35 + 3.0 * k) * (1.0 + 0.35 * smoothstep(0.75, 1.0, k))
		drop.position = Vector3(0, high + SIZE, 0); drop.scale = Vector3(1.0 - 0.28 * speed, 1.0 + 0.45 * speed, 1.0 - 0.28 * speed) * fat; return
	if _did == 1:
		_did = 2; drop.visible = false; who.model_root.visible = true; LIQUID.splash(who.global_position + Vector3.UP * _tall * 0.5, 0.55, "honey", true); _sound("honey_bubble_pop", 1.35, -5.0); who.play_sound("hello")
	var k := clampf((_t - POP) / (DONE - POP), 0.0, 1.0); var big := 1.0 - exp(-6.0 * k) * cos(k * 11.0)                       # (out they spring, a bit too far, and back)
	if k >= 1.0: queue_free(); return
	if not (who.rig and who.rig.ragdolling): who.model_root.scale = Vector3(1.0 + (1.0 - big) * 0.35, 1.0, 1.0 + (1.0 - big) * 0.35) * maxf(big, 0.06) * maxf(who.power_scale, 0.1)


## However it ends, there they are.
func _exit_tree() -> void:
	if is_instance_valid(old): old.queue_free()
	if _one and is_instance_valid(who): who.model_root.visible = true; who.model_root.scale = Vector3.ONE * maxf(who.power_scale, 0.1)


func _sound(name_: String, pitch: float, db: float) -> void:
	var s = get_node_or_null("/root/Sfx"); if s: s.play_stream(load("res://assets/audio/bog/%s.ogg" % name_), global_position + Vector3.UP * 0.5, db, pitch)
