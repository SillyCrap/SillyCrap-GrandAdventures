extends RefCounted
class_name Specials
## The townsfolk's own moves, for whoever is them: a player playing them (on X, see Pet._action), or the
## townsfolk themselves now and then.
##  - Casey drinks: everyone near him chills right out. Power-ups wear off on the spot, fights stop, and
##    they all slow down for a bit.
##  - Cheeks calls his gang: his chicks swarm whoever's closest.
##  - Alf plays: everyone in earshot stops what they're doing to listen.
##  - Ralph: a tap flips off whoever's nearest; holding the button pulls out his honey weed. Everyone in the
##    smoke moves the opposite way to what they mean to, for a while.

const MOVES := {"Casey": "drink", "Cheeks": "swarm", "Alf": "music", "Ralph": "flip"}
const REACH := 9.0                       # how far it carries
const CHILL := 8.0                       # seconds chilled out
const WEED := 9.0                        # seconds of everything going the wrong way
const COOL := {"drink": 14.0, "swarm": 16.0, "music": 12.0, "flip": 2.5, "weed": 25.0}
const CHILL_LINES := ["Duuude...", "Hey, it's all good.", "*sigh* ...nice.", "What were we fighting about?", "Mellow."]
const WEED_LINES := ["Whoa... which way's up?", "Why am I going backwards?!", "My legs are lying to me.", "*giggles*"]

static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


static func has(char_name: String) -> bool:
	return MOVES.has(char_name)


## [who] does their move (a player's pet or a townsperson). Returns false while it's cooling down.
static func use(who: Node3D, main, move := "") -> bool:
	var m: String = move if move != "" else MOVES.get(who.get("char_name"), "")
	if m == "" or now() < float(who.get_meta("special_" + m, -99.0)):
		return false
	who.set_meta("special_" + m, now() + COOL[m])
	match m:
		"drink": drink(who, main)
		"swarm": swarm(who, main)
		"music": music(who, main)
		"flip": flip(who, main)
		"weed": weed(who, main)
	return true


static func _say(who: Node3D, line: String) -> void:
	if who.has_method("say"):
		who.say(line)
	elif who.get("speech"):
		who.speech.say(line)


## Everyone (players' pets and townsfolk) within [r] of [at], but not [who].
static func near(main, at: Vector3, r: float, who: Node3D) -> Array:
	var out := []
	if main == null:
		return out
	for p in main.all_pets():
		if p != who and p.global_position.distance_to(at) < r:
			out.append(p)
	if main.folk:
		for n in main.folk.all:
			if n != who and not n.hidden_for_player and n.global_position.distance_to(at) < r:
				out.append(n)
	return out


static func drink(who: Node3D, main) -> void:
	_say(who, "*glug glug glug*... ahhhh.")
	Anime.emote(who, "hearts", 1.6)
	for o in near(main, who.global_position, REACH, who):
		if o.get("power") != null and o.power != "":
			Powers.end(o)                                              # (power-ups just... wear off)
		o.set_meta("chill_until", now() + CHILL)
		if o is Npc:
			o.extra.erase("grudge")
			if o.role == "cheeks":
				o.victim = null
		Anime.emote(o, "sweat", 1.2)
		if randf() < 0.5:
			_say(o, CHILL_LINES[randi() % CHILL_LINES.size()])
	if main and main.has_method("folk_note"):
		main.folk_note("Casey takes a swig... everybody chills out.", who.global_position)


## The playable command uses the original squad, not the hidden NPC's AI.
## Only the fenced drill yard is included; no picking other seats as targets.
static func in_chick_yard(at: Vector3, origin: Vector3) -> bool:
	var p := at-origin
	return p.x >= -22. and p.x <= 20. and p.z >= -16. and p.z <= 16. and absf(p.y) < 1.0


## Use the current real seat, never a puppet or an orphaned remote avatar.
## The LAN host receives its remote input through the same Pet controls.
static func authoritative_player(who, main) -> bool:
	if not is_instance_valid(main) or main.guest or not main.is_playing() or not is_instance_valid(who) or not who.controlled or who.puppet or who.fainted:
		return false
	if main.net and main.net.mode == NetCoop.Mode.CLIENT:
		return false
	for seat in main.players:
		if seat.pet == who and not seat.leaving:
			if not seat.remote:
				return true
			if not main.net or main.net.mode != NetCoop.Mode.HOST:
				return false
			return main.net.guests.values().any(func(g): return int(g.slot)==seat.slot)
	return false


static func player_chick_drill(who, main, grounded: bool) -> bool:
	if not authoritative_player(who,main) or who.who != "cheeks" or not main.folk:
		return false
	var boss: Npc = main.folk.by_name.get("Cheeks")
	if not is_instance_valid(boss) or not boss.hidden_for_player or not boss.extra.has("chick_drill_origin"):
		return false
	var origin: Vector3 = boss.extra["chick_drill_origin"]
	if not in_chick_yard(who.global_position,origin):
		return false
	if not grounded or who.power_t < float(who.get_meta("drill_ready_at",-1.0)):
		return true
	var enrolled: Array[Npc] = []
	for chick in main.folk.all:
		if chick.role == "chick" and chick.leader == boss and not chick.hidden_for_player \
				and chick.state not in ["flung","down"] and in_chick_yard(chick.global_position,origin):
			enrolled.append(chick)
	if enrolled.size() < 2:
		who.set_meta("drill_ready_at",who.power_t+1.8)
		_say(who,"Wait for the squad to reach the yard!")
		return true
	# Mirrored Cheeks share one squad; a live command cannot be taken over.
	for chick in enrolled:
		var active: Dictionary = chick.extra.get("player_drill",{})
		var caller = active.get("caller")
		if authoritative_player(caller,main) and caller != who \
				and caller.power_t < float(active["until"]) and in_chick_yard(caller.global_position,origin):
			return true
	boss.victim = null
	for chick in enrolled:
		var slot: int = chick.extra.get("drill_slot",0)
		var target := origin+preload("res://scripts/chick_camp_landform.gd").formation(slot)
		chick.extra["player_drill"] = {"caller":who,"until":who.power_t+7.5,"target":target}
	who.set_meta("drill_ready_at",who.power_t+11.0)
	who.set_meta("drill_pose_until",who.power_t+.78)
	_say(who,"Chicks, form up!")
	Anime.emote(who,"shock",1.1)
	return true


static func swarm(who: Node3D, main) -> void:
	if main == null or main.folk == null:
		return
	var boss: Npc = main.folk.by_name.get("Cheeks")
	if boss == null:
		return
	var best: Node3D = null; var bd := 12.0
	for o in near(main, who.global_position, 12.0, who):
		if o is Npc and o.role in ["chick", "cheeks", "camp_chick"]:
			continue
		var d: float = o.global_position.distance_to(who.global_position)
		if d < bd:
			bd = d; best = o
	if best == null:
		_say(who, "Nobody to get. Lucky them.")
		return
	boss.victim = best
	boss.state = "harass"
	boss.state_until = boss.clock + 9.0
	var nm: String = best.get("char_name") if best.get("char_name") != null else "them"
	_say(who, Folk.pick(Folk.CHEEKS_ORDER).replace("{who}", nm))
	Anime.emote(who, "shock")
	who.get_tree().create_timer(9.0, false).timeout.connect(Specials._recall.bind(boss))


static func _recall(boss) -> void:
	if is_instance_valid(boss):
		boss.set("victim", null)
		if boss.state == "harass":
			boss.state = "idle"


static func music(who: Node3D, main) -> void:
	_say(who, "*strums* This one's called 'Snow'.")
	Anime.emote(who, "hearts", 2.0)
	if main == null or main.folk == null:
		return
	for o in near(main, who.global_position, Folk.GUITAR_REACH, who):
		if o is Npc and not o.role in ["keeper", "medusa"] and o.extra.get("job", "") == "":
			o.listening_to = who
			o.extra["listen_until"] = o.clock + randf_range(6.0, 10.0)
			if o.role == "cheeks":
				o.victim = null
	if main.has_method("folk_note"):
		main.folk_note("Alf's playing... everybody stops to listen.", who.global_position)


static func flip(who: Node3D, main) -> void:
	var best: Node3D = null; var bd := 7.0
	for o in near(main, who.global_position, 7.0, who):
		var d: float = o.global_position.distance_to(who.global_position)
		if d < bd:
			bd = d; best = o
	var nm: String = best.get("char_name") if best and best.get("char_name") != null else "you"
	_say(who, Folk.pick(Folk.RALPH_FLIP).replace("{who}", nm))
	if best and main and main.folk:
		main.folk.flipped(best)


static func weed(who: Node3D, main) -> void:
	_say(who, "Heh. Heh heh. *puff*")
	var cloud := CPUParticles3D.new()                                  # a big sweet golden-green cloud
	cloud.one_shot = true; cloud.emitting = true; cloud.explosiveness = 0.6
	cloud.amount = 40; cloud.lifetime = 4.0
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; cloud.emission_sphere_radius = 1.5
	cloud.direction = Vector3.UP; cloud.spread = 80.0; cloud.gravity = Vector3(0, 0.15, 0)
	cloud.initial_velocity_min = 0.5; cloud.initial_velocity_max = 2.0
	cloud.scale_amount_min = 1.5; cloud.scale_amount_max = 3.5
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.8, 0.85, 0.45, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mat.albedo_texture = WaterFx._soft_dot()
	q.material = mat; cloud.mesh = q
	who.get_tree().current_scene.add_child(cloud) if who.get_tree().current_scene else who.get_parent().add_child(cloud)
	cloud.global_position = who.global_position + Vector3.UP
	who.get_tree().create_timer(5.0, false).timeout.connect(cloud.queue_free)
	for o in near(main, who.global_position, 7.0, who):
		o.set_meta("reversed_until", now() + WEED)
		Anime.emote(o, "dizzy", 1.5)
		if randf() < 0.6:
			_say(o, WEED_LINES[randi() % WEED_LINES.size()])
	if main and main.has_method("folk_note"):
		main.folk_note("Ralph's honey weed... everything's going the wrong way.", who.global_position)


## How [o]'s getting about is affected right now: [speed scale, reversed?].
static func effect(o: Node3D) -> Array:
	var t := now()
	var k := 0.55 if t < float(o.get_meta("chill_until", 0.0)) else 1.0
	if HoneyBog.sticky(o.global_position) and not o.has_meta(&"afloat"):
		k *= 0.45                                                         # (wading in honey: sticky)
	else:
		k *= lerpf(1.0,0.45,Valley.cave_honey(o.global_position))
	return [k, t < float(o.get_meta("reversed_until", 0.0))]
