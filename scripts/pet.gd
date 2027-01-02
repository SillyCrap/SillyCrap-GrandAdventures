extends CharacterBody3D
class_name Pet
## Stiffles (goat) or Larry (llama), roaming the mountain in full 3D. The stick moves them relative to
## their player's camera ([view_yaw]); they turn to face where they're going.
##   Stiffles: a high jump and a second jump in the air. ACTION: tap = a quick head-butt (smashes ice);
##             hold = lower the head and paw the snow, let go = CHARGE (smashes boulders, bowls everyone over).
##   Larry:    the fastest runner, a lower jump. ACTION: in the air = fart-powered glide, all four feet forward;
##             hold on the ground = speed butt-scoot (low enough to slide under logs); tap = a hop and a glide.
##             signature = dodge sideways on the ground, towards the stick. Gloves replace Action with a jab.
##   Either one landing on the other bounces off much higher, and squishes them.

signal checkpoint_contact(strike: bool)
var bubble_visit: Node
var _checkpoint_jump := false
var checkpoint_strike := false

signal squished
signal respawned
## Something happened worth a word: "bounce", "squished", "charge", "bonk", "glide", "scoot", "knocked",
## "honey", "smash", "fall", "got_up", "campfire", "splat" (the BanterDirector picks a line).
signal event(kind: String)

const SEAT_MARKERS := preload("res://scripts/player_seat_markers.gd")
const INJURY_ORBIT := preload("res://scripts/visual/injury_orbit.gd")
const CHECKPOINT_HITBOX := preload("res://scripts/props/checkpoint_hitbox.gd")
const GRAVITY := 30.0
const FATAL_DROP := 14.0            # metres below the takeoff surface; hops and short falls still survive
const HARD_LANDING_SPEED := 19.0
const WALTER_FLOP_GRAVITY := 18.5
const WALTER_FLAP_TIME := 1.42
const WALTER_FLAP_SPEED := 8.8
const GLIDE_TIME := 1.4
const GLIDE_SPEED := 11.0
const BUTT_TIME := 0.3
const PIT_RECOVERY := preload("res://scripts/pit_recovery.gd")
const ALF_GUITAR := preload("res://scripts/props/alf_performance.gd")

var who := "stiffles"          # which body (model, voice)
var def: Dictionary = {}        # their Characters entry
const SPECIES_VOICE := preload("res://scripts/species_voices.gd")
var species_bank := ""
var _last_species_cue_ms := -10000
var folk_voice := ""            # a townsperson's voice (assets/sfx/voices), when they're not Stiffles or Larry
var voice_pitch := 1.0
var char_name := "Stiffles"
var kit := "goat"               # legacy pace, footstep pitch and bounce speed only
var moves := preload("res://scripts/roster_moves.gd").new()
var fainted := false
var prefix := "p1_"
## Someone's driving it. In solo play the other one follows ([friend]).
var controlled := true
var roster_dormant := false
var _pit_recovery := PIT_RECOVERY.new()
var _unassisted_drop_start := INF
var menu_input_blocked := false         # local menu: remain physical, but ignore manual controls
var friend: Pet
## Tests (and the follow AI) drive it with this instead of the controls:
## {move: Vector3 (world, flat), jump, hold, action}.
var forced := {}
# Read-only movement intent for explicitly enrolled contextual puzzles.
var puzzle_move_intent:=Vector3.ZERO
## (network guest) This pet's being moved by the host's game: glide to where it says, do what it says.
var puppet := false
var net_pos := Vector3.INF
var net_yaw := 0.0
var net_anim := ""
const GAIT_CONTINUITY := preload("res://scripts/visual/gait_continuity.gd")
const LAN_LOOP_MOTION := preload("res://scripts/visual/lan_loop_motion.gd")
var _lan_loop_motion := LAN_LOOP_MOTION.new()
signal camera_rebase
signal hard_screen_impact(push: Vector3)
# Ephemeral presentation-only provenance from accepted player contact.
var combat_contact_serial := 0
var _combat_attacker: WeakRef
var _combat_contact_until := 0
func note_combat_aggressor(source: Pet) -> void:
	if not is_instance_valid(source) or source==self or not is_inside_tree() or not source.is_inside_tree():return
	var main=get_tree().root.get_node_or_null("Main")
	if not Specials.authoritative_player(self,main) or not Specials.authoritative_player(source,main):return
	if menu_input_blocked or source.menu_input_blocked or not can_return_to_checkpoint() or not source.can_return_to_checkpoint():return
	combat_contact_serial+=1
	_combat_attacker=weakref(source)
	_combat_contact_until=Time.get_ticks_msec()+5000
	if is_instance_valid(main.net) and main.net.has_method("combat_contact_hint"):main.net.combat_contact_hint(self,source)
## Authenticated host-only presentation relay. Never calls knock/squish/damage.
func apply_guest_combat_aggressor(source:Pet)->bool:
	if not is_instance_valid(source) or source==self or not puppet or not source.puppet or not source.visible or not is_inside_tree() or not source.is_inside_tree():return false
	var main=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(main) or not main.guest or not is_instance_valid(main.net) or not main.net.is_guest():return false
	var pl=main.player(1)
	if pl==null or pl.pet!=self or pl.leaving:return false
	if menu_input_blocked or frozen or fainted or death_active:return false
	combat_contact_serial+=1
	_combat_attacker=weakref(source)
	_combat_contact_until=Time.get_ticks_msec()+5000
	return true
func combat_aggressor() -> Node3D:
	if _combat_attacker==null or Time.get_ticks_msec()>_combat_contact_until:return null
	return _combat_attacker.get_ref() as Node3D
const DEATH_RAGDOLL := preload("res://scripts/death_ragdoll.gd")
const DEATH_IMPACT := preload("res://scripts/death_impact_fx.gd")
const HARD_FATAL_SPEED := 34.0
const HARD_FATAL_DROP := 22.0
const IMPACT_LIMP_MIN := .36
const IMPACT_LIMP_MAX := .78
var death_impact_kind := ""
var death_impact_origin := Vector3.INF
var death_impact_direction := Vector3.FORWARD
var death_impact_surface := Vector3.ZERO
var death_impact_seed := 0
var death_impact_shown := false
var death_impact_fx:Node3D
const STRIKE_FLASH := preload("res://scripts/visual/strike_flash.gd")
var _strike_flash: STRIKE_FLASH
var _death_impact_grounded := false

var death_active := false
var death_serial := 0
var death_age := 0.0
var death_rig:Node3D
var _net_death_serial := 0
var _net_death_stamp := -1
var _net_death_active := false

## Which way their camera looks (radians about Y; 0 looks down -Z). Set by their PetCamera.
var view_yaw := 0.0

var speed := 6.5
const WALK := 0.42                  # walking pace, as a share of a full run (hold sprint to run)
var jump_v := 11.5
var double_v := 9.5
var _bounce_launch_base := 11.5
var can_double := true
var body_h := 1.05
var _injury_sources: Dictionary = {}
var _injury_effect: INJURY_ORBIT
var _injury_event_source: StringName = &""
var _injury_serial := 0
var _injury_remote_serial := -1

## Presentation only; encounter directors continue owning actual health.
## Accepted hurt events re-trigger the transient effect, not idle refreshes.
func get_injury_health(source: StringName) -> int:
	return int(_injury_sources.get(source,3))

func set_injury_health(remaining: int, source: StringName) -> void:
	if puppet or source.is_empty() or remaining<0 or remaining>3:return
	if remaining>=3:
		clear_injury_health(source)
		return
	if remaining<=0:
		_injury_sources.erase(source)
		_cancel_injury_event()
		return
	if not controlled or death_active or fainted or roster_dormant:return
	_injury_sources[source]=remaining
	var heads:=remaining
	for hp in _injury_sources.values():heads=mini(heads,int(hp))
	_injury_serial+=1
	_injury_event_source=source
	_begin_injury_event(heads,INJURY_ORBIT.DURATION)

func clear_injury_health(source: StringName) -> void:
	_injury_sources.erase(source)
	if _injury_event_source==source or _injury_sources.is_empty():
		_cancel_injury_event()

func clear_all_injury_health() -> void:
	_injury_sources.clear()
	_cancel_injury_event()

func _cancel_injury_event() -> void:
	if is_instance_valid(_injury_effect):
		if not _injury_effect.is_queued_for_deletion():_injury_effect.stop()
		if not puppet:_injury_serial+=1
	_injury_effect=null
	_injury_event_source=&""

func _begin_injury_event(heads: int,left: float) -> void:
	if not is_instance_valid(model_root) or death_active or heads not in [1,2] or left<=0.0:return
	if not is_instance_valid(_injury_effect) or _injury_effect.is_queued_for_deletion():
		_injury_effect=INJURY_ORBIT.new()
		_injury_effect.setup(self)
		model_root.add_child(_injury_effect)
	_injury_effect.restart(heads,left)

func injury_orbit_active() -> bool:
	return is_instance_valid(_injury_effect) and not _injury_effect.is_queued_for_deletion() and _injury_effect.remaining>0.0 and not death_active

## Character changes preserve seat-owned feedback, including remaining
## lifetime, but never restart a finished effect or leave it on sidekicks.
func adopt_injury_health(old: Pet) -> void:
	if puppet or not is_instance_valid(old) or old==self:return
	var count:=old._injury_effect.count if old.injury_orbit_active() else 0
	var left:=old._injury_effect.remaining if count>0 else 0.0
	var source:=old._injury_event_source
	var sources:=old._injury_sources.duplicate()
	clear_all_injury_health()
	old.clear_all_injury_health()
	if old.death_active or old.fainted:return
	_injury_sources=sources
	if count>0:
		_injury_serial+=1
		_injury_event_source=source
		_begin_injury_event(count,left)

## Replicate a bounded transient event in authenticated host actor rows.
## Same serial can shorten an effect, never restart it from idle snapshots.
func network_injury_event() -> Array:
	if not controlled or puppet or not injury_orbit_active():
		return [_injury_serial,0,0.0]
	return [_injury_serial,_injury_effect.count,_injury_effect.remaining]

func apply_network_injury_event(row: Variant) -> bool:
	if not puppet or not row is Array or row.size()!=3 or not row[0] is int or not row[1] is int or not (row[2] is float or row[2] is int):return false
	var serial:int=row[0];var number:int=row[1];var left:=float(row[2])
	if serial<0 or serial<_injury_remote_serial or number<0 or number>2 or not is_finite(left) or left<0.0 or left>INJURY_ORBIT.DURATION+.001:return false
	if serial==_injury_remote_serial:
		if number==0 or left<=0.0 or death_active:_cancel_injury_event()
		elif injury_orbit_active():_injury_effect.remaining=minf(_injury_effect.remaining,left)
		return true
	_injury_remote_serial=serial
	_cancel_injury_event()
	if number>0 and left>0.0 and not death_active:
		_begin_injury_event(number,left)
	return true
## Which way they face, flat (unit).
var facing := Vector3(0, 0, -1)

var jumps := 0
var coyote := 0.0
var buffer := 0.0
var held_before := false
var glide := 0.0
const SECOND_JUMP := preload("res://scripts/second_jump.gd")
var air_move: SECOND_JUMP
var _spire_wind_speed := 0.0
var glide_used := false
const RECOVERY_SHAKE_TIME := .49
var _recovery_shake_left := 0.0
var _water_shake_motion: SkeletonModifier3D
var walter_flight := 0.0
var _walter_from_jump := false
var butt := 0.0
var sliding := 0.0                     # on their bottom, going down something (scripts/props/play/honey_slide.gd)
var shoved_t := 0.0                    # caught by a door: how long till they've got their feet under them
var squash := 0.0
var squish_t := 0.0
var bounced := false
var frozen := false
var pancake := false                    # something flat has come down on them: as flat as it was, till squish_t runs out
var dozing := false                     # asleep, or still in the honey: they stay where they are (stump_morning.gd, honey_arrival.gd)
var celebrating := false
var in_air_t := 0.0
var _glide_trail: SmokePlume

var rig: PetRig
var speech: Speech
var col: CollisionShape3D
var box_h := 1.0
# Stiffles' charge
var winding := false
var wind_t := 0.0
var charging := 0.0
const CHARGE_SPEED := 15.0
# Larry's butt-scoot
var scooting := false
var scoot_t := 0.0
const SCOOT_SPEED := 10.5
const SCOOT_HEIGHT := 0.62
var _larry_pose := ""
var _larry_until := -1.0
var _dodge_ready := -1.0
var _dodge_side := -1.0
# the snow
var fx: SnowFx
var ground: SnowGround
var path_dist := 0.0
const STEP_UP := preload("res://scripts/step_up.gd")
var _step_rise := 0.0                 # how much of a step up is still to be shown (m)
var step_dist := 0.0
var step_left := false
var spray_t := 0.0
var breath_t := 2.0
var land_t := 0.0
var idle_t := 0.0
var fidget := ""
var fidget_t := 0.0
var next_fidget := 5.0
var prev_yaw := 0.0
var prev_speed := 0.0
var lean := 0.0
var tilt := 0.0
static var _stiffles_gait_library: AnimationLibrary
var gait_rate := 1.0
var gait_phase := 0.0
const TRAJECTORY_RESPONSE := preload("res://scripts/visual/trajectory_response.gd")
var _trajectory: TRAJECTORY_RESPONSE
var _stride_match := preload("res://scripts/visual/stride_match.gd").new()
var _ralph_hop := false
var was_recovering := false
# power-ups (see Powers)
var power := ""
var power_until := 0.0
var power_t := 0.0
var power_scale := 1.0
var last_action_t := -10.0      # (in power_t time) when action was last pressed
var last_interact_t := -10.0    # (in power_t time) when interact (talk / buy / pay) was last pressed

const CASEY_OVERDRIVE := preload("res://scripts/visual/casey_overdrive.gd")
var _casey_overdrive: CASEY_OVERDRIVE
const GOMEZ_WALL_CONTACT := preload("res://scripts/visual/gomez_wall_contact.gd")
var _gomez_wall_contact: GOMEZ_WALL_CONTACT
const RALPH_GROUND_CONTACT := preload("res://scripts/visual/ralph_ground_contact.gd")
var _ralph_ground_contact: RALPH_GROUND_CONTACT
const BELTON_GROUND_CONTACT := preload("res://scripts/visual/belton_ground_contact.gd")
var _belton_ground_contact: BELTON_GROUND_CONTACT
const RAM_GROUND_CONTACT := preload("res://scripts/visual/ram_ground_contact.gd")
var _ram_ground_contact: RAM_GROUND_CONTACT
const CHEEKS_GROUND_CONTACT := preload("res://scripts/visual/cheeks_ground_contact.gd")
var _cheeks_ground_contact: CHEEKS_GROUND_CONTACT
const CHEF_GROUND_CONTACT := preload("res://scripts/visual/chef_ground_contact.gd")
var _chef_ground_contact: CHEF_GROUND_CONTACT
const ALF_GROUND_CONTACT := preload("res://scripts/visual/alf_ground_contact.gd")
var _alf_ground_contact: ALF_GROUND_CONTACT
const WALTER_GROUND_CONTACT := preload("res://scripts/visual/walter_ground_contact.gd")
var _walter_ground_contact: WALTER_GROUND_CONTACT
const HERO_GROUND_CONTACT := preload("res://scripts/visual/hero_ground_contact.gd")
var _hero_ground_contact: HERO_GROUND_CONTACT
const CARL_GROUND_CONTACT := preload("res://scripts/visual/carl_ground_contact.gd")
var _carl_ground_contact: CARL_GROUND_CONTACT
const SLUG_GROUND_CONTACT := preload("res://scripts/visual/slug_ground_contact.gd")
var _slug_ground_contact: SLUG_GROUND_CONTACT
var _casey_dust: SmokePlume

var _carl_jump: SkeletonModifier3D
const BABY_CHEEKS := preload("res://scripts/visual/baby_cheeks_boost.gd")
const CHEEKS_AIR := preload("res://scripts/visual/cheeks_air_motion.gd")
var _cheeks_air: CHEEKS_AIR
var _baby_cheeks: BABY_CHEEKS
var _cheeks_assist_age := -1.0
var _cheeks_boost_air := false
var cosmetic_wearable:=preload("res://scripts/cosmetic_wearable.gd").new()
var model_root: Node3D
var model: Node3D
var face_pose: SkeletonModifier3D
var anim: AnimationPlayer
var cur_anim := ""
var sfx: AudioStreamPlayer
var guitar_visual: ALF_GUITAR
var guitar_time := 0.0
var guitar_note_clock := 0.0
var guitar_notes := {}


## [kind] is a model ("stiffles" / "larry") or a Characters entry (a Dictionary).
func setup(kind, player_prefix: String) -> void:
	var def: Dictionary = kind if kind is Dictionary else {"name": String(kind).capitalize(), "model": kind,
		"kit": "llama" if kind == "larry" else "goat", "tint": Color.WHITE}
	self.def = def
	who = def.model
	char_name = def.name
	folk_voice = def.get("voice", "") if def.get("folk", false) else ""
	species_bank = SPECIES_VOICE.bank_for(who)
	voice_pitch = def.get("pitch", 1.0)
	kit = def.kit
	prefix = player_prefix
	name = char_name
	if kit == "llama":
		speed = 7.5; jump_v = 9.0
	_bounce_launch_base = jump_v
	jump_v = float(def.get("jump",jump_v))
	double_v = float(def.get("follow_jump",double_v))
	# All selectable pets share basic ledge access. Walter still uses his own second-press flutter.
	var shape := CollisionShape3D.new()
	col = shape
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, body_h * 0.9, 0.9) if who == "stiffles" else Vector3(1.1, body_h * 0.9, 1.1)
	if def.get("folk", false):
		var wide := clampf(float(def.get("height", 1.0)) * 0.6, 0.6, 1.1)
		box.size = Vector3(wide, body_h * 0.9, wide)
	shape.shape = box
	shape.position.y = body_h * 0.45
	add_child(shape)
	model_root = Node3D.new()
	add_child(model_root)
	var path := "res://assets/models/folk/%s.glb" % who if def.get("folk", false) else "res://assets/models/%s.glb" % who
	var rig_path := "res://assets/models/folk/casey_overdrive.glb" if who=="casey" else path
	if who == "walter":
		rig_path = "res://assets/models/folk/walter_playable.glb"
	if who == "cheeks":
		rig_path = "res://assets/models/folk/cheeks_playable_airhorn.glb"
	if who == "super_slug":
		model = preload("res://scripts/honey_slug.gd").new().build(true)
	else:
		model = (load(rig_path) as PackedScene).instantiate()
	if def.get("folk", false):
		model.scale = Vector3.ONE * float(def.get("height", 1.0))   # the folk are made 1 m tall
	# Measure the travellers before adding cosmetic geometry. Even a long fur
	# tuft must not shift the actor origin or change the gameplay collider.
	var traveller := who in ["stiffles","larry","gomez","belton","ram","cat_frantic","alf"]
	if traveller:
		_fit_model()
	if traveller or who == "ralph":
		var installed := preload("res://scripts/visual/cast_material_motion.gd").install(model,self,who)
		if not installed and who=="belton":
			load("res://scripts/visual/belton_boxer_skin.gd").install(model)
	if who == "ram":
		preload("res://scripts/visual/granny_cane_skin.gd").install(model)
	if who!="super_slug":
		Anime.toonify(model)                                       # cel shading and an ink outline
	model_root.add_child(model)
	if not traveller:
		_fit_model()
	box.size.y = body_h * 0.9
	shape.position.y = body_h * 0.45
	box_h = box.size.y
	if def.get("tint", Color.WHITE) != Color.WHITE:
		_tint(model, def.tint)
	preload("res://scripts/hero_surface_budget.gd").apply(model, who)
	anim = _find_anim(model)
	if who in ["ralph", "gomez"]:
		preload("res://scripts/visual/frog_dog_gait.gd").apply(anim,_find_skeleton(model),who)
	if who == "walter":
		_install_walter_gaits()
	else:
		preload("res://scripts/character_walk.gd").apply(anim,path.get_file().get_basename(),
			_find_skeleton(model) if who=="casey" else null)
	if who=="cat_frantic":
		preload("res://scripts/visual/chef_gait.gd").apply(anim)
	if who=="cheeks":
		preload("res://scripts/visual/cheeks_gait.gd").apply(anim)
	if who=="larry":
		var gait_sk := _find_skeleton(model)
		if gait_sk:
			var to_body := Transform3D.IDENTITY
			var link: Node3D = gait_sk
			while link!=self:
				to_body=link.transform*to_body
				link=link.get_parent_node_3d()
			var floor_y := (to_body.affine_inverse()*Vector3.ZERO).y
			preload("res://scripts/visual/larry_gait.gd").apply(anim,gait_sk,model,floor_y)
	if anim and def.get("folk", false):                       # (the townsfolk's cycles loop)
		for a in ["idle", "walk", "run", "sit"]:
			if anim.has_animation(a):
				anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	elif anim and who in ["stiffles", "larry"]:
		# Authored walk/run endpoints match. Some GLB imports (notably Larry's
		# run) otherwise stop at their last frame while the body still slides.
		for gait in ["walk", "run"]:
			if anim.has_animation(gait):
				anim.get_animation(gait).loop_mode = Animation.LOOP_LINEAR
	if anim and who == "stiffles":
		_install_stiffles_run()
	sfx = AudioStreamPlayer.new()
	sfx.bus = "Master"
	add_child(sfx)
	collision_mask |= 8 | CHECKPOINT_HITBOX.LAYER                # Stall counters and the brazier bowl.
	floor_snap_length = 0.6                                       # (keeps them on the ground running downhill)
	floor_max_angle = deg_to_rad(50)


## A longer, weightier push-off for the playable goat. Keep the imported clip
## unchanged for town goats, and reuse the replacement across player swaps.
func _install_stiffles_run() -> void:
	if not anim.has_animation_library(&"") or not anim.has_animation(&"run"):
		return
	if _stiffles_gait_library == null:
		_stiffles_gait_library = anim.get_animation_library(&"").duplicate() as AnimationLibrary
		# His slow, sleepy breathing otherwise stops on the final frame.
		var idle := _stiffles_gait_library.get_animation(&"idle").duplicate() as Animation
		idle.loop_mode = Animation.LOOP_LINEAR
		_stiffles_gait_library.remove_animation(&"idle")
		_stiffles_gait_library.add_animation(&"idle", idle)
		_stiffles_gait_library.remove_animation(&"walk")
		_stiffles_gait_library.add_animation(&"walk",preload("res://animations/walk/stiffles_player_contact.res"))
		_stiffles_gait_library.remove_animation(&"run")
		_stiffles_gait_library.add_animation(&"run", preload("res://animations/stiffles_run.tres"))
	anim.remove_animation_library(&"")
	anim.add_animation_library(&"", _stiffles_gait_library)


## Keep the rebuilt stance on playable Walter; town penguins share the stock asset.
static var _walter_gait_library: AnimationLibrary
func _install_walter_gaits() -> void:
	if anim == null or not anim.has_animation_library(&""):
		return
	if _walter_gait_library == null:
		_walter_gait_library = anim.get_animation_library(&"").duplicate() as AnimationLibrary
		for key: StringName in [&"walk",&"run"]:
			_walter_gait_library.remove_animation(key)
		_walter_gait_library.add_animation(&"walk",preload("res://animations/walk/walter_playable_walk.res"))
		_walter_gait_library.add_animation(&"run",preload("res://animations/walk/walter_playable_run.res"))
		if _walter_gait_library.has_animation(&"flap"):
			# Keep the original wing take and toes active for the full flight.
			# This private library does not change the NPC's clip.
			var flap := _walter_gait_library.get_animation(&"flap").duplicate() as Animation
			flap.loop_mode = Animation.LOOP_LINEAR
			_walter_gait_library.remove_animation(&"flap")
			_walter_gait_library.add_animation(&"flap",flap)
	anim.remove_animation_library(&"")
	anim.add_animation_library(&"",_walter_gait_library)


func _fit_model() -> void:
	var acc: Array = [null]
	_aabb(model, Transform3D.IDENTITY, acc, true)
	if acc[0] == null:
		return
	var a: AABB = acc[0]
	var s := model.scale.x           # 1 for Stiffles and Larry (sized at import: ragdoll physics needs 1:1)
	body_h = a.size.y * s
	model.position = Vector3(-(a.position.x + a.size.x * 0.5) * s, -a.position.y * s, -(a.position.z + a.size.z * 0.5) * s)


func _aabb(n: Node, xf: Transform3D, acc: Array, top := false) -> void:
	var t := xf
	if n is Node3D and not top:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var b: AABB = t * (n as MeshInstance3D).get_aabb()
		acc[0] = b if acc[0] == null else (acc[0] as AABB).merge(b)
	for c in n.get_children():
		_aabb(c, t, acc)


## Recolour a borrowed body (Carl, Belton, Alf) until they have their own.
func _tint(n: Node, c: Color) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is BaseMaterial3D:
				var t: BaseMaterial3D = m.duplicate()
				t.albedo_color = t.albedo_color * c
				mi.set_surface_override_material(i, t)
	for ch in n.get_children():
		_tint(ch, c)


## See-through 0..1, for fading out (and back in).
func set_fade(a: float) -> void:
	_fade(model, a)


func _fade(n: Node, a: float) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).transparency = a
	for ch in n.get_children():
		_fade(ch, a)


## Shot (with a cartoon shotgun) for leaving: down they go, limp, and fade away.
func faint() -> void:
	_cancel_death()
	fainted = true
	controlled = false
	forced = {}
	if rig:
		rig.ragdoll(-facing * 2.5 + Vector3.UP * 2.0, Vector3(facing.z, 0, -facing.x) * 3.0, 60.0)
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_method(set_fade, 0.0, 1.0, 1.2)


## Keep the canonical hero object for selection, but remove it from play.
## PROCESS_MODE_DISABLED removes its physics body and stops its whole rig.
func set_roster_dormant(dormant: bool) -> void:
	if roster_dormant == dormant:
		return
	roster_dormant = dormant
	if dormant:
		if who == "super_slug" and is_instance_valid(model):
			model.idle_flex(0.0,false)
			model.idle_flex_voice(0.0,0.0,false)
		moves.clear(true)
		_cancel_death()
		_recovery_shake_left = 0.0
		_pit_recovery.reset()
		_unassisted_drop_start = INF
		controlled = false
		friend = null
		forced = {}
		velocity = Vector3.ZERO
		winding = false
		wind_t = 0.0
		charging = 0.0
		buffer = 0.0
		held_before = false
		scooting = false
		scoot_t = 0.0
		_stop_glide_trail()
		_larry_pose = ""
		_dodge_ready = -1.0
		butt = 0.0
		glide = 0.0
		if air_move:air_move.clear()
		_cancel_walter_flight()
		crumbs.clear()
		stuck_t = 0.0
		last_gap = INF
		_park_goal = Vector3.INF
		_solo_progress_at = Vector3.INF
		_solo_far_for = 0.0
		if is_instance_valid(_penguin_recovery):
			_penguin_recovery.queue_free()
			_penguin_recovery = null
		if rig:
			rig.stop_now()
		remove_from_group("pet")
		hide()
		process_mode = Node.PROCESS_MODE_DISABLED
	else:
		forced = {}
		process_mode = Node.PROCESS_MODE_INHERIT
		add_to_group("pet")
		show()


## Back again (Stiffles and Larry return as sidekicks): standing, solid, with a poof.
func revive(at: Vector3) -> void:
	_cancel_death()
	_recovery_shake_left = 0.0
	if air_move:air_move.clear()
	_cancel_walter_flight()
	_unassisted_drop_start = INF
	_pit_recovery.reset()
	if rig:
		rig.stop_now()
	fainted = false
	frozen = false
	global_position = at
	velocity = Vector3.ZERO
	set_fade(0.0)
	SmokePlume.burst_at(self, global_position + Vector3.UP*body_h*.32, Vector3.UP, "return")


func _ready() -> void:
	add_to_group("pet")
	var world_host := get_parent()
	if world_host and world_host.has_method("all_pets") and world_host.has_method("_make_view"):
		SEAT_MARKERS.ensure.call_deferred(world_host)
	var sk := _find_skeleton(model)
	if sk:
		if who == "cheeks":
			_cheeks_air = CHEEKS_AIR.new()
			_cheeks_air.name = "CheeksAirMotion"
			sk.add_child(_cheeks_air)
		if who == "belton":
			preload("res://scripts/visual/belton_secondary_spring.gd").attach(model,self)
		if who == "carl":
			_carl_jump = preload("res://scripts/visual/carl_jump.gd").new()
			_carl_jump.name = "CarlJump"
			_carl_jump.setup(model,sk,self)
			_carl_jump.install_gaits(anim)
			sk.add_child(_carl_jump)
		if who == "walter":
			var feet := preload("res://scripts/visual/walter_air_paddle.gd").new()
			feet.name = "WalterAirPaddle"
			feet.flyer = self
			feet.animator = anim
			sk.add_child(feet)
			var ground_flippers := preload("res://scripts/visual/walter_ground_flippers.gd").new()
			ground_flippers.name = "WalterGroundFlippers"
			ground_flippers.walker = self
			ground_flippers.animator = anim
			sk.add_child(ground_flippers)
		if who=="casey" and sk.find_bone("casey_tail_tip")>=0:
			_casey_overdrive = CASEY_OVERDRIVE.new()
			_casey_overdrive.name = "CaseyOverdrive"
			_casey_overdrive.footing.animator = anim
			sk.add_child(_casey_overdrive)
		preload("res://scripts/basic_motion.gd").apply(anim,sk,who,"playable")
		if who == "ralph":
			_ralph_hop = preload("res://scripts/visual/frog_dog_gait.gd").ground_ralph(anim, sk, false)
		GAIT_CONTINUITY.apply(anim, "walter_playable" if who == "walter" else who)
		moves.install(who,anim)
		if who in ["ram","gomez"] and anim and anim.has_animation("air"):
			air_move = SECOND_JUMP.new(anim,who=="gomez")
		if anim:
			# A shorter clip can omit the previous move's joint tracks.
			# Blend those back to this rig's rest pose, even on interruption.
			anim.deterministic = true
		var detached_scarf := (model.find_child("LarryDetachedScarf",true,false) as MeshInstance3D) if who == "larry" else null
		rig = PetRig.new().setup(self, sk, who, detached_scarf != null)
		add_child(rig)
		if _casey_overdrive and rig.look:
			# The head must finish aiming before the chin and loose hat
			# can be placed. Leave springs and ragdoll after the brace.
			sk.move_child(_casey_overdrive,rig.look.get_index())
		if who=="gomez":
			var contact:=GOMEZ_WALL_CONTACT.new()
			if contact.setup(sk):
				_gomez_wall_contact=contact
				contact.name="GomezWallContact"
				sk.add_child(contact)
			else:contact.free()
		if who=="ralph":
			var ground_contact:=RALPH_GROUND_CONTACT.new()
			if ground_contact.setup(sk,anim):
				_ralph_ground_contact=ground_contact
				ground_contact.name="RalphGroundContact"
				sk.add_child(ground_contact)
			else:ground_contact.free()
		if who=="belton":
			var boxing_contact:=BELTON_GROUND_CONTACT.new()
			if boxing_contact.setup(sk,anim):
				_belton_ground_contact=boxing_contact
				boxing_contact.name="BeltonGroundContact"
				sk.add_child(boxing_contact)
			else:boxing_contact.free()
		if who=="ram":
			var hoof_contact:=RAM_GROUND_CONTACT.new()
			if hoof_contact.setup(sk,anim):
				_ram_ground_contact=hoof_contact
				hoof_contact.name="GrannyGroundContact"
				sk.add_child(hoof_contact)
			else:hoof_contact.free()
		if who=="cheeks":
			var toe_contact:=CHEEKS_GROUND_CONTACT.new()
			if toe_contact.setup(sk,anim):
				_cheeks_ground_contact=toe_contact
				toe_contact.name="CheeksGroundContact"
				sk.add_child(toe_contact)
			else:toe_contact.free()
		if who=="cat_frantic":
			var pad_contact:=CHEF_GROUND_CONTACT.new()
			if pad_contact.setup(sk,anim):
				_chef_ground_contact=pad_contact
				pad_contact.name="ChefGroundContact"
				sk.add_child(pad_contact)
			else:pad_contact.free()
		if who=="walter":
			var web_contact:=WALTER_GROUND_CONTACT.new()
			if web_contact.setup(sk,anim):
				_walter_ground_contact=web_contact
				web_contact.name="WalterGroundContact"
				sk.add_child(web_contact)
			else:web_contact.free()
		rig.got_up.connect(_shake_after_get_up)
		if detached_scarf != null:
			preload("res://scripts/props/larry_scarf_cloth.gd").attach(detached_scarf,self,sk)
		elif who == "larry":
			preload("res://scripts/props/scarf_cloth.gd").attach(self, model, sk)
		face_pose = preload("res://scripts/face_pose.gd").on_model(model, float(get_instance_id() % 71) * 0.075, who, self)
		if who=="super_slug" and model.rig==sk and is_instance_valid(model.actual):
			var slug_contact:=SLUG_GROUND_CONTACT.new()
			if slug_contact.setup(sk,null):
				_slug_ground_contact=slug_contact
				slug_contact.name="SlugGroundContact"
				slug_contact.visual_root=model.actual
				sk.add_child(slug_contact)
			else:slug_contact.free()
		if who=="carl":
			var carl_contact:=CARL_GROUND_CONTACT.new()
			if carl_contact.setup(sk,anim):
				_carl_ground_contact=carl_contact
				carl_contact.name="CarlGroundContact"
				sk.add_child(carl_contact)
			else:carl_contact.free()
		if who in ["stiffles","larry"]:
			var hero_contact:=HERO_GROUND_CONTACT.new()
			if hero_contact.setup(sk,anim):
				_hero_ground_contact=hero_contact
				hero_contact.name="HeroGroundContact"
				sk.add_child(hero_contact)
			else:hero_contact.free()
		if who=="alf":
			var alf_contact:=ALF_GROUND_CONTACT.new()
			if alf_contact.setup(sk,anim):
				_alf_ground_contact=alf_contact
				alf_contact.name="AlfGroundContact"
				sk.add_child(alf_contact)
			else:alf_contact.free()
		if who == "stiffles":
			preload("res://scripts/visual/stiffles_expression.gd").attach(sk, self)
		elif who == "larry":
			preload("res://scripts/visual/larry_expression.gd").attach(sk, self)
		_water_shake_motion=preload("res://scripts/visual/water_shake_motion.gd").attach(sk,self,who,anim)
		_trajectory = TRAJECTORY_RESPONSE.attach(sk,who)
		var guard_pose := preload("res://scripts/visual/fighter_pose.gd").new()
		if guard_pose.bind(sk,self,who):sk.add_child(guard_pose)
		else:guard_pose.free()
		preload("res://scripts/visual/strike_acting.gd").attach(sk,self,who)
	var voice_path := "res://assets/sounds/%s_tap.wav" % who
	var tap: AudioStream = SPECIES_VOICE.choose(species_bank,"talk",true) if not species_bank.is_empty() else (load(voice_path) if ResourceLoader.exists(voice_path) else _folk_take())
	speech = Speech.new().setup(body_h, tap, voice_pitch)
	speech.species_bank = species_bank
	speech.peripheral = true                                   # phone banter uses the local view, not the action lane
	speech.whole = true                                         # a real bleat / hum per line, not babble
	speech.pace = 1.4 if who == "larry" else 0.7                # Larry's quick about it; Stiffles can't be bothered
	if species_bank.is_empty():
		for n in ["hey", "happy", "hello"]:
			var vp := "res://assets/sounds/%s_%s.wav" % [who, n]
			if ResourceLoader.exists(vp):
				speech.streams.append(load(vp))
		if folk_voice != "":                                       # a townsperson: their own takes
			for i in range(1, 6):
				var fp := "res://assets/sfx/voices/%s_%d.wav" % [folk_voice, i]
				if ResourceLoader.exists(fp):
					speech.streams.append(load(fp))
	add_child(speech)
	if face_pose:
		speech.line_started.connect(face_pose.speaking)
		speech.voice_beat.connect(face_pose.voice_beat)


func chew(fruit := false) -> void:
	if face_pose:
		face_pose.chew(fruit)
		if fruit:preload("res://scripts/jui_foley.gd").eating(self,face_pose)


func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var f := _find_skeleton(c)
		if f:
			return f
	return null


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _find_anim(c)
		if f:
			return f
	return null


## One of a townsperson's voice takes (assets/sfx/voices/<voice>_N.wav), or null.
func _folk_take() -> AudioStream:
	if folk_voice == "":
		return null
	var takes: Array = []
	for i in range(1, 6):
		var fp := "res://assets/sfx/voices/%s_%d.wav" % [folk_voice, i]
		if ResourceLoader.exists(fp):
			takes.append(fp)
	return load(takes[randi() % takes.size()]) if not takes.is_empty() else null


func play_sound(name_: String, pitch := 1.0) -> void:
	if roster_dormant:
		return
	var cue := SPECIES_VOICE.action_group(name_)
	if not species_bank.is_empty() and not cue.is_empty():
		var now := Time.get_ticks_msec()
		if now-_last_species_cue_ms < 300:return
		var take := SPECIES_VOICE.choose(species_bank,cue)
		var sfx = get_node_or_null("/root/Sfx")
		if take and sfx:
			_last_species_cue_ms=now
			sfx.play_stream(take,global_position+Vector3.UP*body_h*.8,-7.,pitch*voice_pitch,"Voice",22.0,3.5)
		return # do not fall through to mismatched or unverified old calls
	var path := "res://assets/sounds/%s.wav" % name_
	if not ResourceLoader.exists(path):
		path = "res://assets/sounds/%s_%s.wav" % [who, name_]
	if not ResourceLoader.exists(path):
		if folk_voice != "" and name_ in ["hey", "happy", "hello", "laugh", "tap", "hurt", "ow"]:
			var v := _folk_take()                                       # townsfolk say it in their own voice
			var fs = get_node_or_null("/root/Sfx")
			if v and fs:
				fs.play_stream(v, global_position + Vector3.UP * body_h * 0.8, -2.0, pitch * voice_pitch, "Voice")
		return
	var s = get_node_or_null("/root/Sfx")
	if s:                                                           # from where they are (3D, surround)
		s.play_stream(load(path), global_position + Vector3.UP * body_h * 0.8, -2.0, pitch, "Voice")


const GUEST_PRESENTER_META:=&"experimental_lan_guest_presenter"
func _puppet_step(dt: float) -> void:
	var old_feet:=global_position
	var presenter:Variant=get_meta(GUEST_PRESENTER_META) if has_meta(GUEST_PRESENTER_META) else null
	if is_instance_valid(presenter) and presenter.get_script()!=null and presenter.get_script().resource_path=="res://scripts/world/lan_guest_stream_presenter.gd":
		presenter.present_actor(self,dt)
	else:
		_puppet_step_ordinary(dt)
	if air_move:
		air_move.present(cur_anim if visible and not death_active and net_anim==cur_anim else "",dt)
	cosmetic_wearable.grounded_step(self,old_feet,dt,true)

## Host ordinary loop evidence. No new action, contact, or gameplay state.
## A run-looking charge or special idle pose is not an ordinary gait.
func network_loop_motion_row() -> Array:
	if not is_instance_valid(anim) or not is_visible_in_tree() or not can_return_to_checkpoint() or not is_on_floor() \
			or menu_input_blocked or not power.is_empty() or not moves.clip.is_empty() or not fidget.is_empty() \
			or celebrating or dozing or pancake or winding or charging > 0.0 or butt > 0.0 or glide > 0.0 or scooting \
			or squish_t > 0.0 or sliding > 0.0 or shoved_t > 0.0 or land_t > 0.0 or _recovery_shake_left > 0.0 \
			or (rig and rig.ragdolling) or _on_ride_surface(self) or is_instance_valid(_penguin_recovery) \
			or walter_flight > 0.0 or _walter_from_jump or not _larry_pose.is_empty() or _casey_arc >= 0.0:
		return []
	if face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age < face_pose.action_length:
		return []
	if is_instance_valid(_casey_overdrive) and (_casey_overdrive.drive > 0.0 or _casey_overdrive.blend > .01):
		return []
	if is_instance_valid(_carl_jump) and _carl_jump.phase != 0:
		return []
	if _cheeks_air and (_cheeks_air.beat != CHEEKS_AIR.Beat.REST or _cheeks_air._running_land >= 0.0 or _cheeks_assist_age >= 0.0 or _cheeks_boost_air or is_finite(_cheeks_honk_fire) or power_t < float(get_meta(&"cheeks_honk_pose_until",-1.0))):
		return []
	if power_t < _chef_slap_until or guitar_time > 0.0 or (is_instance_valid(guitar_visual) and (guitar_visual.play_weight > .0001 or guitar_visual.patched)):
		return []
	# Grown Super Slug owns his procedural pose independently of this AP.
	if who == "super_slug":
		return []
	return _lan_loop_motion.sample(anim, cur_anim, get_instance_id())


## Called only from the authenticated ordinary resident snapshot path.
func apply_network_loop_motion(row: Variant, scope: Variant, rebase: bool) -> bool:
	if not puppet or not visible or death_active or bubble_visit or not power.is_empty() or has_meta(GUEST_PRESENTER_META) or (rig and rig.ragdolling):
		clear_network_loop_motion()
		return false
	return _lan_loop_motion.receive(anim, net_anim, row, net_pos, scope, rebase)


func clear_network_loop_motion() -> void:
	_lan_loop_motion.reset()


func _puppet_step_ordinary(dt: float) -> void:
	if net_pos == Vector3.INF:
		clear_network_loop_motion()
		clear_network_water_visual()
		return
	var before := global_position
	global_position = global_position.lerp(net_pos, minf(1.0, dt * 14.0)) if global_position.distance_to(net_pos) < 6.0 else net_pos
	model_root.rotation.y = lerp_angle(model_root.rotation.y, net_yaw, minf(1.0, dt * 14.0))
	if death_active:
		clear_network_loop_motion()
		clear_network_water_visual()
		return
	var presented := false
	if visible and not bubble_visit and power.is_empty() and not (rig and rig.ragdolling):
		presented = _lan_loop_motion.present(anim, cur_anim, net_anim, net_pos, dt, who)
	else:
		clear_network_loop_motion()
		clear_network_water_visual()
	if presented:
		cur_anim = net_anim
	elif anim and net_anim != "" and net_anim != cur_anim and anim.has_animation(net_anim):
		var blend := _move_blend(cur_anim, net_anim, .15)
		cur_anim = net_anim
		anim.play(net_anim, blend)
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if not bubble_visit and moved > 0.001 and global_position.distance_to(get_meta("last_press", Vector3.INF)) > 0.35:
		set_meta("last_press", global_position)
		_press(global_position, body_h * 0.24, 0.3, 0.25)                   # (the snow still gets trodden here)


## Reuse a single contact effect per seat. No per-frame emitter at rest.
func show_strike_contact(at: Vector3, direction: Vector3, force: float) -> void:
	if not is_inside_tree() or not is_visible_in_tree() or not at.is_finite():return
	if not is_instance_valid(_strike_flash):
		_strike_flash = STRIKE_FLASH.new()
		add_child(_strike_flash)
	_strike_flash.fire(at,direction,force,who)


## A sound effect from the library, here.
func _fx(name_: String, db := 0.0, pitch := 1.0, bass := 0.0) -> void:
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play(name_, global_position + Vector3.UP * 0.3, db, pitch * randf_range(0.93, 1.07), bass)


# ------------------------------------------------------------------ input

func _read_input() -> Dictionary:
	if dozing or pancake:
		for edge in ["combat_guard","combat_strike","guard_held"]:forced.erase(edge)
		return {"move": Vector3.ZERO, "jump": false, "hold": false, "action": false, "action_held": false, "interact": false}
	# Physical/forced remote input must respect the same per-seat modal
	# ownership as local actions; never let a confirm edge become an attack.
	if menu_input_blocked:
		for edge in ["jump","action","interact","signature","combat_strike","combat_guard","guard_held"]:forced.erase(edge)
		return {"move": Vector3.ZERO, "jump": false, "hold": false, "action": false, "action_held": false, "interact": false,"signature":false,"signature_held":false,"sprint":false}
	if not forced.is_empty():
		var f := forced.duplicate()
		forced.erase("jump"); forced.erase("action"); forced.erase("interact"); forced.erase("signature"); forced.erase("combat_strike"); forced.erase("combat_guard")      # presses are one-shot; move and hold stay
		return {"move": f.get("move", Vector3.ZERO), "jump": f.get("jump", false), "hold": f.get("hold", f.get("jump", false)),
			"action": f.get("action", false), "action_held": f.get("action_held", f.get("action", false)),
			"interact": f.get("interact", false), "signature": f.get("signature", false), "signature_held": f.get("signature_held",f.get("signature",false)),
			"combat_guard":f.get("combat_guard",false),"guard_held":f.get("guard_held",false),
			"sprint": f.get("sprint",false), "combat_strike":f.get("combat_strike",false)}
	if not controlled:
		return _follow()
	var v := Input.get_vector(prefix + "left", prefix + "right", prefix + "up", prefix + "down")
	var fwd := Vector3(-sin(view_yaw), 0, -cos(view_yaw))
	var right := Vector3(cos(view_yaw), 0, -sin(view_yaw))
	# they walk; holding sprint (RT, the left stick clicked in, Shift) runs (on a touch screen the stick alone sets
	# the pace: a little push walks, all the way runs)
	var pace := 1.0 if Input.is_action_pressed(prefix + "sprint") or (prefix == "p1_" and TouchControls.stick_driven) else WALK
	return {
		"move": (right * v.x - fwd * v.y) * pace,
		"sprint": pace>.99,
		"jump": Input.is_action_just_pressed(prefix + "jump"),
		"hold": Input.is_action_pressed(prefix + "jump"),
		"action": Input.is_action_just_pressed(prefix + "action"),
		"combat_guard":Input.is_action_just_pressed(prefix+"combat_guard"),
		"guard_held":Input.is_action_pressed(prefix+"combat_guard"),
		"combat_strike":Input.is_action_just_pressed(prefix+"combat_strike"),
		"signature": Input.is_action_just_pressed(prefix + "signature"),
		"signature_held": Input.is_action_pressed(prefix + "signature"),
		"action_held": Input.is_action_pressed(prefix + "action"),
		"interact": Input.is_action_just_pressed(prefix + "interact"),
	}


## Solo play: the one you're not driving follows the other: along their actual footsteps (a trail of crumbs
## dropped where they walked), so round corners, up steps and over the bits they jumped, not in a straight line
## into walls or off edges. Hurries when far behind; if properly stuck, or left far behind (the other one took a
## shortcut), pops back in close behind them in a puff of snow.
var crumbs: Array = []              # [{at: Vector3, jump: bool}] where the friend has been, oldest first
var crumb_t := 0.0
var stuck_t := 0.0
var last_gap := INF
var catch_ups := 0                  # (tests) times it popped back in behind
const CRUMB_STEP := 0.9
const CATCH_UP := 28.0              # this far behind (or stuck this long): pop back in
const STUCK_AFTER := 4.0
var _park_goal := Vector3.INF
var _park_probe_in := 0.0
var _park_step := 0
var _solo_progress_at := Vector3.INF
var _solo_recovery_in := 0.0
const SOLO_REJOIN := 5.25
const SOLO_STALL := 5.0
const RESCUE := preload("res://scripts/props/solo_penguin_rescue.gd")
const RESCUE_STUCK_GAP := 8.0
const RESCUE_FAR_GAP := 22.0
var _solo_far_for := 0.0
var _penguin_wait := 0.0
var _penguin_recovery: RESCUE

func _follow() -> Dictionary:
	var out := {"move": Vector3.ZERO, "jump": false, "hold": false, "action": false, "action_held": false}
	# A private visit, ride, or disabled actor is not a walkable breadcrumb.
	# Clear the old trail as well, so it cannot draw the buddy across a
	# disconnected world or rail after the leader returns.
	if not _ordinary_follow_actor(self) or not _ordinary_follow_actor(friend):
		_reset_follow_trail()
		return out
	var solo := _solo_buddy()
	_drop_crumbs()
	var to_friend := friend.global_position - global_position
	var flat_friend := Vector2(to_friend.x, to_friend.z).length()
	var gap_3d := to_friend.length()
	_solo_far_for = _solo_far_for + get_physics_process_delta_time() if solo and gap_3d > RESCUE_FAR_GAP else 0.0
	_solo_recovery_in = maxf(0.0, _solo_recovery_in - get_physics_process_delta_time())
	if flat_friend < (SOLO_REJOIN if solo else 3.2) and absf(to_friend.y) < 1.2 \
			and (not solo or not _solo_wall_between(flat_friend)):
		crumbs.clear(); stuck_t = 0.0; last_gap = INF
		_solo_progress_at = Vector3.INF
		if solo:
			out.move = _park_outside_camera_lane()
		return out                                          # right there with them
	_park_goal = Vector3.INF
	_park_probe_in = 0.0
	while not crumbs.is_empty():                              # crumbs we've already passed
		var c: Vector3 = crumbs[0].at
		if Vector2(c.x - global_position.x, c.z - global_position.z).length() < 1.1 and absf(c.y - global_position.y) < 1.5:
			crumbs.pop_front()
			if solo:
				_solo_progress_at = global_position
				stuck_t = 0.0
		else:
			break
	var target: Vector3 = crumbs[0].at if not crumbs.is_empty() else friend.global_position
	var d := target - global_position
	var dy := d.y; d.y = 0.0
	var dist := d.length()
	if dist < 0.05:
		if solo:
			_check_solo_progress(Vector3.ZERO, gap_3d)
		return out
	var dir := d / dist
	if crumbs.is_empty() and not _ground_ahead(dir):
		if solo:
			_check_solo_progress(Vector3.ZERO, gap_3d)
		return out                                          # (no trail to go by and a drop ahead: wait)
	out.move = dir * clampf(0.55 + flat_friend / 10.0, 0.55, 1.0)   # (hurrying when they're far ahead)
	var jumped: bool = not crumbs.is_empty() and crumbs[0].jump
	if is_on_floor() and (is_on_wall() or (dy > 0.5 and dist < 3.0) or (jumped and dist < 2.0)):
		out.jump = true; out.hold = true
	if solo:
		if _check_solo_progress(dir, gap_3d):
			out.move = Vector3.ZERO
			out.jump = false
			out.hold = false
			return out
		if stuck_t >= SOLO_STALL and _can_penguin_rescue():
			# Stop repeatedly leaping into the obstruction; land so the
			# native rescue clearance can be evaluated.
			out.jump = false; out.hold = false
		elif stuck_t > SOLO_STALL * 0.5 and is_on_floor():
			out.jump = true; out.hold = true
		return out
	# Leave the non-solo companion behavior alone.
	var gap := flat_friend
	stuck_t = stuck_t + get_physics_process_delta_time() if gap > last_gap - 0.05 else maxf(0.0, stuck_t - 0.5)
	last_gap = minf(last_gap, gap) if stuck_t > 0.0 else gap
	if stuck_t > STUCK_AFTER * 0.5 and is_on_floor():
		out.jump = true; out.hold = true                    # (try hopping out of it first)
	if stuck_t > STUCK_AFTER or flat_friend > CATCH_UP or to_friend.y > 12.0:
		_catch_up()
	return out


func _ordinary_follow_actor(p: Pet) -> bool:
	if not is_instance_valid(p) or not p.can_return_to_checkpoint():
		return false
	for key in ["niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review",
			"dev_encounter_practice","dungeon_visual_lease","mansion_entry_cinematic","mansion_entry_view"]:
		if p.has_meta(key):return false
	return not is_instance_valid(p.dungeon_campaign) or not p.dungeon_campaign.has_actor_lease(p)


func _reset_follow_trail() -> void:
	crumbs.clear()
	stuck_t = 0.0
	last_gap = INF
	_solo_progress_at = Vector3.INF
	_solo_far_for = 0.0
	_park_goal = Vector3.INF
	_park_probe_in = 0.0


func _solo_wall_between(gap: float) -> bool:
	if gap < 3.2:return false
	var q:=PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.65,
			friend.global_position+Vector3.UP*.65,collision_mask)
	q.exclude=[get_rid(),friend.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _solo_buddy() -> bool:
	if controlled or puppet or not is_instance_valid(friend) or not friend.controlled or friend.puppet:
		return false
	var game := get_tree().root.get_node_or_null("Main")
	return is_instance_valid(game) and "players" in game and game.players.size() == 1


## First try footsteps (and a hop). Turning a corner can briefly increase
## distance to the leader, so only the buddy's own sustained stall counts.
func _check_solo_progress(dir: Vector3, gap: float) -> bool:
	if not _solo_progress_at.is_finite():
		_solo_progress_at = global_position
	var gain := global_position - _solo_progress_at
	gain.y = 0.0
	if (dir.length_squared() > 0.1 and gain.dot(dir) > 0.52) or (dir == Vector3.ZERO and gain.length_squared() > 0.64):
		_solo_progress_at = global_position
		stuck_t = 0.0
	else:
		stuck_t += get_physics_process_delta_time()
	var use_penguins := _can_penguin_rescue()
	var stalled := stuck_t >= SOLO_STALL
	var short_hard_stall := use_penguins and stuck_t >= 8.0 and gap > 3.2 and gap <= RESCUE_STUCK_GAP
	if use_penguins:
		if (not short_hard_stall and not (stalled and gap > RESCUE_STUCK_GAP) and _solo_far_for < 5.8) or _penguin_wait > 0.0:
			return false
		# A jump is still an ordinary attempt, not proof that the air
		# route is blocked. Check again as soon as Larry is grounded.
		if not is_on_floor():
			return false
		_penguin_wait = 1.15
	elif not stalled or _solo_recovery_in > 0.0:
		return false
	_solo_recovery_in = 0.7
	if not friend.is_on_floor() or friend.fainted or friend.frozen or _on_ride_surface(friend) \
			or _on_ride_surface(self) or friend.has_meta("passing") or has_meta("passing") \
			or friend.has_meta("dolphin_ride") or has_meta("dolphin_ride"):
		return false
	var right := Vector3.RIGHT.rotated(Vector3.UP, friend.view_yaw)
	var behind := Vector3.BACK.rotated(Vector3.UP, friend.view_yaw)
	var first_side := 1.0 if (global_position - friend.global_position).dot(right) >= 0.0 else -1.0
	var fog_landing := Vector3.INF
	for offset: Vector3 in [right * first_side * 4.4 + behind * 2.0,
			-right * first_side * 4.4 + behind * 2.0, behind * 5.0,
			right * first_side * 5.3, -right * first_side * 5.3]:
		var spot := _clear_recovery_spot(friend.global_position + offset)
		if not spot.is_finite():
			continue
		if use_penguins:
			# First try the authentic three-bird rescue even for a short
			# hard stall; keep fog as the last resort if the route is blocked.
			if not _launch_penguins(spot):
				if not fog_landing.is_finite():
					fog_landing = spot
				continue
		else:
			_rejoin_at(spot)
		_solo_progress_at = Vector3.INF
		return true
	# A roof or a tight crevice can block even the best aerial approach.
	# Save the old-style poof for a confirmed long stall with a safe landing.
	if use_penguins and stuck_t >= 8.0 and gap > 3.2 and not is_instance_valid(_penguin_recovery) \
			and fog_landing.is_finite():
		RESCUE.mist(get_parent(), global_position)
		_rejoin_at(fog_landing)
		RESCUE.mist(get_parent(), fog_landing)
		set_fade(1.0)
		create_tween().tween_method(set_fade, 1.0, 0.0, 0.35)
		_solo_progress_at = Vector3.INF
		_solo_far_for = 0.0
		_penguin_wait = 16.0
		return true
	return false


func _can_penguin_rescue() -> bool:
	# Use the actual local P1 seat, not merely a player count. LAN uses the
	# existing follow code (including while a host is alone awaiting a guest).
	if who != "larry" or controlled or not _ordinary_follow_actor(self) or not _ordinary_follow_actor(friend) or not friend.controlled:
		return false
	var game := get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(game) or game.guest or game.players.size() != 1:
		return false
	if game.net and game.net.mode != NetCoop.Mode.OFF:
		return false
	var slot = game.player(1)
	return slot != null and not slot.remote and not slot.leaving and slot.pet == friend


func _launch_penguins(spot: Vector3) -> bool:
	if not is_on_floor() or is_instance_valid(_penguin_recovery):
		return false
	# Ground clearance aligns the lower bird’s feet to Larry’s back.
	var trolley := RESCUE.new()
	if not trolley.plan(self, spot, maxf(0.75, body_h * .78)):
		trolley.free()
		return false
	_penguin_recovery = trolley
	get_parent().add_child(trolley)
	trolley.deploy()
	return true


func _ride_penguins(dt: float) -> bool:
	if not is_instance_valid(_penguin_recovery):
		return false
	var ride := _penguin_recovery
	var already_gripped := ride.carrying
	var result := ride.step(dt, _can_penguin_rescue()
			and not has_meta("dolphin_ride") and not friend.has_meta("dolphin_ride")
			and not has_meta("passing") and not friend.has_meta("passing"))
	if result == RESCUE.Step.EXIT:
		return false
	if not already_gripped and ride.carrying:
		Narrator.tell(self, "penguin_larry_lift", self)
	if result == RESCUE.Step.CARRY:
		global_position = ride.carried_at()
	elif result == RESCUE.Step.LANDED:
		# Revalidate against the moving leader and any prop that changed
		# since take-off. An abort leaves no carried/frozen input state.
		var gap := ride.destination.distance_to(friend.global_position)
		var spot := _clear_recovery_spot(ride.destination)
		if gap < 2.75 or not spot.is_finite():
			var origin := _clear_recovery_spot(ride.origin)
			if origin.is_finite():_rejoin_at(origin)
		else:
			# A moving leader can be far beyond the destination by now.
			# Land on verified ground and resume pursuit rather than undo a
			# whole successful flight back to the old obstacle.
			_rejoin_at(spot)
		_solo_far_for = 0.0
		_penguin_wait = 16.0
		ride.depart()
	elif result == RESCUE.Step.ABORTED:
		# Main may already have claimed and repositioned Larry this frame.
		# Never let an old rescue lease move a human, puppet or new visit.
		if ride.carrying and not controlled and _ordinary_follow_actor(self) and is_instance_valid(friend):
			var origin := _clear_recovery_spot(ride.origin)
			if origin.is_finite():
				global_position = origin
				reset_physics_interpolation()
			velocity = Vector3.ZERO
		_solo_far_for = 0.0
		_penguin_wait = 16.0
		_penguin_recovery = null
		return false
	velocity = Vector3.ZERO
	_animate(dt)
	return true

## Only a nearby unowned solo companion takes this gentle ground-only walk.
func _park_outside_camera_lane() -> Vector3:
	if controlled or puppet or fainted or not friend.controlled or friend.puppet or friend.fainted or friend.frozen:
		_park_goal = Vector3.INF
		return Vector3.ZERO
	if not is_on_floor() or not friend.is_on_floor() or friend.velocity.length_squared() > 7.2:
		_park_goal = Vector3.INF
		return Vector3.ZERO
	if has_meta("passing") or friend.has_meta("passing") or power_t-last_interact_t < 0.55 or friend.power_t-friend.last_interact_t < 0.55:
		_park_goal = Vector3.INF
		return Vector3.ZERO
	if _on_ride_surface(self) or _on_ride_surface(friend):
		_park_goal = Vector3.INF
		return Vector3.ZERO
	var forward := Vector3.FORWARD.rotated(Vector3.UP, friend.view_yaw)
	var right := Vector3.RIGHT.rotated(Vector3.UP, friend.view_yaw)
	var relative := global_position - friend.global_position
	var space_from_friend := Vector2(relative.x, relative.z).length()
	# Hold a found spot rather than chasing camera wiggles. Occasionally take
	# a few natural steps to a different spot on the same side of the leader.
	if _park_goal.is_finite():
		var goal_gap := Vector2(_park_goal.x - friend.global_position.x, _park_goal.z - friend.global_position.z).length()
		if goal_gap > SOLO_REJOIN or goal_gap < 2.8:
			_park_goal = Vector3.INF
			_park_probe_in = 0.0
	if space_from_friend < 2.3 and not _park_goal.is_finite():
		_park_probe_in = minf(_park_probe_in, 0.42)
	_park_probe_in -= get_physics_process_delta_time()
	if _park_probe_in <= 0.0:
		_park_probe_in = 2.8 + randf() * 1.5 if space_from_friend >= 2.3 else 0.42
		_park_goal = Vector3.INF
		var preferred := 1.0 if relative.dot(right) >= 0.0 else -1.0
		var depth := clampf(relative.dot(forward), -1.9, 0.8)
		if space_from_friend >= 3.2:
			_park_step += 1
			depth = (-1.85 if _park_step % 2 == 1 else 1.30) + randf_range(-0.25, 0.25)
		var base := friend.global_position
		for spot: Vector3 in [base + right * preferred * 4.0 + forward * depth,
				base + right * preferred * 3.35 + forward * -1.5,
				base + right * -preferred * 4.0 + forward * depth]:
			var to_spot := spot - global_position
			to_spot.y = 0.0
			# Never cut across another animal's center to find a sidestep.
			var flat_away := Vector3(relative.x, 0.0, relative.z)
			var nearest := flat_away + to_spot * clampf(-flat_away.dot(to_spot) / maxf(0.01, to_spot.length_squared()), 0.0, 1.0)
			if nearest.length() < minf(1.35, maxf(0.0, space_from_friend - 0.06)) or not _clear_parking_walk(spot):
				continue
			_park_goal = spot
			break
	if not _park_goal.is_finite():
		return Vector3.ZERO
	var move := _park_goal-global_position
	move.y = 0.0
	if move.length_squared() < 0.05:
		return Vector3.ZERO
	return move.normalized()*0.37


static func _on_ride_surface(p: Pet) -> bool:
	if p.get_platform_velocity().length_squared() > 0.035:
		return true
	for i in p.get_slide_collision_count():
		var shape := p.get_slide_collision(i)
		if shape.get_normal().y > 0.4 and shape.get_collider() is AnimatableBody3D:
			return true
	return false


func _clear_parking_walk(spot: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position
	spot.y = from.y
	var delta := spot-from
	if delta.length_squared() < 0.28 or test_move(global_transform,delta):
		return false
	for fraction: float in [0.34,0.67,1.0]:
		var at := from.lerp(spot,fraction)
		var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.59,at-Vector3.UP*0.70,collision_mask)
		ray.exclude = [get_rid(),friend.get_rid()]
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y < 0.72 or absf(float(hit.position.y)-from.y) > 0.48 or hit.collider is AnimatableBody3D:
			return false
	return true


## Drop a crumb wherever the friend has got to (and whether they jumped there).
func _drop_crumbs() -> void:
	var at := friend.global_position
	var last: Vector3 = crumbs[-1].at if not crumbs.is_empty() else global_position
	if at.distance_to(last) >= CRUMB_STEP and (friend.is_on_floor() or friend.velocity.y > 1.0):
		crumbs.append({"at": at, "jump": not friend.is_on_floor()})
		if crumbs.size() > 80:
			crumbs.pop_front()


## Pop back in just behind the friend (a puff of snow, so it doesn't look like a glitch).
func _catch_up() -> void:
	var behind := -friend.facing
	behind.y = 0.0
	behind = behind.normalized() if behind.length() > 0.1 else Vector3(0, 0, 1)
	var spot := friend.global_position + behind * 2.0 + Vector3(0, 0.4, 0)
	if is_instance_valid(STREAM_HOST.active):
		spot=_clear_recovery_spot(spot)
		if not spot.is_finite():return
	_rejoin_at(spot)


func _clear_recovery_spot(at: Vector3) -> Vector3:
	if col == null or col.shape == null:
		return Vector3.INF
	if is_instance_valid(STREAM_HOST.active) and not STREAM_HOST.active.sweep(at,at+Vector3.DOWN*1.35,maxf(.55,col.shape.size.x*.5),body_h,self):
		return Vector3.INF
	var space := get_world_3d().direct_space_state
	var exclusions: Array[RID] = [get_rid(), friend.get_rid()]
	var landing := Vector3.INF
	for offset: Vector3 in [Vector3.ZERO, Vector3.LEFT * 0.55, Vector3.RIGHT * 0.55,
			Vector3.FORWARD * 0.55, Vector3.BACK * 0.55]:
		var q := PhysicsRayQueryParameters3D.create(at + offset + Vector3.UP * 0.68, at + offset - Vector3.UP * 0.85, collision_mask)
		q.exclude = exclusions
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.normal.y < 0.78 or hit.collider is AnimatableBody3D:
			return Vector3.INF
		if offset == Vector3.ZERO:
			landing = hit.position
		elif absf(hit.position.y - landing.y) > 0.36:
			return Vector3.INF
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = col.shape
	clearance.transform = Transform3D(col.global_basis, landing + col.global_position - global_position + Vector3.UP * 0.25)
	clearance.collision_mask = collision_mask
	clearance.exclude = exclusions
	if not space.intersect_shape(clearance, 1).is_empty():
		return Vector3.INF
	return landing + Vector3.UP * 0.20


func _rejoin_at(spot: Vector3) -> void:
	_snow().puff(global_position, 1.2)
	global_position = spot
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	_snow().puff(spot, 1.2)
	_reset_follow_trail()
	catch_ups += 1


func _ground_ahead(dir: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + dir * 1.4 + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -4.0, 0))
	q.exclude = [get_rid()]
	return not space.intersect_ray(q).is_empty()


# ------------------------------------------------------------------ physics

const STREAM_HOST=preload("res://scripts/world/world_stream_host_candidate.gd")
var dungeon_campaign:Node # actual host Main assigns only after approved registration
var _stream_respawn_pending:=false

## The hit itself still belongs to Powers.punch. Replay the lead hoof even
## when another glove press arrives during the previous jab's recovery.
func begin_larry_jab() -> bool:
	if who != "larry" or not anim or not anim.has_animation("larry_jab") or not is_on_floor() \
			or glide > 0 or scooting or squish_t > 0 or not can_return_to_checkpoint():
		return false
	_larry_pose = "larry_jab"
	_larry_until = power_t + anim.get_animation(_larry_pose).length
	if cur_anim == _larry_pose:
		anim.seek(0.0, true)
	return true


# A remote pose is presentation only. It never starts an authoritative move.
var _guest_brace := Vector2.ZERO
var _guest_reply := false
var _guest_assist := false
var _guest_pose_expires := 0

func show_fight_pose(row:Variant) -> void:
	_guest_pose_expires = 0
	if not puppet or not row is Array or row.size()!=3 or not row[0] is Vector2 or not row[0].is_finite() or not row[1] is bool or not row[2] is bool:return
	_guest_brace = row[0].clamp(Vector2(0.,-1.),Vector2(1.25,1.))
	_guest_reply = row[1]
	_guest_assist = row[2]
	_guest_pose_expires = Time.get_ticks_msec()+210

func assist_cue() -> bool:
	return (_guest_assist and Time.get_ticks_msec()<_guest_pose_expires) if puppet else moves.partner_target(self)!=null

func reply_cue() -> bool:
	return (_guest_reply and Time.get_ticks_msec()<_guest_pose_expires) if puppet else (moves.defense.can_reply(power_t) or moves.slip_ready(power_t))

func fighter_pose() -> Vector2:
	if death_active or fainted or (rig and rig.ragdolling) or not power.is_empty():return Vector2.ZERO
	if puppet:return _guest_brace if Time.get_ticks_msec()<_guest_pose_expires else Vector2.ZERO
	if not controlled or menu_input_blocked or frozen:return Vector2.ZERO
	var slip := 0.
	if moves.evading:slip = moves.side*sin(PI*moves.phase())
	elif _larry_pose.begins_with("larry_dodge") and anim and anim.has_animation(_larry_pose):
		var t := (_larry_until-power_t)/maxf(.01,anim.get_animation(_larry_pose).length)
		slip = _dodge_side*sin(PI*clampf(t,0.,1.))
	return Vector2(moves.defense.weight(power_t),slip)

## Called after the original player sweep/slide, never from proximity.
## A parry interrupts the attacker's follow-through. No enemy HP changes.
func defend_player_contact(source:Pet) -> bool:
	if not moves.CONTEXT.sparring(self,source):return false
	var result := moves.defend(self,source)
	if result == moves.DEFENSE.Result.MISS:return false
	if result == moves.DEFENSE.Result.PARRY:
		source.shoved_t = maxf(source.shoved_t,.27)
		source.velocity.x = -source.facing.x*2.2
		source.velocity.z = -source.facing.z*2.2
		source.squash = .22
	return true

## Only validated enemy contact can spend a guard or dodge window.
func defend_enemy_contact(actor:Node3D) -> bool:
	var result := moves.defend(self,actor)
	if result == moves.DEFENSE.Result.PARRY and actor.has_method("parried"):
		actor.parried(self)
	return result != moves.DEFENSE.Result.MISS

## Drive a sidestep through normal acceleration, terrain speed and wall
## collision. No displacement track or teleport.
func _larry_step(inp: Dictionary, mv: Vector3, on_floor: bool) -> float:
	if power_t >= _larry_until:
		_larry_pose = ""
	var press := bool(inp.get("signature",false))
	if _larry_pose.is_empty() and not press:
		return 0.0
	if not on_floor or not controlled or menu_input_blocked or not can_return_to_checkpoint() \
			or celebrating or dozing or pancake or squish_t > 0 or shoved_t > 0 or sliding > 0 \
			or scooting or glide > 0 or inp.jump or buffer > 0 or inp.action or _on_ride_surface(self):
		_larry_pose = ""
		return 0.0
	if _larry_pose == "larry_jab":
		return 0.0
	if _larry_pose.is_empty():
		if power_t < _dodge_ready or inp.get("interact",false) or not anim or not anim.has_animation("larry_dodge_l"):
			return 0.0
		var side := mv.dot(Vector3(facing.z,0,-facing.x))
		_dodge_side = signf(side) if absf(side) > .18 else -_dodge_side
		_larry_pose = "larry_dodge_l" if _dodge_side > 0 else "larry_dodge_r"
		_larry_until = power_t + anim.get_animation(_larry_pose).length
		_dodge_ready = power_t + .82
	var phase := 1.0 - (_larry_until-power_t)/anim.get_animation(_larry_pose).length
	return _dodge_side * 6.0 * sin(PI*clampf(phase,0,1))


## Exact coordinator-vetted native floor plus original standing offset.
## Only host bridge calls this, not a guest command or new checkpoint.
func dungeon_transport_to(at:Vector3)->bool:
	if not is_instance_valid(dungeon_campaign) or not controlled or puppet or death_active or not at.is_finite():return false
	moves.clear(true)
	if rig:rig.stop_now()
	if air_move:air_move.clear()
	_cancel_walter_flight()
	_cancel_cheeks_assist()
	if _carl_jump:_carl_jump.cancel()
	if _casey_arc>=0.:_casey_end_swing()
	if scooting:_scoot(false)
	_stop_glide_trail()
	winding=false;charging=0.;glide=0.;butt=0.;buffer=0.;held_before=false
	snow_ram_kind="";_snow_slug_ram_until=-1.
	_unassisted_drop_start=INF;_pit_recovery.reset();_checkpoint_jump=false
	velocity=Vector3.ZERO
	global_position=at
	reset_physics_interpolation()
	camera_rebase.emit()
	return global_position.is_equal_approx(at)

func _can_air_move() -> bool:
	return _checkpoint_jump and controlled and can_return_to_checkpoint() and not menu_input_blocked \
		and not dozing and not celebrating and not pancake and not (rig and rig.ragdolling) \
		and not _on_ride_surface(self) and moves.clip.is_empty() and not moves.defense.braced(power_t) \
		and squish_t<=0. and shoved_t<=0. and glide<=0. and sliding<=0. and not is_instance_valid(_penguin_recovery)


func _physics_process(dt: float) -> void:
	if air_move and not puppet and (air_move.age>=0. or air_move.spread()>0.) and (is_on_floor() or not _can_air_move()):
		air_move.clear()
	if is_instance_valid(_gomez_wall_contact):_gomez_wall_contact.begin_tick()
	if is_instance_valid(_ralph_ground_contact):_ralph_ground_contact.begin_tick()
	if is_instance_valid(_belton_ground_contact):_belton_ground_contact.begin_tick()
	if is_instance_valid(_ram_ground_contact):_ram_ground_contact.begin_tick()
	if is_instance_valid(_cheeks_ground_contact):_cheeks_ground_contact.begin_tick()
	if is_instance_valid(_chef_ground_contact):_chef_ground_contact.begin_tick()
	if is_instance_valid(_alf_ground_contact):_alf_ground_contact.begin_tick()
	if is_instance_valid(_walter_ground_contact):_walter_ground_contact.begin_tick()
	if is_instance_valid(_hero_ground_contact):_hero_ground_contact.begin_tick()
	if is_instance_valid(_carl_ground_contact):_carl_ground_contact.begin_tick()
	if is_instance_valid(_slug_ground_contact):_slug_ground_contact.begin_tick()
	cosmetic_wearable.auto_update(self,dt)
	if is_instance_valid(_casey_overdrive):
		# Only a fresh support check may keep the hoof solve active this tick.
		_casey_overdrive.drive = 0.0
		_casey_overdrive.supported = false
		_casey_overdrive.footing.active = false
		if is_instance_valid(_casey_bottle):
			_casey_bottle.overdrive = _casey_overdrive.bottle_trail
	if is_instance_valid(_casey_dust) and (not can_return_to_checkpoint() or (rig and rig.ragdolling)):
		_stop_casey_dust()
	if moves.defense.started >= 0. and (not moves.allowed(self) or frozen or death_active or puppet):moves.defense.clear()
	if not moves.clip.is_empty() and (not can_return_to_checkpoint() or (rig and rig.ragdolling)):
		moves.clear()
	if is_instance_valid(_glide_trail) and (glide <= 0 or frozen or fainted or roster_dormant or (rig and rig.ragdolling)):
		_stop_glide_trail()
	if not _larry_pose.is_empty() and (not can_return_to_checkpoint() or (rig and rig.ragdolling)):
		_larry_pose = ""
	puzzle_move_intent=Vector3.ZERO
	# The authenticated streamed guest visual path runs before any
	# former local recovery/ride state could move a network puppet.
	if puppet and has_meta(GUEST_PRESENTER_META):
		_puppet_step(dt)
		return
	if death_active and not puppet:
		_death_step(dt)
		return
	if _stream_respawn_pending:
		respawn()
		if _stream_respawn_pending:return
	if is_instance_valid(dungeon_campaign) and dungeon_campaign.has_actor_lease(self):
		if not dungeon_campaign.interior_motion_allowed(self,velocity*dt):return
	elif is_instance_valid(STREAM_HOST.active) and not frozen and not puppet and not roster_dormant and not bubble_visit and not STREAM_HOST.motion(self,velocity*dt,col.shape.size.x*.5,body_h):return
	if _cheeks_assist_age >= 0.0 and not _can_cheeks_assist():
		_cancel_cheeks_assist()
	if _carl_jump and (not _allow_carl_jump() or is_instance_valid(_penguin_recovery)):
		_carl_jump.cancel()
	if is_instance_valid(_casey_overdrive):
		if is_instance_valid(_casey_dust) and (_casey_overdrive.face_plant < .70 or not moves.clip.is_empty() \
				or not controlled or menu_input_blocked or not can_return_to_checkpoint() or not is_on_floor()):
			_stop_casey_dust()
	if bubble_visit and not puppet:
		Powers.tick(self,dt)
		bubble_visit.fly(self,_read_input(),dt)
		_animate(dt)
		return
	if _casey_arc >= 0.0 and (not controlled or menu_input_blocked or not can_return_to_checkpoint() \
			or (rig and rig.ragdolling) or squish_t>0.0 or _on_ride_surface(self)):
		_casey_end_swing()
	_penguin_wait = maxf(0.0, _penguin_wait - dt)
	if _ride_penguins(dt):
		_cancel_walter_flight()
		_unassisted_drop_start = INF
		return
	if puppet:
		_cancel_walter_flight()
		_unassisted_drop_start = INF
		_puppet_step(dt)
		return
	Powers.tick(self, dt)
	if frozen:
		_cancel_walter_flight()
		_unassisted_drop_start = INF
		_pit_recovery.reset()
		velocity = Vector3.ZERO
		_animate(dt)
		return
	if fainted:
		_cancel_walter_flight()
		_unassisted_drop_start = INF
		if rig:
			rig.step(0.0)
		_animate(dt)
		return
	if rig and rig.step(dt):
		_follow_ragdoll()
		if not death_active:_animate(dt)
		return
	var inp := _read_input()
	# Active personal footwork drill observes real host input; never consumes it.
	if has_meta("perimeter_drill_token") and (inp.get("action",false) or inp.get("action_held",false) or inp.get("signature",false) or inp.get("jump",false) or inp.get("combat_strike",false) or inp.get("combat_guard",false)):
		set_meta("perimeter_drill_violation",true)
	var spicy := get_node_or_null("SpicyJui")
	if spicy:inp=spicy.steer(inp)
	var dungeon_edge:Dictionary={}
	if is_instance_valid(dungeon_campaign) and controlled:
		dungeon_edge=dungeon_campaign.route_input(self,inp)
	if dungeon_edge.get("transitioned",false):return
	if not dungeon_edge.get("consumed",false):inp=Powers.steer(self,inp,dt)
	var mv: Vector3 = inp.move
	mv.y = 0.0
	if mv.length() > 1.0:
		mv = mv.normalized()
	if controlled and not menu_input_blocked:puzzle_move_intent=mv
	var on_floor := is_on_floor()
	if air_move:air_move.step(self,mv,inp.hold,dt)
	var coat_open := air_move != null and air_move.gliding()
	var gliding_this_step := glide > 0.0 or walter_flight > 0.0 or coat_open
	if walter_flight > 0.0 and (not controlled or not can_return_to_checkpoint() or _on_ride_surface(self)):
		_cancel_walter_flight()
	if glide <= 0.0:
		_spire_wind_speed = 0.0
	if on_floor and inp.jump and has_meta("spire_wind_lip"):
		var lip = get_meta("spire_wind_lip")
		if is_instance_valid(lip) and lip.try_depart(self,mv):
			inp.jump = false
			buffer = 0.0
			on_floor = false
			gliding_this_step = true
	if on_floor and velocity.y > 1.0:
		on_floor = false                                    # just launched (a bounce): not standing any more
	if on_floor:
		coyote = 0.12
		_cancel_walter_flight()
		jumps = 1 if can_double and _cheeks_assist_age < 0.0 else 0
		if _cheeks_assist_age < 0.0:
			_cheeks_boost_air = false
		glide_used = false
		bounced = false
		in_air_t = 0.0
	else:
		coyote -= dt
		in_air_t += dt
	buffer = 0.12 if inp.jump else buffer - dt

	# run (in any direction, along the ground)
	var target := mv * speed
	var accel := 45.0 if on_floor else 24.0
	# Small ground handling pass only; no top-speed or jump changes. Give a
	# reversal its own bite without making all ordinary turns abrupt.
	if on_floor and controlled and who in ["stiffles", "larry"] and not winding and charging <= 0.0 \
			and not scooting and butt <= 0.0 and glide <= 0.0 and squish_t <= 0.0:
		var vxz := Vector3(velocity.x,0.0,velocity.z)
		var intent := mv.length_squared()
		var larry := who == "larry"
		accel = 54.0 if larry else 44.0
		if intent < 0.02:
			accel = 58.0 if larry else 50.0
		elif vxz.length_squared() > 2.25 and vxz.normalized().dot(mv.normalized()) < -0.38:
			accel = 66.0 if larry else 55.0

	if walter_flight > 0.0:
		target = mv * WALTER_FLAP_SPEED if mv.length() > .14 else Vector3.ZERO
		accel = 28.0
	if coat_open:
		target = facing * lerpf(speed,SECOND_JUMP.SPEED,smoothstep(.035,.27,air_move.age))
		accel = 39.
	if glide > 0.0 and mv.dot(facing) < -0.5:
		_stop_glide_trail()
		glide = 0.0                                          # pulled back: stop gliding, drop (to land somewhere small)
	if glide > 0.0:
		target = facing * (GLIDE_SPEED if _spire_wind_speed <= 0.0 else _spire_wind_speed)
		facing = (facing + mv * 1.5 * dt).normalized() if mv.length() > 0.2 else facing   # a little steering
	if butt > 0.0:
		target = facing * 13.0
		accel = 300.0
	if winding:                                              # head down, pawing: stand and aim
		target = Vector3.ZERO
		accel = 60.0
		if mv.length() > 0.3:
			facing = facing.slerp(mv.normalized(), minf(1.0, 6.0 * dt)).normalized()
	if charging > 0.0:                                       # CHARGE: flat out, steering a little
		if mv.length() > 0.3:
			facing = facing.slerp(mv.normalized(), minf(1.0, 1.6 * dt)).normalized()
		target = facing * CHARGE_SPEED
		accel = 90.0
	if scooting:                                             # on his bum, flying along, slow to turn
		if mv.length() > 0.3:
			facing = facing.slerp(mv.normalized(), minf(1.0, 2.2 * dt)).normalized()
		target = facing * SCOOT_SPEED
		accel = 30.0
	moves.steer(self,inp,on_floor,dt)
	var dodge := _larry_step(inp, mv, on_floor) if who == "larry" else 0.0
	var sidestepping := _larry_pose.begins_with("larry_dodge")
	if moves.defense.braced(power_t):
		target *= .22
		accel = 76.0
	elif moves.footwork and not sidestepping and moves.clip.is_empty():
		# Keep analog magnitude. A full tilt now gives a deliberate circle step.
		target *= .55
		accel = 72.0
	elif sidestepping:
		target = Vector3(facing.z, 0.0, -facing.x) * dodge
		accel = 90.0
	elif not moves.clip.is_empty():
		target = moves.target()
		accel = 85.0 if moves.evading else 70.0
	if squish_t > 0.0:
		target *= 0.2
	if on_floor and butt <= 0.0:
		target *= get_meta(&"underfoot", 1.0) * get_meta(&"wading", 1.0) * get_meta(&"snowed", 1.0)      # (mud: scripts/land/life.gd; honey and water: scripts/liquid; heaps of snow: scripts/snow)
	if shoved_t > 0.0:                                       # (sent backwards: not much they can do about it for a moment)
		shoved_t -= dt; target *= 0.25; accel = 9.0
	if sliding > 0.0: sliding -= dt; target = velocity; accel = 0.0
	if is_instance_valid(dungeon_campaign):
		var wind:Vector3=dungeon_campaign.hazard_velocity(self)
		if wind.length_squared()>0.0:
			# Sliding's ordinary target is previous velocity. Use fresh
			# intended movement while wind overlaps, never add wind to
			# previous wind-influenced velocity on successive frames.
			if sliding>0.0:target=mv*speed;accel=28.0
			target+=wind
	var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2(target.x, target.z), accel * dt)
	velocity.x = flat.x
	velocity.z = flat.y
	if not coat_open and not inp.get("slug_reply",false) and mv.length() > 0.25 and butt <= 0.0 and glide <= 0.0 and not winding and charging <= 0.0 and not scooting and sliding <= 0.0 and not sidestepping and not moves.footwork and not moves.defense.braced(power_t) and moves.clip.is_empty() and _casey_arc < 0.0:
		facing = mv.normalized()

	# Walter gets one brief, steerable flutter per launch, never a permanent flight mode.
	if walter_flight > 0.0:
		walter_flight = maxf(0.0, walter_flight - dt)
		var age := WALTER_FLAP_TIME-walter_flight
		var climb := lerpf(.85,3.65,smoothstep(0.0,.48,age))
		var lift := lerpf(climb,.45,smoothstep(.99,WALTER_FLAP_TIME,age))
		velocity.y = move_toward(velocity.y,lift,9.0*dt)
	# Fall, or use Larry's separate action glide.
	elif glide > 0.0:
		glide -= dt
		velocity.y = lerpf(velocity.y, 0.8, minf(1.0, 8.0 * dt))
		if is_instance_valid(_glide_trail):
			_glide_trail.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, -facing.normalized())), _exhaust())
	else:
		velocity.y -= (WALTER_FLOP_GRAVITY if _walter_from_jump else GRAVITY) * dt
		if coat_open:
			# Keep the original jump arc up to the apex. The coat only slows descent.
			velocity.y = maxf(velocity.y,-SECOND_JUMP.SINK)

	# jump: from the ground (a little late is fine), or a second jump in the air
	if _cheeks_assist_age >= 0.0:
		# The second input already paid its jump. Hold the approach briefly
		# so the little runner is visible before the cap touches the feet.
		buffer = 0.0
		coyote = 0.0
		_cheeks_assist_age += dt
		_baby_cheeks.approach(_cheeks_assist_age)
		if _cheeks_assist_age >= BABY_CHEEKS.CONTACT_TIME:
			_baby_cheeks.pop()
			_cheeks_assist_age = -1.0
			_cheeks_boost_air = true
			if _cheeks_air:
				_cheeks_air.enter(CHEEKS_AIR.Beat.REBOUND)
			_jump(double_v)
			_fx("pop", -10.0, 1.34)
		else:
			velocity.y = clampf(velocity.y, -0.90, 1.15)
	elif buffer > 0.0 and (on_floor or coyote > 0.0):
		_checkpoint_jump = controlled
		_jump(jump_v)
		if _cheeks_air and controlled:
			_cheeks_air.enter(CHEEKS_AIR.Beat.HOP)
		if _carl_jump and _allow_carl_jump():
			_carl_jump.begin(true,velocity.y)
		_walter_from_jump = who == "walter" and controlled
		buffer = 0.0; coyote = 0.0
	elif buffer > 0.0 and not on_floor and jumps > 0 and coyote <= 0.0 and who == "walter":
		if _walter_from_jump and controlled and can_return_to_checkpoint() and not _on_ride_surface(self):
			jumps = 0
			_walter_from_jump = false
			glide = 0.0
			# The second press starts shallow; the flippers build lift over the next several beats.
			_jump(.85)
			walter_flight = WALTER_FLAP_TIME
			_fx("whoosh", -14.0, 1.16)
		buffer = 0.0
	elif buffer > 0.0 and not on_floor and jumps > 0 and coyote <= 0.0:
		jumps -= 1
		if who == "cheeks" and _can_cheeks_assist():
			_begin_cheeks_assist()
		else:
			_jump(maxf(double_v, velocity.y + 2.0))
			if air_move and _can_air_move() and (not air_move.coat or inp.hold):
				air_move.begin(self)
			if _carl_jump and _allow_carl_jump():
				_carl_jump.begin(false,velocity.y)
		buffer = 0.0
	# let go early: a shorter hop (not off a bounce)
	if held_before and not inp.hold and not (air_move and air_move.age>=0.) and velocity.y > 4.0 and not bounced and walter_flight <= 0.0 and not _walter_from_jump and not _cheeks_boost_air:
		velocity.y *= 0.5
	held_before = inp.hold
	if who=="super_slug" and controlled and not menu_input_blocked and not on_floor and inp.hold:
		velocity.y = move_toward(velocity.y,5.1,54.*dt)
		_unassisted_drop_start=INF

	# A directed attack starts on a press, never once per held frame.
	if controlled and on_floor and velocity.y <= .1 and inp.action and not menu_input_blocked and not (is_instance_valid(dungeon_campaign) and dungeon_campaign.interior_active(self)):
		checkpoint_contact.emit(true)
		if bubble_visit:
			return
	# Keep a checkpoint strike from also sending Larry scooting away.
	if checkpoint_strike:
		checkpoint_strike = inp.action_held
		inp.action = false
		inp.action_held = false
	_moves(inp, on_floor, dt)
	if not moves.clip.is_empty() and not moves.evading:
		moves.contact(self)
	butt = maxf(0.0, butt - dt)
	squish_t = maxf(0.0, squish_t - dt)

	# Explicit offline Wonderland test visit: nonlethal slow descent, only
	# while this exact current seat is owned by the temporary adapter.
	var wonder_preview := _wonderland_test_visit()
	if is_instance_valid(wonder_preview):velocity.y=maxf(velocity.y,-10.0)
	var vy_before := velocity.y
	var flat_before := Vector2(velocity.x, velocity.z)
	var was_floor := on_floor
	if gliding_this_step or glide > 0.0 or walter_flight > 0.0 or not _tracks_fall():
		_unassisted_drop_start = INF
	elif was_floor or not is_finite(_unassisted_drop_start):
		_unassisted_drop_start = global_position.y
	var flopped := _walter_from_jump and not was_floor
	var previous_feet := global_position
	if is_instance_valid(dungeon_campaign) and dungeon_campaign.has_actor_lease(self):
		if not dungeon_campaign.interior_motion_allowed(self,velocity*dt):return
	elif is_instance_valid(STREAM_HOST.active) and not STREAM_HOST.motion(self,velocity*dt,col.shape.size.x*.5,body_h):return
	move_and_slide()
	if air_move and air_move.age>=0.:
		if is_on_floor() or is_on_ceiling() or (air_move.coat and is_on_wall() and get_wall_normal().dot(facing)<-.42):
			air_move.clear()
		elif air_move.coat:
			air_move.approach(self)
	var room_fall:=is_instance_valid(wonder_preview) or is_instance_valid(_beelantis_test_visit())
	if not room_fall and is_instance_valid(dungeon_campaign):
		var before_hazard:=global_position
		room_fall=dungeon_campaign.owns_fall_check(self)
		if death_active or global_position.distance_to(before_hazard)>.25:return
	# An actual downward crown contact has priority over the ordinary
	# ram/landing callbacks. A stomp is a throw and stun, never free damage.
	var snow_top_contact := _snow_enemy_top_contact(previous_feet, vy_before)
	if snow_top_contact == 2:
		_animate(dt)
		return
	_squeeze_past(mv, previous_feet, dt)
	if was_floor and vy_before <= 0.0 and not gliding_this_step:
		_step_rise += STEP_UP.over(self, flat_before, col.shape.size.x * 0.5, dt)
	if _step_rise > 0.0:                                          # (the body's up at once; the picture of them climbs it)
		_step_rise = maxf(0.0, _step_rise - dt * 2.6)
		model_root.position.y = -_step_rise
	var landed_in_water := false
	if not was_floor and vy_before<-.95:
		var contact := get_tree().get_first_node_in_group("world_water_contact")
		if contact:
			landed_in_water=contact.crossing(previous_feet,global_position,
				Vector3(flat_before.x,vy_before,flat_before.y),get_rid())
	if is_instance_valid(_casey_overdrive):
		_casey_sprint_visual(bool(inp.get("sprint",false)),mv,dt)
		if _casey_overdrive.drive <= 0.0 and is_instance_valid(_casey_dust): _stop_casey_dust()
	# A vertical ledge face may stop horizontal travel, but flippers can lift him up it.
	if walter_flight > 0.0 and (is_on_ceiling() or is_on_floor()):
		_cancel_walter_flight()
	if flopped and is_on_floor():
		_cancel_walter_flight()
		squash = .24
		land_t = .18
		if not landed_in_water:
			var down := preload("res://scripts/visual/feather_burst.gd").new()
			down.name = "WalterFlopFeathers"
			add_child(down)
			down.burst(global_position+Vector3.UP*.24,velocity,global_position.y,true)
			_snow().puff(global_position,.48)
			_fx("snow_step",-7.0,.86)

	# Recover on actual impact. Check before enabling normal impact ragdoll,
	# otherwise a very long fall and a minor tumble feel exactly the same.
	if not room_fall and not was_floor and vy_before < -HARD_LANDING_SPEED and _fatal_drop_at(global_position.y) \
			and _landed_on_solid_world():
		event.emit("fall")
		var hard:=vy_before<=-HARD_FATAL_SPEED and _unassisted_drop_start-global_position.y>=HARD_FATAL_DROP
		die(Vector3.ZERO,hard)
		return

	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		var head_on := c.get_normal().dot(facing) < -0.5
		if o != null and o.has_method("trod") and c.get_normal().y > 0.35:   # up on a roof: the snow gives, and may go
			if not was_floor and vy_before < -2.5 and o.has_method("landed"):
				o.landed(c.get_position(), -vy_before, 5.0 if power == "giant" else 1.6 if body_h > 1.5 else 1.0)
			elif flat_before.length() > 0.5:
				o.trod(c.get_position())
		if not was_floor and vy_before < -1.0 and c.get_normal().y > 0.6 and o != null and o.has_method("bounced"):       # on to a bed, or into the hay
			var back: float = o.bounced(c.get_position(), -vy_before, 2.0 if body_h > 1.5 else 1.0)
			if back > 1.4 and not flopped:
				var most: Vector2 = o.boing if "boing" in o else Vector2(1.22, 1.12)      # (a cloud gives more than a bed)
				velocity.y = minf(back * (most.x if inp.hold else 1.0), jump_v * most.y); bounced = true; squash = -0.12      # (hold jump and you go higher every time, like you're not meant to)
				jumps = 1 if can_double else 0; glide_used = false; event.emit("bed")
		if o != null and o.has_method("get_hit") and not (o is Pet):
			# A denied/repeated genuine crown landing cannot be converted
			# into a normal attack by the shared contact loop.
			if snow_top_contact == 0 or not o.has_method("accept_player_stomp"):
				_hit_folk(o, flat_before.length())
		elif o is Pet and c.get_normal().y > 0.6 and vy_before < -3.0:
			_bounce_off(o as Pet)
		elif o != null and o.has_method("smash") and (o is HoneyPot or o is Smashable) and c.get_normal().y > 0.6 and vy_before < -3.0:
			o.smash(true)                                       # stomped on it from a jump
			velocity.y = jump_v * 0.6
		elif not was_floor and head_on and flat_before.length() > 6.0 and power != "giant" and o != null and o.has_method("dive_at") \
				and o.dive_at(c.get_position(), c.get_normal()):   # took a run at a window: straight through it, frame and all
			velocity.x = flat_before.x * 0.9; velocity.z = flat_before.y * 0.9; squash = 0.2
			event.emit("dived")
		elif charging > 0.0 and head_on:
			_charge_hit(o, flat_before.length(), c.get_position(), c.get_normal())
		elif o is Smashable and (power == "giant" or flat_before.length() > 8.0):
			o.smash(true)                                       # a giant (or anyone going flat out) goes straight through
		elif who=="super_slug" and o is Pet and snow_ram_kind=="slug_check" and power_t<_snow_slug_ram_until and c.get_normal().dot(facing)<-.3:
			if moves.CONTEXT.sparring(self,o):
				_snow_slug_ram_until=power_t
				if not o.defend_player_contact(self):
					o.squish()
					o.note_combat_aggressor(self)
					o.velocity+=facing*4.2+Vector3.UP*1.8
					show_strike_contact(c.get_position(),facing,.9)
		elif scooting and o is Pet and c.get_normal().dot(facing) < -0.3:
			(o as Pet).knocked(facing * 0.7,false,self)         # bowled over by a scooting llama
		elif o != null and o.has_method("shake") and flat_before.length() > 5.0 and head_on:
			o.shake()                                           # bumped a tree: snow falls off
		elif butt > 0.0 and o is Pet and c.get_normal().dot(facing) < -0.3:
			(o as Pet).knocked(facing,false,self)              # head-butted: over they go
			butt = 0.0
			velocity.x = -facing.x * 3.0
			velocity.z = -facing.z * 3.0
		elif o is IceBlock and butt <= 0.0 and head_on and flat_before.length() > 1.2:
			if (o as IceBlock).crack(c.get_position(),c.get_normal()):                        # a good shove: it cracks (and at last gives way)
				event.emit("smash")
			velocity.x = -facing.x * 2.0
			velocity.z = -facing.z * 2.0
		elif butt > 0.0 and o != null and o.has_method("smash") and head_on:
			if not _smash_contact(o, false, c.get_position(), c.get_normal()): # a boulder: a quick butt just bonks off
				play_sound("hey", 1.3)
				_fx("punch", -6.0, 1.3, 0.2)
			butt = 0.0
			velocity.x = -facing.x * 4.0
			velocity.z = -facing.z * 4.0
			velocity.y = 5.0
	if not was_floor and is_on_floor() and vy_before < -8.0:
		squash = clampf(-vy_before / 60.0, 0.1, 0.35)
		land_t = 0.16                                           # soak it up with bent legs
		_fx("thud", -10.0 + clampf(-vy_before - 8.0, 0.0, 14.0), 1.0, clampf((-vy_before - 8.0) / 18.0, 0.0, 0.9))
		if not landed_in_water:
			_fx("snow_step", -4.0, 0.8)
			_snow().puff(global_position, clampf(-vy_before / 14.0, 0.5, 2.0))
			_snow().footprint(global_position + Vector3(0.15, 0, 0), facing, true)
			_snow().footprint(global_position - Vector3(0.15, 0, 0), facing, true)
			_press(global_position, body_h * 0.45, 0.9, 0.6)              # a crater where they landed
	if is_on_floor() and _checkpoint_jump:
		_checkpoint_jump = false
		if not room_fall and not was_floor and vy_before < -2.0 and controlled and not menu_input_blocked:
			checkpoint_contact.emit(false)
			if bubble_visit:
				return
	cosmetic_wearable.grounded_step(self,previous_feet,dt)
	_snow_trail(dt)
	if rig:
		if not was_floor and is_on_floor() and vy_before < -HARD_LANDING_SPEED:   # a hard but survivable drop: tumble and get up
			rig.ragdoll(Vector3(flat_before.x * 0.5, -vy_before * 0.18, flat_before.y * 0.5),
				Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(-4, 4)))
			play_sound("hey", 0.8)
		elif glide > 0.0 and is_on_wall() and flat_before.length() > 7.0:   # flew into the rock
			glide = 0.0
			hard_screen_impact.emit(-facing * 5.0 + Vector3.UP * 3.0)
			rig.ragdoll(-facing * 5.0 + Vector3.UP * 3.0, Vector3(facing.z, 0, -facing.x) * 5.0)
			play_sound("hey", 0.85)
			event.emit("splat")
		elif not room_fall and not is_on_floor() and velocity.y < -13.0 and not _ground_below(40.0):   # off the edge, nothing below: flailing
			rig.ragdoll(Vector3.ZERO, Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5)), 10.0)
			event.emit("fall")
	if room_fall:
		_unassisted_drop_start=INF
		_pit_recovery.reset()
	elif global_position.y < Valley.fall_limit(global_position):
		die()
	elif not controlled or power != "" or not can_return_to_checkpoint() or _on_ride_surface(self):
		_pit_recovery.reset()
	elif _pit_recovery.step(self, dt):
		die()
	if not death_active:
		_animate(dt)
		if is_instance_valid(_trajectory):_trajectory.step(self,mv,flat_before,dt)
		if is_instance_valid(_gomez_wall_contact):_gomez_contact_step(inp,mv,dt)
		if is_instance_valid(_ralph_ground_contact):_ralph_contact_step(inp,dt)
		if is_instance_valid(_belton_ground_contact):_belton_contact_step(inp,dt)
		if is_instance_valid(_ram_ground_contact):_ram_contact_step(inp,dt)
		if is_instance_valid(_cheeks_ground_contact):_cheeks_contact_step(inp,dt)
		if is_instance_valid(_chef_ground_contact):_chef_contact_step(inp,dt)
		if is_instance_valid(_alf_ground_contact):_alf_contact_step(inp,dt)
		if is_instance_valid(_walter_ground_contact):_walter_contact_step(inp,dt)
		if is_instance_valid(_hero_ground_contact):_hero_contact_step(inp,dt)
		if is_instance_valid(_carl_ground_contact):_carl_contact_step(inp,dt)
		if is_instance_valid(_slug_ground_contact):_slug_contact_step(inp,dt)


## Only Gomez's verified free-paw ordinary locomotion is enrolled.
## Never alter the attack, jump, prop, checkpoint or network authority.
func _gomez_contact_step(inp:Dictionary,intent:Vector3,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool = controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and power.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	# The visible notebook is strapped to the right arm. Protect it and
	# its authored grip; the other hand can still respond when reachable.
	var free_right:=not "spires_gomez_evidence_notebook" in cosmetic_wearable._requested
	_gomez_wall_contact.physics_sample(self,intent,dt,ordinary,free_right)


## The real paired frog gait keeps its contact phase; never overwrite the
## rude hand gesture, seated rest, animation-owned attacks, or fitted boots.
func _ralph_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and power.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_ralph_ground_contact.physics_sample(self,dt,ordinary)


## Retired champion's ordinary upright gait can respond to real uneven
## support; authored glove/punch/guard, special/faint/air poses stay intact.
func _belton_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and power.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_belton_ground_contact.physics_sample(self,dt,ordinary)


## Granny keeps her original cane/chime, attack, hood and clogs.
func _ram_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and power.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_ram_ground_contact.physics_sample(self,dt,ordinary)


## Carl retains his authored buck, somersault and hind-leg recovery.
func _carl_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and is_instance_valid(_carl_jump) and _carl_jump.phase==0 and power.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_carl_ground_contact.physics_sample(self,dt,ordinary)


## Grown Slug follows a continuous slope with his actual boots and tail; preserve original flex, sip and flight.
func _slug_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and model.swig<=0.0 and model._air<.01 and power_t>=_snow_slug_ram_until \
		and (model._idle_flex_clock<=8.0 or model._idle_flex_clock>=13.0) and power.is_empty() and moves.clip.is_empty() \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_slug_ground_contact.physics_sample(self,dt,ordinary)


## Cheeks uses the real toe fan fit only during ordinary grounded movement.
func _cheeks_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and power.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	# Never override the actual jump, baby assist, rebound or running
	# landing transition. The horn signature also owns its native pose.
	ordinary=ordinary and is_instance_valid(_cheeks_air) and _cheeks_air.beat==CHEEKS_AIR.Beat.REST \
		and _cheeks_air._running_land<0.0 and _cheeks_assist_age<0.0 and not _cheeks_boost_air \
		and not is_finite(_cheeks_honk_fire) and power_t>=float(get_meta(&"cheeks_honk_pose_until",-1.0))
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_cheeks_ground_contact.physics_sample(self,dt,ordinary)


## Chef toe pads preserve the original Honey Slap action and clogs.
func _chef_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and power_t>=_chef_slap_until and power.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_chef_ground_contact.physics_sample(self,dt,ordinary)


## Alf ordinary four-hoof contact follows his authored toe curl; guitar remains authoritative.
func _alf_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and power.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	# Guitar owns all four hoof poses and its temporarily fitted skin.
	# Wait until its native blend fully restores ordinary source geometry.
	ordinary=ordinary and guitar_time<=0.0 and (not is_instance_valid(guitar_visual) or \
		(guitar_visual.play_weight<=.0001 and not guitar_visual.patched))
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_alf_ground_contact.physics_sample(self,dt,ordinary)


## Walter ordinary webbed feet preserve airborne paddle, belly slide and fitted sandals.
func _walter_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and walter_flight<=0.0 and not _walter_from_jump and power.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_walter_ground_contact.physics_sample(self,dt,ordinary)


## Two lead heroes: ordinary hoof support only; headbutt, scoot, glide and Jui poses stay authored.
func _hero_contact_step(inp:Dictionary,dt:float)->void:
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var ordinary:bool=controlled and not menu_input_blocked and can_return_to_checkpoint() and is_on_floor() \
		and power.is_empty() and _larry_pose.is_empty() and moves.clip.is_empty() and cur_anim in ["idle","walk","run"] \
		and not celebrating and not dozing and not eating and not pancake and fidget.is_empty() \
		and not winding and charging<=0.0 and butt<=0.0 and glide<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and land_t<=0.0 \
		and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
		and not inp.get("jump",false) and not inp.get("action",false) and not inp.get("action_held",false) \
		and not inp.get("signature",false) and not inp.get("interact",false)
	for id in cosmetic_wearable._requested:
		if preload("res://scripts/cosmetic_wardrobe.gd").CATALOG.get(id,{}).get("slot","")=="feet":ordinary=false;break
	_hero_ground_contact.physics_sample(self,dt,ordinary)


func _cancel_walter_flight() -> void:
	walter_flight = 0.0
	_walter_from_jump = false


func _wonderland_test_visit() -> Node:
	var id:Variant=get_meta("wonderland_preview_owner",0)
	if not id is int or id<=0 or not is_instance_id_valid(id):return null
	var visit=instance_from_id(id)
	return visit if is_instance_valid(visit) and visit.has_method("owns") and visit.owns(self) else null


## Only a currently authorized actual-city testing lease can suppress
## campaign lethal falls; normal Queen/city traversal is untouched.
func _beelantis_test_visit() -> Node:
	var id:Variant=get_meta("dev_beelantis_visit",0)
	if not id is int or id<=0 or not is_instance_id_valid(id):return null
	var visit=instance_from_id(id)
	return visit if is_instance_valid(visit) and visit.has_method("owns") and visit.owns(self) and not visit.pending else null


func _tracks_fall() -> bool:
	return not is_instance_valid(_wonderland_test_visit()) and not is_instance_valid(_beelantis_test_visit()) and controlled and can_return_to_checkpoint() and not _on_ride_surface(self)


func _fatal_drop_at(height: float) -> bool:
	return is_finite(_unassisted_drop_start) and _unassisted_drop_start - height >= FATAL_DROP


func _landed_on_solid_world() -> bool:
	if not is_on_floor() or not _tracks_fall():
		return false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var floor_body := hit.get_collider() as StaticBody3D
		if floor_body and (floor_body.collision_layer & 1) != 0 and hit.get_normal().dot(up_direction) >= cos(floor_max_angle):
			return true
	return false


func _ground_below(depth: float) -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 0.5, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -depth, 0))
	q.exclude = [get_rid()]
	return not space.intersect_ray(q).is_empty()


func _snow() -> SnowFx:
	if fx == null or not is_instance_valid(fx):
		fx = get_tree().get_first_node_in_group("snowfx") if is_inside_tree() else null
		if fx == null:
			fx = SnowFx.new()                                   # (tests without the game round them)
			get_parent().add_child(fx)
	return fx


func _ground() -> SnowGround:
	if ground == null or not is_instance_valid(ground):
		ground = get_tree().get_first_node_in_group("snowground") if is_inside_tree() else null
	return ground


## Press a path into the snow.
func _press(at: Vector3, radius: float, strength: float, heap := 0.35) -> void:
	var g := _ground()
	if g:
		g.stamp(at, radius, strength, heap)


## The tap / hold moves on ACTION (see the top of this file).
var _chef_slap_until := 0.0
var _chef_slap_ready := 0.0
var _cheeks_honk_ready := 0.0
var _cheeks_honk_fire := INF
var _cheeks_honk_heading := Vector3.FORWARD


## A directed shout on the existing signature control. The camp command on X
## still rallies the real squad; the shout doesn't issue orders or take honey.
func _cheeks_honk(inp: Dictionary, grounded: bool) -> void:
	var posing := power_t < float(get_meta(&"cheeks_honk_pose_until", -1.0))
	if not inp.get("signature", false) and not is_finite(_cheeks_honk_fire) and not posing:
		return
	var main = get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	var valid: bool = Specials.authoritative_player(self,main) and not inp.action and not inp.interact and not inp.jump and grounded and controlled and not menu_input_blocked and can_return_to_checkpoint() \
		and not _on_ride_surface(self) and not (rig and rig.ragdolling) and not celebrating \
		and butt <= 0.0 and charging <= 0.0 and not winding and squish_t <= 0.0 \
		and Vector2(velocity.x, velocity.z).length_squared() < 1.20 and velocity.y <= 0.1
	if not valid:
		if posing:
			remove_meta(&"cheeks_honk_pose_until")
		_cheeks_honk_fire = INF
		return
	if power_t >= _cheeks_honk_fire:
		_cheeks_honk_fire = INF
		_cheeks_honk_burst(main)
	elif inp.get("signature", false) and power_t >= _cheeks_honk_ready:
		_cheeks_honk_ready = power_t + 2.9
		_cheeks_honk_fire = power_t + 0.22  # first open beak on the native rally
		_cheeks_honk_heading = facing
		set_meta(&"cheeks_honk_pose_until", power_t + 0.78)


func _cheeks_honk_burst(main) -> void:
	play_sound("hey", 1.05)
	Anime.emote(self, "shock", 0.65)
	var from := global_position + Vector3.UP * 0.65
	var best: Pet
	var reach := 4.0
	for slot in main.players:
		var other: Pet = slot.pet
		if other == self or slot.leaving or not other.controlled or other.menu_input_blocked \
				or not other.can_return_to_checkpoint() or _on_ride_surface(other) or not other.is_on_floor() \
				or (other.rig and other.rig.ragdolling) or other.squish_t > 0.0:
			continue
		var delta := other.global_position - global_position
		var level := delta.slide(Vector3.UP)
		var distance := level.length()
		if absf(delta.y) > 0.75 or distance < 0.22 or distance >= reach or _cheeks_honk_heading.dot(level / distance) < 0.65:
			continue
		var ray := PhysicsRayQueryParameters3D.create(from, other.global_position + Vector3.UP * 0.53,
			1, [get_rid(), other.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		best = other
		reach = distance
	if best:
		if best.defend_player_contact(self):return
		# A small hop and shuffle, not a ragdoll or a sustained loss of input.
		best.velocity += _cheeks_honk_heading * 3.8 + Vector3.UP * 1.6
		best.squish()
		best.note_combat_aggressor(self)



## A close, aimed paw swipe in local co-op, not the NPC honey theft.
func _chef_slap() -> bool:
	var main = get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if main == null or not main.local_split_menu_mode():
		return false
	if power_t < _chef_slap_ready:
		return true
	var hit: Pet
	var reach := 2.25
	for pl in main.players:
		var other: Pet = pl.pet
		if other == self or pl.leaving or not other.controlled or other.fainted or other.frozen \
				or other.menu_input_blocked or _on_ride_surface(other):
			continue
		var delta := other.global_position-global_position
		var horizontal := Vector3(delta.x,0,delta.z)
		var d := horizontal.length()
		if absf(delta.y) > .7 or d < .18 or d >= reach or facing.dot(horizontal/d) < .36:
			continue
		var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.45,
			other.global_position+Vector3.UP*.45,1,[get_rid(),other.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		hit = other
		reach = d
	if hit == null:
		return false
	var to := hit.global_position-global_position
	to.y = 0.0
	var side := facing.cross(Vector3.UP).normalized()
	if not hit.defend_player_contact(self):
		hit.squish()
		hit.note_combat_aggressor(self)
		hit.velocity += (side*.83+to.normalized()*.56)*3.3 + Vector3.UP*1.3
	_chef_slap_ready = power_t+1.65
	_chef_slap_until = power_t+.43
	_fx("punch",-10.0,1.4,.4)
	_puff(Color(1.0,.68,.16,.8),.45)
	return true


const CASEY_SWING_TIME := .57
var _casey_bottle: Booze
var _casey_arc := -1.0
var _casey_ready := 0.0
var _casey_contacts := {}
var _casey_hit_shape: SphereShape3D


func _casey_sprint_visual(sprint: bool, intent: Vector3, dt: float) -> void:
	# Sample only after collision and step-up. Specials own the whole pose.
	if not controlled or not moves.clip.is_empty() or menu_input_blocked or celebrating or dozing \
			or not can_return_to_checkpoint() or not is_on_floor() or get_floor_normal().y<.87 \
			or squish_t>0.0 or (rig and rig.ragdolling) or _recovery_shake_left>0.0 \
			or winding or scooting or butt>0.0 or glide>0.0 or charging>0.0 or sliding>0.0 \
			or _casey_arc>=0.0 or not is_instance_valid(_casey_bottle) or not _casey_bottle.trick.is_empty() \
			or (face_pose and face_pose.action=="spicy"):
		return
	var sk := _casey_overdrive.get_skeleton()
	var footing := _casey_overdrive.footing
	# Ride surfaces retain ordinary hoof contact, but never enable chin skid.
	var on_ride := _on_ride_surface(self)
	var running := not on_ride and sprint and intent.length_squared()>=.70 and velocity.dot(intent)>0.0 and Vector2(velocity.x,velocity.z).length_squared()>=speed*speed*.72
	if fidget.is_empty() and land_t<=0.0 and not (face_pose and face_pose.action=="chew"):
		footing.sample(self,sk,intent,dt,running and _casey_overdrive.blend>.8)
		# A wall starts the existing catch before the collider stops him.
		if footing.brace>.08:
			running = false
	if on_ride:
		return
	# Only the deep chin skid needs a broad, level patch. Ordinary hoof
	# contacts can still run on steps and slopes.
	if (not running and _casey_overdrive.blend<=0.0) or _step_rise>0.0 or get_floor_normal().y<.985:
		return
	var foot_span := .35*model.global_basis.z.length()
	var heights: Array[float] = []
	for mark in [-.40,.15,.54]:
		var spot := global_position + facing * float(mark) * model.global_basis.z.length()
		var q := PhysicsRayQueryParameters3D.create(spot+Vector3.UP*foot_span,spot-Vector3.UP*(foot_span+.33),collision_mask)
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or not (hit.collider is StaticBody3D) or (hit.normal as Vector3).y<.985:
			return
		heights.append((hit.position as Vector3).y)
	if heights.max()-heights.min()>.09:
		return
	var surface_local: Vector3 = sk.to_local(Vector3(sk.global_position.x,heights[1],sk.global_position.z))
	if absf(surface_local.y)>.12:
		return
	_casey_overdrive.surface_y = surface_local.y
	_casey_overdrive.supported = true
	if not running:
		return
	_casey_overdrive.drive = 1.0
	if _casey_overdrive.face_plant>.88:
		var point := sk.global_transform * Vector3(0,surface_local.y+.04,.43)
		if not is_instance_valid(_casey_dust) or not _casey_dust.running:
			_casey_dust = SmokePlume.burst_at(self,point,Vector3.UP,"chin skid")
		_casey_dust.global_position = point


func _stop_casey_dust() -> void:
	if is_instance_valid(_casey_dust):
		_casey_dust.running = false
	_casey_dust = null


func _casey_end_swing() -> void:
	_casey_arc = -1.0
	_casey_contacts.clear()
	if is_instance_valid(_casey_bottle):
		_casey_bottle.strike_progress = -1.0


func _casey_actions(inp: Dictionary, on_floor: bool, dt: float) -> bool:
	if who != "casey":
		return false
	var main = get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if main == null or main.guest or (main.net and main.net.mode != NetCoop.Mode.OFF):
		_casey_end_swing()
		if is_instance_valid(_casey_bottle):
			_casey_bottle.queue_free()
			_casey_bottle = null
		return false
	if not controlled or menu_input_blocked or not can_return_to_checkpoint() or _on_ride_surface(self):
		_casey_end_swing()
		return true
	if not is_instance_valid(_casey_bottle):
		_casey_bottle = Booze.new().build(self)
		_casey_bottle.scripted = true
		_casey_bottle.keep_after_drink = true
		_casey_bottle.saddle_mount = true
		if is_instance_valid(_casey_overdrive):
			_casey_bottle.native_saddle_shell = _casey_overdrive._native_bottle>=0
			_casey_overdrive.attached_bottle = _casey_bottle
			_casey_overdrive.bottle_anchor = Booze.TIE
		add_child(_casey_bottle)
	if _casey_arc >= 0.0:
		_casey_arc += dt
		var k := _casey_arc/CASEY_SWING_TIME
		if k >= 1.0:
			_casey_end_swing()
		else:
			_casey_bottle.strike_progress = k
			if k >= .17 and k <= .76:
				_casey_strike(_casey_bottle.strike_point(k))
		return true
	if not on_floor or inp.jump or inp.interact or squish_t > 0 or not _casey_bottle.trick.is_empty():
		return true
	if inp.get("signature",false) and not inp.action:
		if Specials.use(self,main,"drink"):
			_casey_bottle.flip()
	elif inp.action and power_t >= _casey_ready:
		_casey_ready = power_t+1.15
		_casey_arc = 0.0
		_snow_ram_begin("bottle")
		_casey_contacts.clear()
		_casey_bottle.begin_strike(facing)
		_fx("whoosh",-9.0,1.35,.12)
	return true


func _casey_strike(at: Vector3) -> void:
	if not _casey_contacts.has(-1) and _casey_arc > CASEY_SWING_TIME * .4: _casey_contacts[-1] = true; preload("res://scripts/land/life.gd").swipe(get_tree(), at, _casey_bottle.strike_heading, 1.0)
	if _casey_contacts.size()-int(_casey_contacts.has(-1))>=3:
		return
	if _casey_hit_shape == null:
		_casey_hit_shape = SphereShape3D.new()
		_casey_hit_shape.radius = .38
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _casey_hit_shape
	q.transform = Transform3D(Basis.IDENTITY,at)
	q.exclude = [get_rid()]
	for hit in space.intersect_shape(q,12):
		var o = hit.collider
		if not is_instance_valid(o) or _casey_contacts.has(o.get_instance_id()):
			continue
		if o is Pet and (not o.controlled or o.menu_input_blocked or not o.can_return_to_checkpoint() or _on_ride_surface(o)):
			continue
		if not (o is Pet or o.has_method("accept_player_ram") or o.has_method("get_hit") or o.has_method("smash") or o is RigidBody3D):
			continue
		var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.65,at,1,[get_rid(),hit.rid])
		if not space.intersect_ray(ray).is_empty():
			continue
		var dir: Vector3 = (o.global_position-global_position).slide(Vector3.UP).normalized()
		if dir.length_squared() < .1:
			dir = _casey_bottle.strike_heading
		_casey_contacts[o.get_instance_id()] = true
		if o is Pet:
			if o.defend_player_contact(self):continue
			o.squish()
			o.note_combat_aggressor(self)
			o.velocity += (dir*.7+_casey_bottle.strike_heading.cross(Vector3.UP)*.55)*3.7+Vector3.UP*1.4
		elif o.has_method("smash"):
			_smash_contact(o,false,at,-dir)
		elif o.has_method("accept_player_ram"):
			o.accept_player_ram(self,dir,1.0,snow_ram_epoch)
		elif o.has_method("get_hit"):
			o.get_hit(dir,.83,self)
		elif o is RigidBody3D and not o.freeze:
			o.apply_central_impulse((dir+Vector3.UP*.25)*o.mass*1.65)
		_fx("punch",-8.0,1.3,.35)
		if _casey_contacts.size()-int(_casey_contacts.has(-1))>=3:
			break


func _moves(inp: Dictionary, on_floor: bool, dt: float) -> void:
	if who=="super_slug" and controlled and not menu_input_blocked:
		if not can_return_to_checkpoint() or _on_ride_surface(self) or (rig and rig.ragdolling):
			return
		if inp.get("signature",false) and not inp.action and not inp.interact and model.swig<=0. and power_t >= _snow_slug_ram_until:
			model.swig=2.35
		if power!="gloves":
			# Ungloved Slug has no inherited goat attack. A short deliberate
			# body-check is enabled only inside an active snow encounter.
			var director := get_tree().get_first_node_in_group("snow_enemy_encounter_director")
			var gate:=get_tree().get_first_node_in_group("mansion_entry_controller")
			var niu:=get_tree().get_first_node_in_group("niu_native_battle_body_check")
			var fengxi:=get_tree().get_first_node_in_group("fengxi_native_battle_body_check")
			var deliberate_check:bool=(inp.action and moves.CONTEXT.sparring(self)) or (is_instance_valid(director) and director.can_body_check(self)) or (is_instance_valid(gate) and gate.can_body_check(self)) or (is_instance_valid(niu) and niu.can_body_check(self)) or (is_instance_valid(fengxi) and fengxi.can_body_check(self))
			if OS.is_debug_build() and has_meta("xianhe_mirror_review"):
				var live_crane:=get_tree().get_first_node_in_group("xianhe_native_incoming_review_body_check")
				if is_instance_valid(live_crane) and live_crane.get_script()!=null and live_crane.get_script().resource_path=="res://scripts/story/xianhe_native_live_flight_actor.gd":
					deliberate_check=deliberate_check or live_crane.can_body_check(self)
			# Detached Xianhe native contact lab only; no public realm or
			# generalized world activation. Its actor validates exact owner lease.
			if OS.is_debug_build() and get_tree().root.get_node_or_null("Main")==null:
				var crane:=get_tree().get_first_node_in_group("xianhe_native_incoming_review_body_check")
				if is_instance_valid(crane) and crane.get_script()!=null and crane.get_script().resource_path=="res://scripts/story/xianhe_native_incoming_review.gd":
					deliberate_check=deliberate_check or crane.can_body_check(self)
				# Detached original Yang ram review only; exact source and live owner lease.
				var ram:=get_tree().get_first_node_in_group("yang_native_incoming_review_body_check")
				if is_instance_valid(ram) and ram.get_script()!=null and ram.get_script().resource_path=="res://scripts/story/yang_native_incoming_review.gd":
					deliberate_check=deliberate_check or ram.can_body_check(self)
				# Detached original Huli fox review only; exact source and live owner lease.
				var fox:=get_tree().get_first_node_in_group("huli_native_incoming_review_body_check")
				if is_instance_valid(fox) and fox.get_script()!=null and fox.get_script().resource_path=="res://scripts/story/huli_native_incoming_review.gd":
					deliberate_check=deliberate_check or fox.can_body_check(self)
			if inp.action and not inp.interact and model.swig <= 0. and power_t >= _slug_ready and deliberate_check:
				_slug_ready = power_t + .68
				_snow_ram_begin("slug_check")
				_snow_slug_ram_until = power_t + .30
				var check_speed := maxf(Vector2(velocity.x,velocity.z).length(), 6.0)
				velocity.x = facing.x * check_speed
				velocity.z = facing.z * check_speed
				_fx("whoosh",-10.0,1.1)
			return
	if not moves.clip.is_empty():
		return
	if who == "casey":
		# A network seat has no authoritative bottle. Use Casey's two-hoof
		# stomp there without creating a second jug or running the local swig.
		if not _casey_actions(inp,on_floor,dt) and inp.action and on_floor and not inp.jump and not inp.interact and power!="gloves":
			moves.attack(self,true)
		return
	if who == "cat_frantic" and inp.action and not inp.jump and not inp.interact and moves.allowed(self) and on_floor \
			and not _on_ride_surface(self) and _chef_slap():
		winding = false
		charging = 0.0
		butt = 0.0
		return
	if who == "cheeks":
		_cheeks_honk(inp, on_floor)
	if who == "cheeks" and inp.action and not inp.interact and moves.allowed(self):
		var main = get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
		if Specials.player_chick_drill(self,main,on_floor):
			# This is a rally, never the borrowed goat charge while in its context.
			winding = false
			charging = 0.0
			butt = 0.0
			return
	# Never fall through to another species when a prop, target or special
	# is unavailable. Local guest/host input still reaches this only on authority.
	if who != "stiffles" and who != "larry":
		if who in moves.ATTACK and inp.action and on_floor and velocity.y <= .1 and not inp.interact \
				and not inp.jump and power != "gloves" and moves.allowed(self) and power_t >= moves.next_attack:
			if who == "alf" and inp.move.length_squared() < .0225:
				_alf_perform()
				return
			if who == "ralph":
				Specials.use(self,get_tree().root.get_node_or_null("Main"),"flip")
			moves.attack(self)
		return
	var held: bool = inp.action_held
	if who == "stiffles":
		if charging > 0.0:
			charging -= dt
			spray_t -= dt
			if spray_t <= 0.0:
				spray_t = 0.06
				_snow().puff(global_position - facing * 0.5, 0.9, -facing)
			if charging <= 0.0:
				charging = 0.0
		elif winding:
			wind_t += dt
			spray_t -= dt
			if spray_t <= 0.0 and on_floor:                     # pawing the snow
				spray_t = 0.2
				_snow().puff(global_position - facing * 0.45, 0.5, -facing)
			if not held or wind_t > 1.2:
				winding = false
				if wind_t < 0.22:
					_quick_butt()
				else:
					charging = clampf(0.45 + wind_t * 0.6, 0.7, 1.2)
					_snow_ram_begin("charge")
					play_sound("hey", 0.8)
					event.emit("charge")
					_fx("whoosh", -6.0, 1.2)
					squash = -0.2
		elif inp.action:
			if on_floor:
				winding = true
				wind_t = 0.0
			else:
				_quick_butt()
	else:
		if scooting:
			scoot_t += dt
			if (not held and scoot_t >= 0.18) or not on_floor and in_air_t > 0.3:
				if not held and scoot_t < 0.18:
					pass
				if _room_to_stand():
					_scoot(false)
			elif not held and scoot_t < 0.18:                   # just a tap: hop and glide instead
				_scoot(false)
				_action(true)
		elif inp.action:
			if on_floor:
				_scoot(true)
			else:
				_action(false)


func _quick_butt() -> void:
	if butt <= 0.0:
		_snow_ram_begin("butt")
		butt = BUTT_TIME; preload("res://scripts/land/life.gd").swipe(get_tree(), global_position + facing * 0.9 + Vector3.UP * 0.5, facing, 1.0)
		play_sound("hey", 1.1)


## Ran into one of the townsfolk: how hard depends what we were doing.
var _last_folk_hit := {}
# Per-gesture authority for actual snow encounter contact only.
var snow_ram_epoch := 0
var snow_ram_kind := ""
var _snow_slug_ram_until := -1.0
var _slug_ready := -1.0

func _snow_ram_begin(kind: String) -> void:
	snow_ram_epoch += 1
	snow_ram_kind = kind
## Native slide contacts only. 0 = no real top contact, 1 = denied
## crown contact (no free ram either), 2 = accepted and physically bucked.
func _snow_enemy_top_contact(previous_feet: Vector3, approach_y: float) -> int:
	if not controlled or puppet or not can_return_to_checkpoint() or approach_y > .05 or not is_on_floor():
		return 0
	var saw_top := false
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		for k in hit.get_collision_count():
			var enemy := hit.get_collider(k) as Node3D
			if not is_instance_valid(enemy) or not enemy.has_method("is_player_top_contact"):
				continue
			if not enemy.is_player_top_contact(self,i,k,previous_feet,approach_y):
				continue
			saw_top = true
			if not enemy.accept_player_stomp(self,i,k,previous_feet,approach_y):
				continue
			var away := (global_position-enemy.global_position).slide(Vector3.UP)
			if away.length_squared() < .0144:
				away = -facing.slide(Vector3.UP)
			if away.length_squared() < .01:
				away = Vector3.BACK
			_snow_enemy_buck(away.normalized())
			return 2
	return 1 if saw_top else 0


func _snow_enemy_buck(away: Vector3) -> void:
	# Same physical launch approach as our other harmless shove/bounces,
	# including rigless characters. Never respawn, debit health or ragdoll.
	winding = false
	charging = 0.0
	butt = 0.0
	glide = 0.0
	if scooting:
		_scoot(false)
	if _casey_arc >= 0.0:
		_casey_end_swing()
	if _cheeks_assist_age >= 0.0:
		_cancel_cheeks_assist()
	_cancel_walter_flight()
	snow_ram_kind = ""
	shoved_t = maxf(shoved_t,.42)
	sliding = 0.0
	velocity = away * 5.6 + Vector3.UP * 6.0
	bounced = true
	coyote = 0.0
	buffer = 0.0
	squash = -.15
	land_t = 0.0
	_unassisted_drop_start = INF
	_pit_recovery.reset()
	play_sound("hey",1.1)
	_fx("whoosh",-8.0,1.2,.15)


func _hit_folk(o: Node, speed_: float) -> void:
	# Only this actual slide contact path (and Casey's actual swept bottle
	# contact below) grants encounter damage. A passive collision cannot.
	if o.has_method("accept_player_ram"):
		var force := 0.0
		if snow_ram_kind == "charge" and charging > 0.0: force = 1.4
		elif snow_ram_kind == "butt" and butt > 0.0: force = .9
		elif snow_ram_kind == "scoot" and scooting: force = 1.0
		elif snow_ram_kind == "glide" and glide > 0.0: force = 1.0
		elif snow_ram_kind == "slug_check" and who == "super_slug" and power_t < _snow_slug_ram_until: force = .9
		if force <= 0.0 or not o.accept_player_ram(self, facing, force, snow_ram_epoch): return
		if snow_ram_kind == "slug_check":
			show_strike_contact(global_position+facing*.39+Vector3.UP*body_h*.55,facing,force)
		if charging > 0.0:
			charging = maxf(0.0, charging - 0.15); _fx("punch", 0.0, 0.9, 0.6)
			event.emit("bonked_someone")
			var m = get_tree().root.get_node_or_null("Main")
			if m and m.has_method("impact"): m.impact(global_position, 8.0)
		elif butt > 0.0:
			butt = 0.0
			velocity.x = -facing.x * 3.0; velocity.z = -facing.z * 3.0
			play_sound("hey", 1.1)
		return
	var now := power_t
	if now - _last_folk_hit.get(o, -10.0) < 0.6:
		return                                                  # (one hit per bump, not one per frame)
	_last_folk_hit[o] = now
	var force := 0.0
	if charging > 0.0:
		force = 1.4; charging = maxf(0.0, charging - 0.15); _fx("punch", 0.0, 0.9, 0.6)
	elif butt > 0.0:
		force = 0.9; butt = 0.0
		velocity.x = -facing.x * 3.0; velocity.z = -facing.z * 3.0
		play_sound("hey", 1.1)
	elif scooting or glide > 0.0:
		force = 1.0
	elif speed_ > 7.0:
		force = 0.5                                             # ran smack into them
	elif speed_ > 2.0:
		force = 0.25                                            # a bump
	if force > 0.0:
		o.get_hit(facing, force, self)
		if force >= 1.4:
			event.emit("bonked_someone")
			var m = get_tree().root.get_node_or_null("Main")
			if m and m.has_method("impact"):
				m.impact(global_position, 8.0)


## Stiffles' charge meets something.
func _charge_hit(o: Object, speed_: float, at := Vector3.INF, normal := Vector3.ZERO) -> void:
	if o is Pet:
		(o as Pet).knocked(facing * 1.4,false,self)             # bowled clean over
		_fx("punch", 0.0, 0.9, 0.6)
		charging = maxf(0.0, charging - 0.15)
		return
	if o != null and o.has_method("smash") and _smash_contact(o, true, at, normal):
		event.emit("smash")
		charging = maxf(0.0, charging - 0.2)                     # straight through it
		squash = 0.2
		return
	if o != null and o.has_method("shake"):
		o.shake()
	charging = 0.0
	if speed_ > 9.0 and rig:                                     # solid rock (or a tree): BONK
		hard_screen_impact.emit(-facing * 4.0 + Vector3.UP * 3.0)
		rig.ragdoll(-facing * 4.0 + Vector3.UP * 3.0, Vector3(facing.z, 0, -facing.x) * 4.0, 1.0)
		play_sound("hey", 0.75)
		event.emit("bonk")
		_fx("punch", 0.0, 0.8, 0.8)
		_fx("boom", -14.0, 1.4)
		_snow().puff(global_position + facing * 0.6 + Vector3.UP * 0.6, 1.2, -facing)


func _smash_contact(o: Object, charged: bool, at: Vector3, normal: Vector3) -> bool:
	if o is IceBlock:
		return (o as IceBlock).smash(charged, at, normal)
	if o.has_method("smash_at"):                                 # a building: whatever's breakable near where it was hit
		return o.smash_at(charged, at, normal)
	return o.smash(charged)


func _scoot(on: bool) -> void:
	scooting = on
	scoot_t = 0.0
	var box := col.shape as BoxShape3D
	var h := SCOOT_HEIGHT if on else box_h
	box.size.y = h
	col.position.y = h * 0.5
	if on:
		_snow_ram_begin("scoot")
		play_sound("tap", 0.8)
		event.emit("scoot")


## Is there room over Larry's head to stand up (not under a log)?
func _room_to_stand() -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3((col.shape as BoxShape3D).size.x * 0.9, box_h - SCOOT_HEIGHT, (col.shape as BoxShape3D).size.z * 0.9)
	q.shape = b
	q.transform = Transform3D(Basis(), global_position + Vector3(0, SCOOT_HEIGHT + b.size.y * 0.5 + 0.02, 0))
	q.exclude = [get_rid()]
	q.collision_mask = 1
	return space.intersect_shape(q, 1).is_empty()


## Footprints as they walk, a groove where Larry scoots, snow thrown up, and breath in the cold.
func _snow_trail(dt: float) -> void:
	if not is_on_floor():
		return
	if has_meta(&"wading"): return                             # (honey and water look after their own: scripts/liquid/liquid.gd)
	if has_meta(&"underfoot"):                                # (new land looks after its own footprints: scripts/land/life.gd)
		return
	var flat := Vector2(velocity.x, velocity.z).length()
	# the body's way through the powder: a path that stays (wide and deep for a scoot or a charge)
	path_dist += flat * dt
	if path_dist > 0.22:
		path_dist = 0.0
		if scooting:
			_press(global_position, 0.5, 0.9, 0.6)
		elif charging > 0.0:
			_press(global_position, 0.42, 0.8, 0.55)
		elif flat > 0.4:
			_press(global_position, body_h * 0.24, 0.22 if flat < speed * 0.7 else 0.3, 0.25)
	if scooting:
		step_dist += flat * dt
		if step_dist > 0.35:
			step_dist = 0.0
			_snow().groove(global_position, facing, get_floor_normal())
			var side := Vector3(facing.z, 0, -facing.x)
			_snow().puff(global_position + side * 0.4, 0.5, side)
			_snow().puff(global_position - side * 0.4, 0.5, -side)
		return
	if flat > 0.6:
		step_dist += flat * dt
		var stride := body_h * (0.42 if flat < speed * 0.7 else 0.6)
		if step_dist > stride:
			step_dist = 0.0
			step_left = not step_left
			var side := Vector3(facing.z, 0, -facing.x) * (0.14 if step_left else -0.14)
			var water := get_tree().get_first_node_in_group("world_water_contact")
			if water and water.step(global_position+side,facing,get_rid()):
				return
			_snow().footprint(global_position + side, facing, false, get_floor_normal())
			_press(global_position + side, 0.13, 0.5, 0.2)          # each hoof sinks in
			_fx("snow_step", -14.0 if flat < speed * 0.7 else -8.0, 1.15 if kit == "goat" else 0.95)
			if flat > speed * 0.7:
				_snow().puff(global_position - facing * 0.3, 0.35, -facing)
	else:
		breath_t -= dt
		if breath_t <= 0.0:
			breath_t = randf_range(2.5, 4.0)
			if not Wind.indoors(global_position): _snow().breath(global_position + facing * body_h * 0.6 + Vector3.UP * body_h * 0.78, facing)      # (you can only see it in the cold)


## Knocked over (head-butted): limp, sent flying the way the hit went.
## Left standing about too long: they fart (a green cloud). The other one, if they're close, has a sniff,
## then keels over for a moment.
var next_idle_fart := 28.0
var still_t := 0.0                      # how long they've stood still (the fidgets don't reset this)
var idle_farts := 0                     # (tests)
func _idle_fart() -> void:
	idle_farts += 1
	next_idle_fart = still_t + randf_range(30.0, 45.0)
	play_sound("fart", randf_range(0.8, 1.0))
	SmokePlume.burst_at(self, _exhaust(), -facing+Vector3.UP*.22, "fart").surge(.8)
	event.emit("idle_fart")
	var f := friend
	if f and is_instance_valid(f) and not f.fainted and f.global_position.distance_to(global_position) < 4.5:
		get_tree().create_timer(0.8, false).timeout.connect(f._whiff.bind(global_position))


## Caught a whiff: a sniff... then down they go, out cold for a couple of seconds.
var whiffs := 0                         # (tests)
func _whiff(from: Vector3) -> void:
	whiffs += 1
	var d := from - global_position; d.y = 0.0
	if d.length() > 0.1:
		facing = d.normalized()
	if speech:
		speech.say(["*sniff sniff*... oh no.", "What IS that?!", "*gag*"][randi() % 3])
	get_tree().create_timer(0.9, false).timeout.connect(_keel_over)


func _keel_over() -> void:
	if death_active:return
	if rig:
		rig.ragdoll(-facing * 1.2 + Vector3.UP * 1.5, Vector3(facing.z, 0, -facing.x) * 2.0, 2.5)
	Anime.emote(self, "dizzy", 2.0)


## See-through (0 solid .. 1 gone), when they're between a camera and the one it follows.
var _meshes: Array = []
var see_through := 0.0
func fade(k: float) -> void:
	if absf(k - see_through) < 0.02:
		return
	see_through = k
	if _meshes.is_empty():
		_meshes = model_root.find_children("*", "GeometryInstance3D", true, false)
	for m in _meshes:
		if is_instance_valid(m):
			(m as GeometryInstance3D).transparency = k


## Knocked over along [dir]. Ordinarily that's a topple where they stand; [big] (a power-up: gloves, a giant)
## really sends them.
func knocked(dir: Vector3, big := false, source: Pet = null) -> void:
	if death_active:return
	if frozen and (has_meta("dolphin_ride") or has_meta("ferry_fare_denial")) and not fainted:
		return
	if is_instance_valid(source):
		if not big and defend_player_contact(source):
			source.charging = 0.
			source.butt = 0.
			if source.scooting:source._scoot(false)
			return
		note_combat_aggressor(source)
	if rig:
		if big:
			hard_screen_impact.emit(dir * 8.0 + Vector3.UP * 4.5)
			rig.ragdoll(dir * 8.0 + Vector3.UP * 4.5, Vector3(dir.z, 0, -dir.x) * 7.0)
		else:
			var d := dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
			if dir.length() > 1.2: hard_screen_impact.emit(d * 2.4 + Vector3.UP * 2.0)
			rig.ragdoll(d * 2.4 + Vector3.UP * 2.0, Vector3(d.z, 0, -d.x) * 3.0)
	squash = 0.3
	play_sound("hey", 0.85)
	squished.emit()
	event.emit("knocked")
	if dir.length() > 1.2:
		event.emit("knocked_hard")                              # a charge, a gloved punch: the impact frame
	Anime.emote(self, "anger")
	_fx("thud", -4.0, 1.0, 0.4)


## A door's come back at them (scripts/buildings/swing_door.gd): sent backwards, or right off their feet if it was going.
func swatted(dir: Vector3, fast: float) -> void:
	if death_active:return
	if frozen or fainted or has_meta("dolphin_ride"):
		return
	winding = false; charging = 0.0; butt = 0.0
	if fast > 5.4:
		if rig: hard_screen_impact.emit(dir.normalized() * 2.4 + Vector3.UP * 2.0)
		knocked(dir * 1.1)
	else:
		shoved_t = 0.42; velocity = Vector3(dir.x, 0, dir.z) * clampf(fast * 1.5, 4.0, 8.0) + Vector3.UP * 2.4
		squash = 0.28; play_sound("hey", randf_range(0.95, 1.1)); Anime.emote(self, "sweat")
	event.emit("doored")


## Something big has blown at them (the cave's sneeze: scripts/world/bog_sneeze.gd): off their feet, or a few steps back.
func gusted(dir: Vector3, fast: float) -> void:
	if death_active:return
	if frozen or fainted or puppet or has_meta("dolphin_ride"):
		return
	winding = false; charging = 0.0; butt = 0.0; dir = (dir * Vector3(1, 0, 1)).normalized()
	if fast > 5.4:
		knocked(dir * 1.1)
	elif is_on_floor():
		shoved_t = 0.15 + 0.08 * fast; velocity = dir * fast * 1.4 + Vector3.UP * minf(0.5 * fast, 2.4)
		squash = 0.18
	else:
		velocity += dir * fast


## While limp, the body (and so the camera) stays with the hips; when getting up it turns the way they lie.
func _follow_ragdoll() -> void:
	velocity = Vector3.ZERO
	var h := rig.hips_position()
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(h + Vector3(0, 0.6, 0), h + Vector3(0, -3.0, 0))
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	global_position = Vector3(h.x, hit.position.y if not hit.is_empty() else h.y - 0.4, h.z)
	if rig.recovering and not was_recovering:
		var head := rig.body_heading()
		if head != Vector3.ZERO:
			facing = head
			model_root.rotation.y = atan2(facing.x, facing.z)
			prev_yaw = model_root.rotation.y
	was_recovering = rig.recovering
	if is_instance_valid(_wonderland_test_visit()) or (is_instance_valid(dungeon_campaign) and dungeon_campaign.owns_fall_check(self)):
		_unassisted_drop_start=INF
		return
	if not _tracks_fall():
		_unassisted_drop_start = INF
	elif not hit.is_empty() and hit.collider is StaticBody3D and not hit.collider is AnimatableBody3D \
			and hit.normal.y >= .60 and h.y - float(hit.position.y) < 1.35 and _fatal_drop_at(hit.position.y):
		# The void-flail may turn on before the floor comes into view.
		event.emit("fall")
		die()
		return
	if global_position.y < Valley.fall_limit(global_position):
		die()


## This event comes after the ragdoll stand-up blend, never on an ordinary landing.
## Environmental visual-only state; the ordinary LAN snapshot caller may
## carry this bounded row, but a guest never detects its own wet contact.
func water_shake_visual_row()->Array:
	return _water_shake_motion.visual_row() if is_instance_valid(_water_shake_motion) and not puppet else [0,0,0.0]

func network_water_visual_row()->Array:
	if puppet or not visible or not can_return_to_checkpoint() or not power.is_empty() or bubble_visit or not is_instance_valid(_water_shake_motion) or (rig and rig.ragdolling):return []
	return [get_instance_id()]+water_shake_visual_row()

func clear_network_water_visual()->void:
	if is_instance_valid(_water_shake_motion):_water_shake_motion.clear_network_visual()

func apply_network_water_visual(row:Variant,scope:Variant,rebase:bool)->bool:
	if not puppet or not visible or death_active or bubble_visit or not power.is_empty() or has_meta(GUEST_PRESENTER_META) or (rig and rig.ragdolling) or not is_instance_valid(_water_shake_motion) or not scope is Array or not scope.is_empty():
		clear_network_water_visual()
		return false
	return _water_shake_motion.apply_network_visual(row,rebase)

func apply_water_shake_visual_row(row:Array)->bool:
	if not puppet or has_meta(GUEST_PRESENTER_META) or not is_instance_valid(_water_shake_motion):return false
	return _water_shake_motion.apply_visual_row(row)

func _tick_water_shake(dt:float,flat:float,grounded:bool,acting:bool)->void:
	if not is_instance_valid(_water_shake_motion) or puppet:return
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	var accept:=controlled and not menu_input_blocked and can_return_to_checkpoint() and not celebrating and not dozing \
		and not acting and not eating and power.is_empty() and not pancake and not winding \
		and charging<=0.0 and butt<=0.0 and glide<=0.0 and walter_flight<=0.0 and not scooting \
		and squish_t<=0.0 and sliding<=0.0 and shoved_t<=0.0 and _recovery_shake_left<=0.0 \
		and not (rig and (rig.ragdolling or rig.recovering)) and not _on_ride_surface(self) \
		and _casey_arc<0.0 and _cheeks_assist_age<0.0 and guitar_time<=0.0 and power_t>=_chef_slap_until
	if is_instance_valid(_casey_overdrive) and _casey_overdrive.face_plant>.05:accept=false
	if is_instance_valid(_carl_jump) and _carl_jump.phase!=0:accept=false
	if is_instance_valid(_cheeks_air) and _cheeks_air.beat!=CHEEKS_AIR.Beat.REST:accept=false
	if who=="cheeks" and power_t<maxf(float(get_meta("drill_pose_until",-1.0)),float(get_meta("cheeks_honk_pose_until",-1.0))):accept=false
	if who=="super_slug" and model.swig>0.0:accept=false
	var main:=get_tree().root.get_node_or_null("Main")
	if is_instance_valid(main) and preload("res://scripts/story/voice_scene_gate.gd").cinematic(main):accept=false
	var steady:=grounded and land_t<=0.0 and fidget.is_empty()
	_water_shake_motion.tick(dt,accept,steady and flat<.20 and puzzle_move_intent.length_squared()<.01,steady and flat>2.2)

func _shake_after_get_up() -> void:
	_recovery_shake_left = RECOVERY_SHAKE_TIME if can_return_to_checkpoint() else 0.0
	event.emit("got_up")


func _can_cheeks_assist() -> bool:
	return controlled and not menu_input_blocked and can_return_to_checkpoint() and not _on_ride_surface(self) \
		and not (rig and rig.ragdolling) and not celebrating


func _begin_cheeks_assist() -> void:
	_cancel_cheeks_assist(true)
	_cheeks_assist_age = 0.0
	if _cheeks_air:
		_cheeks_air.enter(CHEEKS_AIR.Beat.GATHER)
	var start := global_position + Vector3.UP * .18 + facing.cross(Vector3.UP) * .95
	var ray := PhysicsRayQueryParameters3D.create(start, start - Vector3.UP * 1.36, 1, [get_rid()])
	var floor_y := -INF
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not floor_hit.is_empty():
		floor_y = (floor_hit.position as Vector3).y
	_baby_cheeks = BABY_CHEEKS.new()
	_baby_cheeks.setup(self, facing, floor_y)
	add_child(_baby_cheeks)
	velocity.y = clampf(velocity.y, -0.90, 1.15)


func _cancel_cheeks_assist(keep_hop := false) -> void:
	_cheeks_assist_age = -1.0
	_cheeks_boost_air = false
	if _cheeks_air and not keep_hop:
		_cheeks_air.enter(CHEEKS_AIR.Beat.REST)
	if is_instance_valid(_baby_cheeks):
		_baby_cheeks.hide()
		_baby_cheeks.queue_free()
	_baby_cheeks = null


func _jump(v: float) -> void:
	_recovery_shake_left = 0.0
	velocity.y = v
	squash = -0.15
	play_sound("tap", randf_range(0.95, 1.1))


func _alf_perform() -> void:
	if who != "alf" or not Specials.use(self,get_tree().root.get_node_or_null("Main"),"music"):
		return
	if not guitar_visual:
		guitar_visual = ALF_GUITAR.make_for(self,model)
	if guitar_visual:
		guitar_time = 4.8
		guitar_note_clock = 0.0
		guitar_notes.clear()


func _action(on_floor: bool) -> void:
	if who == "larry" and not glide_used:
		glide_used = true
		_snow_ram_begin("glide")
		glide = GLIDE_TIME
		if on_floor:
			velocity.y = 7.0
		play_sound("fart", randf_range(0.9, 1.15))
		event.emit("glide")
		_fx("whoosh", -10.0, 0.8, 0.25)
		_start_glide_trail(false)


func _bounce_off(other: Pet) -> void:
	velocity.y = _bounce_launch_base * 1.45
	bounced = true
	jumps = 1 if can_double else 0
	glide_used = false
	squash = -0.25
	other.squish()
	play_sound("laugh", 1.2)
	_fx("squish", -2.0, 1.0, 0.3)
	_fx("pop", -6.0, 0.9)
	event.emit("bounce")


func squish() -> void:
	if death_active:return
	squash = 0.55
	squish_t = 0.5
	play_sound("hey", 0.9)
	squished.emit()
	event.emit("squished")


## Something flat and heavy has come down on them (scripts/props/touchy_sign.gd): a pancake for [secs], and then they pop up again.
func flattened(secs := 1.4) -> void:
	if death_active:return
	if frozen or fainted or pancake or has_meta("dolphin_ride"):
		return
	if rig and rig.ragdolling:
		return
	winding = false; charging = 0.0; butt = 0.0; velocity = Vector3.ZERO
	squish(); squish_t = secs; pancake = true


## Used only by Walter's marked launch lip. Real movement, existing
## glide steering and ordinary fall recovery; never moves the player's transform.
func start_spire_wind_glide(heading: Vector3, air_speed: float, seconds: float) -> void:
	if air_move:air_move.clear()
	_cancel_walter_flight()
	jumps = 0
	coyote = 0.0
	facing = heading
	velocity = heading * air_speed + Vector3.UP * 6.3
	snow_ram_kind = "" # marked launch lip is travel, not an attack
	glide = seconds
	glide_used = true
	_spire_wind_speed = air_speed
	_start_glide_trail(true)


func _allow_carl_jump() -> bool:
	return controlled and not menu_input_blocked and can_return_to_checkpoint() and not _on_ride_surface(self) \
		and not (rig and rig.ragdolling) and not celebrating and glide <= 0.0


func can_return_to_checkpoint() -> bool:
	return not death_active and not bubble_visit and not puppet and not fainted and not roster_dormant and not frozen \
		and not has_meta("passing") and not has_meta("dolphin_ride") and not has_meta("jade_cart_ride") \
		and not has_meta("jade_incline_ride")


## Actual lethal death is not the menu's instant checkpoint-return tool.
## It goes limp once, ignores further input/damage, then uses the same
## safe per-seat admission and checkpoint location as before.
func die(impact:=Vector3.ZERO,hard_contact:=false,region:="")->bool:
	if death_active or not can_return_to_checkpoint():return false
	clear_all_injury_health()
	var sk:=_find_skeleton(model)
	death_active=true
	moves.clear(true)
	_cheeks_honk_fire = INF
	remove_meta("cheeks_honk_pose_until")
	if who == "super_slug": model.swig = 0.0
	death_serial+=1
	death_age=0.
	if is_instance_valid(death_impact_fx):death_impact_fx.queue_free()
	death_impact_fx=null
	death_impact_kind=DEATH_IMPACT.kind_for(who,global_position,region) if hard_contact else ""
	death_impact_origin=Vector3.INF
	death_impact_surface=Vector3.ZERO
	death_impact_direction=impact.slide(Vector3.UP).normalized() if impact.length()>.01 else facing
	death_impact_seed=absi((who.hash()+death_serial*104729) % 2147483647)
	death_impact_shown=false
	# A severe fall's solved floor impact is already actual contact.
	_death_impact_grounded=hard_contact and impact.length()<=.01
	# The camera-contact option is separately scoped: only a genuine
	# hard directional lethal strike may arm it, never fallback falls.
	if hard_contact and impact.length()>.01 and has_signal("hard_screen_impact"):
		emit_signal("hard_screen_impact",impact.normalized()*maxf(5.,impact.length()*4.0))
	var old_world:Dictionary={}
	if rig and is_instance_valid(sk):
		for n in rig.bodies:
			var body:PhysicalBone3D=rig.bodies[n]
			var ix:=sk.find_bone(n)
			if ix>=0 and is_instance_valid(body) and body.global_transform.is_finite():old_world[ix]=body.global_transform
		rig.stop_now()
	# Cancel only movement/presentation state, not wallet/checkpoint/world
	# clock or another seat's recovery. Original attached props remain.
	if air_move:air_move.clear()
	_cancel_walter_flight()
	_cancel_cheeks_assist()
	if _carl_jump:_carl_jump.cancel()
	if _casey_arc>=0.:_casey_end_swing()
	_stop_casey_dust()
	if is_instance_valid(_penguin_recovery):
		_penguin_recovery.queue_free()
		_penguin_recovery=null
	if scooting:_scoot(false)
	_stop_glide_trail()
	_larry_pose = ""
	winding=false;charging=0.;butt=0.;glide=0.
	snow_ram_kind="";_snow_slug_ram_until=-1.
	squash=0.;squish_t=0.;pancake=false;shoved_t=0.
	_recovery_shake_left=0.
	_checkpoint_jump=false
	_unassisted_drop_start=INF
	_pit_recovery.reset()
	model_root.scale=Vector3.ONE*maxf(power_scale,.4)
	var inherited:=velocity
	velocity=Vector3.ZERO
	col.set_deferred("disabled",true)
	if is_instance_valid(sk):
		death_rig=DEATH_RAGDOLL.new().setup(self,sk)
		add_child(death_rig)
		var push:=impact.slide(Vector3.UP).limit_length(1.5)*2.6+Vector3.UP*.8 if impact.length()>.01 else Vector3.ZERO
		if hard_contact and impact.length()>.01:
			# The directional heavy hit launches the genuine corpse, not a
			# camera-space animation. Its bounded impulse matches the
			# camera's optional physical-contact candidate.
			push=impact.normalized()*maxf(5.,impact.length()*4.)+Vector3.UP*.8
		if not death_rig.build_physics(push,inherited,old_world):
			death_rig.stop();death_rig=null
	return true

func _death_step(dt:float)->void:
	death_age+=dt
	power_t+=dt # time still advances; expired effects clean up on return
	velocity=Vector3.ZERO
	if is_instance_valid(death_rig):
		var anchor:Vector3=death_rig.anchor()
		if anchor.is_finite() and death_age<DEATH_RAGDOLL.DURATION and not death_impact_shown:
			global_position=anchor-Vector3.UP*body_h*.38
	# Larry's normal fall is physical for the entire interval. Give his
	# hard hits time to tumble before the existing bubble/region finish.
	var limp_min := .96 if who == "larry" else IMPACT_LIMP_MIN
	var limp_max := 1.12 if who == "larry" else IMPACT_LIMP_MAX
	if not death_impact_kind.is_empty() and not death_impact_shown and death_age>=limp_min:
		var contact:bool=_death_impact_grounded or (is_instance_valid(death_rig) and death_rig.impact_contact())
		# A hard lethal strike already proved real contact; if its corpse
		# falls away from all support, finish the same visual in midair.
		if contact or death_age>=limp_max:_transform_death_impact()
	if death_age<DEATH_RAGDOLL.DURATION:return
	if is_instance_valid(death_rig):death_rig.hold()
	# While streaming waits for the real registered floor, retain just a
	# frozen corpse pose. No physical bones remain running offscreen.
	_complete_respawn()

## A separately validated physical hit on this seat's own camera may
## claim the pending hard-death presentation before any splat is shown.
func claim_screen_death()->bool:
	if not death_active or death_impact_kind.is_empty() or death_impact_shown:return false
	death_impact_kind=""
	return true

func _transform_death_impact()->void:
	if puppet or not death_active or death_impact_kind.is_empty() or death_impact_shown:return
	var at:Vector3=death_rig.anchor() if is_instance_valid(death_rig) else global_position+Vector3.UP*body_h*.3
	# Place the amber puddle at actual floor if one is near the collapsing
	# body. Other bursts also start at the surface, not a future checkpoint.
	var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.20,at-Vector3.UP*.85,1,[get_rid()])
	var ground:=get_world_3d().direct_space_state.intersect_ray(query)
	var normal:=Vector3.ZERO
	if not ground.is_empty() and ground.collider is StaticBody3D and ground.normal.y>.35:
		normal=ground.normal
		at=ground.position+normal*.025
	death_impact_origin=at
	if is_instance_valid(death_rig):death_rig.hold()
	_show_death_impact(death_impact_kind,at,death_impact_direction,death_impact_seed,normal)

func _show_death_impact(kind_:String,at:Vector3,heading:Vector3,seed_:int,normal:=Vector3.ZERO)->void:
	if death_impact_shown or not death_active or not kind_ in DEATH_IMPACT.KINDS or not at.is_finite():return
	death_impact_kind=kind_
	death_impact_origin=at
	death_impact_direction=heading
	death_impact_seed=seed_
	death_impact_surface=normal
	death_impact_shown=true
	if is_instance_valid(model):model.hide()
	if is_instance_valid(death_impact_fx):death_impact_fx.queue_free()
	death_impact_fx=DEATH_IMPACT.new().setup(kind_,at,heading,body_h,seed_,normal)
	add_child(death_impact_fx)
	death_impact_fx.global_position=at
	# Short existing local positional Foley only; never global thunder.
	var audio=get_node_or_null("/root/Sfx")
	if audio:
		match kind_:
			"honey":audio.play("plop",at,-4.,.72)
			"smoke":audio.play("whoosh",at,-8.,.88)
			"bubbles":audio.play("pop",at,-5.,1.15)
			"jadeite":audio.play("pop",at,-8.,1.55)

func _cancel_death(keep_impact:=false)->void:
	clear_all_injury_health()
	if is_instance_valid(death_rig):death_rig.stop()
	death_rig=null
	if death_impact_shown and is_instance_valid(model):model.show()
	if not keep_impact and is_instance_valid(death_impact_fx):death_impact_fx.queue_free()
	death_impact_fx=null
	death_impact_kind=""
	death_impact_origin=Vector3.INF
	death_impact_surface=Vector3.ZERO
	death_impact_shown=false
	_death_impact_grounded=false
	if death_active:
		cur_anim=""
		if who == "larry" and anim and anim.has_animation("idle"):
			# stop() restores the pre-impact pose. Clear the seat offset
			# and flight bank before rendering the checkpoint frame.
			_larry_pose = ""
			model.rotation.x = 0.0
			lean = 0.0
			tilt = 0.0
			model_root.rotation.x = 0.0
			model_root.rotation.z = 0.0
			anim.speed_scale = 1.0
			anim.play("idle",0.0)
			anim.advance(0.0)
		if not puppet and is_instance_valid(col):col.set_deferred("disabled",false)
	death_active=false
	death_age=0.
	_net_death_active=false

## Monotonic authority snapshot state. A late packet from a previous
## corpse cannot reanimate it after the checkpoint return.
func apply_network_death_state(serial:int,active:bool)->void:
	if not puppet or serial<_net_death_serial:return
	if serial==_net_death_serial and not _net_death_active and active:return
	if serial!=_net_death_serial:
		_cancel_death()
		_net_death_serial=serial
		_net_death_stamp=-1
	if active:
		death_active=true
		_net_death_active=true
	elif _net_death_active:
		_cancel_death(true)
		if net_pos.is_finite():global_position=net_pos
		camera_rebase.emit()

func apply_network_death_impact(serial:int,kind_:String,at:Vector3,heading:Vector3,seed_:int,normal:=Vector3.ZERO)->bool:
	if not puppet or not _net_death_active or serial!=_net_death_serial or death_impact_shown or not kind_ in DEATH_IMPACT.KINDS or not at.is_finite() or not heading.is_finite() or not normal.is_finite():return false
	_show_death_impact(kind_,at,heading,seed_,normal)
	return death_impact_shown

func network_death_state()->Array:
	var state_:Array=[death_serial,death_active]
	if death_active and death_impact_shown:
		state_.append_array([death_impact_kind,death_impact_origin,death_impact_direction,death_impact_seed,death_impact_surface])
	return state_

func apply_network_death_pose(serial:int,stamp:int,data:PackedByteArray)->bool:
	if not puppet or not _net_death_active or serial!=_net_death_serial or stamp<=_net_death_stamp:return false
	if not is_instance_valid(death_rig):
		var sk:=_find_skeleton(model)
		if not is_instance_valid(sk):return false
		death_rig=DEATH_RAGDOLL.new().setup(self,sk,true)
		add_child(death_rig)
	if not death_rig.receive_packet(data):return false
	_net_death_stamp=stamp
	return true

func reset_network_death()->void:
	clear_network_loop_motion()
	if is_instance_valid(_water_shake_motion):_water_shake_motion.reset_network_visual_session()
	if puppet:_cancel_death()
	_net_death_serial=0
	_net_death_stamp=-1
	_net_death_active=false

func death_pose_packet()->PackedByteArray:
	return death_rig.packet() if death_active and not puppet and not death_impact_shown and is_instance_valid(death_rig) else PackedByteArray()

func respawn() -> void:
	if death_active:return
	_complete_respawn()

func _complete_respawn() -> void:
	moves.clear(true)
	_slug_ready = -1.0
	_cheeks_honk_fire = INF
	remove_meta("cheeks_honk_pose_until")
	if who == "super_slug": model.swig = 0.0
	var admitted_target:=Vector3.INF
	if is_instance_valid(STREAM_HOST.active):
		var side := -1.0 if who == "larry" else 1.0
		admitted_target=Game.checkpoint_spawn_for(Game.input_slot(prefix)) if controlled else Game.checkpoint+Vector3(side,.5,1.5)
		var seat:int=Game.input_slot(prefix) if controlled else 0
		if seat>0:
			_stream_respawn_pending=not STREAM_HOST.checkpoint_motion(self,admitted_target,col.shape.size.x*.5,body_h,seat,Game.checkpoint_for(seat))
		else:
			admitted_target=STREAM_HOST.companion_checkpoint_target(self,admitted_target,col.shape.size.x*.5,body_h,Game.checkpoint)
			_stream_respawn_pending=not admitted_target.is_finite()
		if _stream_respawn_pending:return
		_stream_respawn_pending=false
	_cancel_death(true)
	if _cheeks_air:
		_cheeks_air.enter(CHEEKS_AIR.Beat.REST)
	if _cheeks_assist_age >= 0.0 or is_instance_valid(_baby_cheeks):
		_cancel_cheeks_assist()
	_checkpoint_jump = false
	if _carl_jump:
		_carl_jump.cancel()
	_recovery_shake_left = 0.0
	if air_move:air_move.clear()
	_cancel_walter_flight()
	_unassisted_drop_start = INF
	_pit_recovery.reset()
	if rig:
		rig.stop_now()
	if scooting:
		_scoot(false)
	winding = false; charging = 0.0
	snow_ram_kind = ""; _snow_slug_ram_until = -1.0
	var off := -1.0 if who == "larry" else 1.0
	global_position = admitted_target if admitted_target.is_finite() else (Game.checkpoint_spawn_for(Game.input_slot(prefix)) if controlled else Game.checkpoint+Vector3(off,.5,1.5))
	velocity = Vector3.ZERO
	glide = 0.0; butt = 0.0; _spire_wind_speed = 0.0
	_larry_pose = ""
	_dodge_ready = -1.0
	_stop_glide_trail()
	SmokePlume.burst_at(self, global_position + Vector3.UP*body_h*.32, Vector3.UP, "return")
	respawned.emit()
	camera_rebase.emit()


func celebrate() -> void:
	celebrating = true
	frozen = true


# ------------------------------------------------------------------ squeezing past each other

var _pushing := false                   # they're trying to get somewhere
var _jam := 0.0                         # how long they've been getting nowhere, with somebody in the way
var _past := {}                         # who they're squeezing past -> for how much longer

## Two of them side by side in a doorway, or somebody standing in it: nobody gets through. So after a moment they breathe in and go past
## one another. (In the open they still bump.)
func _squeeze_past(mv: Vector3, from: Vector3, dt: float) -> void:
	for p in _past.keys():
		if not is_instance_valid(p): _past.erase(p); continue
		_past[p] -= dt
		if _past[p] <= 0.0 and Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() > 1.2: remove_collision_exception_with(p); p.remove_collision_exception_with(self); _past.erase(p)
	_pushing = mv.length() > 0.25; var gone := global_position - from; gone.y = 0.0; var way := mv.normalized()
	if not _pushing or gone.dot(way) > 0.7 * dt: _jam = maxf(0.0, _jam - dt); return
	var held := []; var quick := false                       # (it can be the door post that's stopping them, and the other one who won't let them slide off it)
	for i in get_slide_collision_count(): quick = quick or absf(get_slide_collision(i).get_normal().y) < 0.5 and get_slide_collision(i).get_collider() is StaticBody3D
	for p in get_tree().get_nodes_in_group("pet"):
		if p == self or _past.has(p) or p.roster_dormant or p.fainted: continue
		var to: Vector3 = p.global_position - global_position
		if absf(to.y) < 1.0 and Vector2(to.x, to.z).length() < 1.45 and to.dot(way) > -0.45: held.append(p); quick = quick or p._pushing
	if held.is_empty(): _jam = maxf(0.0, _jam - dt); return
	_jam += dt
	if _jam < (0.3 if quick else 0.9): return
	_jam = 0.0
	for p in held: _past[p] = 0.7; add_collision_exception_with(p); p.add_collision_exception_with(self)


# ------------------------------------------------------------------ looks

## For bodies without a move, the nearest one they do have (the townsfolk have idle/walk/run/act/sit).
## (The townsfolk's X is their own "special": Belton's one-two, Granny Ram's charge, Ralph's flip-off,
## Walter's belly slide, Casey rearing up, Carl and Alf flying flat out, Cheeks' peck dive.)
const ANIM_STANDIN := {"air": ["run"], "leap": ["special", "act"], "headbutt": ["special", "act"], "dance": ["act"],
	"happy": ["act"], "crouch": ["idle"], "scoot": ["walk"], "playbow": ["act"], "shake": ["act"], "laugh": ["act"],
	"held": ["idle"]}


func _guitar_tick(on_ground: bool, flat_speed: float, dt: float) -> void:
	if not guitar_visual:
		return
	# The listening effect is still the normal Special. Only the
	# performance stops early when the player runs, jumps, or is knocked.
	if not on_ground or flat_speed > 1.2 or frozen or fainted or (rig and rig.ragdolling):
		guitar_time = 0.0
	if guitar_time > 0.0:
		guitar_time = maxf(0.0, guitar_time-dt)
		guitar_note_clock += dt
		if ALF_GUITAR.Tune.cue(global_position,guitar_notes,guitar_note_clock):
			guitar_visual.tap_note()
	guitar_visual.tick(guitar_time>0.0,dt)


# The shortest direct strike opens contact at 115 ms. Show its whole
# anticipation before that window, including when a guard is interrupted.
static func _move_blend(previous: String, next: String, fallback: float) -> float:
	if next.begins_with("moves/") or next.begins_with("combat/") or next == "chick_rally":
		return .045
	if previous.begins_with("moves/") or previous.begins_with("combat/"):
		return .085
	return fallback


func _pick_fidget() -> String:
	# Guests joining the playable roster bring their own quiet gesture.
	# Avoid the generic stand-ins which can substitute a punch for a laugh.
	var choices: Array
	match who:
		"stiffles": choices = ["sniff", "scratch", "shake", "yawn", "groom", "laugh"]
		"larry": choices = ["sniff", "shake", "yawn", "groom", "sit", "laugh"]
		"ralph": choices = ["laugh"]
		_: choices = ["fidget", "sit"]
	var available := PackedStringArray()
	for clip in choices:
		if anim.has_animation(clip):
			available.append(clip)
	return available[randi() % available.size()] if not available.is_empty() else ""


func _animate(dt: float) -> void:
	# Pure presentation: facing, steering, grounding and movement stay authoritative.
	var hero := who in ["stiffles", "larry"]
	var llama := who == "larry"
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	var on_ground := not bubble_visit and is_on_floor()
	if _cheeks_air:
		var free_pose: bool = _can_cheeks_assist() and moves.clip.is_empty() and squish_t<=0.0 and not (face_pose and face_pose.action=="spicy")
		_cheeks_air.step(dt, on_ground and velocity.y < 0.8, flat_speed > 2.4, free_pose)
	_guitar_tick(on_ground,flat_speed,dt)
	var larry_action := llama and on_ground and not _larry_pose.is_empty() and power_t < _larry_until
	var acting := moves.defense.braced(power_t) or larry_action or not moves.clip.is_empty()
	_tick_water_shake(dt,flat_speed,on_ground,acting)
	var normal_gait := hero and not moves.footwork and not acting and on_ground and not frozen and not fainted and not celebrating \
		and butt <= 0.0 and glide <= 0.0 and squish_t <= 0.0 and not winding and charging <= 0.0 \
		and not scooting and not (rig and rig.ragdolling)
	var walter_gait := who == "walter"
	var frog_gait := _ralph_hop and on_ground and charging <= 0.0
	# Keep the short Cheeks foot cycle continuous when crossing the run threshold.
	var chick_gait := who == "cheeks" and on_ground and charging<=0.0
	var bovine_gait := who == "carl" and is_instance_valid(_carl_jump) and on_ground
	var casey_gait := is_instance_valid(_casey_overdrive) and on_ground and not frozen and not fainted \
		and not celebrating and butt <= 0.0 and glide <= 0.0 and squish_t <= 0.0 and not winding \
		and charging <= 0.0 and not scooting and _casey_arc < 0.0 and not (rig and rig.ragdolling)
	# Carry the upright boxer's loaded foot phase through state changes.
	var belton_gait := who == "belton" and on_ground and not frozen and not fainted \
		and not celebrating and butt <= 0.0 and glide <= 0.0 and squish_t <= 0.0 and not winding \
		and charging <= 0.0 and not scooting and not (rig and rig.ragdolling)
	var yaw := atan2(facing.x, facing.z)
	# A flying pet can point the muzzle across its path without redirecting thrust.
	if not on_ground and face_pose and face_pose.action=="spicy" and face_pose.heat_clock<face_pose.spit_at+.08:
		yaw=face_pose.aim_yaw
	var turn_rate := 24.0 if moves.answering or moves.defense.braced(power_t) else 12.0
	if normal_gait:
		# During a reversal, let the visible chest follow the travel arc until
		# the feet cross underneath it. Never change the direction of input.
		var travel_yaw := atan2(velocity.x, velocity.z) if flat_speed > 0.35 else yaw
		var arc := smoothstep(0.9, 3.5, flat_speed)
		var lead := clampf(wrapf(travel_yaw-yaw,-PI,PI),-0.97,0.97)
		yaw += lead*arc*(0.42 if llama else 0.64)
		turn_rate = lerpf(15.5 if llama else 11.5, 12.5 if llama else 9.0, arc)
	var turn_weight := 1.0-exp(-turn_rate*dt) if normal_gait or casey_gait else minf(1.0, turn_rate*dt)
	if casey_gait and _casey_overdrive.footing.active:
		model_root.rotation.y = _casey_overdrive.footing.turn(model_root.rotation.y,yaw,turn_weight,dt)
	else:
		model_root.rotation.y = lerp_angle(model_root.rotation.y, yaw, turn_weight)
	var yaw_rate := wrapf(model_root.rotation.y - prev_yaw, -PI, PI) / maxf(dt, 0.001)
	prev_yaw = model_root.rotation.y
	var accel := (flat_speed - prev_speed) / maxf(dt, 0.001)
	prev_speed = flat_speed
	var roll_goal := clampf(-yaw_rate * flat_speed * 0.018, -0.32, 0.32) if on_ground else 0.0
	var tilt_want := clampf(accel * 0.008, -0.14, 0.14) if on_ground else 0.0
	var roll_response := 8.0
	var pitch_response := 6.0
	if llama and glide > 0:
		roll_goal = clampf(-yaw_rate*.18,-.32,.32)
		roll_response = 10.0
	elif llama and (scooting or acting):
		tilt_want = 0.0
		roll_goal = clampf(roll_goal,-.055,.055) if scooting else 0.0
		pitch_response = 16.0
	if normal_gait:
		var roll_gain := 0.013 if llama else 0.016
		roll_goal = clampf(-yaw_rate * flat_speed * roll_gain,-0.23,0.23)
		roll_response = 10.5 if llama else 7.4
		pitch_response = 11.0 if llama else 7.2
		# Nose into a start, rock back briefly on braking; do not lift the
		# root, change footing, or touch scarf and eyelid tracks.
		tilt_want = clampf(accel*(0.0064 if llama else 0.0082),-0.13,0.14)
		if land_t > 0.0:
			tilt_want += (0.10 if llama else 0.055)*smoothstep(0.0,0.16,land_t)
	if casey_gait:
		# Keep the balanced lean small; the horse's spine does the visible
		# load transfer and Casey's level-floor gag owns the deep pitch.
		roll_goal = clampf(-yaw_rate * flat_speed * .005, -.070, .070)
		tilt_want = clampf(accel*.0038,-.055,.055)
		roll_response = 6.5
		pitch_response = 5.8
	if charging > 0.0:
		tilt_want = 0.25
	if who == "walter":
		if _walter_from_jump and not on_ground:
			tilt_want = .47*smoothstep(.015,.22,in_air_t)
			pitch_response = 15.0
		elif walter_flight > 0.0:
			var age := WALTER_FLAP_TIME-walter_flight
			tilt_want = -.14+.065*sin(age*TAU*4.0)
			pitch_response = 13.0
			# Lean into turns only during powered flight. Taper before
			# touchdown so the feet can return to the normal waddle.
			roll_goal = clampf(-yaw_rate*.068,-.44,.44)*smoothstep(1.0,5.0,flat_speed)*smoothstep(.0,.22,walter_flight)
			roll_response = 12.0
	if _cheeks_air and _cheeks_air.beat==CHEEKS_AIR.Beat.REBOUND and not on_ground:
		roll_goal = clampf(-yaw_rate*.044,-.26,.26)*smoothstep(.6,3.8,flat_speed)*(1.0-smoothstep(.32,.58,_cheeks_air.age))
		roll_response = 11.0
	if who == "super_slug":
		# HoneySlug owns the lean around its soles and the airborne bank.
		# Applying the general stride tilt as well would sink a foot.
		roll_goal = 0.
		tilt_want = 0.
	lean = lerpf(lean, roll_goal, minf(1.0, roll_response*dt))
	tilt = lerpf(tilt, tilt_want, minf(1.0, pitch_response*dt))
	if _recovery_shake_left > 0.0 and (not can_return_to_checkpoint() or (rig and rig.ragdolling)):
		_recovery_shake_left = 0.0
	var shake := 0.0
	if _recovery_shake_left > 0.0:
		var phase := 1.0-_recovery_shake_left/RECOVERY_SHAKE_TIME
		shake = sin(phase*TAU*2.6)*sin(phase*PI)*.24
		_recovery_shake_left = maxf(0.0,_recovery_shake_left-dt)
	# Visual only. Do not steer, stall, or move the standing collision body.
	var ground_pose := _casey_overdrive.blend if is_instance_valid(_casey_overdrive) else 0.0
	# Carl compresses through his legs. Scaling and tipping his entire
	# model again at take-off or landing would slide the planted hooves.
	var carl_contact: bool = _carl_jump != null and _carl_jump.phase != 0 and not pancake and squish_t <= 0.0
	if carl_contact:
		ground_pose = 1.0
	model_root.rotation.z = (lean+shake)*(1.0-ground_pose)
	model_root.rotation.x = (tilt+shake*.32)*(1.0-ground_pose)
	if _cheeks_air:
		model_root.rotation.x += _cheeks_air.pitch()
	land_t = maxf(0.0, land_t - dt)
	_look()
	if rig and rig.springs:                                         # tails, scarves and the bell in the wind
		var wind = get_node_or_null("/root/Wind")
		if wind:
			rig.springs.external_force = wind.at(global_position) * 0.06
	var flight_pitch := -14.0 if glide > 0.0 else (-8.0 if walter_flight > 0.0 else 0.0)
	if llama and glide > 0.0:
		flight_pitch = -3.0 - 9.0*smoothstep(1.0,6.0,velocity.y)
	model.rotation.x = lerpf(model.rotation.x, deg_to_rad(flight_pitch), minf(1.0, 8.0 * dt))
	squash = lerpf(squash, 0.0, minf(1.0, 9.0 * dt)) if squish_t <= 0.0 else squash
	if rig and rig.ragdolling:
		squash = 0.0                                            # physics bodies can't be squashed
	if pancake:                                                    # (as wide as they were high; and then back, all at once)
		if squish_t > 0.0:
			model_root.scale = Vector3(1.42, 0.09, 1.42) * power_scale
		else:
			pancake = false; model_root.scale = Vector3.ONE * power_scale; squash = -0.3
			velocity.y = 6.5; _fx("pop", 0.0, 0.8); _snow().puff(global_position + Vector3.UP * 0.2, 0.8); Anime.emote(self, "dizzy")
	var s := clampf(squash, -0.3, 0.55)
	var big: float = lerpf(model_root.scale.y / maxf(1.0 - s, 0.1), power_scale, minf(1.0, 5.0 * dt)) if not (rig and rig.ragdolling) else 1.0
	if carl_contact:
		model_root.scale = Vector3.ONE * power_scale
		squash = 0.0
	elif not pancake:
		model_root.scale = Vector3(1.0 + s * 0.5, 1.0 - s, 1.0 + s * 0.5) * big
	if _carl_jump:
		if on_ground and not moves.clip.is_empty():
			_carl_jump.cancel()
		_carl_jump.step(dt,on_ground)
	if who == "super_slug":
		var check := clampf((_snow_slug_ram_until-power_t)/.30,0.,1.)
		var bank := moves.side*sin(PI*smoothstep(0.,1.,moves.phase())) if moves.evading else 0.
		var powered := controlled and held_before and not menu_input_blocked and not frozen and not fainted and not bubble_visit \
			and not (rig and rig.ragdolling)
		# An idle hero shows off with the same authored flex as the cave keeper.
		# The flourish never steals an action, sip, flight, menu or recovery pose.
		var eating_slug: bool = face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age < face_pose.action_length
		var idle_slug: bool = controlled and can_return_to_checkpoint() and on_ground and flat_speed < .12 \
			and puzzle_move_intent.length_squared() < .001 and check <= 0.0 and not acting and not moves.footwork and not dozing \
			and not menu_input_blocked and not celebrating and not eating_slug and model.swig <= 0.0 \
			and butt <= 0.0 and glide <= 0.0 and squish_t <= 0.0 and not winding and charging <= 0.0 \
			and not scooting and not (rig and rig.ragdolling) and not _on_ride_surface(self) \
			and not (is_instance_valid(_water_shake_motion) and _water_shake_motion.is_full())
		var idle_flex: float = model.idle_flex(dt,idle_slug)
		# Hold the flex through the crest of the body check. The original
		# .30 second physical ram and milk/flight ownership are unchanged.
		var flex := smoothstep(0.,.39,check)*(1.-smoothstep(.56,1.,check))
		model.pose(dt,minf(1.,flat_speed/5.),maxf(flex,idle_flex),not is_on_floor(),bank,powered)
		model.idle_flex_voice(dt,idle_flex,idle_slug)
		if not puppet: cur_anim = moves.clip if moves.evading else ""
	if anim == null:
		return
	var want := "idle"
	var spd := 1.0
	var moving := Vector2(velocity.x, velocity.z).length() > 0.4 or not is_on_floor()
	# A random yawn or sit must not steal the jaw or legs mid-bite.
	var eating:bool=face_pose and face_pose.action in ["chew","spicy"] and face_pose.action_age<face_pose.action_length
	if eating or moving or acting or moves.footwork or celebrating or butt > 0.0 or glide > 0.0 or squish_t > 0.0 or winding or charging > 0.0 or scooting or (rig and rig.ragdolling):
		idle_t = 0.0; fidget = ""
	else:
		idle_t += dt
	still_t = 0.0 if moving or celebrating or charging > 0.0 or scooting else still_t + dt
	if still_t > next_idle_fart and controlled and not fainted:     # stood about far too long: parp
		_idle_fart()
	if fidget.is_empty() and idle_t > next_fidget and not frozen and not dozing and not menu_input_blocked \
			and not (is_instance_valid(_water_shake_motion) and _water_shake_motion.is_full()):
		fidget = _pick_fidget()
		if not fidget.is_empty():
			fidget_t = anim.get_animation(fidget).length
		idle_t = 0.
		next_fidget = randf_range(5.0, 9.0)
	if fidget != "":
		fidget_t -= dt
		if fidget_t <= 0.0:
			fidget = ""; idle_t = 0.0
	if rig and rig.ragdolling:
		want = "shake" if rig.recovering else "held"
	elif frozen and has_meta(&"two_spoons_pose"):
		# Blend custody poses through the ordinary locomotion and snapshot path.
		want = str(get_meta(&"two_spoons_pose"))
		if want in ["sit","brace","held"] and not anim.has_animation(want):
			want = "crouch"
	elif dozing:
		want = "sleep"
	elif celebrating:
		want = "dance" if who == "stiffles" else "happy"
	elif not moves.clip.is_empty():
		want = moves.clip
	elif who == "cat_frantic" and power_t < _chef_slap_until:
		want = "moves/honey_slap"
	elif who == "casey" and _casey_arc >= 0.0:
		want = "moves/saddle_cast"
	elif who == "cheeks" and on_ground and not fainted and not frozen and flat_speed < 1.15 \
			and butt <= 0.0 and glide <= 0.0 and squish_t <= 0.0 and anim.has_animation("chick_rally") \
			and power_t < maxf(float(get_meta("drill_pose_until", -1.0)), float(get_meta("cheeks_honk_pose_until", -1.0))):
		want = "chick_rally"
	elif _cheeks_air and _cheeks_air.beat != CHEEKS_AIR.Beat.REST and squish_t <= 0.0:
		# Use the beak-safe quiet face as the base, not the old generic air loop.
		want = "idle"
	elif squish_t > 0.0:
		want = "crouch"
	elif winding:
		want = "playbow"                                      # head down, rump up, pawing
	elif charging > 0.0:
		want = "run"; spd = 2.4
	elif sliding > 0.0:
		want = "sit"
	elif scooting:
		want = "scoot"
		spd = clampf(flat_speed/SCOOT_SPEED,.68,1.3) if llama else clampf(flat_speed/4.0,1.0,3.0)
	elif air_move and air_move.age>=0.:
		want = air_move.clip
	elif walter_flight > 0.0:
		want = "flap"; spd = 1.62
	elif glide > 0.0:
		want = "leap"
	elif larry_action:
		want = _larry_pose
	elif butt > 0.0:
		want = "headbutt"; spd = 2.0
	elif bubble_visit:
		want = "crouch" if absf(velocity.y)<.5 else "air"
	elif not is_on_floor() and (in_air_t > 0.25 or (in_air_t > 0.06 and velocity.y > 1.0)):
		want = "air"                                          # (a jump; or really off the ground, not a bump at a run)
	elif _recovery_shake_left > 0.0 and not moving and anim.has_animation("shake"):
		want = "shake"
	elif land_t > 0.0:
		want = "crouch"
	elif is_instance_valid(_water_shake_motion) and _water_shake_motion.wants_authored():
		want = "shake"
	elif bovine_gait and flat_speed > (1.98 if cur_anim == "run" else 2.42):
		want = "run"
	elif Vector2(velocity.x, velocity.z).length() > speed * (0.55 if cur_anim == "run" else 0.72):   # (no flicker at the edge)
		want = "run"; spd = clampf(Vector2(velocity.x, velocity.z).length() / (speed * 0.55), 0.8, 2.2)
	elif Vector2(velocity.x, velocity.z).length() > 0.4:
		want = "walk"; spd = clampf(Vector2(velocity.x, velocity.z).length() / 1.6, 0.8, 2.5)
	elif (normal_gait or (casey_gait and _casey_overdrive.footing.pivoting())) and cur_anim in ["walk", "run"] and absf(wrapf(yaw-model_root.rotation.y,-PI,PI)) > 0.38:
		# One planted recovery step through the very slow part of a pivot
		# rather than snapping through a flash of idle between two gaits.
		want = "walk"; spd = 0.75
	elif fidget != "":
		want = fidget
	if not anim.has_animation(want):
		var stand := "idle"                                       # (the townsfolk have fewer moves)
		for alt in ANIM_STANDIN.get(want, []):
			if anim.has_animation(alt):
				stand = alt
				break
		want = stand
	# A guard is an upper-body layer. The underlying walk must keep
	# following velocity even during the first, slower braced step.
	var stride := want == "walk" or want == "run"
	var was_stride := cur_anim == "walk" or cur_anim == "run"
	if frog_gait and stride:
		var distances := preload("res://scripts/visual/frog_dog_gait.gd").HOP_DISTANCE
		var sweep := distances.x if want == "walk" else distances.y
		var rate := clampf(flat_speed * anim.get_animation(want).length / (sweep * model.scale.x), .45, 3.1)
		gait_rate = lerpf(gait_rate, rate, 1.0 - exp(-14.0 * dt))
		spd = gait_rate
	elif walter_gait and stride:
		# Walter uses short steps and a weight transfer, not the llama's gait.
		# Faster animation is bounded so the web never becomes an unreadable blur.
		var base_speed := .65 if want=="walk" else 2.10
		var rate := clampf(flat_speed/base_speed,.40,2.25 if want=="walk" else 3.10)
		gait_rate = lerpf(gait_rate,rate,1.0-exp(-9.0*dt))
		spd=gait_rate
	elif chick_gait and stride:
		var rate := clampf(flat_speed/(1.65 if want=="walk" else 4.0),.64,1.75 if want=="walk" else 2.35)
		gait_rate=lerpf(gait_rate,rate,1.0-exp(-11.0*dt))
		spd=gait_rate
	elif bovine_gait and stride:
		var footfall: Vector2 = _carl_jump.TROT if want == "run" else _carl_jump.WALK
		var stride_length := 2.0 * footfall.x * model.global_basis.z.length() / footfall.y
		var rate := flat_speed * anim.get_animation(want).length / maxf(.01, stride_length)
		# Let fast boots overspeed the stride instead of strobing the legs.
		gait_rate = lerpf(gait_rate, clampf(rate, .38, 4.1), 1.0 - exp(-22.0 * dt))
		spd = gait_rate
	elif casey_gait and stride:
		var body_scale := maxf(.5,model.global_basis.z.length())
		var planted_speed := (.656 if want=="walk" else 1.025)*body_scale
		var target_rate := clampf(flat_speed/planted_speed,.42,4.40)
		if _casey_overdrive.drive>0.0:
			# The gag has independent procedural phase when planted.
			target_rate=minf(target_rate,3.10)
		gait_rate=lerpf(gait_rate,target_rate,1.0-exp(-8.0*dt))
		spd=gait_rate
	elif normal_gait and stride:
		# Ease cadence toward existing speed targets rather than snapping from a
		# held pose at the walk/run threshold. The goat takes a longer, heavier stride.
		spd = clampf(spd * (1.08 if llama else 0.94), 0.68, 2.2)
		gait_rate = lerpf(gait_rate, spd, 1.0-exp(-(15.0 if llama else 10.0)*dt))
		spd = gait_rate
	else:
		gait_rate = lerpf(gait_rate, 1.0, minf(1.0, 12.0*dt))
	if want != cur_anim:
		var quick := want in ["air", "leap", "headbutt", "crouch", "held"] or cur_anim in ["air", "crouch"]
		var blend := 0.08 if quick else 0.25
		var recover_stride := (normal_gait or casey_gait or walter_gait or frog_gait or chick_gait or bovine_gait or belton_gait) and stride and cur_anim == "crouch"
		var switch_stride := stride and was_stride and on_ground and not acting and charging <= 0.0 \
				and not frozen and not fainted and not (rig and rig.ragdolling) \
				and anim.current_animation == cur_anim and LAN_LOOP_MOTION.loop_clip(anim, cur_anim) \
				and LAN_LOOP_MOTION.loop_clip(anim, want)
		if switch_stride:
			gait_phase = GAIT_CONTINUITY.player_phase(who, want, anim.current_animation_position / anim.current_animation_length)
		if casey_gait or walter_gait or frog_gait or chick_gait or bovine_gait:
			if stride and was_stride:
				blend=.22
			elif recover_stride:
				blend=.16
			elif stride or (was_stride and want=="idle"):
				blend=.19
		elif belton_gait:
			if stride and was_stride:
				blend = .19
			elif stride or (was_stride and want == "idle"):
				blend = .16
		elif normal_gait:
			if stride and was_stride:
				blend = 0.10 if llama else 0.15
			elif recover_stride:
				blend = 0.11 if llama else 0.15
			elif want == "crouch":
				blend = 0.07 if llama else 0.047
			elif stride:
				blend = 0.11 if llama else 0.16
			elif was_stride and want == "idle":
				blend = 0.14 if llama else 0.21
		if llama:
			if want.begins_with("larry_"):
				blend = .035
			elif want in ["scoot","leap"] or cur_anim in ["scoot","leap"] or cur_anim.begins_with("larry_"):
				blend = .095
		blend = _move_blend(cur_anim, want, blend)
		# Record the exact already-selected visual transition for resident LAN.
		var carry_stride := switch_stride or recover_stride
		# A cancelled gesture/strike has no stride phase. Match its visible
		# feet once. Guests seed from our sampled phase, never a stale loop.
		var enter := stride and not was_stride and not recover_stride and on_ground and rig != null \
				and not puppet and not frozen and not fainted and not rig.ragdolling and not eating \
				and not winding and charging <= 0. and not scooting and not cur_anim.is_empty() \
				and (cur_anim in ["idle","sit","fidget","sniff","scratch","shake","yawn","groom","laugh","headbutt"] \
				or cur_anim.begins_with("moves/") or cur_anim.begins_with("combat/") or cur_anim.begins_with("larry_"))
		if enter:
			gait_phase = _stride_match.entry(rig.sk, who, anim, want)
		_lan_loop_motion.note_transition(want, blend, carry_stride)
		cur_anim = want
		anim.play(want, blend)
		if carry_stride or enter:
			# Continue roughly where the hoof cycle left off rather than
			# restarting every threshold crossing. Blend keeps the pose continuous.
			anim.seek(gait_phase * anim.get_animation(want).length, false)
	if (normal_gait or casey_gait or walter_gait or frog_gait or chick_gait or bovine_gait or belton_gait) and stride:
		gait_phase = fposmod(anim.current_animation_position / maxf(0.01,anim.current_animation_length),1.0)
	anim.speed_scale = spd
	if want == "air" or (want == "leap" and not llama) or (want == "special" and glide > 0.0):   # held at the pose for where they are in the jump
		var length := anim.current_animation_length
		var phase := 0.5 if glide > 0.0 else clampf(0.5 - velocity.y / (2.0 * jump_v), 0.0, 1.0)
		anim.speed_scale = 0.0
		anim.seek(phase * (length - 0.01), true)


## The head follows what's interesting: the other one when they're close, honey nearby, or where they're going.
func _look() -> void:
	if rig == null:
		return
	if rig.ragdolling or glide > 0.0 or butt > 0.0 or celebrating or not _larry_pose.is_empty() or (face_pose and face_pose.action=="spicy"):
		rig.look_at_point(null)
		return
	var at = null
	if friend and global_position.distance_to(friend.global_position) < 7.0:
		at = friend.global_position + Vector3(0, friend.body_h * 0.85, 0)
	else:
		var best := 6.0
		for h in get_tree().get_nodes_in_group("honey"):
			var d: float = global_position.distance_to(h.global_position)
			if d < best and facing.dot((h.global_position - global_position).normalized()) > 0.0:
				best = d; at = h.global_position
	if at == null and Vector2(velocity.x, velocity.z).length() > 1.0:
		at = global_position + facing * 6.0 + Vector3(0, body_h * 0.7, 0)
	rig.look_at_point(at)


func _exhaust() -> Vector3:
	if who == "larry" and rig and rig.sk:
		var tail := rig.sk.find_bone("tail")
		if tail >= 0:
			return rig.sk.to_global(rig.sk.get_bone_global_pose(tail).origin) - facing*.22 - Vector3.UP*.065
	return global_position - facing*.5 + Vector3.UP*body_h*.45


func _start_glide_trail(wind: bool) -> void:
	_stop_glide_trail()
	_glide_trail = SmokePlume.burst_at(self, _exhaust(), -facing, "fart flight")
	# Each launch has its own clock. Never modify the shared preset.
	_glide_trail.how = _glide_trail.how.merged({"burst": glide},true)
	if wind:
		_glide_trail.tint = Color(.80,.92,1.)
	else:
		_glide_trail.surge(1.06)


func _stop_glide_trail() -> void:
	if is_instance_valid(_glide_trail):
		_glide_trail.running = false
	_glide_trail = null


# The remaining contact flashes share geometry but fade independently.
static var _puff_sphere: SphereMesh

func _puff(col: Color, size: float, at := Vector3.INF) -> void:
	var parent := get_parent()
	if parent == null:
		return
	if not _puff_sphere:
		_puff_sphere = SphereMesh.new()
	var p := MeshInstance3D.new()
	p.mesh = _puff_sphere
	p.scale = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = mat
	parent.add_child(p)
	var back := -facing * (0.7 if who == "larry" else 0.5)
	p.global_position = at if at.is_finite() else global_position + back + Vector3(randf_range(-0.2, 0.2), body_h * 0.45 + randf_range(-0.2, 0.2), randf_range(-0.2, 0.2))
	var tw := p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "scale", Vector3.ONE * (2.2*size), 0.7)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.7)
	tw.tween_property(p, "position:y", p.position.y + 0.6, 0.7)
	tw.chain().tween_callback(p.queue_free)

