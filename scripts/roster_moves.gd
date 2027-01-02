extends RefCounted
## One per playable Pet. Locomotion still uses the existing walk speed and
## jump settings. Only the exact model owns its strikes and evasions.
## Each entry is [clip, seconds, cooldown]. Air travel and held/context
## specials stay with their original controllers.
const DEFENSE := preload("res://scripts/combat/defense.gd")
var defense := DEFENSE.new()
var answering := false
var assisting := false
var partner_opening:WeakRef
var footwork := false
var _slipped:WeakRef
var _slip_end := -1.
var _mark: WeakRef
var _scan_at := -1.
const CONTEXT := preload("res://scripts/combat/strike_context.gd")
# Extra deliberate combat-only chord, built from each hero’s actual rig.
const HERO_ATTACK := {
	"stiffles": ["hoof_jab", .52, .78, "FR_hoof", false, .39, 1.10],
	"larry": ["mule_kick", .66, .94, "BR_hoof", true, .43, 1.28],
	"carl": ["forehoof_snap", .62, .88, "frontfetlock.R", false, .40, 1.15],
	"alf": ["haunch_kick", .64, .95, "backfetlock.L", true, .42, 1.18],
	"belton": ["southpaw_hook", .51, .74, "front_hoof.L", false, .42, 1.24],
	"cheeks": ["webbed_snap", .59, .82, "toe_fan.R", false, .38, 1.05],
	"walter": ["flipper_cross", .56, .83, "walter_flipper_tip.R", false, .40, 1.12],
	"ram": ["cane_thrust", .70, 1.02, "hand_cane.R", false, .40, 1.23],
	"ralph": ["frog_side_kick", .63, .89, "webbed_toes.R", false, .40, 1.12],
	"gomez": ["paw_cross", .48, .76, "paw_digits.R", false, .39, 1.12],
	"cat_frantic": ["counter_paw", .49, .76, "paw_digits.L", false, .39, 1.10],
	"casey": ["tipsy_heel_stomp", .68, .96, "forecoffin.R", false, .41, 1.16],
}
const BUFFER_TIME := .55
const BUFFER_PHASE := .52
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
	"stiffles": "Tap X to headbutt ice\nHold X to charge\nRB · Dodge; hold RB + X · Hoof jab",
	"larry": "Hold X to butt-scoot\nTap X for fart flight\nRB · Dodge; hold RB + X · Mule kick",
	"carl": "X · Kick behind you\nA twice · Backflip\nRB · Swerve; hold RB + X · Forehoof snap",
	"belton": "X · Rising cross\nRB · Weave; hold RB + X · Southpaw hook",
	"alf": "Still X · Calm with guitar\nMoving X · Hoof sweep\nRB · Retreat; hold RB + X · Haunch kick",
	"casey": "X · Rope-bottle swing\nStill RB · Swig\nMove RB · Weave; hold RB + X · Heel stomp",
	"cheeks": "X · Clap or rally at camp\nStill RB · Honk\nMove RB · Skip; hold RB + X · Webbed snap",
	"walter": "X · Belly slide\nA twice · Flap and climb\nRB · Turn; hold RB + X · Flipper cross",
	"ram": "X · Cane sweep\nA twice · Chime twirl\nRB · Pivot; hold RB + X · Cane thrust",
	"ralph": "X · Frog spring and taunt\nHold X for honey haze\nRB · Hop; hold RB + X · Side kick",
	"gomez": "X · Spinning sled check\nHold second A · Coat glide\nRB · Switchback; hold RB + X · Paw cross",
	"cat_frantic": "X · Honey slap\nRB · Pounce; hold RB + X · Counter paw",
	"super_slug": "Hold A to fly · X to ram foes\nStill RB · Honey milk\nMove RB · Shell bank; then X · Rebound",
}
static func hint(who: String, offline: bool, labels:Dictionary={}) -> String:
	var text:String=GUIDE.get(who,"")
	if not offline and who=="casey":text="X · Two-hoof stomp\nMove RB · Weave; hold RB + X · Heel stomp"
	if labels.is_empty():return text
	var signature:String=labels.get("signature","Signature")
	var action:String=labels.get("action","Action")
	var direct:String=labels.get("direct","")
	var still:String=labels.get("still_signature",signature)
	# Substitute whole original control tokens before inserting mapped
	# labels, so a keyboard/PlayStation/Nintendo name can't be replaced twice.
	text=text.replace("hold RB + X","{direct}").replace("Still RB","Still {still}").replace("RB","{signature}").replace("X","{action}").replace("A","{jump}")
	return text.format({"action":action,"jump":labels.get("jump","Jump"),"signature":signature,"still":still,"direct":direct if not direct.is_empty() else "hold %s + %s"%[signature,action]})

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
var buffered := ""
var buffered_until := -1.
var _last_hero_contact := Vector3.INF
var impact_at := -INF

func install(who: String, player: AnimationPlayer) -> void:
	if player and EVADE.has(who) and who != "super_slug":
		var moves := load("res://animations/moves/%s.res" % who) as AnimationLibrary
		if moves:
			if who=="cheeks":moves=_cheeks_tracks(player,moves)
			player.add_animation_library(&"moves",moves)
	if player and HERO_ATTACK.has(who):
		var hero_lib:=load("res://animations/combat/%s.res"%who) as AnimationLibrary
		if hero_lib:
			var acting := preload("res://scripts/visual/strike_acting.gd")
			player.add_animation_library(&"combat",acting.performance(hero_lib,who,HERO_ATTACK[who][0]))

## Some imports of the separate air horn have no CheeksShout morph.
## Filter only the missing channel on a private copy, never the shared clip.
static func _cheeks_tracks(player:AnimationPlayer,library:AnimationLibrary)->AnimationLibrary:
	var base:=player.get_node_or_null(player.root_node)
	if base==null:return library
	var result:=library
	for key in library.get_animation_list():
		var clip:=library.get_animation(key)
		for i in range(clip.get_track_count()-1,-1,-1):
			if clip.track_get_type(i)!=Animation.TYPE_BLEND_SHAPE:continue
			var path:=clip.track_get_path(i)
			if path.get_concatenated_subnames()!=&"CheeksShout":continue
			var mesh:=base.get_node_or_null(NodePath(path.get_concatenated_names())) as MeshInstance3D
			if mesh!=null and mesh.find_blend_shape_by_name(&"CheeksShout")>=0:continue
			if result==library:result=library.duplicate() as AnimationLibrary
			if clip==library.get_animation(key):
				clip=clip.duplicate() as Animation
				result.remove_animation(key)
				result.add_animation(key,clip)
			clip.remove_track(i)
	return result

func clear(reset := false, preserve_buffer := false) -> void:
	defense.clear(reset)
	if not preserve_buffer:_slipped=null
	answering = false
	assisting = false
	footwork = false
	_mark = null
	_scan_at = -1.
	clip = ""
	sweep_live = false
	evading = false
	contacts.clear()
	impact_at = -INF
	_last_hero_contact=Vector3.INF
	if reset or not preserve_buffer:
		buffered=""
		buffered_until=-1.
	if reset:
		partner_opening = null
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

func _special_free(p)->bool:
	if p.who=="casey" and ((is_instance_valid(p._casey_bottle) and not p._casey_bottle.trick.is_empty()) or (is_instance_valid(p._casey_overdrive) and (p._casey_overdrive.drive>0. or p._casey_overdrive.blend>.01))):return false
	if p.who=="cheeks" and (is_finite(p._cheeks_honk_fire) or p.power_t < maxf(float(p.get_meta("cheeks_honk_pose_until",-1.0)),float(p.get_meta("drill_pose_until",-1.0)))):return false
	if p.who=="cat_frantic" and p.power_t<p._chef_slap_until:return false
	if p.who=="carl" and is_instance_valid(p._carl_jump) and p._carl_jump.phase!=0:return false
	if p.who=="alf" and is_instance_valid(p.guitar_visual) and (p.guitar_visual.play_weight>.0001 or p.guitar_visual.patched):return false
	if p.who=="super_slug" and (p.model.swig>0. or p.power_t<p._snow_slug_ram_until):return false
	return p.power.is_empty() and p._larry_pose.is_empty() and not p.checkpoint_strike and p._casey_arc<0. and p.guitar_time<=0. and not (p.face_pose and p.face_pose.action in ["chew","spicy"] and p.face_pose.action_age<p.face_pose.action_length)

func _hero_allowed(p,grounded:bool)->bool:
	return grounded and HERO_ATTACK.has(p.who) and allowed(p) and _special_free(p) and p.power_t>=next_attack and p.anim and p.anim.has_animation("combat/"+HERO_ATTACK[p.who][0]) and CONTEXT.can_request(p)

func _hero_start(p)->void:
	var data:Array=HERO_ATTACK[p.who]
	_start(p,data,false)
	clip="combat/"+data[0]
	p._snow_ram_begin("roster")
	p._fx("whoosh",-12.0,1.12 if p.who=="stiffles" else .88)

func _buffer(p,kind:String)->void:
	# One fresh edge, no hold-repeat or input-driven damage shortcut.
	if buffered!="" or not CONTEXT.can_request(p):return
	var ready:float=p._slug_ready if kind=="slug_check" else (next_dodge if kind=="dodge" else next_attack)
	if ready-p.power_t>BUFFER_TIME:return
	buffered=kind
	buffered_until=p.power_t+BUFFER_TIME

func defend(p, actor:Node3D) -> int:
	if not allowed(p) or p.puppet or not p.power.is_empty() or not p.is_on_floor():return DEFENSE.Result.MISS
	var t := -1.
	if evading and not clip.is_empty():
		t = phase()
	elif p.who=="larry" and p._larry_pose.begins_with("larry_dodge") and p.anim and p.anim.has_animation(p._larry_pose):
		t = 1.-(p._larry_until-p.power_t)/maxf(.01,p.anim.get_animation(p._larry_pose).length)
	elif not clip.is_empty() or not _special_free(p):return DEFENSE.Result.MISS
	var outcome := defense.receive(p.who,p.power_t,actor,p.global_position,t)
	if outcome==DEFENSE.Result.PARRY:
		p._fx("punch",-10.,1.36,.25)
	elif outcome==DEFENSE.Result.BLOCK:
		p._fx("punch",-13.,.76,.18)
	elif outcome==DEFENSE.Result.SLIP:
		# Only a real avoided contact offers a quick turn into a riposte.
		# Keep the dodge and its cooldown, remember one attacker briefly.
		_slipped = weakref(actor)
		_slip_end = p.power_t+.56
		p._fx("whoosh",-16.,1.32)
	if outcome!=DEFENSE.Result.MISS:
		var level:=p.get_tree().root.get_node_or_null("Main") as Node
		if level!=null and level.has_method("feel"):
			level.feel(p.global_position,.85 if outcome==DEFENSE.Result.PARRY else .42,1.2)
	return outcome

func slip_ready(now:float)->bool:
	return _slipped!=null and now<_slip_end and is_instance_valid(_slipped.get_ref())

## Hold guard for smaller steps and a facing independent of travel.
## No ongoing immunity. Releasing, retreating or jumping always gives it up.
func _track(p,inp:Dictionary,grounded:bool,dt:float) -> void:
	footwork = false
	if not inp.get("guard_held",false) or not grounded or inp.jump or inp.interact or not clip.is_empty() or not allowed(p) or not _special_free(p):
		_mark = null
		_scan_at = -1.
		return
	var now:float = p.power_t
	var foe := _mark.get_ref() as Node3D if _mark != null else null
	if now>=_scan_at:
		_scan_at = now+.16
		if not is_instance_valid(foe) or not CONTEXT._near(p,foe,8.) or not foe.has_method("combat_camera_threat") or not foe.combat_camera_threat(p,false) or not CONTEXT.clear_aim(p,foe):
			foe = CONTEXT.nearest(p) if CONTEXT.admitted(p) else null
			var rival:Node3D = p.combat_aggressor()
			if foe==null and is_instance_valid(rival) and CONTEXT.sparring(p,rival,7.5):foe=rival
			_mark = weakref(foe) if is_instance_valid(foe) else null
	if not is_instance_valid(foe):return
	var aim:Vector3 = (foe.global_position-p.global_position).slide(Vector3.UP).normalized()
	if aim.is_zero_approx() or inp.move.dot(aim)<-.38:return
	footwork = true
	if inp.get("combat_guard",false) and not defense.braced(now):
		p.facing = aim
	elif not defense.braced(now):
		var yaw := rotate_toward(atan2(p.facing.x,p.facing.z),atan2(aim.x,aim.z),dt*9.)
		p.facing = Vector3(sin(yaw),0.,cos(yaw))

func partner_target(p) -> Node3D:
	if partner_opening==null:return null
	var enemy := partner_opening.get_ref() as Node3D
	if not is_instance_valid(enemy) or not enemy.assist_open(p):
		partner_opening=null
		return null
	return enemy if CONTEXT._near(p,enemy,3.8) else null

func _reply(p,inp:Dictionary,foe:Node3D,grounded:bool,partner:bool)->bool:
	if not grounded or not p.power.is_empty() or foe==null or not CONTEXT.reply_target(p,foe):return false
	var aim:Vector3 = (foe.global_position-p.global_position).slide(Vector3.UP).normalized()
	if aim.is_zero_approx():return false
	if p.who=="super_slug" and p.power_t>=p._slug_ready:
		p.facing = aim
		inp["slug_reply"]=true
		_slipped=null
		defense.clear()
		inp.action=true
	elif _hero_allowed(p,grounded):
		p.facing = -aim if HERO_ATTACK[p.who][4] else aim
		_hero_start(p)
		answering = true
		assisting = partner
		inp.action=false
	else:return false
	inp.signature=false
	inp.action_held=false
	return true

func _defense_step(p,inp:Dictionary,grounded:bool,request:bool)->bool:
	var tap := bool(inp.get("combat_guard",false))
	if not tap and not request and defense.started < 0.:return false
	var now:float = p.power_t
	if not grounded or inp.jump or inp.interact or not clip.is_empty() or not buffered.is_empty() or not allowed(p) or not _special_free(p):
		defense.clear()
		return false
	var steer:Vector3 = inp.move
	if request and slip_ready(now) and _reply(p,inp,_slipped.get_ref() as Node3D,grounded,false):return true
	if tap and not request and not inp.action and not inp.action_held and not inp.get("signature",false) and now>=next_attack and now>=next_dodge and now>=defense.ready_at and CONTEXT.can_request(p):
		if p.who=="super_slug" and now<p._slug_ready:return false
		var facing:Vector3 = p.facing if footwork or steer.length_squared()<=.04 else steer
		if defense.begin(p.who,now,facing):
			p.facing = defense.direction
			p.fidget = ""
			p.idle_t = 0.
			p._fx("whoosh",-19.,.84)
	if request and partner_opening!=null and not defense.braced(now) and not defense.can_reply(now) and now>=next_attack:
		if _reply(p,inp,partner_target(p),grounded,true):return true
	if defense.started < 0.:return false
	if request and defense.can_reply(now):
		if _reply(p,inp,defense.opponent.get_ref() as Node3D,grounded,false):return true
	if defense.braced(now):
		if steer.dot(defense.direction)<-.25:
			defense.clear()
			return false
		inp.signature=false
		inp.action=false
		inp.action_held=false
		return true
	if not defense.can_reply(now) and defense.weight(now)<=0.:defense.clear()
	return false

## Called before velocity integration. A stationary special always owns
## its button, even on cooldown. Never spend the same edge twice.
func steer(p, inp: Dictionary, grounded: bool, dt: float) -> void:
	var who: String = p.who
	if _slipped!=null and (not slip_ready(p.power_t) or not grounded or inp.jump or inp.interact or not allowed(p) or not p.power.is_empty()):
		_slipped=null
	var moving := (inp.move as Vector3).length_squared() > .0225
	var pressed := bool(inp.get("signature",false))
	var strike := bool(inp.get("action",false))
	# New single native edge requests the same authored combat action.
	# It never becomes ordinary X when context is absent. Original chord
	# stays available (including authenticated LAN input).
	var direct:=bool(inp.get("combat_strike",false))
	var chord := HERO_ATTACK.has(who) and (direct or ((pressed or bool(inp.get("signature_held",false))) and strike))
	_track(p,inp,grounded,dt)
	if _defense_step(p,inp,grounded,chord or (who=="super_slug" and direct)):return
	var slug_chain:bool=who=="super_slug" and evading and (direct or strike) and p.power.is_empty() and (direct or phase()>=BUFFER_PHASE or pressed or bool(inp.get("signature_held",false)))
	if who=="super_slug" and direct and clip.is_empty() and buffered.is_empty() and grounded and allowed(p) and p.power.is_empty() and p.model.swig<=0. and p.power_t>=maxf(next_dodge,p._slug_ready) and p.power_t>=p._snow_slug_ram_until and not inp.jump and not inp.interact and not inp.action and CONTEXT.can_request(p):
		# Native shell-bank into the existing buffered body-check, using
		# the same lateral choice, duration, cooldown and contact authority.
		var lateral:float=inp.move.dot(Vector3(p.facing.z,0,-p.facing.x))
		side=signf(lateral) if absf(lateral)>.12 else -side
		_start(p,EVADE[who],true)
		_buffer(p,"slug_check")
		# The one-button sequence deliberately starts at bank time zero.
		# Let the native 0.54s bank complete even on coarse physics ticks;
		# only this queued rebound gets bounded completion grace.
		if buffered=="slug_check":buffered_until=p.power_t+duration+.12
		inp.signature=false
		return
	# Context and original specials retain priority. Explicit two-button
	# combat chord only starts a native grounded hero strike.
	if clip.is_empty() and chord and not inp.jump and not inp.interact and _hero_allowed(p,grounded):
		if footwork and HERO_ATTACK[who][4]:p.facing = -p.facing
		_hero_start(p)
		inp.signature=false;inp.action=false;inp.action_held=false
		return
	# Larry's separately authored native sidestep may queue the chord
	# without his ordinary action aborting that existing animation.
	if clip.is_empty() and chord and who=="larry" and p._larry_pose.begins_with("larry_dodge") and not inp.jump and not inp.interact and grounded and allowed(p) and p.power.is_empty() and CONTEXT.can_request(p):
		_buffer(p,"hero")
		if buffered=="hero":
			inp.signature=false;inp.action=false;inp.action_held=false
			return
	if not EVADE.has(who) and clip.is_empty() and buffered.is_empty():
		return # Larry's ordinary sidestep/scoot controller remains authoritative
	if who in STILL_SPECIAL and not moving and not chord:
		pressed = false
	if pressed and EVADE.has(who):inp.signature=false # preserve original moving-RB ownership even when blocked
	if buffered!="" and (p.power_t>buffered_until or not CONTEXT.can_request(p)):
		buffered="";buffered_until=-1.
	if clip.is_empty() and not pressed and buffered.is_empty():
		return
	if not allowed(p) or (not grounded and who != "super_slug") or inp.jump or inp.interact or p.checkpoint_strike or p._casey_arc >= 0.0 \
			or (who == "casey" and is_instance_valid(p._casey_bottle) and not p._casey_bottle.trick.is_empty()) \
			or (who == "cheeks" and (is_finite(p._cheeks_honk_fire) or p.power_t < maxf(
				float(p.get_meta("cheeks_honk_pose_until",-1.0)),float(p.get_meta("drill_pose_until",-1.0))))) \
			or (who == "super_slug" and (p.model.swig > 0. or p.power_t < p._snow_slug_ram_until)):
		clear()
		return
	if not clip.is_empty():
		elapsed += dt
		# Late anticipation/recovery accepts exactly one next deliberate
		# input, retaining existing cooldown and hit/guard windows.
		if (phase()>=BUFFER_PHASE or (chord and evading) or slug_chain) and buffered.is_empty():
			if slug_chain:
				_buffer(p,"slug_check")
				if buffered=="slug_check":inp.action_held=false
			elif chord and p.power.is_empty():
				_buffer(p,"hero")
				if buffered=="hero":inp.action_held=false
			elif pressed and EVADE.has(who) and not strike and not inp.action_held:_buffer(p,"dodge")
			elif strike and ATTACK.has(who) and not pressed and p.power!="gloves":_buffer(p,"strike")
		if elapsed >= duration:
			clear(false,true)
		else:
			inp.signature = false
			inp.action = false
			return
	# Replay buffered action only when the same context remains valid,
	# normal movement is safe, and the original cooldown has elapsed.
	if clip.is_empty() and buffered!="":
		var kind:=buffered
		if kind in ["hero","slug_check"] and slip_ready(p.power_t) and _reply(p,inp,_slipped.get_ref() as Node3D,grounded,false):
			buffered=""
			buffered_until=-1.
			return
		if kind=="hero" and _hero_allowed(p,grounded):
			_hero_start(p);inp.signature=false;inp.action=false;inp.action_held=false
			return
		if kind=="slug_check" and who=="super_slug" and grounded and p.power.is_empty() and p.model.swig<=0. and p.power_t>=p._slug_ready:
			buffered="";buffered_until=-1.;inp.action=true;inp.signature=false;inp.action_held=false
			return # Original procedural body check keeps actual encounter authority.
		if kind=="strike" and p.power_t>=next_attack:
			buffered="";buffered_until=-1.;inp.action=true;inp.signature=false
			return # Pet._moves routes the original character-specific strike
		if kind=="dodge" and p.power_t>=next_dodge:
			buffered="";buffered_until=-1.
			pressed=EVADE.has(who) and (who not in STILL_SPECIAL or moving)
			if pressed:inp.signature=true;inp.action=false;inp.action_held=false
		elif buffered!="":
			return
	if pressed and EVADE.has(who):
		inp.signature=false
	if not pressed or not EVADE.has(who) or inp.action or inp.action_held or p.power_t < next_dodge:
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
		"combat/hoof_jab": return heading*2.55*early
		"combat/mule_kick": return -heading*1.9*early
		"combat/forehoof_snap": return heading*2.25*early
		"combat/haunch_kick": return -heading*1.8*early
		"combat/southpaw_hook": return heading*2.3*early
		"combat/webbed_snap": return heading*2.15*early
		"combat/flipper_cross": return heading*2.4*early
		"combat/cane_thrust": return heading*2.0*early
		"combat/frog_side_kick": return heading*2.3*early
		"combat/paw_cross": return heading*2.5*early
		"combat/counter_paw": return heading*2.4*early
		"combat/tipsy_heel_stomp": return heading*(1.4*early+.5*late)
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
	var hero_strike:=clip.begins_with("combat/")
	var hoof_at:=Vector3.INF
	match clip:
		"combat/hoof_jab","combat/mule_kick","combat/forehoof_snap","combat/haunch_kick","combat/southpaw_hook","combat/webbed_snap","combat/flipper_cross","combat/cane_thrust","combat/frog_side_kick","combat/paw_cross","combat/counter_paw","combat/tipsy_heel_stomp":
			if t<.24 or t>.60 or not p.rig or not is_instance_valid(p.rig.sk) or not p.anim or p.anim.assigned_animation!=clip:return
			var spec:Array=HERO_ATTACK[p.who]
			var id:int=p.rig.sk.find_bone(spec[3])
			if id<0:return
			hoof_at=p.rig.sk.to_global(p.rig.sk.get_bone_global_pose(id).origin)
			angle=PI if spec[4] else 0.
			elevation=clampf(hoof_at.y-p.global_position.y,.1,1.1)
			radius=spec[5]
			force=spec[6]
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
	var at := hoof_at if hero_strike else origin + dir*reach
	# Use the actual animated weighted hoof position, not a guessed
	# generic reach sphere; sweep between consecutive physics samples.
	if hero_strike and (not at.is_finite() or at.distance_to(p.global_position)>2.0):return
	_query.transform = Transform3D(Basis.IDENTITY,at)
	_sphere.radius = radius
	if not contacts.has(&"started"):
		contacts[&"started"] = true
		preload("res://scripts/land/life.gd").swipe(p.get_tree(),at,dir,1.0)
		p._fx("whoosh",-10.0,1.10)
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	sweep_live = true
	var hits:=space.intersect_shape(_query,16)
	if hero_strike:
		if _last_hero_contact.is_finite() and _last_hero_contact.distance_to(at)<.65:
			for k in range(1,3):
				_query.transform=Transform3D(Basis.IDENTITY,_last_hero_contact.lerp(at,float(k)/3.))
				hits.append_array(space.intersect_shape(_query,8))
		_last_hero_contact=at
	for hit in hits:
		var obj = hit.collider
		if not is_instance_valid(obj) or contacts.has(hit.rid) or not obj.is_visible_in_tree():
			continue
		var pet: bool = obj.is_in_group("pet") and obj.has_method("can_return_to_checkpoint")
		if pet:
			# Chef’s ordinary slap owns its own contact. The dedicated paw can also spar.
			if (p.who == "cat_frantic" and not hero_strike) or not obj.controlled or obj.menu_input_blocked \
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
			if not CONTEXT.sparring(p,obj) or obj.defend_player_contact(p):continue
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
		if not is_finite(impact_at):
			impact_at = p.power_t
			p.show_strike_contact(at,dir,force)
		p._fx("punch",-8.0,1.26/force,.28)
	sweep_live = false
