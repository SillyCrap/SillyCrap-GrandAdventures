extends Node
## A new story starts at home (the owner: "You can start it in the hut"). Stiffles is asleep in the hay and Larry in his bed; they wake
## up, one after the other, and there you are. Everybody else who's playing drops in as a blob of honey (honey_arrival.gd), onto the rug.
##
## main.gd calls wake() once a new game has begun. Tests that call game.start() themselves still begin in Lantern Town.
## Player 1 can cut it short: press something, or push the stick.

const HONEY := preload("res://scripts/props/honey_arrival.gd")
const SLEEP := 4.4                                 # seconds till the first one wakes
const TURN := 1.8                                  # and how long their camera takes to come round behind them

var main
var home
var beds: Array = []                               # who's asleep: {pet, up (when), awake}
var guests: Array = []                             # who's coming
var shots: Array = []                              # the players' cameras: {cam, from, to, start}
var _t := 0.0
var _z := 0.6
var _cut := false


static func can_wake(main_) -> bool:
	if main_.level == null or not is_instance_valid(main_.level.home): return false
	var h = main_.level.home
	if not h.is_inside_tree() or not is_instance_valid(h.house) or not h.house.is_inside_tree(): return false
	var fire = h.fire(main_.level)
	if not is_instance_valid(fire) or not fire.is_inside_tree() or not fire.checkpoint_position().is_finite(): return false
	if fire.seat_pads.size() != Game.CHECKPOINT_PADS.size(): return false
	for i in 7:
		if not h.bunk(i).is_finite() or not h.indoors(h.bunk(i)): return false
	return true


## Seed the actual home checkpoint before join() creates cameras or bodies.
## Fresh title starts only; explicit Load and network guests retain their path.
static func seed_home(main_) -> void:
	var fire = main_.level.home.fire(main_.level)
	fire.light_up()
	Game.set_block_signals(true)
	Game.set_checkpoint(fire.checkpoint_position(),1)
	Game.set_block_signals(false)
	for i in 2:
		var pet: Pet = [main_.stiffles,main_.larry][i]
		pet.global_position = main_.level.home.bunk(i)
		pet.velocity = Vector3.ZERO
		pet.reset_physics_interpolation()


static func wake(main_) -> Node:
	if not can_wake(main_): return null
	var me = new(); me.name = "StumpMorning"; me.main = main_; me.home = main_.level.home; main_.add_child(me); me._begin(); return me


func _begin() -> void:
	var spare := []; var heroes := [main.stiffles, main.larry]
	for i in 2:
		var p: Pet = heroes[i]
		var seated: bool = main.players.any(func(pl): return pl.pet == p and not pl.leaving)
		if p.roster_dormant and not seated: continue            # unselected sidekicks stay hidden
		if seated and p.roster_dormant:
			p.set_roster_dormant(false)
			p.controlled = true
		_put(p, i); p.dozing = true; beds.append({"pet": p, "up": SLEEP + 0.7 * beds.size(), "awake": false})
	for pl in main.players: if not pl.pet in heroes: spare.append(pl.pet)
	for i in spare.size():
		_put(spare[i], 2 + i); spare[i].dozing = true; spare[i].visible = false; guests.append({"pet": spare[i], "in": (SLEEP + 1.5 if beds.size() else 0.5) + 0.55 * i, "here": false})
	_save_here()
	for pl in main.players: _shoot(pl)
	main._flash("Good morning!"); main.far_rest.tick(main, 0.0, true)
	main._record_mobile_entry_stage("Opening: heroes in bunks")


func _put(p: Pet, spot: int) -> void:
	p.global_position = home.bunk(spot); p.velocity = Vector3.ZERO; var way: Vector3 = home.bunk_way(spot); p.facing = way; p.model_root.rotation.y = atan2(way.x, way.z); p.reset_physics_interpolation()


## If anything happens to them before they get to another fire, they're back in the yard. (Quietly: nobody's just found it.)
func _save_here() -> void:
	var fire = home.fire(main.level)
	if fire == null: return
	fire.light_up(); Game.set_block_signals(true)
	for pl in main.players: Game.set_checkpoint(fire.checkpoint_position(), pl.slot)      # (whoever turns up later drops in where the others are)
	Game.set_block_signals(false)


## To begin with you look at them from the middle of the room; then it comes round till you're looking at the door.
func _shoot(pl) -> void:
	var cam = pl.cam
	if cam == null: return
	cam.follow(pl.pet); var at: Vector3 = pl.pet.global_position; var mid: Vector3 = home.bunk(-1) - at; var door: Vector3 = home.doorway() - at
	var usual := {"yaw": atan2(-door.x, -door.z), "pitch": cam.pitch, "distance": cam.distance, "side": cam.side, "pivot_h": cam.pivot_h}
	var close := {"yaw": atan2(mid.x, mid.z) + 0.35, "pitch": -0.42, "distance": 3.0 if pl.pet.dozing and pl.pet.visible else 3.6, "side": 0.0, "pivot_h": 0.55}
	var shot := {"pl": pl, "cam": cam, "from": close, "to": usual, "start": -1.0}; shots.append(shot); _aim(shot, 0.0); cam._reset_target_sample(at); cam.global_position = at + Vector3(0, close.pivot_h, 0)


func _aim(shot: Dictionary, k: float) -> void:
	var cam = shot.cam; var e := k * k * (3.0 - 2.0 * k)
	cam.yaw = lerp_angle(shot.from.yaw + 0.05 * _t * (1.0 - e), shot.to.yaw, e)
	for what in ["pitch", "distance", "side", "pivot_h"]: cam.set(what, lerpf(shot.from[what] - (0.10 * minf(_t, SLEEP) if what == "distance" else 0.0), shot.to[what], e))


func _process(dt: float) -> void:
	_t += dt
	if not _cut and _t > 0.8 and main.players.any(func(pl): return pl.slot == 1 and _wants_up(pl)):
		_cut = true; var soon := 0.0
		for b in beds: if not b.awake: b.up = minf(b.up, _t + soon); soon += 0.35
		for g in guests: if not g.here: g["in"] = minf(g["in"], _t + 0.2 + soon); soon += 0.3
	if _t > _z and _t < SLEEP:
		_z = _t + 1.7
		for b in beds:
			if b.awake: continue
			var z = Anime.emote(b.pet, "zzz", 1.6); if z: z.pixel_size = 0.0042; z.position += Vector3(0.15, -0.55, 0)      # (they're lying down)
	var busy := false
	for b in beds:
		if b.awake or not is_instance_valid(b.pet): continue
		if _t >= b.up: _up(b)
		else: busy = true
	for g in guests:
		if g.here or not is_instance_valid(g.pet): continue
		if _t >= g["in"]: g.here = true; HONEY.bring(g.pet); _come_round(g.pet, 1.2)
		else: busy = true
	for shot in shots:
		if not is_instance_valid(shot.cam) or shot.get("done", false): continue
		var k: float = 0.0 if shot.start < 0.0 else clampf((_t - shot.start) / TURN, 0.0, 1.0)
		if k > 0.0 and Input.get_vector(shot.cam.prefix + "look_left", shot.cam.prefix + "look_right", shot.cam.prefix + "look_up", shot.cam.prefix + "look_down").length() > 0.2: k = 1.0      # (they've got hold of it)
		_aim(shot, k); if k >= 1.0: shot["done"] = true
		else: busy = true
	if not busy:
		main._record_mobile_entry_stage("Opening complete")
		queue_free()


func _up(b: Dictionary) -> void:
	var p: Pet = b.pet
	main._record_mobile_entry_stage("Opening: Stiffles waking" if p==main.stiffles else "Opening: Larry waking")
	b.awake = true; p.dozing = false; p.fidget = "yawn"; p.fidget_t = 1.6; p.next_fidget = 6.0; p.idle_t = 0.0; p.squash = -0.12; p.play_sound("hey"); _come_round(p, 0.5)


func _come_round(p: Pet, after: float) -> void:
	for shot in shots: if shot.pl.pet == p and shot.start < 0.0: shot.start = _t + after


static func _wants_up(pl) -> bool:
	if pl.remote or pl.device >= 100 and pl.device < 300: return false
	var x: String = pl.pet.prefix
	return Input.get_vector(x + "left", x + "right", x + "up", x + "down").length() > 0.35 or Input.is_action_just_pressed(x + "jump") or Input.is_action_just_pressed(x + "action")


## Whatever happens, nobody's left asleep.
func _exit_tree() -> void:
	for b in beds: if is_instance_valid(b.pet) and not b.awake: b.pet.dozing = false
	for g in guests: if is_instance_valid(g.pet) and not g.here: g.pet.dozing = false; g.pet.visible = true
