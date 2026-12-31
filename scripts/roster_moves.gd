extends RefCounted
## One per playable Pet. Locomotion still uses the existing walk speed and
## jump settings. Only the exact model owns its strikes and evasions.
## Each entry is [clip, seconds, cooldown]. Air travel and held/context
## specials stay with their original controllers.
const ATTACK := {
	"carl": ["double_buck", .65, .83],
	"belton": ["rising_cross", .48, .62],
	"alf": ["parting_hoof", .61, .84],
	"casey": ["saddle_cast", .57, 1.15],
	"cheeks": ["wing_clap", .43, .68],
	"walter": ["belly_skid", .76, 1.02],
	"ram": ["cane_sweep", .90, 1.15],
	"ralph": ["web_spring", .53, .78],
	"gomez": ["sled_spin", .67, .93],
	"cat_frantic": ["honey_slap", .43, .67],
}
const EVADE := {
	"stiffles": ["lazy_skip", .44, .85],
	"carl": ["haunch_swerve", .53, 1.00],
	"belton": ["rope_slip", .35, .72],
	"alf": ["soft_retreat", .58, 1.06],
	"casey": ["tipsy_weave", .58, .98],
	"cheeks": ["wing_skip", .38, .74],
	"walter": ["paddle_turn", .49, .83],
	"ram": ["cane_pivot", .60, 1.18],
	"ralph": ["bank_hop", .43, .79],
	"gomez": ["switchback", .51, .88],
	"cat_frantic": ["cat_pounce", .36, .70],
	"super_slug": ["shell_bank", .54, 1.04],
}
# Keep to three short lines on a compact split-screen character card.
const GUIDE := {
	"stiffles": "Tap X to headbutt ice\nHold X to charge\nRB · Lazy backskip",
	"larry": "Hold X to butt-scoot\nTap X for fart flight\nRB · Side shuffle",
	"carl": "X · Kick behind you\nA twice · Backflip\nRB · Haunch swerve",
	"belton": "X · Rising cross\nRB · Bob and weave",
	"alf": "Still X · Calm with guitar\nMoving X · Hoof sweep\nRB · Two-step retreat",
	"casey": "X · Rope-bottle swing\nStill RB · Swig\nMoving RB · Tipsy weave",
	"cheeks": "X · Clap or rally at camp\nStill RB · Honk\nMoving RB · Wing skip",
	"walter": "X · Belly slide\nA twice · Flap and climb\nRB · Paddle turn",
	"ram": "X · Cane sweep\nRB · Cane pivot",
	"ralph": "X · Frog spring and taunt\nHold X for honey haze\nRB · Bank hop",
	"gomez": "X · Spinning sled check\nRB · Switchback",
	"cat_frantic": "X · Honey slap\nRB · Side pounce",
	"super_slug": "Hold A to fly · X to ram foes\nStill RB · Honey milk\nMoving RB · Shell bank",
}
static func hint(who: String, offline: bool) -> String:
	if not offline:
		if who == "casey": return "X · Two-hoof stomp\nMoving RB · Tipsy weave"
	return GUIDE.get(who,"")

const STILL_SPECIAL := ["casey","cheeks","super_slug"]

const STOMP := ["farrier_stomp", .64, .88]

var clip := ""
var elapsed := 0.0
var duration := 0.0
var evading := false
var side := 1.0
var heading := Vector3.BACK
var next_attack := -1.0
var next_dodge := -1.0
var sweep_live := false
var contacts := {}
var _sphere: SphereShape3D
var _query: PhysicsShapeQueryParameters3D

func install(who: String, player: AnimationPlayer) -> void:
	if player and EVADE.has(who) and who != "super_slug":
		var moves := load("res://animations/moves/%s.res" % who) as AnimationLibrary
		if moves:
			player.add_animation_library(&"moves",moves)

func clear(reset := false) -> void:
	clip = ""
	sweep_live = false
	evading = false
	contacts.clear()
	if reset:
		next_attack = -1.0
		next_dodge = -1.0

func allowed(p) -> bool:
	return p.controlled and p.can_return_to_checkpoint() and not p.menu_input_blocked \
		and not p.pancake and not p.dozing and not p.celebrating and p.squish_t <= 0.0 \
		and p.shoved_t <= 0.0 and p.sliding <= 0.0 and not (p.rig and p.rig.ragdolling) \
		and p.glide <= 0.0 and p.walter_flight <= 0.0 and p._cheeks_assist_age < 0.0 \
		and not p.winding and p.charging <= 0.0 and p.butt <= 0.0 and not p.scooting \
		and not p._on_ride_surface(p)

func _start(p, data: Array, dodge: bool) -> void:
	clear()
	elapsed = 0.0
	duration = data[1]
	evading = dodge
	heading = p.facing
	clip = "moves/" + data[0]
	if dodge:
		next_dodge = p.power_t + data[2]
		clip += "_l" if side < 0.0 else "_r"
		p._fx("whoosh", -15.0, 1.14)
	else:
		next_attack = p.power_t + data[2]
	p.guitar_time = 0.0
	p.fidget = ""
	p.idle_t = 0.0

func attack(p, unmounted := false) -> void:
	if not clip.is_empty() or p.power_t < next_attack or not allowed(p):
		return
	_start(p,STOMP if unmounted else ATTACK[p.who],false)
	p._snow_ram_begin("roster")
	p._fx("whoosh",-12.0, .82 if p.who == "ram" else 1.18)

## Called before velocity integration. A stationary special always owns
## its button, even on cooldown. Never spend the same edge twice.
func steer(p, inp: Dictionary, grounded: bool, dt: float) -> void:
	var who: String = p.who
	if not EVADE.has(who):
		return
	var pressed := bool(inp.get("signature",false))
	var moving := (inp.move as Vector3).length_squared() > .0225
	if who in STILL_SPECIAL and not moving:
		pressed = false
	if pressed:
		inp.signature = false
	if clip.is_empty() and not pressed:
		return
	if not allowed(p) or (not grounded and who != "super_slug") or inp.jump \
			or inp.interact or p.checkpoint_strike or p._casey_arc >= 0.0 \
			or (who == "casey" and is_instance_valid(p._casey_bottle) and not p._casey_bottle.trick.is_empty()) \
			or (who == "cheeks" and (is_finite(p._cheeks_honk_fire) or p.power_t < maxf(
				float(p.get_meta("cheeks_honk_pose_until",-1.0)),float(p.get_meta("drill_pose_until",-1.0))))) \
			or (who == "super_slug" and (p.model.swig > 0 or p.power_t < p._snow_slug_ram_until)):
		clear()
		return
	if not clip.is_empty():
		elapsed += dt
		if elapsed >= duration:
			clear()
		else:
			inp.signature = false
			inp.action = false
			return
	if not pressed or inp.action or inp.action_held or p.power_t < next_dodge:
		return
	var lateral: float = inp.move.dot(Vector3(p.facing.z,0,-p.facing.x))
	side = signf(lateral) if absf(lateral) > .12 else -side
	_start(p,EVADE[who],true)

func phase() -> float:
	return clampf(elapsed / duration,0.,1.) if duration > 0.0 else 0.0

## All travel is a target velocity. Pet still applies acceleration, mud,
## water, wall collision, streaming boundaries and gravity.
func target() -> Vector3:
	var t := phase()
	var arc := sin(PI*t)
	var out := Vector3(heading.z,0,-heading.x) * side
	var late := sin(PI*maxf(0.,2.*t-1.))
	var early := sin(PI*minf(1.,2.*t))
	match clip.trim_suffix("_l").trim_suffix("_r"):
		"moves/lazy_skip": return -heading*5.2*arc + out*1.3*late
		"moves/haunch_swerve": return out*(4.6*arc+1.7*late) - heading*2.5*early
		"moves/rope_slip": return out*5.4*arc + heading*(2.6*late-2.0*early)
		"moves/soft_retreat": return -heading*(4.9*early+3.7*late) + out*2.1*arc
		"moves/tipsy_weave": return out*(7.8*early-2.4*late) + heading*3.6*arc
		"moves/wing_skip": return out*6.4*arc - heading*2.7*late
		"moves/paddle_turn": return out*4.8*arc + heading*(4.2*early-3.6*late)
		"moves/cane_pivot": return out*3.7*late - heading*2.2*arc
		"moves/bank_hop": return (out*5.5 - heading*3.4)*arc*arc
		"moves/switchback": return out*(7.2*early-3.3*late) + heading*(4.1*arc)
		"moves/cat_pounce": return (out*6.5 + heading*2.7)*sqrt(maxf(0.,arc))
		"moves/shell_bank": return out*5.7*arc - heading*3.3*arc*arc
		"moves/rising_cross": return heading*2.9*early
		"moves/parting_hoof": return heading*1.8*arc
		"moves/belly_skid": return heading*7.3*sin(PI*pow(t,.77))
		"moves/web_spring": return heading*6.2*arc*arc
		"moves/honey_slap": return heading*2.2*early
	return Vector3.ZERO

## World-space swept contacts. Each limb has its own active interval and
## centre path. The existing enemy controller decides whether damage counts.
func contact(p) -> void:
	if clip.is_empty() or evading or not allowed(p):
		return
	var t := phase()
	var reach := 0.0
	var elevation := 0.0
	var angle := 0.0
	var radius := .39
	var force := 1.0
	match clip:
		"moves/double_buck":
			if t < .28 or t > .60: return
			angle = PI + lerpf(-.16,.16,inverse_lerp(.28,.60,t))
			reach = 1.08
			elevation = .60
			force = 1.23
		"moves/rising_cross":
			if t < .23 or t > .56: return
			angle = .17*(1.0-t)
			reach = .85
			elevation = lerpf(.61,1.22,inverse_lerp(.23,.56,t))
			force = 1.32
		"moves/parting_hoof":
			if t < .26 or t > .54: return
			angle = lerpf(.38,-.32,inverse_lerp(.26,.54,t))
			reach = .83
			elevation = .46
			force = .90
		"moves/farrier_stomp":
			if t < .43 or t > .62: return
			reach = .82
			elevation = lerpf(.65,.19,inverse_lerp(.43,.62,t))
			radius = .45
			force = 1.17
		"moves/wing_clap":
			if t < .31 or t > .53: return
			reach = .65
			elevation = .58
			radius = .47
		"moves/belly_skid":
			if t < .22 or t > .77: return
			reach = .56
			elevation = .29
			radius = .32
		"moves/cane_sweep":
			if t < .38 or t > .68: return
			angle = lerpf(1.20,-.94,inverse_lerp(.38,.68,t))
			elevation = .44
			reach = .91
			force = 1.40
		"moves/web_spring":
			if t < .30 or t > .58: return
			reach = .66
			elevation = .58
		"moves/sled_spin":
			if t < .15 or t > .86: return
			angle = TAU*inverse_lerp(.15,.86,t)
			reach = .81
			elevation = .67
			radius = .43
		"moves/honey_slap":
			if t < .17 or t > .48: return
			angle = lerpf(.80,-.72,inverse_lerp(.17,.48,t))
			reach = .65
			elevation = .52
			force = .91
		_: return
	if _sphere == null:
		_sphere = SphereShape3D.new()
		_query = PhysicsShapeQueryParameters3D.new()
		_query.shape = _sphere
		_query.exclude = [p.get_rid()]
	var dir := heading.rotated(Vector3.UP,angle)
	var origin: Vector3 = p.global_position + Vector3.UP*elevation
	var at := origin + dir*reach
	_query.transform = Transform3D(Basis.IDENTITY,at)
	_sphere.radius = radius
	if not contacts.has(&"started"):
		contacts[&"started"] = true
		preload("res://scripts/land/life.gd").swipe(p.get_tree(),at,dir,1.0)
		p._fx("whoosh",-10.0,1.10)
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	sweep_live = true
	for hit in space.intersect_shape(_query,16):
		var obj = hit.collider
		if not is_instance_valid(obj) or contacts.has(hit.rid) or not obj.is_visible_in_tree():
			continue
		var pet: bool = obj.is_in_group("pet") and obj.has_method("can_return_to_checkpoint")
		if pet:
			# The chef's dedicated local co-op slap owns player contact exclusively.
			if p.who == "cat_frantic" or not obj.controlled or obj.menu_input_blocked \
					or not obj.can_return_to_checkpoint() or obj._on_ride_surface(obj) or (obj.rig and obj.rig.ragdolling):
				continue
		elif not (obj.has_method("get_hit") or obj.has_method("accept_player_ram") or obj.has_method("smash")):
			continue
		var to: Vector3 = (obj.global_position-p.global_position).slide(Vector3.UP)
		if not to.is_zero_approx() and to.normalized().dot(dir)<.2:
			continue
		var end := Vector3(obj.global_position.x,elevation+p.global_position.y,obj.global_position.z)
		var ray := PhysicsRayQueryParameters3D.create(origin,end,1,[p.get_rid(),hit.rid])
		if not space.intersect_ray(ray).is_empty():
			continue
		contacts[hit.rid] = true
		if pet:
			obj.squish()
			if obj.has_method("note_combat_aggressor"):obj.note_combat_aggressor(p)
			var lift := 3.5 if p.who == "belton" else 1.45
			var shove := dir*force*3.8
			if p.who == "gomez":
				shove = (dir+dir.cross(Vector3.UP))*2.8
			obj.velocity += shove + Vector3.UP*lift
		elif obj.has_method("accept_player_ram"):
			if not obj.accept_player_ram(p,dir,force,p.snow_ram_epoch): continue
		elif obj.has_method("get_hit"):
			obj.get_hit(dir,force,p)
		else:
			p._smash_contact(obj,false,at,-dir)
		p._fx("punch",-8.0,1.26/force,.28)
	sweep_live = false
