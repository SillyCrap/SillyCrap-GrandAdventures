extends Node3D
## One leaf of a door on its hinges. Walk into it and it gives; charge it and it flies open, bangs off its stop and comes
## back, and if it catches somebody at a decent speed on the way they know about it. Left alone it swings to by itself.
## Lean on it when it's as far as it goes, and it folds back on the wall to let you by (on a balcony there's no other way past).
## Local +x runs from the hinge to the handle; angle 0 is shut. (scripts/buildings/pieces.gd hangs them: see _leaves.)
## For a door of your own: DOOR.hang(parent, mesh, where the hinge is, size) and that's all.

const STOP := 1.62                       # as far as it goes either way: square to the wall
const FOLDS := 2.70                      # but lean on it, and it goes this far
const BACK := 0.62                       # how much of its speed it keeps, banging off that
const QUICK := 15.0                      # radians a second: it won't go faster than this
const SHOVES := 2.6                      # caught by it this fast, metres a second, and you're shoved
const FLOORS := 5.4                      # and this fast, you're on your back
const THICK := 0.09

const STIR := preload("res://scripts/buildings/stir.gd")
@export_storage var size := Vector2(0.9, 2.1)            # handle to hinge, and how tall
@export_storage var rest := 0.0                          # where it hangs when nobody's about
@export_storage var angle := 0.0
var speed := 0.0
var bangs := 0
var smacks := 0
var _by := {}                            # who's close enough to touch it -> what we know of them
var _pushed: Node3D                      # who set it going (they get the blame, or the credit)
var _open := 0.0                         # and which way
var _since := 99.0
var _lean := 0.0                         # somebody's leaning on it: for so long yet it may go further than its stop
var _touch_audio_wait := 0.0


static func hang(parent: Node3D, mesh: Mesh, hinge: Transform3D, size_: Vector2, rest_ := 0.0, seen_to := 60.0) -> Node3D:
	var d = new(); d.name = "Door"; d.transform = hinge; d.size = size_; d.rest = rest_; d.angle = rest_
	var m := MeshInstance3D.new(); m.name = "Leaf"; m.mesh = mesh; m.visibility_range_end = seen_to; m.visibility_range_end_margin = 4.0; m.rotation.y = rest_; d.add_child(m)
	var a := Area3D.new(); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(size_.x + 1.6, size_.y, size_.x * 2.0 + 1.6); c.shape = b; c.position = Vector3(size_.x * 0.5, size_.y * 0.5, 0)
	a.collision_layer = 0; a.collision_mask = 1 | 2; a.monitorable = false; a.add_child(c); d.add_child(a)
	a.body_entered.connect(d._came,CONNECT_PERSIST); a.body_exited.connect(d._went,CONNECT_PERSIST)
	parent.add_child(d)
	return d


func _ready() -> void:
	add_to_group("swing_door"); set_physics_process(false)


func _came(who: Node3D) -> void:
	if who is CharacterBody3D:
		_by[who] = {"round": 0.45, "tall": 1.0, "again": 0.0, "side": 0.0, "touch_sound": false, "lean": 0.0}
		for c in who.get_children():
			if c is CollisionShape3D and c.shape and not c.disabled:
				if c.shape is BoxShape3D: _by[who].round = c.shape.size.x * 0.5; _by[who].tall = c.shape.size.y
				elif c.shape is CapsuleShape3D: _by[who].round = c.shape.radius; _by[who].tall = c.shape.height
				break
		set_physics_process(true)


func _went(who: Node3D) -> void:
	_by.erase(who)


## Give it a clout, as if from [where], [dir] at so many metres a second.
func hit(where: Vector3, dir: Vector3, fast: float, by: Node3D = null) -> void:
	var q := to_local(where); var d := Vector2(cos(angle), -sin(angle)); var along := clampf(Vector2(q.x, q.z).dot(d), size.x * 0.35, size.x); var v := global_transform.basis.inverse() * dir.normalized()
	speed = clampf(speed - v.dot(Vector3(sin(angle), 0, cos(angle))) * fast / along, -QUICK, QUICK); _pushed = by; _since = 0.0; set_physics_process(true)


func _physics_process(dt: float) -> void:
	_since += dt; _touch_audio_wait=maxf(0.0,_touch_audio_wait-dt); var here := false; var touched := false
	for who in _by.keys():
		if not is_instance_valid(who) or not who.is_inside_tree(): _by.erase(who); continue
		here = true
		if _meet(who, _by[who], dt): touched = true
		else: _by[who].touch_sound=false
	# a weak spring: open while anybody's in the doorway, to when they've gone
	var want := signf(_open) * 1.35 if here and _open != 0.0 else rest
	speed += ((want - angle) * (1.6 if here else 3.4) - speed * (0.55 if absf(speed) > 2.0 else 1.5)) * dt
	var folded := absf(angle) > STOP + 0.001; angle += speed * dt
	_lean = maxf(0.0, _lean - dt)
	if absf(angle) > STOP and (_lean > 0.0 or folded):     # (folded back: it comes to again when they're past)
		angle = clampf(angle, -FOLDS, FOLDS)
	elif absf(angle) > STOP:                                                # bang
		angle = clampf(angle, -STOP, STOP)
		if absf(speed) > 1.2:
			var loud := clampf((absf(speed) - 1.2) / 9.0, 0.0, 1.0); bangs += 1
			_say("thud" if loud > 0.35 else "punch", -16.0 + loud * 14.0, randf_range(0.9, 1.1) * (1.25 - loud * 0.35))
			STIR.poke(to_global(Vector3(size.x * 0.5, size.y * 0.5, 0)), global_transform.basis * Vector3(sin(angle), 0, cos(angle)) * signf(speed) * loud * 0.7)          # (it makes a draught)
			if loud > 0.5: get_tree().call_group("breakable_building", "rattled", to_global(Vector3(size.x, size.y, 0)), loud)
		speed *= -BACK if absf(speed) > 1.2 else 0.0
	($Leaf as Node3D).rotation.y = angle
	if not here and not touched and absf(angle - rest) < 0.012 and absf(speed) < 0.03:
		angle = rest; speed = 0.0; _open = 0.0; ($Leaf as Node3D).rotation.y = angle; set_physics_process(false)


## Somebody and the leaf: who's pushing whom?
func _meet(who: CharacterBody3D, about: Dictionary, dt: float) -> bool:
	about.again = maxf(0.0, about.again - dt)
	if "rig" in who and who.rig and who.rig.ragdolling: return false
	var q := to_local(who.global_position)
	if q.y > size.y - 0.05 or q.y + about.tall < 0.05: return false
	var d := Vector2(cos(angle), -sin(angle)); var n := Vector2(sin(angle), cos(angle)); var at := Vector2(q.x, q.z); var along := at.dot(d); var off := at.dot(n); var r: float = about.round + THICK * 0.5
	if along < -r * 0.5 or along > size.x + r:
		about.side = 0.0
		return false
	var reach := r if along <= size.x else sqrt(maxf(0.0, r * r - pow(along - size.x, 2.0)))
	if about.side == 0.0 or absf(off) > reach + 0.05: about.side = signf(off) if off != 0.0 else 1.0        # (which side of it they're on, so a fast one can't get past it unnoticed)
	var side: float = about.side; var deep: float = reach - off * side
	if deep <= 0.0: return false
	var arm := maxf(along, 0.28); var basis_ := global_transform.basis.orthonormalized(); var v3: Vector3 = basis_.inverse() * who.velocity
	var mine := -speed * arm; var theirs := Vector2(v3.x, v3.z).dot(n); var closing := (mine - theirs) * side
	if closing > 0.0:
		var out := basis_ * Vector3(n.x * side, 0, n.y * side)
		if mine * side > SHOVES and mine * side > absf(theirs) * 0.6 and about.again <= 0.0 and not (_pushed == who and _since < 0.22):       # it's coming at them
			about.again = 0.9; smacks += 1; _smack(who, out, closing)
			speed *= -0.30
		else:
			if theirs * side < -0.4:
				_pushed = who; _since = 0.0 if absf(theirs) > 5.0 else _since; _open = side
				# A genuine gentle body/leaf push, not Area3D proximity. One
				# hinge cue per continuous contact; the old charge hit remains.
				if not about.get("touch_sound",false) and absf(theirs)<6.0 and _touch_audio_wait<=0.0:
					var edge:=clampf(along,0.0,size.x)
					var height:=clampf(q.y+float(about.tall)*.5,.08,size.y-.08)
					var where:=to_global(Vector3(d.x*edge,height,d.y*edge))
					var sfx:=get_node_or_null("/root/Sfx")
					if sfx and sfx.has_method("play_contact"):
						sfx.play_contact("wood_metal",where,-12.0,randf_range(.92,1.07))
					_touch_audio_wait=.55
				about.touch_sound=true
			speed = clampf(-(theirs * (1.22 if absf(theirs) > 6.0 else 1.02)) / arm, -QUICK, QUICK)
			if absf(theirs) > 6.0 and about.again <= 0.0:
				about.again = 0.12; _say("punch", -5.0, 0.72)
				if "butt" in who and who.butt > 0.0:                      # a head-butt stops there. (The door doesn't, and it'll be back.)
					who.butt = 0.0; who.velocity = Vector3(out.x * 3.0, who.velocity.y, out.z * 3.0)
	# and out of the way: the leaf first, and whoever it is if it can't
	var turn := side * deep / arm; var into := theirs * side < -0.4 * maxf(0.8, Vector2(v3.x, v3.z).length()); about.lean = about.lean + dt if into and absf(angle + turn) > STOP else maxf(0.0, about.lean - dt); var most := FOLDS if about.lean > 0.12 else maxf(STOP, absf(angle))
	if most > STOP: _lean = 0.2
	var to := clampf(angle + turn, -most, most); var left := (angle + turn - to) * side * arm; angle = to
	if left > 0.01: who.move_and_collide(basis_ * Vector3(n.x, 0, n.y) * side * minf(left, 0.12))
	return true


func _smack(who: Node3D, out: Vector3, fast: float) -> void:
	_say("punch", -3.0, 0.85); _say("thud", -7.0, 1.2)
	if who.has_method("swatted"): who.swatted(out, fast)
	elif who.has_method("get_hit"): who.get_hit(out, clampf(fast * 0.13, 0.3, 0.95), _pushed if is_instance_valid(_pushed) else who)
	elif "velocity" in who: who.velocity += out * fast


func _say(sound: String, db: float, pitch: float) -> void:
	var sfx = get_tree().root.get_node_or_null("Sfx")
	if sfx: sfx.play(sound, to_global(Vector3(size.x * 0.6, size.y * 0.5, 0)), db, pitch)
