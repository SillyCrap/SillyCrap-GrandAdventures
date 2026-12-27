extends Node
class_name Story
## The story's end: the map, the bear's cave, the bear.
##  - Three torn pieces of the old map are hidden where it takes teamwork to reach: up the terrace's
##    mountain path (a climb), in the boulder pocket on the shelf (Stiffles' charge) and under the fallen log
##    (Larry's scoot). Walk into one to pick it up.
##  - With the whole map, the bear's cave at the summit stands open, and when you get up there the bear wakes.
##  - The fight: he charges whoever's nearest and ground-pounds anyone close. Bonk him (X, a head-butt, a
##    charge, a glide) while you've honey and SPLAT: he stops to lick it off. Five honeys and he's full,
##    nods off happy, and the queen bee buzzes over to thank you. No honey? Honey pots turn up round the top.
## Without the map, reaching the summit still ends the climb as before.

const PIECES := 3
const BEAR_HUNGER := 5
const STOMP_LOAD := 0.40
# The bear's imported right-paw gesture reaches its contact pose here.
const STOMP_CONTACT := 0.21
const CHARGE_LOAD := 0.52
signal map_changed(n: int)

var main
var pieces: Array = []              # the map pieces still out there
var found := 0
var _scraps := 0                     # bitmask; preserves exactly which landmarks were collected
var fight := false
var beaten := false
var hunger := BEAR_HUNGER
var bear: Npc
var attack_t := 3.0
var fed_t := 0.0                    # he's eating: no attacks
var pots_t := 0.0
var feeds := 0                      # (tests)
var stomps := 0
var charges := 0
var _bear_tell: StringName = &""
var _bear_tell_left := 0.0
var _bear_charge_target := Vector3.ZERO
var _guest_bear_initialized := false
var checkpoint_bear := preload("res://scripts/checkpoint_bear.gd").new()
var _guest_honey_gate := false
# Cosmetic-only, derived from the already host-synchronized kettle receipt ledger.
var _bear_corruption := preload("res://scripts/visual/checkpoint_bear_corruption.gd").new()


func setup(main_) -> Story:
	main = main_
	name = "Story"
	checkpoint_bear.setup(self)
	map_changed.connect(_update_bear_gate)
	return self


func _update_bear_gate(count: int) -> void:
	if main and main.folk:
		main.folk.set_bear_gate(count >= PIECES)


func build() -> void:
	var lv = main.level
	var t: float = lv.TERRACE_TOP
	var y: float = lv.SHELF_TOP
	for at in [Vector3(-11.9, t + 9.9, -27.6), Vector3(12.0, y + 0.9, -76.0), Vector3(-12.0, y + 0.7, -76.0)]:
		var p := _piece(at)
		p.set_meta("hint", "hint_map%d" % pieces.size())
		p.set_meta("map_index", pieces.size())          # (what the narrator says to point at it)
		lv.add_child(p)
		pieces.append(p)
	if main.folk:
		bear = main.folk.by_name.get("The Bear")


## A torn scrap of the old map (its own piece of the picture), fluttering about on the breeze where it
## caught, glowing a little.
func _piece(at: Vector3) -> Area3D:
	var a := Area3D.new()
	a.name = "MapPiece"
	a.position = at
	a.set_meta("home", at)
	a.set_meta("seed", pieces.size() * 2.1)
	a.add_to_group("map_piece")
	var cs := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = 0.9; cs.shape = sh
	a.add_child(cs)
	var m := MeshInstance3D.new(); var q := QuadMesh.new()
	var path := "res://assets/textures/map_piece_%d.png" % (pieces.size() + 1)
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; mat.alpha_scissor_threshold = 0.4
	mat.emission_enabled = true; mat.emission = Color(0.5, 0.38, 0.15); mat.emission_energy_multiplier = 0.35
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		mat.albedo_texture = tex
		q.size = Vector2(0.75, 0.75 * tex.get_height() / tex.get_width())
	else:
		mat.albedo_color = Color(0.92, 0.82, 0.55); q.size = Vector2(0.6, 0.45)
	q.material = mat; m.mesh = q; m.name = "Scrap"
	a.add_child(m)
	var glow := OmniLight3D.new(); glow.light_color = Color(1.0, 0.8, 0.4); glow.light_energy = 1.2; glow.omni_range = 3.0
	a.add_child(glow)
	a.body_entered.connect(func(b): if b is Pet and not b.puppet: _take(a, b))
	return a


## Back to the start: the map's lost again (the pieces back where they were hidden), the bear asleep.
func reset() -> void:
	checkpoint_bear.restore({})
	for p in pieces:
		if is_instance_valid(p):
			p.queue_free()
	pieces.clear()
	found = 0
	_scraps = 0
	build()
	restore_bear_ending(false)
	map_changed.emit(0)


func save_map() -> int:
	return _scraps


# The saved result is not the summit photo and never replays the ending sequence.
func restore_bear_ending(completed: bool) -> void:
	beaten = completed
	fight = false
	fed_t = 0.0
	hunger = 0 if completed else BEAR_HUNGER
	_clear_bear_attack()
	if bear:
		bear.extra["fight"] = false
		bear.extra["pose"] = "sleep"
		bear.state = "sleep"


func restore_map(mask: int) -> void:
	# Called once on a freshly built Story. Old saves have no field.
	_scraps = mask & ((1 << PIECES) - 1)
	found = 0
	for i in range(pieces.size()-1,-1,-1):
		var p: Area3D = pieces[i]
		if _scraps & (1 << int(p.get_meta("map_index"))):
			pieces.remove_at(i)
			p.queue_free()
			found += 1
	map_changed.emit(found)


## The pieces flutter where they caught: drifting in little loops, flipping over, dipping and lifting.
func _flutter() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for a in pieces:
		if not is_instance_valid(a):
			continue
		var home: Vector3 = a.get_meta("home"); var k: float = a.get_meta("seed")
		a.position = home + Vector3(sin(t * 0.9 + k) * 0.35, sin(t * 1.7 + k * 1.3) * 0.18 + 0.1, cos(t * 0.7 + k) * 0.3)
		var scrap: Node3D = a.get_node("Scrap")
		scrap.rotation = Vector3(sin(t * 2.3 + k) * 0.6, t * 1.1 + k, sin(t * 3.1 + k) * 0.35)


## The nearest honey to [from] (a pot, or a blob of it lying about), or null.
func nearest_honey(from: Vector3) -> Node3D:
	var best: Node3D = null; var bd := INF
	for h in get_tree().get_nodes_in_group("honey") + get_tree().get_nodes_in_group("honeydrop"):
		if not is_instance_valid(h) or not h.is_inside_tree() or h.is_queued_for_deletion() or not h.visible:
			continue
		var d: float = (h as Node3D).global_position.distance_to(from)
		if d < bd:
			bd = d; best = h
	return best


var sniffs := 0                     # (tests: how many honey-pointing puffs)
var sniff_dir := Vector3.ZERO

## A map piece knows where the honey is: a puff of smoke streams off whoever picked it up, for four
## seconds, pointing the way to the nearest honey.
func honey_smoke(who: Pet) -> void:
	var h := nearest_honey(who.global_position)
	if h == null:
		return
	sniffs += 1
	var p := SmokePlume.new().build(Vector3.UP * who.body_h * .8, "map scent")
	who.add_child(p)
	# Bind the updates to the plume. A pickup or despawn can remove the
	# target before the last turn. Stop emission without a dangling callback.
	var target: WeakRef = weakref(h)
	var aim := func():
		var honey := target.get_ref() as Node3D
		if not is_instance_valid(honey) or not honey.is_inside_tree() or not honey.visible:
			p.running = false
			return
		var dir := honey.global_position - p.global_position
		sniff_dir = dir.normalized() if dir.length() > .1 else Vector3.FORWARD
		p.global_basis = Basis(Quaternion(Vector3.UP,sniff_dir))
	aim.call()
	var steering := p.create_tween().set_loops(7)
	steering.tween_interval(.5)
	steering.tween_callback(aim)


func _take(a: Area3D, who: Pet) -> void:
	if not _authority() or not is_instance_valid(who) or who.puppet or not is_instance_valid(a) or a.is_queued_for_deletion():
		return
	pieces.erase(a)
	_scraps |= 1 << int(a.get_meta("map_index"))
	if main.quest_compass:
		main.quest_compass.credit_story(int(a.get_meta("map_index")), who)
	found += 1
	if main.narrator:
		main.narrator.progress()
	a.queue_free()
	Anime.emote(who, "sparkle", 1.6)
	main.react(who, "!!", Color(0.95, 0.8, 0.35))
	honey_smoke(who)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("bell", who.global_position, -2.0, 1.3)
	map_changed.emit(found)
	if found >= PIECES:
		if main.folk and main.folk.bear_gym_available():
			main._flash("The map's complete! The bear's cave at the summit is open...")
		else:
			main._flash("The map's complete! The bear is waiting at the summit...")
		if main.narrator:
			main.narrator.beat("map3", who)
	else:
		main._flash("A piece of the old map! (%d / %d)" % [found, PIECES])
		if main.narrator:
			main.narrator.beat("map1", who)


func has_map() -> bool:
	return found >= PIECES


func _authority() -> bool:
	return is_instance_valid(main) and not main.guest and (not main.net or main.net.mode != NetCoop.Mode.CLIENT)


## Shared story progression/physical gate state. Only the host creates it.
func network_bear_state() -> Array:
	if not _authority():
		return []
	var opened: bool = is_instance_valid(main.get("folk")) and main.folk.has_method("bear_gate_is_open") and main.folk.bear_gate_is_open()
	return [_scraps, opened, fight, beaten, hunger, honey_gate_unlocked(), Game.finite_pot_receipts_to_save(), checkpoint_bear.receipts.keys()]


## A guest may have joined from an already played local adventure. Rebuild
## only the map-piece nodes on first projection, then keep them as visual
## props. All collection, boss motion, honey spending and rewards are host-only.
func apply_network_bear_state(row: Array) -> bool:
	if not is_instance_valid(main) or not main.guest or row.size() not in [5,6,8]:
		return false
	if not (row[0] is int and row[1] is bool and row[2] is bool and row[3] is bool and row[4] is int):
		return false
	if row.size()>=6 and not row[5] is bool:return false
	if row.size()==8:
		if not row[6] is Array or not row[7] is Array:return false
		if row[6].size()>Game.finite_pot_ids().size() or row[7].size()>checkpoint_bear.required_ids().size():return false
		for id in row[6]:
			if not id is String or not Game.finite_pot_ids().has(id):return false
		for id in row[7]:
			if not id is String or not checkpoint_bear.required_ids().has(id):return false
	var mask: int = row[0]
	if mask < 0 or mask >= (1 << PIECES) or row[4] < 0 or row[4] > BEAR_HUNGER or (row[3] and (row[2] or row[4] != 0)):
		return false
	_guest_honey_gate = row.size()>=6 and row[5]
	if row.size()==8:
		Game.restore_finite_pot_receipts(row[6])
		checkpoint_bear.restore({"rewarded":row[7]})
		# Only host-confirmed collection removes an authored guest prop.
		for prop in get_tree().get_nodes_in_group("honey"):
			if prop.get("collectible_id") in row[6]:prop.queue_free()
	var watching_fight := _guest_bear_initialized and fight and not beaten
	if not _guest_bear_initialized:
		for old in pieces:
			if is_instance_valid(old):
				old.queue_free()
		pieces.clear()
		# Real campaign world is Node3D; a not-yet-mounted view may
		# still receive durable state without trying to construct terrain props.
		if main.get("level") is Node3D:
			build()
			_guest_bear_initialized = true
	_scraps = mask
	found = 0
	for index in PIECES:
		if mask & (1 << index):
			found += 1
	for piece: Area3D in pieces:
		if not is_instance_valid(piece):
			continue
		piece.visible = not bool(mask & (1 << int(piece.get_meta("map_index"))))
		piece.set_deferred("monitoring", false)
		piece.set_deferred("monitorable", false)
	fight = row[2]
	beaten = row[3]
	hunger = row[4]
	map_changed.emit(found)
	if is_instance_valid(main.get("folk")) and main.folk.has_method("apply_network_bear_gate"):
		main.folk.apply_network_bear_gate(row[1])
	# Late joiners see durable completion but do not replay the ceremony.
	# A guest who actually watched the live fight gets the existing local
	# celebration UI; guest continuation is already a no-save path.
	if watching_fight and beaten:
		main.bear_beaten()
	return true



## Everyone's at the top: with the map, the bear wakes (and that's the real ending).
func at_summit() -> bool:
	if not _authority():return false
	if checkpoint_bear.has_pending() or not checkpoint_bear.site.is_empty():return true
	if beaten or not has_map():
		return false
	if not fight:
		_start_fight()
	return true


func _start_fight() -> void:
	fight = true
	attack_t = 3.0
	_clear_bear_attack()
	hunger = BEAR_HUNGER
	if bear == null:
		return
	bear.extra["pose"] = "idle"
	bear.state = "idle"
	bear.extra["fight"] = true
	# The imported bear's big gesture doubles as the first waking roar.
	# It fits in the existing lead-in; the attack timer is not extended.
	if bear.anim and bear.anim.has_animation("special"):
		bear.hold("special",1.02)
	elif bear.anim and bear.anim.has_animation("act"):
		bear.hold("act",.9)
	Anime.emote(bear, "anger", 2.0)
	bear.say("You climbed all that way for my belt? Ring the bell.")
	main.react(bear, "RAAAH!!", Color(0.85, 0.1, 0.1), true)
	var s = get_node_or_null("/root/Sfx")
	if s:
		# One bell from the timekeeper's post. No camera or control lock.
		s.play("bell", bear.home + Vector3(7.76,1.78,-0.39), -4.0, 0.79)
		s.rumble(1.0)
	main.feel(bear.global_position, 1.0, 30.0)
	main._flash("THE BEAR! Bonk him while you've honey!")
	if main.narrator:
		main.narrator.beat("bear")


## Somebody bonks the bear. With honey: SPLAT, he eats it. Without: he shrugs it off.
func bonk(who: Pet) -> bool:
	if not _authority() or not is_instance_valid(who) or who.puppet or not fight or beaten or fed_t > 0.0:
		return false
	var g = get_node_or_null("/root/Game")
	if g == null or not g.spend_honey(1,g.wallet_owner(who)):
		main._flash("You need honey for the bear!")
		return false
	hunger -= 1
	feeds += 1
	fed_t = 3.0
	_clear_bear_attack()
	_splat(bear.global_position + Vector3.UP * bear.height * 0.6)
	bear.say(Folk.pick(["Mmmf... honey...", "*slurp*", "...that's... actually good.", "More. MORE."]))
	bear.play_act()
	if hunger <= 0:
		_win()
	return true


func _splat(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true; p.explosiveness = 0.95; p.amount = 26; p.lifetime = 1.2
	p.spread = 180; p.initial_velocity_min = 2.0; p.initial_velocity_max = 5.0; p.gravity = Vector3(0, -12, 0)
	var q := SphereMesh.new(); q.radius = 0.1; q.height = 0.2
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.65, 0.08); m.roughness = 0.2; q.material = m
	p.mesh = q
	main.level.add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("squish", at, 0.0, 0.8, 0.3)


func _win() -> void:
	beaten = true
	fight = false
	_clear_bear_attack()
	bear.extra["fight"] = false
	bear.extra["pose"] = "sleep"
	bear.state = "sleep"
	bear.say("Full... so... full. *yawn*")
	Anime.emote(bear, "hearts", 3.0)
	var qb = main.folk.by_name.get("Queen Bee") if main.folk else null
	if qb:                                                                 # the queen bee comes to say thanks
		qb.home = main.players[0].pet.global_position + Vector3(0, 0.5, 1.5)
		qb.say("You did it! My honey saved the mountain! Bzzzz!")
		Anime.emote(qb, "sparkle", 3.0)
	main.bear_beaten()


func honey_gate_unlocked() -> bool:
	return checkpoint_bear.all_rewarded() and Game.all_finite_pots_collected() if _authority() else _guest_honey_gate

func _exit_tree() -> void:
	_bear_corruption.clear()


func _physics_process(dt: float) -> void:
	checkpoint_bear.tick(dt)

func _process(dt: float) -> void:
	_flutter()
	_bear_corruption.tick(self,dt)
	if not _authority() or not fight or bear == null or beaten:
		return
	fed_t = maxf(0.0, fed_t - dt)
	_honey_supply(dt)
	if fed_t > 0.0:
		bear.state = "idle"
		return
	# bonks: anyone right by him pressing X (or charging into him)
	for p in main.all_pets():
		if p.puppet or p.fainted:
			continue
		var d: float = p.global_position.distance_to(bear.global_position)
		if d < bear.height * 0.9 + 1.0 and (p.power_t - p.last_action_t < 0.1 or p.charging > 0.0):
			if bonk(p):
				return
	if not _bear_tell.is_empty():
		_advance_bear_tell(dt)
		return
	attack_t -= dt
	if attack_t > 0.0:
		return
	attack_t = randf_range(3.0, 4.5)
	var target: Pet = null; var bd := INF
	for pl in main.players:
		if pl.leaving or pl.pet.fainted:
			continue
		var dd: float = pl.pet.global_position.distance_to(bear.global_position)
		if dd < bd:
			bd = dd; target = pl.pet
	if target == null:
		return
	if bd < 5.0:
		_start_bear_tell(&"stomp", STOMP_LOAD)
	else:
		# Commit to the spot he saw before winding up; no homing after it.
		_bear_charge_target = target.global_position
		var off := _bear_charge_target - bear.global_position
		bear.extra["charge_aim"] = atan2(off.x, off.z)
		_start_bear_tell(&"charge", CHARGE_LOAD)
		bear.say(Folk.pick(["RRAAARGH!", "GRAAH!", "Come here!"]))


func _start_bear_tell(move: StringName, duration: float) -> void:
	_bear_tell = move
	_bear_tell_left = duration
	bear.hold("crouch", duration)
	# Hold at the fully loaded stance until the moment of release.
	if bear.anim and bear.cur_anim == "crouch":
		bear.anim.speed_scale = 0.29 / duration


func _advance_bear_tell(dt: float) -> void:
	_bear_tell_left -= dt
	if _bear_tell_left > 0.0:
		return
	match _bear_tell:
		&"stomp":
			bear.play_act()
			_bear_tell = &"contact"
			_bear_tell_left += STOMP_CONTACT
		&"contact":
			_bear_tell = &""
			_stomp()
		&"charge":
			_bear_tell = &""
			bear.act_until = bear.clock
			bear.extra.erase("charge_aim")
			_charge(_bear_charge_target)


func _clear_bear_attack() -> void:
	_bear_tell = &""
	_bear_tell_left = 0.0
	if bear:
		bear.extra.erase("charge_aim")
		bear.extra.erase("charge_to")
		bear.extra.erase("charge_until")


## A ground-pound: everyone close goes flying.
func _stomp() -> void:
	stomps += 1
	bear.squash = -0.19
	var at := bear.global_position
	for p in main.all_pets():
		var off: Vector3 = p.global_position - at; off.y = 0
		if off.length() < 5.5 and not p.fainted and not p.puppet:
			p.knocked(off.normalized() * 1.4 if off.length() > 0.1 else Vector3.FORWARD)
	main.feel(at, 1.0, 12.0)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.rumble(0.9)
	var fx := get_tree().get_first_node_in_group("snowfx")
	if fx:
		fx.puff(at, 2.0)


## A lumbering charge at [who].
func _charge(at: Vector3) -> void:
	charges += 1
	bear.extra["charge_to"] = at
	bear.extra["charge_until"] = bear.clock + 2.2


## Not enough honey to go round? Pots turn up round the top.
func _honey_supply(dt: float) -> void:
	var g = get_node_or_null("/root/Game")
	pots_t -= dt
	if g == null or pots_t > 0.0:
		return
	# Only active authoritative seats can feed the bear. A wallet persists
	# after leaving, but it cannot suppress emergency honey for those left.
	var active := 0
	var seen := {}
	for pl in main.players:
		var slot := int(pl.slot)
		if not pl.leaving and not seen.has(slot) and g.wallet_owner(pl.pet)==slot:
			seen[slot] = true
			active += int(g.honey_for(slot))
	if active >= hunger:
		return
	pots_t = 6.0
	var at: Vector3 = bear.global_position + Vector3(randf_range(-9, 9), 0, randf_range(4, 12))
	at.y = main.level.summit.global_position.y + 0.6
	main.level.add_child(HoneyDrop.new().build(at + Vector3(0, 0.3, 0)))   # (quick to grab mid-fight)
