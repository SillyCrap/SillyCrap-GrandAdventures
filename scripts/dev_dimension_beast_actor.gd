extends StaticBody3D
## Isolated development-practice actor. These are the five source capture
## creatures, not Tarot bosses. No capture ownership, campaign quest, inventory
## or save APIs are called. Source motion previews are not invented attacks.
signal hit_accepted(remaining: int, maximum: int)
signal dev_capture_ready
signal dev_captured
## Native motion hooks for storyboard/Astra integration; these are private
## dev preview markers, not campaign attacks, enemy damage or rewards.
signal motion_started(role: String)
signal motion_event(role: String, marker: String)

const BASE := "res://assets/models/dimension_capture/beasts/"
const ROWS := [
	{"id":"niu_hu_crushing_chasm","name":"Niu Hu the Crushing Chasm","rig":"locomotion/niu_hu_crushing_chasm_locomotion.gltf","idle":"Niu Hu — Idle Breathing","action":"Niu Hu — Raised Paw Preview","walk":"Niu Hu — Contact Walk Preview","ready":"Niu Hu — Grounded Ready Transition"},
	{"id":"phantom_blizzard_fox","name":"Phantom Blizzard Fox","rig":"rig/phantom_blizzard_fox_rig.gltf","idle":"Phantom Blizzard Fox — Idle Plume Drift","action":"Phantom Blizzard Fox — Tail Fan Preview"},
	{"id":"thunderhorn_bellwraith","name":"Thunderhorn Bellwraith","rig":"rig/thunderhorn_bellwraith_motion.gltf","idle":"Thunderhorn — Heavy Vigil","action":"Thunderhorn — Warning Stomp","attack":"Thunderhorn — Horn Sweep","hit":"Thunderhorn — Ram Recoil","yield":"Thunderhorn — Yielding Kneel","listen":"Thunderhorn — Listening Preview"},
	{"id":"tusker_boar_demon_fengxi","name":"Tusker Boar Demon Fengxi","rig":"rig/tusker_boar_demon_fengxi_rig.gltf","idle":"Tusker Boar Demon Fengxi — Idle Snort","action":"Tusker Boar Demon Fengxi — Stance Shift Preview"},
	{"id":"shadow_wing_crane_xianhe","name":"Shadow-Wing Crane Xianhe","rig":"rig/shadow_wing_crane_xianhe_motion.gltf","idle":"Xianhe — Idle Watchful Breath","action":"Xianhe — Wing and Feather Preview","scan":"Xianhe — Watchful Neck Scan","wingbeat":"Xianhe — Suspended Wingbeat"}
]
const ROLES := ["idle","action","walk","ready","scan","wingbeat","attack","hit","yield","listen"]
# Source authoring times (seconds), sorted. These describe visible choreography
# only. Another mechanic can subscribe later, but this actor never damages
# the player from these hooks, writes progression, or creates campaign loot.
const THUNDERHORN_EVENTS := {
	"action":[[.15,"warning_anticipation"],[.50,"hoof_lift"],[.94,"stomp_contact"],[1.23,"settle"]],
	"attack":[[.18,"horn_windup"],[.86,"horn_sweep"],[1.20,"recover"]],
	"hit":[[.18,"recoil_peak"],[.82,"recover"]],
	"yield":[[.08,"kneel_begin"],[1.44,"kneel_complete"]]
}
const PLAYING := 1
const DEV_CAPTURE_RANGE := 3.5

var row: Dictionary = {}
var main: Node
var player: Pet
var owner_slot := 0
var model: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer
var collider: CollisionShape3D
var label: Label3D
var life := 0
var max_life := 0
var last_ram := -1
var active := false
var captured := false
var body_radius := .6
var body_height := 1.4
var _current_role := ""
var _queued_attack := false
var _event_cursor := 0
var _event_count := 0

static func catalog() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in ROWS:
		var one := item.duplicate(true)
		one.path = BASE + str(item.id) + "/" + str(item.rig)
		one.preview_only = true
		one.clips = {}
		one.events = THUNDERHORN_EVENTS.duplicate(true) if item.id=="thunderhorn_bellwraith" else {}
		for role: String in ROLES:
			if one.has(role): one.clips[role] = one[role]
		result.append(one)
	return result

static func source_for(id: String) -> Dictionary:
	for item: Dictionary in catalog():
		if item.id == id: return item
	return {}

func setup(main_: Node, pet: Pet, beast_id: String, health: int = 3) -> bool:
	if not row.is_empty() or health < 1 or health > 20: return false
	main = main_; player = pet
	owner_slot = _registered_slot()
	if owner_slot == 0: return false
	row = source_for(beast_id)
	if row.is_empty() or not ResourceLoader.exists(row.path): return false
	var pack := load(row.path) as PackedScene
	if pack == null: return false
	model = pack.instantiate() as Node3D
	if model == null: return false
	add_child(model)
	for item in model.find_children("*","AnimationPlayer",true,false):
		anim = item as AnimationPlayer; break
	for item in model.find_children("*","Skeleton3D",true,false):
		skeleton = item as Skeleton3D; break
	if anim == null or skeleton == null or _clip_key(str(row.idle)).is_empty(): return false
	for role: String in ROLES:
		if row.has(role) and _clip_key(str(row[role])).is_empty(): return false
	# Fit the owner's exact native source to the arena floor without
	# modifying any source mesh or its original textures.
	var bounds := _bounds(model,Transform3D.IDENTITY)
	if bounds.size.y < .25 or not bounds.position.is_finite() or not bounds.size.is_finite(): return false
	model.position.y -= bounds.position.y
	body_height = clampf(bounds.size.y*.94,.7,2.3)
	body_radius = clampf(minf(bounds.size.x,bounds.size.z)*.40,.34,.72)
	# Compact torso collider, not the full wing/tail/ornament envelope.
	collider = CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = body_radius; shape.height = maxf(body_height, 2.*body_radius)
	collider.shape = shape; collider.position.y = shape.height*.5
	add_child(collider)
	collision_layer = 0; collision_mask = 0
	label = Label3D.new(); label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40; label.outline_size = 10; label.pixel_size = .009
	label.position.y = bounds.size.y + .38; add_child(label)
	name = "DevCaptureBeast_" + beast_id
	max_life = health; life = health
	# Isolate playback policy from the shared imported resources. Idle
	# loops; readiness, contact and special previews are always one-shot.
	var private_libraries := {}
	for role: String in ROLES:
		if not row.has(role): continue
		var key := _clip_key(str(row[role]))
		var split := key.rsplit("/",true,1)
		var library_key := StringName(split[0]) if split.size()==2 else &""
		var local_key := StringName(split[-1])
		if not anim.has_animation_library(library_key): return false
		if not private_libraries.has(library_key):
			private_libraries[library_key] = anim.get_animation_library(library_key).duplicate() as AnimationLibrary
		var library: AnimationLibrary = private_libraries[library_key]
		var clip_copy := library.get_animation(local_key).duplicate() as Animation
		clip_copy.loop_mode = Animation.LOOP_LINEAR if role=="idle" else Animation.LOOP_NONE
		library.remove_animation(local_key); library.add_animation(local_key,clip_copy)
	for library_key: StringName in private_libraries:
		anim.remove_animation_library(library_key); anim.add_animation_library(library_key,private_libraries[library_key])
	preload("res://scripts/visual/beast_follow_through.gd").preview(skeleton,anim,row,THUNDERHORN_EVENTS)
	anim.animation_finished.connect(_finished)
	_refresh_label()
	return true

func _bounds(node: Node, parent: Transform3D) -> AABB:
	var current := parent
	if node is Node3D: current = parent * (node as Node3D).transform
	var has := false
	var total := AABB()
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		total = current * (node as MeshInstance3D).get_aabb(); has = total.size.length_squared() > .0
	for child in node.get_children():
		var b := _bounds(child,current)
		if b.size.length_squared() <= .0: continue
		total = total.merge(b) if has else b; has = true
	return total

func _clip_key(clip: String) -> String:
	if anim == null: return ""
	if anim.has_animation(clip): return clip
	for key: String in anim.get_animation_list():
		if key.ends_with("/"+clip): return key
	return ""

func arm() -> bool:
	if row.is_empty() or captured or life <= 0 or _registered_slot() != owner_slot: return false
	active = true; collision_layer = 1
	_play("idle")
	return true

func _registered_slot() -> int:
	# Setup may occur just before a pause closes and before this actor enters
	# the tree. Actual hit authority below additionally requires live play.
	if not is_instance_valid(main) or not is_instance_valid(player) or not player.controlled or player.puppet or player.roster_dormant or player.fainted: return 0
	if main.guest or (main.net != null and main.net.mode != 0): return 0
	for seat in main.players:
		if seat.pet == player and not seat.remote and not seat.leaving and Game.wallet_owner(player) == seat.slot:
			return int(seat.slot) if seat.slot >= 1 and seat.slot <= 5 else 0
	return 0

func _authorized(source: Node, allow_menu: bool = false) -> bool:
	if not active or captured or not is_inside_tree() or not is_instance_valid(source) or not source is Pet or source != player: return false
	if get_tree().root.get_node_or_null("Main") != main or main.state != PLAYING or _registered_slot() != owner_slot: return false
	if not player.can_return_to_checkpoint() or Pet._on_ride_surface(player): return false
	if not allow_menu and (player.menu_input_blocked or (main.has_method("menu_for") and main.menu_for(owner_slot) != null)): return false
	return true

func _deliberate_ram(epoch: int, force: float) -> bool:
	if not is_finite(force) or force < .89 or force > 1.41 or epoch <= last_ram or epoch <= 0 or epoch != player.snow_ram_epoch: return false
	match player.snow_ram_kind:
		"roster": return player.moves.sweep_live
		"charge": return player.charging > 0.0
		"butt": return player.butt > 0.0
		"scoot": return player.scooting
		"glide": return player.glide > 0.0
		"slug_check": return player.who == "super_slug" and player.power_t < player._snow_slug_ram_until
		"bottle": return player.who == "casey" and player._casey_arc >= 0.0
	return false

func _clear_contact(max_range: float, direction: Vector3 = Vector3.ZERO, require_direction: bool = false) -> bool:
	if get_world_3d() == null: return false
	var gap := global_position - player.global_position
	if not gap.is_finite() or gap.length() > max_range or absf(gap.y) > 1.65: return false
	if require_direction:
		if not direction.is_finite(): return false
		var flat := gap.slide(Vector3.UP)
		var heading := direction.slide(Vector3.UP)
		if heading.length_squared() < .001 or (flat.length() > .15 and heading.normalized().dot(flat.normalized()) < .25): return false
	var a := player.global_position + Vector3.UP*.6
	var b := global_position + Vector3.UP*.6
	if a.distance_squared_to(b) < .002: return true
	var ray := PhysicsRayQueryParameters3D.create(a,b,1,[get_rid(),player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func get_hit(_direction: Vector3, _force: float, _source: Node = null) -> void:
	# Generic NPC/environment collisions are not OK to count. Pet's real
	# slide and swept Casey bottle branches call accept_player_ram instead.
	pass

func accept_player_ram(source: Node, facing: Vector3, force: float, epoch: int) -> bool:
	if life <= 0 or not _authorized(source) or not _deliberate_ram(epoch,force): return false
	if not _clear_contact(3.3 if player.snow_ram_kind == "bottle" else 2.65,facing,true): return false
	last_ram = epoch
	life -= 1
	# Source-specific recoil and ready-to-capture hold, where actually
	# authored. A verified ram interrupts a queued *preview* sequence.
	_queued_attack = false
	var response := "hit" if row.has("hit") else "action"
	var defeated_role := "yield" if row.has("yield") else "idle"
	_play(response if life > 0 else defeated_role,true)
	_refresh_label(); hit_accepted.emit(life,max_life)
	if life == 0:
		set_deferred("collision_layer",0)
		dev_capture_ready.emit()
	return true

func demo_capture(source: Node) -> bool:
	if life != 0 or not _authorized(source,true) or not _clear_contact(DEV_CAPTURE_RANGE): return false
	# Only this ephemeral actor is affected. This is not actual talisman
	# capture or collection logic, and does not touch Game/saves/wallets.
	captured = true; active = false; _queued_attack = false
	collision_layer = 0
	if anim: anim.stop()
	if model: model.hide()
	_refresh_label(); dev_captured.emit()
	return true

func play_preview(role: String) -> bool:
	if not active or captured or life <= 0 or not row.has(role) or not role in ROLES: return false
	_queued_attack = false
	return _play(role,true)

## Optional explicit developer rehearsal of a source warning + attack. The
## motion markers are emitted exactly once per clip and don't damage anyone.
func start_attack_preview() -> bool:
	if not active or life <= 0 or captured or not row.has("attack") or not row.has("action"): return false
	_queued_attack = true
	return _play("action",true)

func _physics_process(_dt: float) -> void:
	if active and not captured and anim != null and anim.is_playing():
		_emit_due(anim.current_animation_position)

func _emit_due(at: float) -> void:
	var role := _current_role
	var events: Array = row.get("events",{}).get(role,[])
	while _current_role == role and _event_cursor < events.size() and at + .0001 >= float(events[_event_cursor][0]):
		var marker: String = str(events[_event_cursor][1])
		_event_cursor += 1; _event_count += 1
		motion_event.emit(role,marker)

func _play(role: String, restart: bool = false) -> bool:
	if anim == null or not row.has(role): return false
	var key := _clip_key(str(row[role]))
	if key.is_empty(): return false
	if restart or anim.current_animation != key or not anim.is_playing():
		anim.play(key,.10)
		if restart: anim.seek(0.0,true)
		_current_role = role
		_event_cursor = 0
		motion_started.emit(role)
	return true

func _finished(clip: StringName) -> void:
	if not active or captured: return
	if anim.has_animation(clip): _emit_due(anim.get_animation(clip).length)
	if life <= 0 and _current_role == "yield":
		# A natural finish holds the last kneeling pose; no synthetic death.
		return
	if _queued_attack and _current_role == "action" and life > 0:
		_queued_attack = false; _play("attack",true); return
	_queued_attack = false
	_play("idle")

func _refresh_label() -> void:
	if not is_instance_valid(label): return
	if captured:
		label.text = "DEV CAPTURE COMPLETE\nNo creature awarded; campaign unchanged"
		label.modulate = Color("#b4ffd8")
	elif life == 0:
		label.text = "DEV • " + str(row.name) + "\nReady for capture demonstration"
		label.modulate = Color("#ade9db")
	else:
		label.text = "DEV • " + str(row.name) + "\nPractice hits: %d / %d"%[life,max_life]
		label.modulate = Color("#f0d6ff")

func snapshot() -> Dictionary:
	return {"id":str(row.get("id","")),"owner_slot":owner_slot,"life":life,"max_life":max_life,"active":active,"capturable":active and life == 0,"captured":captured,"role":_current_role,"last_ram":last_ram,"queued_attack":_queued_attack,"motion_event_count":_event_count}
