extends RefCounted
class_name Powers
## Power-ups, for the pets and for the townsfolk alike:
##  - "honey": a honey rush. Faster, bouncier... and way too high: the controls drift, and now and then
##    they do something random all by themselves.
##  - "gloves": boxing gloves. Action throws a punch that sends whoever's in front flying.
##  - "giant": huge for a while. Every step thuds (a tick on the controller), and they bowl people over.
## A player who grabs one gets the anime cut-in; a townsperson who grabs one gets up to no good.

const KINDS := ["honey", "gloves", "giant"]
const TIME := {"honey": 12.0, "gloves": 14.0, "giant": 11.0}
const TITLE := {"honey": "HONEY RUSH!!", "gloves": "BOXING GLOVES!!", "giant": "GIANT MODE!!"}
const COLOR := {"honey": Color(1.0, 0.7, 0.1), "gloves": Color(0.95, 0.2, 0.2), "giant": Color(0.4, 0.75, 1.0)}
const GIANT := 1.75
# The equipment is imported at raw glTF scale. The hero imports bake
# different root scales into their rigs, so recover it from the hoof link.
const HERO_RAW_HOOF_LINK := {"stiffles": 0.18236004, "larry": 0.20962125}
const HERO_BOXING_GEAR := {
	"stiffles": preload("res://assets/models/props/stiffles_boxing_gloves.glb"),
	"larry": preload("res://assets/models/props/larry_boxing_gloves.glb"),
}
const GLOVE_FIT := preload("res://scripts/visual/boxing_glove_fit.gd")
const PUNCH_LINES := ["Put 'em up!", "POW!", "Float like a butterfly...", "Who's next?!", "KA-POW!"]
const HONEY_LINES := ["WHEEEEE!", "I can see sounds!", "Honey honey honey honey", "Why is everything SPINNING", "Hehehehehe!"]
const GIANT_LINES := ["FEE FI FO FUM!", "I AM HUGE.", "Out of my way, tiny!", "*STOMP STOMP*"]
const FLUNG_LINES := ["OOF!", "Hey!", "What was THAT for?!", "Ow ow ow!", "Not cool!"]
const FIGHT_BACK := ["Oh, it's ON!", "You want some?!", "That's it!", "Come here!"]


## Give [who] (a Pet or an Npc) a power.
static func grant(who: Node3D, kind: String, main = null) -> void:
	if who.has_node("SpicyJui") or kind not in KINDS:return
	end(who)
	who.power = kind
	who.power_until = who.power_t + TIME[kind]
	who.set_meta("power_next", 0.0)
	if who is Pet:
		var p := who as Pet
		if kind == "honey":
			p.set_meta("base_speed", p.speed)
			p.speed *= 1.35
		if kind == "gloves":
			_gloves_on(p.model_root, p.body_h, p.model, p.who)
		if kind == "giant":
			p.power_scale = GIANT
		p.play_sound("happy", 1.2)
		p.event.emit("power")
	else:
		if kind == "gloves":
			_gloves_on(who.model_root, who.height)
		who.say(_pick({"honey": HONEY_LINES, "gloves": PUNCH_LINES, "giant": GIANT_LINES}[kind]))
	Anime.emote(who, "sparkle")
	if who is Pet:
		Sfx.play("bell", who.global_position, -2.0, 0.8)
		Sfx.play("whoosh", who.global_position, -4.0, 0.6, 0.3)
	else:                                                            # townsfolk: just a quiet ting, nothing in your face
		Sfx.play("bell", who.global_position, -16.0, 1.3)
	if main and main.has_method("powered_up"):
		main.powered_up(who, kind)


static func end(who: Node3D) -> void:
	if who.power == "":
		return
	if who is Pet:
		var p := who as Pet
		if p.has_meta("base_speed"):
			p.speed = p.get_meta("base_speed")
			p.remove_meta("base_speed")
		p.power_scale = 1.0
	_gloves_off(who.model_root)
	who.power = ""


static func _pick(a: Array) -> String:
	return a[randi() % a.size()]


## A separate prop scene mounts on the animated wrists, flipper tips or
## hooves. No glove is visible until the power is granted.
static func _mount_glove_gear(at: Node3D, figure: Node3D, model_key: String) -> bool:
	var rigs := figure.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty():
		return false
	var skeleton := rigs[0] as Skeleton3D
	var hero_shape := HERO_BOXING_GEAR.has(model_key)
	if not hero_shape and not GLOVE_FIT.PRESETS.has(model_key):
		return false
	var stem := "" if hero_shape else String(GLOVE_FIT.PRESETS[model_key][0])
	var roots: Array[StringName] = [&"FL_hoof", &"FR_hoof"]
	if not hero_shape:
		roots.assign([StringName(stem+".L"), StringName(stem+".R")])
	for bone in roots:
		if skeleton.find_bone(bone) < 0:
			return false
	var gear := (HERO_BOXING_GEAR[model_key] if hero_shape else HERO_BOXING_GEAR["larry"]) as PackedScene
	var kit := gear.instantiate()
	var pieces: Array[MeshInstance3D] = [
		kit.find_child("glove_L", true, false) as MeshInstance3D,
		kit.find_child("glove_R", true, false) as MeshInstance3D,
	]
	if pieces[0] == null or pieces[1] == null:
		kit.free()
		return false
	Anime.toonify(kit)
	var anchors: Array[BoneAttachment3D] = []
	for i in roots.size():
		var glove := pieces[i]
		var anchor := BoneAttachment3D.new()
		anchor.name = "BoxingGear" + String(roots[i])
		anchor.bone_name = roots[i]
		glove.add_to_group("power_glove")
		if hero_shape:
			var ratio: float = skeleton.get_bone_rest(skeleton.find_bone(roots[i])).origin.length() / HERO_RAW_HOOF_LINK[model_key]
			glove.position *= ratio
			glove.scale *= ratio
		else:
			glove.transform = GLOVE_FIT.fit_for(model_key,i)
		glove.owner=null # detached runtime prop no longer belongs to the imported kit scene
		glove.get_parent().remove_child(glove)
		anchor.add_child(glove)
		skeleton.add_child(anchor)
		anchors.append(anchor)
	kit.free()
	at.set_meta("power_glove_anchors", anchors)
	return true


## The glove mounts sit on the real hand bones of the transformed Slug.
static func _mount_slug_gear(at: Node3D, figure: Node3D) -> bool:
	var elbows: Array = figure.get("elbows")
	if elbows.size()!=2:
		return false
	var kit := (HERO_BOXING_GEAR["larry"] as PackedScene).instantiate()
	var pieces := [kit.find_child("glove_L",true,false),kit.find_child("glove_R",true,false)]
	if not pieces[0] is MeshInstance3D or not pieces[1] is MeshInstance3D:
		kit.free()
		return false
	Anime.toonify(kit)
	var holders: Array[Node3D] = []
	for i in elbows.size():
		var holder := Node3D.new()
		holder.name = "SlugBoxingGear"+str(i)
		elbows[i].add_child(holder)
		var glove := pieces[i] as MeshInstance3D
		glove.owner = null # Detach from the temporary kit before reparenting.
		glove.get_parent().remove_child(glove)
		holder.add_child(glove)
		var aim := Quaternion(GLOVE_FIT.GLOVE_AXIS.normalized(),Vector3.UP)
		glove.transform = Transform3D(Basis(aim).scaled(Vector3(1.37,1.25,1.17)),Vector3(0,.337,.024))
		glove.add_to_group("power_glove")
		holders.append(holder)
	kit.free()
	at.set_meta("power_glove_anchors",holders)
	return true


static func _gloves_on(at: Node3D, h: float, figure: Node3D = null, model_key := "") -> void:
	_gloves_off(at)
	if figure:
		if model_key=="super_slug":
			if _mount_slug_gear(at, figure):
				return
		elif _mount_glove_gear(at, figure, model_key):
			return
	# Leave the lightweight crowd-NPC fallback unchanged.
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.85, 0.08, 0.08); m.roughness = 0.35
	for side in [-1.0, 1.0]:
		var g := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.13 * maxf(h, 0.6); s.height = s.radius * 2.2
		s.material = m; g.mesh = s
		g.name = "GloveL" if side < 0.0 else "GloveR"                 # (two different names: a clash got one renamed,
		g.add_to_group("power_glove")                              #  and it never came off)
		g.position = Vector3(side * 0.22 * h, h * 0.55, 0.38 * h)
		at.add_child(g)


static func _gloves_off(at: Node3D) -> void:
	if at == null:
		return
	var anchors: Array = at.get_meta("power_glove_anchors", [])
	for anchor in anchors:
		if is_instance_valid(anchor):
			anchor.get_parent().remove_child(anchor)
			anchor.queue_free()
	if at.has_meta("power_glove_anchors"):
		at.remove_meta("power_glove_anchors")
	for c in at.get_children():
		if c.is_in_group("power_glove"):
			at.remove_child(c)                                         # (gone now, not at the end of the frame)
			c.queue_free()


## A pet's power-up clock (every physics frame, whatever they're doing: even lying in a heap).
static func tick(p: Pet, dt: float) -> void:
	p.power_t += dt
	if p.power != "" and p.power_t > p.power_until:
		end(p)
		p.play_sound("hey", 0.8)


## A pet's controls while powered up.
static func steer(p: Pet, inp: Dictionary, _dt: float) -> Dictionary:
	if inp.get("action", false):
		p.last_action_t = p.power_t
	if inp.get("interact", false):
		p.last_interact_t = p.power_t
	var fx := Specials.effect(p)                                     # chilled out by Casey; Ralph's honey weed
	if fx[0] < 1.0 or fx[1]:
		var mv: Vector3 = inp.get("move", Vector3.ZERO)
		inp["move"] = mv * fx[0] * (-1.0 if fx[1] else 1.0)
	if p.char_name == "Ralph" and inp.get("action_held", false):     # Ralph holding X: out comes the honey weed
		p.set_meta("weed_hold", float(p.get_meta("weed_hold", 0.0)) + _dt)
		if float(p.get_meta("weed_hold", 0.0)) > 0.9:
			p.set_meta("weed_hold", -99.0)
			Specials.use(p, p.get_tree().root.get_node_or_null("Main"), "weed")
	elif p.has_meta("weed_hold"):
		p.remove_meta("weed_hold")
	if p.power == "":
		return inp
	match p.power:
		"honey":                                                     # high as a kite: the stick drifts, things happen
			var mv: Vector3 = inp.move
			var drift := sin(p.power_t * 1.3) * 0.7 + sin(p.power_t * 3.7) * 0.25
			inp.move = mv.rotated(Vector3.UP, drift)
			if mv.length() < 0.2:
				inp.move = Vector3(sin(p.power_t * 0.9), 0, cos(p.power_t * 1.1)) * 0.35   # wandering off on their own
			if p.power_t > p.get_meta("power_next", 0.0):
				p.set_meta("power_next", p.power_t + randf_range(1.2, 2.8))
				match randi() % 3:
					0: inp.jump = true; inp.hold = true
					1: inp.action = true
					2: p.facing = p.facing.rotated(Vector3.UP, randf_range(-2.0, 2.0))
				if p.speech and randf() < 0.4:
					p.speech.say(_pick(HONEY_LINES))
		"gloves":
			if inp.action:
				inp.action = false
				inp.action_held = false
				punch(p, p.facing)
		"giant":
			var flat := Vector2(p.velocity.x, p.velocity.z).length()
			if flat > 1.5 and p.is_on_floor() and p.power_t > p.get_meta("power_next", 0.0):
				p.set_meta("power_next", p.power_t + 0.42)
				stomp(p)
	return inp


## A punch from [who] towards [dir]: whoever's just in front goes flying.
static func punch(who: Node3D, dir: Vector3, target_only:Node3D=null) -> Node3D:
	var best: Node3D = null; var bd := 2.0
	if who is Pet and who.power=="gloves":
		for e in who.get_tree().get_nodes_in_group("snow_ambush_enemy"):
			if not is_instance_valid(e) or e.network_replica or e.life<=0 or e.emerge_left>0.:continue
			var delta:Vector3=e.global_position-who.global_position
			if absf(delta.y)>.75:continue
			delta.y=0.
			if delta.length()<bd and (delta.length()<.6 or delta.normalized().dot(dir)>.2):
				bd=delta.length();best=e
	for o in _everyone(who):
		if target_only!=null and o!=target_only:continue
		var d: Vector3 = o.global_position - who.global_position; d.y = 0
		if d.length() < bd and (d.length() < 0.6 or d.normalized().dot(dir) > 0.2):
			bd = d.length(); best = o
	if who.model_root and not (who is Pet and who.begin_larry_jab()):
		var tw := who.create_tween()
		tw.tween_property(who.model_root, "position:z", 0.25, 0.06)
		tw.tween_property(who.model_root, "position:z", 0.0, 0.12)
	Sfx.play("whoosh", who.global_position, -10.0, 1.6)
	preload("res://scripts/land/life.gd").swipe(who.get_tree(), who.global_position + dir * 0.9 + Vector3.UP * 0.5, dir, 1.3)      # (a tree or a bush gets it too)
	if best == null and target_only!=null:return null
	if best == null:                                                 # nobody there: a pot will do
		for o in who.get_tree().get_nodes_in_group("smashable"):
			var d2: Vector3 = o.global_position - who.global_position; d2.y = 0
			if d2.length() < 1.6 and (d2.length() < 0.5 or d2.normalized().dot(dir) > 0.3):
				o.smash(true)
				break
		return null
	var push := (best.global_position - who.global_position); push.y = 0
	push = push.normalized() if push.length() > 0.01 else dir
	if best.is_in_group("snow_ambush_enemy"):
		if not best.controller.has_method("accept_player_glove") or not best.controller.accept_player_glove(best,who,dir):return null
	elif not knock(best, push, 1.3, who,true,"gloves" if target_only!=null and who is Npc else ""):return null
	Sfx.play("punch", best.global_position + Vector3.UP * 0.5, 2.0, 0.85, 0.4)
	return best


## Send [o] flying along [dir] ([force] 1 = a good punch). [by] might get what's coming to them.
static func knock(o: Node3D, dir: Vector3, force: float, by: Node3D = null, impact_haptics := true, town_kind:String="") -> bool:
	if o is Pet:
		if by is Npc and not town_kind.is_empty():
			# A committed town attack has one physical/health authority.
			# Refusal is a miss, not permission for a second generic ragdoll.
			if not by.townfolk_damage(o,dir,force,town_kind):return false
		else:
			(o as Pet).knocked(dir * force, by != null and "power" in by and by.power != "",by as Pet)
	elif o.has_method("get_hit"):
		o.get_hit(dir, force * 1.2, by)                              # flinch or flat on their back, then they react
	var main = o.get_tree().root.get_node_or_null("Main") if o.is_inside_tree() else null
	if impact_haptics and main and main.has_method("feel"):
		main.feel(o.global_position, 0.6 * force, 5.0)
	if main and force >= 1.0 and not (o is Pet) and main.has_method("impact"):
		main.impact(o.global_position, 8.0)                          # (a pet's knock-down does its own)
	return true


## A giant's footstep: a THUD, and anyone right by their feet gets bowled over.
static func stomp(who: Node3D) -> void:
	Sfx.play("thud", who.global_position, -2.0, 0.6, 0.45)
	var main = who.get_tree().root.get_node_or_null("Main")
	if main and main.has_method("powered_step_rumble"):
		main.powered_step_rumble(who)
	for o in _everyone(who):
		var d: Vector3 = o.global_position - who.global_position; d.y = 0
		if d.length() < 1.3:
			var direction:=d.normalized() if d.length()>.01 else Vector3.FORWARD
			if who is Npc and not who.townfolk_contact(o,direction,1.3,-1.):continue
			knock(o,direction,.6,who,false,"giant" if who is Npc else "")


## Everybody who could be punched or stomped on (but not [who]).
static func _everyone(who: Node3D) -> Array:
	var out: Array = []
	if not who.is_inside_tree():
		return out
	var main = who.get_tree().root.get_node_or_null("Main")
	if main:
		for p in main.all_pets():
			if p != who and is_instance_valid(p) and not p.fainted and p.visible:
				out.append(p)
		if main.folk:
			for n in main.folk.all:
				if n != who and n.visible and not n.hidden_for_player:
					out.append(n)
	# Opt-in arena opponents are deliberately not global Folk or network
	# actors. Gloves and giant stomps can target them only during a bout.
	for n in who.get_tree().get_nodes_in_group("pit_sparrer"):
		if is_instance_valid(n) and n!=who and n.can_be_hit_by(who):out.append(n)
	return out

