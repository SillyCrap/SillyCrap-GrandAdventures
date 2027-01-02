extends Node3D
## The game: title screen -> the climb -> the summit.
## One player to start (Stiffles). Anyone else presses A on a controller (or Period on the keyboard) to join,
## up to five: 2 Larry, 3 Carl, 4 Belton, 5 Alf. Each has their own view:
##   1 full screen . 2 side by side . 3 one tall + two stacked . 4 a 2 x 2 grid . 5 the grid, with player 5's view
##   as a wobbly blob over the middle of the other four
## Holding Back / Select (Esc, Backspace) leaves: a shotgun pumps, BANG, the character faints and fades away,
## and the views slide round to fill the gap. Stiffles and Larry tag along in solo play
## and step out when unclaimed in local split-screen.

enum State { TITLE, PLAYING, WON }

const LEAVE_HOLD := 1.0
const LAYOUT_TIME := 0.45
const PLAYER_VIEW_PANEL := preload("res://scripts/player_view_panel.gd")
const SEAT_WALLET := preload("res://scripts/seat_wallet_hud.gd")
const STUMP_MORNING := preload("res://scripts/world/stump_morning.gd")
const BLOB_SHADER := """
shader_type canvas_item;
uniform vec4 rim_color : source_color = vec4(1.0, 0.82, 0.2, 1.0);
uniform vec4 push = vec4(0.0);      // how far each corner player has squeezed it: top-left, top-right, bottom-left, bottom-right
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	vec2 n = p / max(r, 0.001);
	vec4 w = vec4(max(0.0, -n.x) * max(0.0, -n.y), max(0.0, n.x) * max(0.0, -n.y),
		max(0.0, -n.x) * max(0.0, n.y), max(0.0, n.x) * max(0.0, n.y)) * 2.0;
	float edge = 0.86 + 0.06 * sin(a * 3.0 + TIME * 1.7) + 0.04 * sin(a * 5.0 - TIME * 2.3) + 0.025 * sin(a * 8.0 + TIME * 3.1);
	edge -= dot(w, push);               // squeezed in where someone's pushing towards the middle
	vec4 c = texture(TEXTURE, UV);
	float inside = 1.0 - smoothstep(edge - 0.015, edge, r);
	float rim = smoothstep(edge - 0.07, edge - 0.02, r) * inside;
	c.rgb = mix(c.rgb, rim_color.rgb, rim * 0.95);
	COLOR = vec4(c.rgb, inside);
}
"""


## Someone playing: which seat, which pet, their camera and their bit of the screen.
class Player:
	var slot := 1
	var pet: Pet
	var cam: PetCamera
	var view: PLAYER_VIEW_PANEL
	var vp: SubViewport
	var compact_shadows := false
	var tag: Label
	var note: Label
	var map_notice: Label
	var wallet_hud
	var map_timer: Tween
	var route_hint: Label
	var pad_notice: Label
	var flash: ColorRect
	var dark: ColorRect             # how dark it is where they are (deep in a tunnel: black), see Passage
	var lines: ColorRect            # anime speed lines when they're going fast
	var impact: ColorRect           # the black-and-white impact frame
	var device := -1                # the pad they use (-1: keyboard only)
	var pad_disconnected := false   # an occupied local seat awaiting explicit pad recovery
	var remote := false             # playing from another device over the network (no split of this screen)
	var react_until := 0.0          # (reaction cut-ins: not too often)
	var def: Dictionary             # who they're playing (Characters)
	var leaving := false
	var hold := 0.0


var state := State.TITLE
var level: MountainLevel
var bubble_world := preload("res://scripts/bubble_world.gd").new()
var stiffles: Pet
var larry: Pet
var players: Array = []         # in seat order
var screens: Control
var blob_mat: ShaderMaterial
var snow: CPUParticles3D
var hud: CanvasLayer
var sfx: AudioStreamPlayer
var honey_label: Label
const INITIAL_HINT_SECONDS := 60.0
var hint_label: Label
var _initial_hint_left := 0.0
var banner: Label
var title_box: Control
const TITLE_SCREEN := preload("res://scripts/cliffside_title.gd")
const TITLE_SAVE_PICKER := preload("res://scripts/title_save_picker.gd")
var _title_save_resolved := false
var _title_host_picker := false
var _title_front: TITLE_SCREEN
var _title_picker: TITLE_SAVE_PICKER
var _title_devices: Array[int] = []
var _title_focus_device := -1
var _title_axis := 0
var _title_axis_x := 0
var _title_loading := false
var _inherited_startup_cover: CanvasLayer # Boot keeps its video alive while Main loads.
var _startup_root_draw_suspended := false
var _root_3d_was_disabled := false
var win_box: Control
var win_label: Label
var _bear_victory_screen := false
var _bear_victory_frozen := {}
var story: Story
var quest_compass = preload("res://scripts/quest_compass.gd").new()
var map_label: Label
var title_cam: Camera3D
var banter: BanterDirector
var narrator: Narrator
var starting := false
var folk: Folk
var weather: Weather
var dressing: Dressing
var updater: Updater
var env: Environment
var sun: DirectionalLight3D
var day: DayCycle
var gold_label: Label
const GOLD_SPOTS := [Vector3(-9.2, 0.1, 2.2), Vector3(37.8, 7.4, 5.2), Vector3(-2.6, 0.1, -9.4), Vector3(0, 1.4, 18.2), Vector3(-29.4, 5.5, 26.2),
	Vector3(17.6, 9.7, -17.4), Vector3(-6, 2.4, -34), Vector3(6, 2.4, -38), Vector3(0, 8.4, -55), Vector3(-9, 8.4, -64)]
var pause: PauseMenu
var exploration_map := ExplorationMap.new()
var _chart_clock := 0.0
var quests: Quests
var touch: TouchControls
var sillypad_seats: Node
const SILLYPAD_SEATS := preload("res://scripts/sillypad_seat_map.gd")
const TITLE_VACANT := -2
var cast: Cast                     # a player's view on their own phone / Steam Deck (SillyPad second screen)
const MOBILE_BUDGET := preload("res://scripts/mobile_play_budget.gd")
const MOBILE_STARTUP_GUARD := preload("res://scripts/mobile_startup_guard.gd")
const MOBILE_RUNTIME_HEALTH := preload("res://scripts/mobile_runtime_health.gd")
var _runtime_health := MOBILE_RUNTIME_HEALTH.new()
var _previous_runtime_notice := ""
const STARTUP_PROGRESS := preload("res://scripts/startup_progress.gd")
const STAGED_TITLE_GATE := preload("res://scripts/startup_title_gate.gd")
var _startup_gate := STAGED_TITLE_GATE.new()
var _startup_status: Label
const AFTER_BUILD := preload("res://scripts/after_build.gd")
const WORLD_BUDGET := preload("res://scripts/world_budget.gd")
var budget: RefCounted
var far_rest = preload("res://scripts/far_rest.gd").new()
var npc_visual_stream = preload("res://scripts/visual_stream.gd").new()
const FRAME_PROFILE = preload("res://scripts/world_frame_profile.gd")
const ENTRY_PROFILE = preload("res://scripts/startup_profile.gd")
var _frame_profile = FRAME_PROFILE.new() if FRAME_PROFILE.enabled() else null
var force_mobile_budget := STREAM_FINE.deck_native_profile()   # same visual budget as the native mobile reference; QA can also opt in
var force_touch := false           # (tests: show the touch controls without a touchscreen)
var loaded := false
# Explicitly injected authoring/host QA, never enabled by a release flag alone.
var world_stream_candidate:Dictionary={}
var world_stream_host:Node
var dungeon_campaign:Node # absent with current EMPTY approved catalog
# Separate explicit selected-mode source QA, later immutable package context.
var world_stream_selection:Dictionary={}
var world_stream_decision:Dictionary={}
var _world_stream_package:RefCounted
var _windows_preview_distribution:=false
var _windows_preview_notice:=""
var _android_preview_distribution:=false
var _android_preview_notice:=""
var _android_interrupted_stage:=""
const STREAM_FINE=preload("res://scripts/visual/how_fine.gd")
const STREAM_PACKAGE=preload("res://scripts/land/cache/package_cache.gd")
const WORLD_STREAM_HOST=preload("res://scripts/world/world_stream_host_candidate.gd")
const LAN_HANDOFF=preload("res://scripts/world/lan_host_handoff.gd")
const STREAM_SELECTION=preload("res://scripts/world/world_stream_title_selection.gd")
const WINDOWS_PREVIEW=preload("res://scripts/world/windows_preview_scope.gd")
const ANDROID_PREVIEW=preload("res://scripts/world/android_preview_scope.gd")
const SPAWN_REGION_INTEREST=preload("res://scripts/world/spawn_region_interest.gd")
var _spawn_region_interest:Dictionary={}
var powerups: Array = []
const REGIONAL_POWER_UPS := preload("res://scripts/regional_power_ups.gd")
const POWER_SPOTS := [Vector3(-7, 0, 0.2), Vector3(7.6, 0, 5), Vector3(3.6, 0, -8), Vector3(-9.6, 0, 8.6), Vector3(10.2, 0, -0.6),
	Vector3(0.4, 1.8, -20), Vector3(4, 8.4, -60), Vector3(4, 8.4, -101)]


## The mountain, built and made cheap to draw. Not in the game yet: safe on any thread.
func _build_world() -> MountainLevel:
	load("res://scripts/world/cold_region_query_qa.gd").reset()
	load("res://scripts/world/bound_fixed_land_qa.gd").reset()
	load("res://scripts/world/lower_slopes.gd").clear_certified_header()
	var streamed:Dictionary=load("res://scripts/world/world_stream_host_candidate.gd").prepare(world_stream_candidate) if not world_stream_candidate.is_empty() else {}
	if not _spawn_region_interest.is_empty():streamed["spawn_interest"]=_spawn_region_interest
	var made: MountainLevel = MountainLevel.new().build(streamed)
	made.set_meta("actual_stream_configured",streamed.has("low") and streamed.has("high"))
	if "--no-budget" not in OS.get_cmdline_user_args():                 # (to compare against)
		budget = WORLD_BUDGET.tidy(made, _mobile_mode())              # merge, split and range it: the same world, far cheaper to draw
	return made


# On Android, constructing rendering/physics nodes on a detached worker
# can cross driver thread boundaries. Retain one world and the same bakes,
# but build each shared phase on the main thread between visible frames.
func _build_world_on_main() -> MountainLevel:
	_android_interrupted_stage=""
	MOBILE_STARTUP_GUARD.begin()
	MOBILE_STARTUP_GUARD.mark("Preparing terrain streaming")
	AFTER_BUILD.hold_main_during_construction(true)
	await get_tree().process_frame
	load("res://scripts/world/cold_region_query_qa.gd").reset()
	load("res://scripts/world/lower_slopes.gd").clear_certified_header()
	load("res://scripts/world/bound_fixed_land_qa.gd").reset()
	if OS.is_debug_build() and not OS.has_feature("template") and "--qa-cold-lowland-query" in OS.get_cmdline_user_args():
		load("res://scripts/world/cold_lowland_far_qa.gd").clear()
	# Explicit native source QA selection identity; not exported or
	# default world authority. Preserve selected Fresh/Continue distinction.
	if OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-world-main" in OS.get_cmdline_user_args() and world_stream_candidate.get("bound_source_qa",false):
		world_stream_candidate["bound_actual_arrival"]=world_stream_decision.get("arrival_mode",world_stream_decision.get("mode",""))
		world_stream_candidate["bound_actual_mode"]=world_stream_decision.get("mode","")
		if load("res://scripts/world/bound_lan_region_qa.gd").selected(self):
			world_stream_candidate["bound_actual_mode"]=world_stream_candidate["bound_actual_arrival"]
		world_stream_candidate["bound_actual_slot"]=world_stream_decision.get("slot_id","")
		world_stream_candidate["bound_actual_save_sha"]=world_stream_decision.get("save_sha256","")
		var review=load("res://scripts/world/native_bound_owner_review.gd")
		if review.requested():
			var context=review.new()
			if context.open(world_stream_candidate,world_stream_decision,world_stream_selection.get("registry",{}),Game):world_stream_candidate["source_native_review_context"]=context
			else:world_stream_candidate.erase("source_native_review_context")
	var streamed:Dictionary=WORLD_STREAM_HOST.prepare(world_stream_candidate) if not world_stream_candidate.is_empty() else {}
	if not _spawn_region_interest.is_empty():streamed["spawn_interest"]=_spawn_region_interest
	var made:=MountainLevel.new()
	await made.build_on_main(streamed,get_tree(),func(label:String):
		if is_instance_valid(_startup_status):_startup_status.text="Preparing "+label+"…")
	made.set_meta("actual_stream_configured",streamed.has("low") and streamed.has("high"))
	MOBILE_STARTUP_GUARD.mark("Optimizing world geometry")
	await get_tree().process_frame
	if "--no-budget" not in OS.get_cmdline_user_args():
		budget=WORLD_BUDGET.tidy(made,_mobile_mode())
	AFTER_BUILD.hold_main_during_construction(false)
	return made


## The same, on a thread of its own, so the film (or the loading goat) keeps moving. Building asks the renderer things
## all the time, and only this thread can answer it. Leave a real frame budget for video decoding/drawing.
func _build_apart(cover: STARTUP_PROGRESS = null) -> MountainLevel:
	var hand := Thread.new()
	get_tree().auto_accept_quit = false                                # (closing the window now: see _leave_mid_build)
	_building_apart = true
	if hand.start(_build_world) != OK:
		_building_apart = false
		get_tree().auto_accept_quit = true
		# Low-resource devices can fail to create a worker. Keep playback smooth
		# rather than blocking the decoder on the synchronous recovery path.
		if is_instance_valid(cover) and cover.film_active():
			await cover.show_phase(0, "Preparing the adventure…")
			await cover.film_over()
		return _build_world()
	var view := get_viewport().get_viewport_rid()
	while hand.is_alive():
		# Early title is an actual rendered menu, not an opaque cover. Keep
		# a real frame budget while it and the video remain interactive.
		var budget_us := 2800 if is_instance_valid(cover) and cover.film_active() else (4500 if startup_world_pending() else 11000)
		var until := Time.get_ticks_usec() + budget_us
		while Time.get_ticks_usec() < until and hand.is_alive():
			RenderingServer.viewport_get_measured_render_time_cpu(view)      # (any question flushes what's waiting)
			OS.delay_usec(60)
		await get_tree().process_frame
	_building_apart = false
	get_tree().auto_accept_quit = true
	return hand.wait_to_finish()


var _building_apart := false
## Closed during the opening film: stop at once. (Nothing's been played yet, so there's nothing to save; and an
## ordinary exit would pull the engine out from under the thread that's still building, which looks like a crash.)
func _leave_mid_build() -> void:
	OS.kill(OS.get_process_id())


# Feature-gated staged title: this shell owns no live adventure actor.
func startup_world_pending() -> bool:
	return _startup_gate.pending()


func has_deferred_startup_join() -> bool:
	return startup_world_pending() and _startup_gate.has_request("join")


func request_title_network_join(address: String) -> bool:
	if not startup_world_pending():
		return net.join(address)
	if net == null or net.mode != NetCoop.Mode.OFF or state != State.TITLE:
		return false
	if not _startup_gate.queue_request("join",{"address":address}):
		return false
	net.status = "Preparing the mountain. Your selected connection will start when it is ready."
	_update_startup_status()
	# A join selected after the ordinary background worker began should
	# release the same redundant title theater as a selected adventure.
	# Recheck the queued request on the deferred call: Back may cancel it.
	if _startup_gate.worker_count>0:
		_release_selected_loading_theater.call_deferred()
	return true


func _release_selected_loading_theater()->bool:
	if not (_startup_gate.has_request("adventure") or _startup_gate.has_request("join")) or not is_instance_valid(_title_front):return false
	_title_front.release_loading_theater()
	return true


func cancel_startup_join() -> bool:
	if not _startup_gate.cancel_join():
		return false
	if net: net.status = "Connection canceled."
	_update_startup_status()
	return true


func _update_startup_status() -> void:
	if not is_instance_valid(_startup_status): return
	_startup_status.visible = startup_world_pending() or ((_windows_preview_distribution or _android_preview_distribution) and state==State.TITLE)
	var message := "Preparing assets • choose an adventure…" if not world_stream_selection.is_empty() and _startup_gate.phase==STAGED_TITLE_GATE.Phase.SHELL else "Building the mountain in the background…"
	if _startup_gate.has_request("adventure"):
		message = "Adventure selected • preparing the mountain…"
	elif _startup_gate.has_request("join"):
		message = "Connection selected • preparing the mountain…"
	if WORLD_STREAM_HOST.package_suppressed_for_session:
		message="Loading the complete world safely • optimization unavailable"
	if _windows_preview_distribution:
		if WORLD_STREAM_HOST.package_suppressed_for_session:
			message="Windows hardware preview • ordinary world fallback"
		elif startup_world_pending():
			message=_windows_preview_notice+"\n"+message
		else:
			message=_windows_preview_notice
	if _android_preview_distribution:
		if WORLD_STREAM_HOST.package_suppressed_for_session:message="Android streaming test • ordinary world fallback\nReason: "+WORLD_STREAM_HOST.package_suppression_reason
		elif startup_world_pending():message=_android_preview_notice+"\n"+message
		else:message=_android_preview_notice
	if state==State.TITLE and not _android_interrupted_stage.is_empty():
		message+="\nLast startup stage: "+_android_interrupted_stage
		_startup_status.show()
	if state==State.TITLE and not _previous_runtime_notice.is_empty():
		message+="\n"+_previous_runtime_notice
		_startup_status.show()
	if state==State.TITLE and not SPAWN_REGION_INTEREST.retry_notice.is_empty():
		message+="\n"+SPAWN_REGION_INTEREST.retry_notice
		_startup_status.show()
	_startup_status.text = message


func _dispatch_startup_request() -> void:
	var queued := _startup_gate.take_request()
	if queued.is_empty(): return
	if queued.kind == "adventure":
		_finish_title_adventure.call_deferred(queued.data)
	elif queued.kind == "join" and state == State.TITLE and net and net.mode == NetCoop.Mode.OFF:
		# The actual selected online panel is still visible: cancel/back
		# clears the pending request before this one-shot dispatch.
		if pause and pause.is_open() and pause.page == "net":
			if world_stream_decision.get("mode")=="lan_guest" and (not is_instance_valid(world_stream_host) or not world_stream_host.selected_dispatch_ready() or not net.configure_guest_presentation(world_stream_host.runtimes,world_stream_host.building_owners,world_stream_host.cave_owners,_world_stream_package)):
				_physical_stream_refused("guest native provider or exact home registry rejected")
				return
			var joined:bool=net.join(str(queued.data.address))
			print("LAN title selected join dispatched=",joined," status=",net.status)
			pause._net_refresh()
		else:
			print("LAN title selected join canceled before dispatch")


func _prepare_staged_shell(cover: STARTUP_PROGRESS) -> void:
	# Shared updater, title theater and LAN discovery exist exactly once.
	if not _windows_preview_distribution and not _android_preview_distribution:
		if updater == null: updater = Updater.new()
		add_child(updater)
		updater.check()
	_screens()
	_hud()
	net = NetCoop.new().setup(self)
	net.host_found.connect(_invite)
	add_child(net)
	pause = PauseMenu.new().setup(self)
	add_child(pause)
	sillypad_seats = SILLYPAD_SEATS.new()
	add_child(sillypad_seats)
	Input.joy_connection_changed.connect(_title_device_changed)
	_title_refresh()
	_startup_status = _label("",18,Color("#ffdf93"))
	hud.add_child(_startup_status)
	_startup_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_startup_status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_startup_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_startup_status.offset_right = -18
	_startup_status.offset_bottom = -8
	_startup_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_update_startup_status()
	if is_instance_valid(cover):
		_title_front.hide()
		_startup_status.hide()
	_startup_gate.shell_ready()
	_reveal_staged_title.call_deferred(cover)


func _reveal_staged_title(cover: STARTUP_PROGRESS) -> void:
	if is_instance_valid(cover):
		await cover.film_over()
		if is_instance_valid(cover):
			cover.hide()
			cover.set_process(false)
			cover.set_process_input(false)
	if not is_instance_valid(_title_front) or state != State.TITLE: return
	await _play_grand_intro()
	if not is_instance_valid(_title_front) or state != State.TITLE: return
	_title_front.show()
	_title_loading = false
	_update_startup_status()
	set_process_input(true)
	_startup_gate.title_visible()
	_resume_lan_host()


## Fallback for a launch that bypasses the startup cover. The ordinary boot
## plays the same owner-approved movie during loading, not twice.
func _play_grand_intro() -> void:
	if DisplayServer.get_name() == "headless" or "--no-film" in OS.get_cmdline_user_args() or not bool(SaveGame.get_setting("intro_film")):
		return
	var film = preload("res://scripts/story/video_intro.gd")
	if Game.has_meta(film.INTRO_SHOWN):
		return
	if not film.available():
		return
	Game.set_meta(film.INTRO_SHOWN, true)
	var player = film.new()
	player.name = "GrandOpeningTrailer"
	add_child(player)
	var holds_voice: bool = is_instance_valid(narrator) and narrator.claim_opening_voice(player)
	player.play()
	await player.finished
	if holds_voice and is_instance_valid(narrator):
		narrator.release_opening_voice(player)


func _physical_stream_refused(reason:String)->void:
	push_error("World stream refused: "+reason)
	MOBILE_STARTUP_GUARD.mark("Stream refused: "+reason)
	if not is_instance_valid(_world_stream_package):return # source QA reports actual blocker
	if "--cache-release-smoke" in OS.get_cmdline_user_args():
		get_tree().quit(1)
		return
	WORLD_STREAM_HOST.package_suppressed_for_session=true
	WORLD_STREAM_HOST.package_suppression_reason=reason
	# Exceptional native mismatch: no actors or save have been dispatched.
	# Normal supported or unsupported mode always builds exactly once.
	get_tree().reload_current_scene.call_deferred()

func _ready() -> void:
	if OS.get_name() in ["Windows","Linux"]:
		var auto_ai=preload("res://scripts/story/child_ai_setup_auto.gd").new().setup(SaveGame.get_setting,SaveGame.set_setting)
		add_child(auto_ai)
	_previous_runtime_notice=_runtime_health.previous_notice()
	if not _previous_runtime_notice.is_empty():print("ANDROID PREVIOUS RUNTIME HEALTH ",JSON.stringify(_runtime_health.previous_sample()))
	_windows_preview_distribution=WINDOWS_PREVIEW.requested() or WINDOWS_PREVIEW.distribution_hint()
	if _windows_preview_distribution:
		_windows_preview_notice="Windows streaming hardware test • provisional, not fully verified" if WINDOWS_PREVIEW.requested() else "Windows hardware preview • ordinary launch; use the preview launcher"
	_android_preview_distribution=ANDROID_PREVIEW.requested() or ANDROID_PREVIEW.distribution_hint()
	if _android_preview_distribution:
		_android_preview_notice="Android streaming hardware test • provisional, not device-verified" if ANDROID_PREVIEW.requested() else "Android streaming preview • ordinary launch (profile unsupported)"
	_android_interrupted_stage=MOBILE_STARTUP_GUARD.previous_stage()

	var packaged:=STREAM_PACKAGE.requested() and OS.has_feature("template") and not "--no-thread" in OS.get_cmdline_user_args()
	# Source/editor launches are intentionally not required to have a pack.
	# The exceptional native refusal already logs its own reason before
	# reloading the scene; do not emit a second startup fallback on reload.
	if OS.has_feature("template") and not packaged and not WORLD_STREAM_HOST.package_suppressed_for_session:
		STREAM_PACKAGE.report_startup_fallback("--no-thread disables packaged streaming" if "--no-thread" in OS.get_cmdline_user_args() else STREAM_PACKAGE.request_absence_reason())
	var spawn_local:=SPAWN_REGION_INTEREST.production_enabled(OS.get_cmdline_user_args(),OS.has_feature("template"),DisplayServer.get_name()!="headless")
	var staged := ("--staged-title-startup" in OS.get_cmdline_user_args() or packaged or spawn_local) and "--no-thread" not in OS.get_cmdline_user_args()
	if staged:
		_startup_gate.enable()
		_title_loading = true
		set_process(false)
		set_process_input(false)
		# Prevent title settings from mutating worker-owned material registries.
		SaveGame.load_settings()
		SaveGame.defer_world_graphics(true)
	var boot_cover := _inherited_startup_cover as STARTUP_PROGRESS
	if DisplayServer.get_name() != "headless" or boot_cover != null:
		_title_loading = true
		set_process(false)
		set_process_input(false)
		# Avoid drawing the whole world behind the opaque loading panel.
		_root_3d_was_disabled = get_viewport().disable_3d
		get_viewport().disable_3d = true
		_startup_root_draw_suspended = true
		SaveGame.load_settings()
		SaveGame.apply_settings(false)
		if boot_cover == null:
			boot_cover = STARTUP_PROGRESS.new()
			add_child(boot_cover)
			if not "--no-thread" in OS.get_cmdline_user_args():
				boot_cover.roll_film() # Direct Main reloads still use the same one-time policy.
				await boot_cover.first_film_frame()
		await boot_cover.show_phase(0, "Building the mountain…")
	# Android Auto normally resolves to plain at material construction. The
	# immutable preview must use that exact effective profile before its
	# worker starts, not the pre-application sentinel handheld=-1.
	if GameGraphics.deck_native_profile() or _android_preview_distribution or (OS.has_feature("template") and OS.get_name()=="Android" and OS.has_feature("android_portable_stream")):
		GameGraphics.material_settings(int(SaveGame.get_setting("material_quality")))
	get_tree().root.theme = UiTheme.make()                              # one look for every menu and panel
	Game.reset()
	_environment()
	add_child(SnowFx.new())                                        # footprints, puffs, breath
	if staged:
		_prepare_staged_shell(boot_cover)
		if packaged and not WORLD_STREAM_HOST.package_suppressed_for_session:
			# Immutable package verification overlaps the interactive title.
			# No source scan or actual owner scene is constructed yet.
			var candidate=load("res://scripts/world/verified_world_stream_package.gd").new()
			var worker:=Thread.new()
			var lite:=STREAM_FINE.lite;var plain:=STREAM_FINE.plain_materials();var handheld:=STREAM_FINE.handheld
			_building_apart=true
			get_tree().auto_accept_quit=false
			if MOBILE_STARTUP_GUARD.enabled():
				await get_tree().process_frame
				if candidate.open(lite,plain,handheld):_world_stream_package=candidate
			elif worker.start(func():return candidate.open(lite,plain,handheld))==OK:
				while worker.is_alive():await get_tree().process_frame
				if worker.wait_to_finish():
					_world_stream_package=candidate
			_building_apart=false
			get_tree().auto_accept_quit=true
			if not is_instance_valid(_world_stream_package):
				STREAM_PACKAGE.report_startup_fallback(candidate.error if not candidate.error.is_empty() else "package verification worker could not start")
			if _windows_preview_distribution and WINDOWS_PREVIEW.requested():
				_windows_preview_notice="Windows streaming hardware test • validating native startup" if is_instance_valid(_world_stream_package) and _world_stream_package.windows_preview_active() else "Windows hardware preview refused • ordinary world fallback"
				_update_startup_status()
			if _android_preview_distribution and ANDROID_PREVIEW.requested():
				_android_preview_notice="Android streaming test • validating native startup" if is_instance_valid(_world_stream_package) and _world_stream_package.android_preview_active() else "Android streaming preview refused • ordinary world fallback"
				_update_startup_status()
			if is_instance_valid(_world_stream_package):
				var current_quality:int=int(SaveGame.get_setting("material_quality"))
				if _world_stream_package.needs_desktop_full_resolution(current_quality):
					GameGraphics.material_settings(current_quality)
				world_stream_selection={"registry":_world_stream_package.registry(),"verified":true}
				world_stream_candidate=_world_stream_package.base_config()
				_update_startup_status()
				var smoke=load("res://scripts/qa/packaged_release_smoke_selection.gd")
				if smoke.requested():
					if not await smoke.new().select(self,_world_stream_package):
						get_tree().quit(1)
						return
				while not _startup_gate.has_request():await get_tree().process_frame
				var quality:int=SaveGame.get_setting("material_quality")
				var desired_plain:bool=GameGraphics.material_light(quality)
				if _world_stream_package.profile_compatible(STREAM_FINE.lite,desired_plain,int(desired_plain)):
					world_stream_decision=_world_stream_package.selection(_startup_gate.peek_request(),Game)
				else:world_stream_decision={"stream":false,"reason":"unsupported_selected_material_profile","config":{}}
				world_stream_candidate=world_stream_decision.config
				if _windows_preview_distribution and not world_stream_decision.get("stream",false):
					_windows_preview_notice="Windows hardware preview • selected mode/profile uses ordinary world"
					_update_startup_status()
				if _android_preview_distribution and not world_stream_decision.get("stream",false):
					_android_preview_notice="Android streaming preview • selected mode/profile uses ordinary world"
					_update_startup_status()
				print("WORLD STREAM PACKAGED TITLE decision ",world_stream_decision.get("reason","")," partial=",world_stream_decision.get("stream",false))
		# World/scene construction waits for the actual selected request
		# only in the explicit verified profile path. Unsupported save/LAN
		# then takes the ordinary one-build path before any partial nodes.
		if not packaged and "--experimental-world-stream-select" in OS.get_cmdline_user_args() and not world_stream_selection.is_empty():
			while not _startup_gate.has_request():
				await get_tree().process_frame
			if OS.is_debug_build() and not OS.has_feature("template") and world_stream_selection.get("source_qa_only",false) and world_stream_candidate.get("bound_source_qa",false) and world_stream_candidate.get("verified_package")==null:
				var mine_source=load("res://scripts/world/bound_mine_owner_qa.gd")
				if mine_source.allowed():
					var extended:Dictionary=mine_source.supplement_registry(world_stream_selection.registry)
					if not extended.is_empty():world_stream_selection.registry=extended
			world_stream_decision=STREAM_SELECTION.decide(_startup_gate.peek_request(),world_stream_selection.certificate,world_stream_selection.registry,world_stream_candidate,Game,world_stream_selection.get("verified",false))
			world_stream_candidate=world_stream_decision.config
			print("WORLD STREAM TITLE decision ",world_stream_decision.get("reason","")," partial=",world_stream_decision.get("stream",false))
		if spawn_local:
			while not _startup_gate.has_request():await get_tree().process_frame
		# A selected adventure OR connection no longer needs the heavy 3D
		# title world. Release it before detached construction/registration
		# without changing the single build or selected request dispatch.
		if _release_selected_loading_theater():
			await get_tree().process_frame
			await get_tree().process_frame
		_startup_gate.start_build()
	# Do not invalidate the complete-world sealed checkpoint census. A new
	# native-authored registry identifies the three exact deferred site keys.
	if world_stream_decision.get("stream",false) and is_instance_valid(_world_stream_package) and SPAWN_REGION_INTEREST.certified_site_keys(_world_stream_package.registry()).is_empty():spawn_local=false
	_spawn_region_interest=SPAWN_REGION_INTEREST.select(world_stream_decision,_startup_gate.peek_request() if staged else {},spawn_local,Game,_mobile_mode())
	if MOBILE_STARTUP_GUARD.enabled():
		level = await _build_world_on_main()
	elif (is_instance_valid(boot_cover) or staged) and not "--no-thread" in OS.get_cmdline_user_args():
		level = await _build_apart(boot_cover) # Real mountain construction overlaps the movie.
	else:
		level = _build_world()
	if staged: _startup_gate.finish_build()
	# Registering thousands of already-built nodes and physics bodies must be done on
	# the main thread. It can block a frame for seconds on handhelds. Don't interrupt
	# playback with that synchronous subtree join; the expensive resource + mountain
	# construction above has already been real background work during the film.
	if is_instance_valid(boot_cover) and boot_cover.film_active():
		await boot_cover.show_phase(1, "Mountain built • preparing the adventure…")
		await boot_cover.film_over()
	var handover = ENTRY_PROFILE.begin("handover",_frame_profile != null)
	if staged: _startup_gate.registration_start()
	MOBILE_STARTUP_GUARD.mark("Registering mountain scene")
	add_child(level)
	handover.mark("register level")
	if not world_stream_candidate.is_empty() and not level.get_meta("actual_stream_configured",false):
		# Immutable preflight rejected before any partial provider was constructed.
		world_stream_candidate={}
		world_stream_decision={"stream":false,"reason":"physical_preflight_ordinary_fallback","config":{}}
		_world_stream_package=null
		if _windows_preview_distribution:
			_windows_preview_notice="Windows hardware preview • native preflight rejected, ordinary world"
			_update_startup_status()
		if _android_preview_distribution:
			_android_preview_notice="Android streaming preview • native preflight rejected, ordinary world"
			_update_startup_status()
	if not world_stream_candidate.is_empty():
		MOBILE_STARTUP_GUARD.mark("Verifying physical world owners")
		var h=WORLD_STREAM_HOST.new()
		h.verified_package=_world_stream_package
		h.review_context=world_stream_candidate.get("source_native_review_context")
		if h.setup(level):
			world_stream_host=h;add_child(h)
			h.selected_decision=world_stream_decision
			MOBILE_STARTUP_GUARD.mark("Waiting for physical world certification")
			for frame in 900:
				if h.initial_ready():break
				await get_tree().physics_frame
			if not h.initial_ready():
				_physical_stream_refused("initial native provider certification: "+h.initial_blocker)
				return
			h.admit()
			if _windows_preview_distribution:
				_windows_preview_notice="Windows streaming hardware test • native startup passed, provisional"
				_update_startup_status()
			if _android_preview_distribution:
				_android_preview_notice="Android streaming test • native startup passed, provisional"
				_update_startup_status()
		else:
			var reason: String=h.setup_failure
			h.free()
			_physical_stream_refused("actual owner census: "+reason)
			return
	handover.mark("stream setup and certification including waits")
	if staged: _watch_photo_view(get_viewport())
	AFTER_BUILD.run()
	handover.mark("after-build callbacks")
	if not staged and is_instance_valid(boot_cover):
		await boot_cover.show_phase(1, "Preparing the players…")
	if level.shrine and level.shrine.courtyard != Vector3.ZERO:
		exploration_map.set_anchor("medusa_shrine", level.shrine.courtyard)
	if level.valley:
		exploration_map.set_anchor("bee_cave", Valley.MOUTH + Vector3(0, 0, 0.6))
	MOBILE_STARTUP_GUARD.mark("Creating initial heroes")
	stiffles = _pet(Characters.of(1), Vector3(1.6, 0.6, 4.0))
	larry = _pet(Characters.of(2), Vector3(-1.6, 0.6, 4.0))
	stiffles.friend = larry
	larry.friend = stiffles
	if boot_cover:
		_set_frozen(true)
	handover.mark("hero creation including cover wait")
	level.campfires[0].light_up()
	Game.set_checkpoint(level.campfires[0].checkpoint_position())
	var excluded_harbor_sites:Array=level.passenger_network.cold_checkpoint_sites() if is_instance_valid(level.passenger_network) else []
	var sky_city=level.high.get_node_or_null("Three Lantern City")
	if is_instance_valid(sky_city):excluded_harbor_sites.append_array(sky_city.cold_checkpoint_sites())
	if is_instance_valid(level.ridge):excluded_harbor_sites.append_array(level.ridge.cold_checkpoint_sites())
	if is_instance_valid(level.farm):excluded_harbor_sites.append_array(level.farm.cold_checkpoint_sites())
	if is_instance_valid(level.canyon):excluded_harbor_sites.append_array(level.canyon.cold_checkpoint_sites())
	if is_instance_valid(world_stream_host) and is_instance_valid(world_stream_host.cold_named_checkpoint_qa):
		excluded_harbor_sites.append_array(world_stream_host.cold_named_checkpoint_qa.cold_ids())
	if is_instance_valid(level.valley) and is_instance_valid(level.valley.cold_bog_qa):excluded_harbor_sites.append_array(level.valley.cold_bog_qa.cold_ids())
	if is_instance_valid(level.valley) and is_instance_valid(level.valley.cold_jade_qa):excluded_harbor_sites.append_array(level.valley.cold_jade_qa.cold_ids())
	if is_instance_valid(world_stream_host) and is_instance_valid(world_stream_host.cold_fixed_high_qa):excluded_harbor_sites.append_array(world_stream_host.cold_fixed_high_qa.cold_ids())
	if is_instance_valid(world_stream_host) and is_instance_valid(world_stream_host.cold_mine_qa):excluded_harbor_sites.append_array(world_stream_host.cold_mine_qa.cold_ids())
	preload("res://scripts/upper_route_checkpoints.gd").install(level,[],excluded_harbor_sites)
	add_child(bubble_world)
	bubble_world.setup(self)
	sfx = AudioStreamPlayer.new()
	add_child(sfx)
	banter = BanterDirector.new().setup(self)                      # chatter, comments, reactions
	add_child(banter)
	if not staged: _screens()
	_snow()
	if not staged: _hud()
	if not staged and is_instance_valid(boot_cover):
		# Pause both the cinematic and its own viewport/music while covered.
		_title_front.hide()
		await boot_cover.show_phase(2, "Setting up towns and trails…")
	handover.mark("checkpoints screens and UI including cover wait")
	narrator = Narrator.new().setup(self, hud)                      # the big storybook voice
	narrator.process_mode = Node.PROCESS_MODE_ALWAYS                 # (he talks over the pause menu too)
	add_child(narrator)
	day = DayCycle.new().setup(self, hud)                           # the midnight sun: it never quite sets
	add_child(day)
	for p in [stiffles, larry]:
		p.event.connect(narrator.on_event.bind(p))
	MOBILE_STARTUP_GUARD.mark("Creating town residents")
	folk = Folk.new().setup(self)                                    # everybody else on the mountain
	add_child(folk)
	handover.mark("day and residents")
	add_child(preload("res://scripts/story/marty_disturbance_runtime.gd").new().setup(self))
	quests = Quests.new().setup(self)                                # odd jobs for gold (scripts/quests.gd)
	add_child(quests)
	story = Story.new().setup(self)                                  # the map, the cave, the bear
	add_child(story)
	story.build()
	add_child(quest_compass.setup(self))
	story.map_changed.connect(func(n): if map_label: map_label.text = "Map  %d / %d" % [n, Story.PIECES])
	MOBILE_STARTUP_GUARD.mark("Decorating roads and settlements")
	handover.mark("quests and story")
	dressing = Dressing.new().build(self)                           # the kit packs' furniture, round the mountain
	add_child(dressing)
	dressing.lay()
	if budget:
		WORLD_BUDGET.tidy(dressing, _mobile_mode())
	handover.mark("dressing")
	weather = Weather.new().setup(self)                             # Medusa changes it, for gold
	add_child(weather)
	if level.get("gloom") and level.gloom.ferry:
		level.gloom.ferry.main = self                               # (Mount Gloom's dolphin, up to the Bear)
	if level.ridge and level.ridge.ferry:
		level.ridge.ferry.main = self                               # (the dolphin ferry needs to know who's riding)
	if level.passenger_network:
		level.passenger_network.activate(self)
	if not staged:
		if not _windows_preview_distribution and not _android_preview_distribution and updater == null:
			updater = Updater.new()                                     # GitHub stable releases; Play handles Android store installs
		if is_instance_valid(updater):
			add_child(updater)
			updater.check()
		net = NetCoop.new().setup(self)                                 # playing together over the network
		net.host_found.connect(_invite)
		add_child(net)
	for at in GOLD_SPOTS:
		add_child(GoldNugget.new().build(at))
	var spots: Array = POWER_SPOTS.duplicate()                       # jui jui: where the wind drops them
	for b in level.jui.bushes:                                      # (and round the bushes, of course)
		var by: Vector3 = b + Vector3(2.2, 0, 1.4); by.y = level.terrain.ground_y(by.x, by.z); spots.append(by)
	for i in spots.size():
		var pu := PowerUp.new().build(spots[i], self)
		add_child(pu)
		powerups.append(pu)
		if i % 2 == 1:                                              # half are lying about already; the rest
			pu.visible = false                                      # come down on the wind, by and by
			pu.monitoring = false
			pu.gone_until = randf_range(8.0, 70.0)
	REGIONAL_POWER_UPS.install(self)
	level.jui.activate(self) # local regional grove/berry leases after original pickups
	level.flock.targets.append_array([stiffles, larry])             # a bird to the head, now and then
	level.summit.reached.connect(_check_summit)
	Game.honey_changed.connect(func(_c, _t): _update_wallet_labels())
	Game.seat_checkpoint_changed.connect(_checkpoint_notice)
	level.ice.smashed.connect(func(): _flash("SMASH!"); narrator.beat("smash"))
	honey_label.text = "Honey  0 / %d" % Game.honey_total
	Game.gold_changed.connect(func(_c): _update_wallet_labels())
	gold_label.text = "Gold  0"
	handover.mark("transport and pickups")
	if not staged: SaveGame.load_settings()
	# Deferred texture/refraction registries are safe only after worker join.
	if staged: SaveGame.defer_world_graphics(false)
	SaveGame.apply_settings()
	add_to_group(GameGraphics.HOST_GROUP)
	apply_graphics_settings()
	narrator.speak = narrator.speak and SaveGame.get_setting("narrator")
	handover.mark("graphics settings")
	preload("res://scripts/visual/far_lamps.gd").tidy(self)          # (lamps far off don't take the place of the ones round you)
	handover.mark("lamp distances")
	if not staged:
		pause = PauseMenu.new().setup(self)
		add_child(pause)
	touch = TouchControls.new().setup(self)                         # phones and tablets with no controller
	add_child(touch)
	MOBILE_STARTUP_GUARD.mark("Setting up cast and quest actors")
	cast = Cast.new().setup(self)
	add_child(cast)
	if not staged:
		sillypad_seats = SILLYPAD_SEATS.new()
		add_child(sillypad_seats)
	exploration_map.register_landmarks(level)
	# Cold source-only checkpoint geometry must not erase an already
	# discovered public atlas destination on Continue. This is the exact
	# prior native surveyed fire world anchor, not a live checkpoint pad.
	if is_instance_valid(world_stream_host) and is_instance_valid(world_stream_host.cold_named_checkpoint_qa):
		for id in world_stream_host.cold_named_checkpoint_qa.rows:
			if id in ["monk_forest","great_wall_lakeshore","great_wall_play_shore"]:
				exploration_map._register_arrival(id,world_stream_host.cold_named_checkpoint_qa.rows[id].center-Vector3.UP*.5)
	# One P1-local narrator daughter; exact motion asset gate.
	load("res://scripts/narrator_daughter.gd").install(self)
	# Local-only deterministic snow encounters; all world terrain, seats' controls,
	# checkpoint registry, dressing and atlas anchors have been assembled.
	add_child(preload("res://scripts/snow_enemy_encounters.gd").new().setup(self))
	add_child(preload("res://scripts/rare_gold_director.gd").new().setup(self))
	# Jinx is fail-closed until the owner-supplied, verified animated asset is enabled.
	if FileAccess.file_exists("res://assets/models/folk/jinx/jinx_sprite_manifest.json") or (FileAccess.file_exists("res://assets/models/folk/jinx/jinx_manifest.json") and ResourceLoader.exists("res://assets/models/folk/jinx/jinx.glb")):
		load("res://scripts/world/jinx_encounter_service.gd").install(self)
	# Dedicated one-off story director; local chapter authority stays separate
	# from the reusable snow zones and never enrolls at ordinary world boot.
	add_child(preload("res://scripts/opening_story_ambush.gd").new().configure(self))
	load("res://scripts/opening_story_cast.gd").install(self)
	add_child(preload("res://scripts/story/opening_cinematics.gd").new().setup(self, Game))
	add_child(preload("res://scripts/ambient/regional_ambience.gd").new().setup(self))
	if not staged and is_instance_valid(boot_cover):
		await boot_cover.show_phase(3, "Checking adventures…")
	# Keep this world pristine until an explicit save choice is made.
	# Loading at boot and rebuilding it a second time used twice the work.
	loaded = false
	if not staged: Input.joy_connection_changed.connect(_title_device_changed)
	_title_refresh()
	_set_frozen(true)
	handover.mark("cast directors and title")
	far_rest.gather(level)
	handover.mark("rest gather")
	far_rest.tick(self,0.0,true)
	npc_visual_stream.tick(self,0.0,true)
	handover.mark("initial rest and stream")
	if staged:
		# Give deferred physics and checkpoint surveys their actual frames,
		# while retaining the same already-built mountain.
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().process_frame
		if is_instance_valid(boot_cover):
			if not MOBILE_STARTUP_GUARD.enabled() and not Game.has_meta(STARTUP_PROGRESS.WARMED) and "--skip-shader-warmup" not in OS.get_cmdline_user_args():
				var drawn := await boot_cover.draw_material_sample(get_viewport(),[Terrain.material(),Mats.wood(),Mats.lantern_paper()])
				if drawn: Game.set_meta(STARTUP_PROGRESS.WARMED,true)
			boot_cover.queue_free()
		_inherited_startup_cover = null
		handover.mark("physics frames and shader warmup")
		_startup_gate.mark_ready()
		_update_startup_status()
		set_process(true)
		_refresh_menu_pause()
		_dispatch_startup_request()
	elif is_instance_valid(boot_cover):
		if not MOBILE_STARTUP_GUARD.enabled() and not Game.has_meta(STARTUP_PROGRESS.WARMED) and "--skip-shader-warmup" not in OS.get_cmdline_user_args():
			await boot_cover.show_phase(4, "Preparing nearby graphics…")
			var drawn := await boot_cover.draw_material_sample(get_viewport(), [Terrain.material(), Mats.wood(), Mats.lantern_paper()])
			if drawn:
				Game.set_meta(STARTUP_PROGRESS.WARMED, true)
		await boot_cover.show_phase(5, "Ready")
		await boot_cover.film_over() # Only reveal the title when BOTH the game and the chosen film are ready.
		boot_cover.queue_free()
		_inherited_startup_cover = null
		await _play_grand_intro()
		_title_loading = false
		_title_front.show()
		set_process(true)
		set_process_input(true)
	if not staged: _resume_lan_host()
	if DisplayServer.get_name() == "headless" and "--cache-release-smoke" in OS.get_cmdline_user_args():
		await load("res://scripts/qa/packaged_release_smoke.gd").new().run(self)


func _restore_root_3d() -> void:
	if _startup_root_draw_suspended:
		get_viewport().disable_3d = _root_3d_was_disabled
		_startup_root_draw_suspended = false


func _exit_tree() -> void:
	if _frame_profile != null: _frame_profile.close()
	_stream_remote_restoring.clear()
	_runtime_health.finish()
	_restore_root_3d()


func _mobile_mode() -> bool:
	return OS.has_feature("android") or force_mobile_budget


## Android's Back button (and B on many pads, which Android turns into Back): the pause menu, never "quit".
func _notification(what: int) -> void:
	# These two Main-owned gameplay nodes are allocated before the staged
	# title but enter the scene only when the adventure is constructed.
	# A title quit/refusal must release exactly the unattached instances;
	# normal attached children remain owned by their scene tree.
	if what == NOTIFICATION_PREDELETE:
		for owned in [bubble_world,quest_compass]:
			if is_instance_valid(owned) and owned.get_parent()==null:owned.free()
		return
	if _runtime_health!=null:
		if what == NOTIFICATION_APPLICATION_PAUSED:_runtime_health.suspend()
		elif what == NOTIFICATION_APPLICATION_RESUMED:_runtime_health.resume()
		elif what == NOTIFICATION_WM_CLOSE_REQUEST:_runtime_health.finish()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _building_apart:
		_leave_mid_build()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and pause:
		# Android may mirror the *same actual B* as a device-less Back.
		# Dungeon-owned B wins only when the actual P1 edge is present;
		# ordinary platform Back without an interact edge still opens pause.
		if state==State.PLAYING and is_instance_valid(dungeon_campaign) and player(1)!=null and dungeon_campaign.consumes_independent_edge(player(1).pet):return
		if state==State.PLAYING and not local_split_menu_mode() and is_instance_valid(_ferry_fare_gate) and _ferry_fare_gate.consume_back(1):return
		# Android can mirror a controller B press as this device-less Back
		# notification. Only the actual per-device event may navigate a
		# split-screen menu; touch still has its own pause controls.
		if local_split_menu_mode():
			return
		if state == State.TITLE and is_instance_valid(_title_picker) and _title_picker.visible:
			_title_picker.dismiss()
			return
		var menu := menu_for(1)
		if menu:
			menu._back()
		elif state == State.PLAYING:
			open_menu(1)


func is_playing() -> bool:
	return state == State.PLAYING


func _pet(def: Dictionary, at: Vector3) -> Pet:
	var p := Pet.new()
	p.setup(def, "p1_")
	p.checkpoint_contact.connect(bubble_world.contact.bind(p))
	p.position = at
	p.controlled = false
	add_child(p)
	for pl in players:
		pl.cam.arm.add_excluded_object(p.get_rid())
	if narrator:
		p.event.connect(narrator.on_event.bind(p))
	p.event.connect(func(k): if k == "knocked_hard": impact(p.global_position))   # a big hit: impact frame
	p.event.connect(func(k): _react_to(p, k))
	p.event.connect(func(k): if folk: folk.witness(p, k))            # (Officer Brock passes comment)
	if is_instance_valid(dungeon_campaign):dungeon_campaign.attach_pet(p)
	return p


func all_pets() -> Array:
	var out: Array = []
	for hero: Pet in [stiffles, larry]:
		if is_instance_valid(hero) and not hero.roster_dormant:
			out.append(hero)
	for p in extra_pets:
		if is_instance_valid(p) and not out.has(p):
			out.append(p)
	for pl in players:
		if not out.has(pl.pet):
			out.append(pl.pet)
	return out


# ------------------------------------------------------------------ joining and leaving

## Start playing: player 1 (Stiffles) on [device]; then [extra] more join (tests, and quick starts).
func start(extra = 0, device := 0, lobby: Array = []) -> void:
	if startup_world_pending():
		push_warning("Direct start deferred until the prepared world is registered.")
		return
	var views_profile = ENTRY_PROFILE.begin("player start",_frame_profile != null)
	if extra is bool:
		extra = 1 if extra else 0
	if state != State.PLAYING:
		_initial_hint_left = INITIAL_HINT_SECONDS
		# Compatibility for direct programmatic starts (the explicit title
		# path resolves its selected slot before reaching this method).
		if not _title_save_resolved:
			loaded = SaveGame.load_into(self)
			_title_save_resolved = true
	state = State.PLAYING
	narrator.beat("start")                                         # the story starts before anyone joins
	starting = true
	if is_instance_valid(title_box):
		title_box.hide()
		title_box.queue_free()
		title_box = null
		_title_front = null
	if is_instance_valid(_title_picker):
		_title_picker.queue_free()
		_title_picker = null
	title_cam.current = false
	# The title has its own 3D theater. Resume the campaign viewport only for play.
	_restore_root_3d()
	_set_frozen(false)
	_record_mobile_entry_stage("Creating player views")
	views_profile.mark("prepare world and root viewport")
	join(1, device)
	for i in range(1, mini(lobby.size(), Characters.MAX_PLAYERS)):
		if int(lobby[i]) != TITLE_VACANT:
			join(i + 1, int(lobby[i]))
	for i in int(extra):
		join(players.size() + 1, 100 + i)                       # pretend controllers
	_flash("Welcome back! Picking up where you left off." if loaded else "Climb to the summit!")
	if loaded:
		for pl in players:
			pl.pet.global_position = Game.checkpoint_spawn_for(pl.slot)
		# Certified streamed Continue must retain its original authenticated
		# companion position. Ordinary resident Continue uses the current
		# surveyed primary pad (including historical moved-fire aliases).
		var buddy_at: Vector3 = Game.checkpoint + Vector3(-1.5,0.5,1.98) if world_stream_decision.get("stream",false) else preload("res://scripts/world/ordinary_save_companion_arrival.gd").position(Game)
		var selected_buddy:Dictionary=world_stream_decision.get("companion",{})
		var native_source_pad:bool=OS.is_debug_build() and not OS.has_feature("template") and "--qa-bound-world-main" in OS.get_cmdline_user_args() and world_stream_decision.get("stream",false) and not is_instance_valid(_world_stream_package) and selected_buddy.get("reason")=="actual original surveyed solo companion pad"
		var native_certified_pad:bool=OS.has_feature("template") and is_instance_valid(_world_stream_package) and _world_stream_package.claims_bound_split() and is_instance_valid(world_stream_host) and world_stream_host.admitted and world_stream_decision.get("stream",false) and selected_buddy.get("reason")=="actual original surveyed solo companion pad" and players.size()==1 and selected_buddy.get("pad_index")==2
		if native_source_pad or native_certified_pad:buddy_at=selected_buddy.at
		for p in all_pets():
			if not _owned(p) and not p.roster_dormant:
				p.global_position = buddy_at
				if not world_stream_decision.get("stream",false) or native_source_pad or native_certified_pad:
					p.velocity = Vector3.ZERO
					p.reset_physics_interpolation()
	starting = false
	_record_mobile_entry_stage("Player views created")
	views_profile.mark("join players and position cameras")
	far_rest.tick(self,0.0,true)
	views_profile.mark("first active rest survey")
	# Mount secluded rooms only in the full resident local campaign. A
	# streamed or guest/host game must have real room replication first.
	if not guest and not is_instance_valid(get_node_or_null("DungeonSurfaceOwner")) and preload("res://scripts/dungeons/dungeon_surface_owner.gd").deployment_allowed(self):
		preload("res://scripts/dungeons/dungeon_surface_owner.gd").install(self)
	views_profile.mark("room setup")
	# On mobile, do not overlap background NPC asset decoding with allocation
	# of the first gameplay render targets. Actor bodies and all gameplay
	# authority are already resident; only optional streamed visuals wait.
	if _startup_visual_stream_ready():npc_visual_stream.tick(self,0.0,true)
	views_profile.mark("first visual requests")
	if _mobile_mode() or GameGraphics.steam_deck():
		_mobile_title_weather()
	if MOBILE_STARTUP_GUARD.enabled():
		MOBILE_STARTUP_GUARD.mark("Waiting for first live player frames")
		_finish_mobile_startup.call_deferred()

func _startup_visual_stream_ready()->bool:
	return not (_mobile_mode() and MOBILE_STARTUP_GUARD._active and state==State.PLAYING)

func _record_mobile_entry_stage(stage:String)->void:
	MOBILE_STARTUP_GUARD.mark(stage)
	_runtime_health.mark_stage(stage)

func _finish_mobile_startup() -> void:
	# Wait for the selected player frames and, on a real display, the next
	# renderer draw signal. Headless has no display frame.
	for frame in range(3):await get_tree().process_frame
	if DisplayServer.get_name()!="headless":
		MOBILE_STARTUP_GUARD.mark("Waiting for player render")
		await RenderingServer.frame_post_draw
	if state==State.PLAYING and not players.is_empty():
		var morning_live:=is_instance_valid(get_node_or_null("StumpMorning"))
		_runtime_health.mark_stage("Opening: first live player frames" if morning_live else "First live player frames")
		MOBILE_STARTUP_GUARD.complete()



# ------------------------------------------------------------------ network play (see NetCoop)

var net: NetCoop
func _update_wallet_labels() -> void:
	var slot := net.my_slot if guest and net else 1
	if is_instance_valid(honey_label):
		honey_label.text = "Honey  %d" % Game.honey_for(slot)
	if is_instance_valid(gold_label):
		gold_label.text = "Gold  %d" % Game.gold_for(slot)
	# The existing global HUD is P1's, not a shared stash.
	if is_instance_valid(honey_label) and not guest and players.size()>1: honey_label.text = "P1  "+honey_label.text
	if is_instance_valid(gold_label) and not guest and players.size()>1: gold_label.text = "P1  "+gold_label.text
	# The existing counters now belong to each rendered player view.
	for label in [honey_label,gold_label,map_label]:
		if is_instance_valid(label): label.visible = players.is_empty()
	for pl in players:
		if is_instance_valid(pl.wallet_hud): pl.wallet_hud.set_seat(net.my_slot if guest and net else pl.slot, guest)

var guest := false                  # this game's showing someone else's world (joined over the network)
const HONEY_SWAP := preload("res://scripts/props/honey_swap.gd")
const UI_FEEDBACK := preload("res://scripts/ui_feedback.gd")
var extra_pets: Array = []          # (guest) pets for the host's other players

## We've joined a game on another device: from now on this world is a puppet show of theirs, and we're
## the pet called [char_name] in it.
func become_guest(char_name: String) -> void:
	guest = true
	if folk:
		for n in folk.all:
			if is_instance_valid(n) and not n.lan_identity.is_empty():n.puppet=true;n.visible=false
	Game.restore_wallets({})
	if state == State.TITLE:
		# A title join has exactly one local seat. Joining never opens a local
		# save picker or writes the host's progress into this device's save.
		if pause.is_open():
			pause.close()
		loaded = false
		_title_save_resolved = true # never apply a local adventure to a remote guest
		start(0, _title_menu_device() if _title_menu_device()>=0 else _resolved_title_devices()[0])

	_sidekicks()
	if level and level.town_ext:
		level.town_ext.sky.next_straggle = INF                      # (their sky's their own business)
	for pu in powerups:
		pu.visible = false
		pu.gone_until = INF
	for p in all_pets():
		p.puppet = true
	var pl: Player = players[0] if not players.is_empty() else null
	if pl == null:
		return
	var p: Pet = puppet_pet(char_name)
	if p and pl.pet != p:
		pl.pet.controlled = false
		pl.pet = p
		pl.cam.follow(p)
		pl.tag.text = "P%d  %s" % [net.my_slot, char_name]
	_update_wallet_labels()
	_flash("Joined! You're %s." % char_name)


func stop_being_guest() -> void:
	if guest:
		get_tree().reload_current_scene()


## The pet called [n] here (made if need be), as a puppet of the host's.
func puppet_pet(n: String) -> Pet:
	for p in all_pets():
		if p.char_name == n:
			return p
	var def := Characters.named(n)
	if def.is_empty():
		return null
	var p := _pet(def, Vector3(0, 1, 0))
	p.puppet = true
	extra_pets.append(p)
	if folk:
		folk.set_played(n, true)
	return p


func free_slot() -> int:
	for s in range(1, Characters.MAX_PLAYERS + 1):
		if players.all(func(pl): return pl.slot != s):
			return s
	return -1


func player(slot: int) -> Player:
	for pl in players:
		if pl.slot == slot:
			return pl
	return null


var _stream_remote_reservation=preload("res://scripts/world/lan_stream_checkpoint_reservation.gd").new()
var _stream_remote_admission:Dictionary={}
var _stream_remote_waiting:Dictionary={}
var _stream_remote_restoring:Dictionary={}
const REMOTE_ARRIVAL_SYNC=preload("res://scripts/world/lan_remote_arrival_sync.gd")

func streamed_lan_host()->bool:return world_stream_decision.get("stream",false) and world_stream_decision.get("mode")=="lan_host"
func streamed_lan_guest()->bool:return world_stream_decision.get("stream",false) and world_stream_decision.get("mode")=="lan_guest"
func begin_stream_remote(peer_id:int,slot:int)->bool:
	return streamed_lan_host() and is_instance_valid(world_stream_host) and _stream_remote_reservation.reserve(world_stream_host,peer_id,slot)
func poll_stream_remote(peer_id:int,slot:int)->bool:
	return _stream_remote_restoring.is_empty() and streamed_lan_host() and _stream_remote_reservation.ready(world_stream_host,peer_id)
func admit_stream_remote(peer_id:int,slot:int)->Player:
	if _stream_remote_waiting.has(peer_id) or dungeon_has_visit(slot) or not net.native_pending_remote_connected(peer_id,slot) or not poll_stream_remote(peer_id,slot):return null
	var receipt:Dictionary=_stream_remote_reservation.arrival_receipt(peer_id)
	if receipt.is_empty() or receipt.slot!=slot or receipt.session!=net.peer or not receipt.at.is_finite() or receipt.owner.is_empty():return null
	# Existing canonical heroes may already be awake companions. Preserve
	# their original custody on an unwelcomed disconnect; don't steal a
	# live ride, death animation or penguin carry from a companion.
	var snapshots:Dictionary={}
	for p:Pet in [stiffles,larry]:
		if _owned(p):continue
		snapshots[p]={"at":p.global_position,"velocity":p.velocity,"frozen":p.frozen,"dozing":p.dozing,"dormant":p.roster_dormant,"fainted":p.fainted,"prefix":p.prefix,"facing":p.facing,"forced":p.forced.duplicate(true),"respawn_pending":p._stream_respawn_pending}
	var def:=Characters.of(slot)
	var reserved:=players.map(func(other):return other.pet.char_name)
	if reserved.has(def.name):def=Characters.next_free(def.name,reserved)
	var canonical:Pet=stiffles if def.name=="Stiffles" else (larry if def.name=="Larry" else null)
	if is_instance_valid(canonical) and (canonical.death_active or canonical.bubble_visit or is_instance_valid(canonical._penguin_recovery) or canonical.has_meta("jade_incline_ride") or canonical.has_meta("jade_cart_ride") or canonical.has_meta("dolphin_ride")):return null
	_stream_remote_admission={"peer":peer_id,"slot":slot,"at":receipt.at}
	var pl:=join(slot,300+slot)
	_stream_remote_admission.clear()
	if pl==null:return null
	# All of join() is synchronous. Hold the newly seated actual body before
	# any subsequent native movement while the engine publishes its transform.
	var p:=pl.pet
	var old_frozen:=p.frozen
	p.frozen=true;p.velocity=Vector3.ZERO;p.forced={};p._stream_respawn_pending=false
	p.force_update_transform();p.reset_physics_interpolation()
	_stream_remote_waiting[peer_id]={"player":pl,"actor":p,"receipt":receipt,"old_frozen":old_frozen,"snapshot":snapshots.get(p,{}),"frame":Engine.get_physics_frames(),"ms":Time.get_ticks_msec()}
	return pl

func poll_stream_remote_arrival(peer_id:int,slot:int)->int:
	var w:Dictionary=_stream_remote_waiting.get(peer_id,{})
	if w.is_empty() or not streamed_lan_host() or not is_instance_valid(world_stream_host) or not world_stream_host.admitted:return REMOTE_ARRIVAL_SYNC.INVALID
	var r:Dictionary=w.receipt;var pl:Player=w.player;var p:Pet=w.actor
	if r.slot!=slot or r.session!=net.peer or not net.native_pending_remote_connected(peer_id,slot) or player(slot)!=pl or not pl.remote or pl.leaving or pl.pet!=p or not is_instance_valid(p) or not p.controlled or not p.frozen or w.old_frozen:return REMOTE_ARRIVAL_SYNC.INVALID
	if Game.checkpoint_for(slot)!=r.center or not Game.checkpoint_spawn_for(slot).is_equal_approx(r.at) or not _stream_remote_reservation.destination(peer_id).is_equal_approx(r.at):return REMOTE_ARRIVAL_SYNC.INVALID
	var result:=REMOTE_ARRIVAL_SYNC.state(p,r.at,w.frame,w.ms)
	if result!=REMOTE_ARRIVAL_SYNC.READY:return result
	if not _stream_remote_restoring.is_empty():return REMOTE_ARRIVAL_SYNC.WAIT
	# The same actual original native floor is rechecked after publication,
	# before any normal authenticated guest input or welcome is enabled.
	var space:=p.get_world_3d().direct_space_state
	var exclusions:Array[RID]=[p.get_rid()]
	var hit:Dictionary=world_stream_host._native_floor_at(space,r.at-Vector3.UP,1.,exclusions)
	if not world_stream_host._selected_owner_matches(hit,r.owner) or not world_stream_host._registered_floor_ready(p,r.at):return REMOTE_ARRIVAL_SYNC.INVALID
	return REMOTE_ARRIVAL_SYNC.READY

func finish_stream_remote(peer_id:int,slot:int)->Player:
	if poll_stream_remote_arrival(peer_id,slot)!=REMOTE_ARRIVAL_SYNC.READY:return null
	var w:Dictionary=_stream_remote_waiting[peer_id];var pl:Player=w.player
	_stream_remote_waiting.erase(peer_id);_stream_remote_reservation.release(peer_id)
	# Only an actual accepted synchronized remote seat becomes durable.
	# An existing saved numbered checkpoint is deliberately left unchanged.
	Game.seed_checkpoint_for(slot)
	pl.pet.frozen=w.old_frozen
	return pl

func finish_stream_remote_feedback(pl:Player)->void:
	# NetCoop calls only after the reliable authenticated welcome was issued.
	if pl!=null and pl.remote and player(pl.slot)==pl and net.quest_remote_owner(pl.slot,pl.pet):_join_feedback(pl,pl.def)

func cancel_stream_remote(peer_id:int)->void:
	var w:Dictionary=_stream_remote_waiting.get(peer_id,{})
	_stream_remote_waiting.erase(peer_id);_stream_remote_reservation.release(peer_id)
	if w.is_empty():return
	var pl:Player=w.player;var p:Pet=w.actor
	if player(w.receipt.slot)!=pl or not pl.remote or pl.pet!=p or not is_instance_valid(p):return
	var previous:Dictionary=w.snapshot
	p.frozen=w.old_frozen
	# The ordinary remote leave is immediate. Omit its one-second fainted
	# sidekick revive tween only for this never-welcomed provisional seat,
	# because it would otherwise overwrite the restored companion snapshot.
	bubble_world.release(pl);pl.leaving=true;p.controlled=false;p.forced={}
	_gone(pl,true)
	if not previous.is_empty() and is_instance_valid(p) and not _owned(p):
		# Restoring the previous scene transform has the inverse of the join
		# race. An active companion must not resume on the old native body
		# position until its exact previous position is published.
		p.global_position=previous.at;p.facing=previous.facing;p.prefix=previous.prefix;p.dozing=previous.dozing
		p.set_roster_dormant(previous.dormant)
		p.frozen=true;p.velocity=Vector3.ZERO;p.forced={};p._stream_respawn_pending=false
		p.force_update_transform();p.reset_physics_interpolation()
		if previous.dormant:_complete_stream_companion_restore(p,previous)
		else:_stream_remote_restoring[p]={"snapshot":previous,"frame":Engine.get_physics_frames(),"ms":Time.get_ticks_msec(),"fallback":false}

func _complete_stream_companion_restore(p:Pet,previous:Dictionary)->void:
	p.frozen=previous.frozen;p.dozing=previous.dozing;p.facing=previous.facing;p.prefix=previous.prefix
	p.set_roster_dormant(previous.dormant)
	if previous.fainted and not p.fainted:p.faint()
	p.velocity=previous.velocity;p.forced=previous.forced;p._stream_respawn_pending=previous.respawn_pending

func _poll_stream_companion_restores()->void:
	for p in _stream_remote_restoring.keys():
		var row:Dictionary=_stream_remote_restoring[p];var previous:Dictionary=row.snapshot
		if not is_instance_valid(p) or not p.is_inside_tree() or _owned(p):
			_stream_remote_restoring.erase(p);continue # never override different custody or scene
		var result:=REMOTE_ARRIVAL_SYNC.state(p,previous.at,row.frame,row.ms)
		if result==REMOTE_ARRIVAL_SYNC.WAIT:continue
		_stream_remote_restoring.erase(p)
		if result==REMOTE_ARRIVAL_SYNC.READY:
			_complete_stream_companion_restore(p,previous);continue
		# Exceptional native failure: remove the unsafe active body and allow
		# the game's ordinary nearby companion wake once, still guarded by
		# native sync. No guessed checkpoint or new remote welcome.
		p.set_roster_dormant(true)
		if not row.fallback:
			_sidekicks()
			if not p.roster_dormant and not _owned(p):
				var fallback:Dictionary=previous.duplicate(true);fallback.at=p.global_position
				p.frozen=true;p.velocity=Vector3.ZERO;p.forced={};p._stream_respawn_pending=false
				p.force_update_transform();p.reset_physics_interpolation()
				_stream_remote_restoring[p]={"snapshot":fallback,"frame":Engine.get_physics_frames(),"ms":Time.get_ticks_msec(),"fallback":true}
				continue
		# Never strand a permanently pending/frozen reservation. If the
		# engine cannot publish either position, retain an inactive hero
		# for normal future roster wake instead of an unsafe active body.
		if previous.fainted and not p.fainted:p.faint()
		p.prefix=previous.prefix;p.dozing=previous.dozing;p.facing=previous.facing
		print("LAN restored companion retained inactive after native sync refusal")

## Local admission must be checked before a delayed controller identity
## releases a working fallback seat. Remote reserved arrivals retain their
## separate verified admission check in join().
func _streamed_roster_join_blocked(slot: int, device: int) -> bool:
	return bool(world_stream_decision.get("stream",false)) and (not starting or device>=300 or not slot in world_stream_decision.get("seats",[]))


func join(slot: int, device := -1) -> Player:
	var remote_admitted:bool=streamed_lan_host() and device==300+slot and _stream_remote_admission.get("slot")==slot and _stream_remote_admission.get("at",Vector3.INF).is_finite()
	if not remote_admitted and _streamed_roster_join_blocked(slot,device):
		_flash("Save and return to the title to change the streamed adventure's player roster safely.")
		return null
	if slot < 1 or slot > Characters.MAX_PLAYERS or player(slot) != null or players.size() >= Characters.MAX_PLAYERS:
		return null
	var pl := Player.new()
	pl.slot = slot
	# A resident returning LAN seat owns the same durable numbered checkpoint.
	# First-time guests still join nearby; streamed admission has its own verified pad.
	var resumes_seat := (loaded or not starting) and Game.has_seat_checkpoint(slot)
	# A pending remote reservation without a previously durable numbered
	# checkpoint still inherits the exact original P1 pad until welcome.
	if not remote_admitted:Game.seed_checkpoint_for(slot)
	pl.device = device
	pl.remote = device == 300 + slot # reserved by NetCoop, before view/layout construction
	if device < 100:
		Game.bind_pad(slot, device)
	var def := Characters.of(slot)
	var reserved := players.map(func(other): return other.pet.char_name)
	if reserved.has(def.name):
		def = Characters.next_free(def.name, reserved)
	pl.def = def
	var near: Vector3 = bubble_world.mountain_position(players[0].pet) if not players.is_empty() else stiffles.global_position
	var private_near:bool=not players.is_empty() and dungeon_has_visit(players[0].slot)
	if private_near:near=Game.checkpoint_spawn_for(slot)
	if not players.is_empty() and players[0].pet.has_meta("jade_incline_ride"):
		# A newly joined player starts at the station, not in the buried incline.
		var incline = players[0].pet.get_meta("jade_incline_ride")
		near = incline.station_for_join()
	if not starting and is_instance_valid(level):level.ensure_home_lowland_arrival(near)
	match str(def.name):
		"Stiffles": pl.pet = stiffles
		"Larry": pl.pet = larry
		_: pl.pet = _pet(def, (level.home.free_bunk(all_pets()) if level.home and level.home.indoors(near) else near + Vector3(randf_range(-1.5, 1.5), 1.0, 2.0)))
	if pl.pet.roster_dormant:
		_wake_hero(pl.pet, near + Vector3(1.5, 0.5, 1.5))
	if pl.pet.fainted:
		pl.pet.revive(near + Vector3(1.5, 1.0, 1.5))
	if resumes_seat or remote_admitted or private_near:
		var arrival:Vector3=_stream_remote_admission.at if remote_admitted else Game.checkpoint_spawn_for(slot)
		if is_instance_valid(level):level.ensure_home_lowland_arrival(arrival)
		pl.pet.global_position = arrival
		pl.pet.velocity = Vector3.ZERO
	pl.pet.prefix = "p%d_" % slot
	pl.pet.controlled = true
	pl.pet.frozen = pl.pet.has_meta("jade_incline_ride")
	players.append(pl)
	players.sort_custom(func(a, b): return a.slot < b.slot)
	_make_view(pl, def)
	if pl.remote:
		pl.view.hide()
		pl.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if folk and pl.pet != stiffles and pl.pet != larry:
		folk.set_played(def.name, true)                                # their wandering self steps aside
	_sidekicks()
	_layout(players.size() == 1)
	_listen()
	if not remote_admitted:_join_feedback(pl,def)
	_refresh_menu_pause()
	_hint()
	return pl

## Original join presentation is delayed for a native reserved remote seat,
## until both transforms agree and the actual physics floor is verified.
func _join_feedback(pl:Player,def:Dictionary)->void:
	if players.size() > 1:
		if not starting and not guest and pl.pet != stiffles and pl.pet != larry:
			preload("res://scripts/props/honey_arrival.gd").bring(pl.pet)      # (they drop in as a blob of honey)
		pl.pet.play_sound("hello")
		_flash("%s joined!" % def.name)
		if not starting:                                           # (not for those who start together)
			narrator.said.erase("join")
			narrator.beat("join", pl.pet, def.name)


## Hold Back to leave: the shotgun pumps, BANG, down they go, and their view closes.
func leave(pl: Player) -> void:
	if pl == null or pl.leaving:
		return
	if pl.pet.has_meta("xianhe_mirror_review"):
		var runtime=get_node_or_null("MartyDisturbanceRuntime")
		if runtime==null or not is_instance_valid(runtime.xianhe) or not runtime.xianhe.request_departure(pl.pet):return
	if pl.pet.has_meta("fengxi_mirror_review"):
		var runtime=get_node_or_null("MartyDisturbanceRuntime")
		if runtime==null or not is_instance_valid(runtime.fengxi) or not runtime.fengxi.request_departure(pl.pet):return
	if pl.pet.has_meta("niu_mirror_review"):
		var runtime=get_node_or_null("MartyDisturbanceRuntime")
		if runtime==null or not is_instance_valid(runtime.mirror) or not runtime.mirror.request_departure(pl.pet):return
	if dungeon_has_visit(pl.slot) and not dungeon_request_departure(pl.slot,not pl.remote):return
	if world_stream_decision.get("stream",false) and players.size()>1 and not (streamed_lan_host() and pl.remote):
		_flash("Save and return to the title to change the streamed adventure's player roster safely.")
		return
	if pl.remote:
		# LAN disconnect must free its numbered seat before a reconnect arrives.
		# The local cinematic would leave that seat occupied for over three seconds.
		bubble_world.release(pl)
		pl.leaving = true
		pl.pet.controlled = false
		pl.pet.forced = {}
		_gone(pl)
		return
	if pl.slot == 1 and net and net.mode == NetCoop.Mode.HOST:
		net.stop() # No primary authority remains after the host leaves.
	bubble_world.release(pl)
	pl.leaving = true
	narrator.said.erase("leave")
	narrator.beat("leave", null, pl.pet.char_name)
	pl.pet.controlled = false
	pl.pet.forced = {}
	Sfx.play("shotgun_rack", pl.pet.global_position, 2.0)
	pl.note.text = "chk-chk"
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(func():
		Sfx.play("shotgun_blast", pl.pet.global_position, 4.0, 1.0, 1.0)
		Sfx.play("boom", pl.pet.global_position, -8.0, 1.5)
		pl.note.text = "BANG!"
		pl.flash.color = Color(1, 1, 1, 0.85)
		var f := create_tween()
		f.tween_property(pl.flash, "color:a", 0.0, 0.5)
		pl.cam.shake(0.5)
		pl.pet.faint())
	tw.tween_interval(2.3)
	tw.tween_property(pl.view, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): _gone(pl))


func _gone(pl: Player, unwelcomed_stream_cancel:=false) -> void:
	if is_instance_valid(_ferry_fare_gate):_ferry_fare_gate.remove_seat(pl.slot)
	if cast:
		cast.stop(pl, true)
	var own_menu := menu_for(pl.slot)
	_menu_leave_guard.erase(pl.slot)
	menu_start_guard.erase(pl.slot)
	players.erase(pl)
	if own_menu:
		own_menu.close()
	_refresh_menu_pause()
	if pl.device >= 0 and pl.device < 100:
		Game.bind_pad(pl.slot, -1)
	if pl.slot == 1:
		Game.bind_pad(1, -1)
	_refresh_pad_notices()
	if is_instance_valid(pl.vp):pl.vp.audio_listener_enable_3d=false # released view cannot hear during deferred disposal
	pl.view.queue_free()
	if pl.pet != stiffles and pl.pet != larry:
		_release_npc_name(pl.pet.char_name)
		pl.pet.queue_free()
	if players.is_empty():                                         # everyone's gone: back to the title
		get_tree().reload_current_scene()
		return
	if not unwelcomed_stream_cancel and (pl.pet == stiffles or pl.pet == larry): # ordinary accepted sidekick departure
		var near: Vector3 = bubble_world.mountain_position(players[0].pet)
		var back: Pet = pl.pet
		var tw := create_tween()
		tw.tween_interval(1.0)
		tw.tween_callback(func():
			if back.fainted and not back.roster_dormant and not _owned(back):
				back.revive(near + Vector3(1.5, 1.0, 1.5)))
	_sidekicks()
	_layout(false)
	_hint()
	_listen()


func _owned(p: Pet) -> bool:
	return players.any(func(pl): return pl.pet == p and not pl.leaving)


func has_mirror_assignments() -> bool:
	var names := {}
	for pl in players:
		if names.has(pl.pet.char_name):
			return true
		names[pl.pet.char_name] = true
	return false


func _release_npc_name(n: String) -> void:
	if folk and not players.any(func(pl): return pl.pet.char_name == n):
		folk.set_played(n,false)


## The story heroes remain canonical. Extra local mirrors own separate bodies.
func _sidekicks() -> void:
	var split := local_split_menu_mode()
	for p: Pet in [stiffles, larry]:
		var seated := players.any(func(pl): return pl.pet == p)
		var mirrored := players.any(func(pl): return pl.pet != p and pl.pet.char_name == p.char_name)
		if not seated and (split or mirrored or dungeon_has_visitors()):
			p.set_roster_dormant(true)
			if level.flock:
				level.flock.targets.erase(p)
			continue
		if seated:
			var other := larry if p == stiffles else stiffles
			p.friend = other if not split or players.any(func(pl): return pl.pet == other) else null
			continue
		p.controlled = false
		var best: Pet = null
		for pl in players:
			if not pl.leaving and (best == null or p.global_position.distance_to(pl.pet.global_position) < p.global_position.distance_to(best.global_position)):
				best = pl.pet
		p.friend = best if best else (larry if p == stiffles else stiffles)
		if p.roster_dormant:
			var flank := p.friend.facing.cross(Vector3.UP).normalized() * (1.7 if p == stiffles else -1.7)
			var at := bubble_world.mountain_position(p.friend) - p.friend.facing * 2.5 + flank + Vector3.UP * 0.45
			_wake_hero(p, at, p.friend)


func _wake_hero(p: Pet, at: Vector3, leader: Pet = null) -> void:
	# Place it before re-enabling collision, not at its old map location.
	if leader:
		var side := leader.facing.cross(Vector3.UP).normalized() * 2.5
		for candidate: Vector3 in [at, leader.global_position + side, leader.global_position - side]:
			var grounded := p._clear_recovery_spot(candidate)
			if grounded.is_finite():
				at = grounded
				break
	p.global_position = at
	if p.fainted:
		p.revive(at)
	p.set_roster_dormant(false)
	if level.flock and not level.flock.targets.has(p):
		level.flock.targets.append(p)


## Who's being played right now.
func taken() -> Array:
	var out: Array = []
	for pl in players:
		if not pl.leaving:
			out.append(pl.pet.char_name)
	return out


## Called only by the future actual authored site owner. No automatic site
## is registered from guesses, developer rehearsal or global world search.
func register_campaign_dungeon(id:String,surface:Node3D,interior_parent:Node3D,frame_builder:Callable,residency:Callable,view_provider:Callable,shared:bool=false)->bool:
	if not is_instance_valid(dungeon_campaign):
		dungeon_campaign=load("res://scripts/dungeons/dungeon_campaign_runtime.gd").install(self)
	if not is_instance_valid(dungeon_campaign):return false
	return await dungeon_campaign.register_site(id,surface,interior_parent,frame_builder,residency,view_provider,shared)

func dungeon_has_visit(slot:int)->bool:
	return is_instance_valid(dungeon_campaign) and dungeon_campaign.has_visit(slot)
func dungeon_has_visitors()->bool:
	return is_instance_valid(dungeon_campaign) and dungeon_campaign.has_visitors()
func dungeon_surface_interest(slot:int)->Vector3:
	return dungeon_campaign.surface_interest(slot) if is_instance_valid(dungeon_campaign) else Vector3.INF
func dungeon_handoff_candidate_allowed(slot:int,old:CharacterBody3D,next:CharacterBody3D)->bool:
	return is_instance_valid(dungeon_campaign) and dungeon_campaign.authorize_candidate(slot,old,next)
func dungeon_request_departure(slot:int,local_leave:bool=false)->bool:
	return not is_instance_valid(dungeon_campaign) or dungeon_campaign.request_departure(slot,local_leave)
func dungeon_request_all_returns()->void:
	if is_instance_valid(dungeon_campaign):dungeon_campaign.request_all_returns()
func dungeon_prepare_network(for_host:bool=false)->bool:
	if is_instance_valid(dungeon_campaign) and dungeon_campaign.has_visitors():return false
	var marty=get_node_or_null("MartyDisturbanceRuntime")
	if is_instance_valid(marty) and is_instance_valid(marty.xianhe) and not marty.xianhe.prepare_network():return false
	if is_instance_valid(marty) and is_instance_valid(marty.fengxi) and not marty.fengxi.prepare_network():return false
	if is_instance_valid(marty) and is_instance_valid(marty.mirror) and not marty.mirror.prepare_network():return false
	if not is_instance_valid(dungeon_campaign):return true
	# Resident host retains approved surfaces/rooms. A joining client
	# discards its former autonomous chambers and receives visual replicas.
	var resident_host:bool=for_host and not world_stream_decision.get("stream",false) and not is_instance_valid(world_stream_host)
	# Experimental streamed sessions stay fail-closed. Only proven resident
	# LAN rooms remain mounted/visible when switching to network mode.
	for id:String in dungeon_campaign.sites.keys():
		if resident_host and net.dungeon_lan_room_enabled(id):continue
		if not dungeon_campaign.unmount(id):return false
	return true

func dungeon_queue_remote_pick(pl:Player,n:String,sender:int)->bool:
	if pl==null or not pl.remote or not dungeon_has_visit(pl.slot):return false
	if not _dungeon_pick_allowed(pl,n):return false
	return dungeon_campaign.queue_pick(pl.slot,n,sender)

func _dungeon_pick_allowed(pl:Player,n:String)->bool:
	if pl==null or pl.leaving or not is_instance_valid(pl.pet) or load("res://scripts/dev_cheats.gd").selection_def(self,pl.slot,n).is_empty() or ferry_input_blocked(pl.slot) or pl.pet.dozing or pl.pet.bubble_visit or pl.pet.has_meta("jade_incline_ride"):return false
	if players.any(func(other):return other!=pl and other.pet.char_name==n) and not local_split_menu_mode():return false
	return load("res://scripts/dev_cheats.gd").can_select(self,pl.slot,n)

## Real deferred roster selection, after the requesting menu is closed.
## Local and authenticated LAN use the same source Main-owned selection.
## No guest chooses an instance or target transform. Group handoff remains
## fail-closed if a real canonical candidate cannot be safely prepared.
func _dungeon_apply_queued_pick(pl:Player,n:String,sender:int)->void:
	if not dungeon_has_visit(pl.slot) or not _dungeon_pick_allowed(pl,n) or pl.pet.char_name==n:return
	var old:Pet=pl.pet
	var previous_name:String=old.char_name
	var def:Dictionary=load("res://scripts/dev_cheats.gd").selection_def(self,pl.slot,n)
	var canonical:Pet=stiffles if n=="Stiffles" else (larry if n=="Larry" else null)
	var busy:bool=canonical!=null and players.any(func(other):return other!=pl and other.pet==canonical)
	var made:=canonical==null or busy
	var next:Pet=canonical
	if made:
		# A freshly selected real Pet uses the original registered ordinary
		# kettle only as its temporary disabled construction location.
		next=_pet(def,Game.checkpoint_spawn_for(pl.slot))
		next.set_roster_dormant(true)
	elif not is_instance_valid(next) or next.fainted or next.death_active or not next.roster_dormant:
		return # a live companion or unsuitable canonical object is not borrowed
	if not is_instance_valid(next) or next==old:return
	dungeon_campaign.roster_reservations[pl.slot]={"old":old,"next":next}
	var session=dungeon_campaign.session
	if not session.prepare_actor_handoff(pl.slot,old,next):
		dungeon_campaign.roster_reservations.erase(pl.slot)
		if made:next.queue_free()
		_show_local_notice(pl,"Our hero cannot change safely here.")
		return
	var floor_:Vector3=session._pending_handoff[pl.slot].floor
	next.global_position=floor_+Vector3.UP*.065
	next.facing=old.facing
	next.velocity=Vector3.ZERO
	next.reset_physics_interpolation()
	next.set_roster_dormant(false)
	next.prefix="p%d_"%pl.slot
	next.controlled=true
	next.frozen=false
	next.menu_input_blocked=false
	next.forced={}
	# Transfer actual other injury sources BEFORE old dormant path clears
	# them. Dungeon guard still holds its own per-seat health and target.
	next.adopt_injury_health(old)
	old.set_roster_dormant(true)
	if level.flock:level.flock.targets.erase(old)
	pl.pet=next;pl.def=def
	pl.cam.follow(next);pl.cam.arm.add_excluded_object(next.get_rid())
	pl.tag.text="P%d  %s"%[pl.slot,next.char_name]
	pl.tag.add_theme_color_override("font_color",def.color)
	if canonical==null and folk:folk.set_played(n,true)
	dungeon_campaign.retired_bodies[pl.slot]=old
	var ok:bool=session.confirm_actor_handoff(pl.slot,next)
	dungeon_campaign.roster_reservations.erase(pl.slot)
	if ok or not dungeon_has_visit(pl.slot):dungeon_campaign.finish_retired(pl.slot)
	_sidekicks();_refresh_menu_pause()
	if sender>1 and net:net.finish_dungeon_pick(sender,pl,ok)
	if ok:
		UI_FEEDBACK.character_changed(self,previous_name,next.char_name,not pl.remote and not guest and not in_cutscene)
		_show_local_notice(pl,"P%d is now %s!"%[pl.slot,next.char_name])
	else:_show_local_notice(pl,"Returning to your last kettle.")

## Resolve a real native landing for a solo hero handoff at an existing
## XZ, never on an unrelated floor underneath an abyss. Match the receiving
## body's own collider (Larry is wider than Stiffles), including its corners.
func _solo_swap_landing(body:Pet, at:Vector3, other:Pet) -> Vector3:
	if not at.is_finite() or not is_instance_valid(body.col) or not body.col.shape is BoxShape3D:
		return Vector3.INF
	var box:BoxShape3D=body.col.shape.duplicate()
	# Larry may stand up from scoot immediately after selection; test full room.
	var lift:=maxf(0.,body.box_h-box.size.y)*.5
	box.size.y+=lift*2.
	var exclusions:Array[RID]=[body.get_rid(),other.get_rid()]
	if is_instance_valid(world_stream_host) and not world_stream_host.sweep(at,at+Vector3.DOWN*.8,maxf(box.size.x,box.size.z)*.5,body.body_h,body):
		return Vector3.INF
	var space:=get_world_3d().direct_space_state
	var basis:=body.col.global_basis
	var offset:=body.col.global_position-body.global_position+basis.y*lift
	var center:=at+offset.slide(Vector3.UP)
	for sample:Vector2 in [Vector2.ZERO,Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
		var point:=center+(basis.x*sample.x*box.size.x*.475+basis.z*sample.y*box.size.z*.475).slide(Vector3.UP)
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*.8,point-Vector3.UP*.8,body.collision_mask,exclusions))
		if hit.is_empty() or hit.normal.y<cos(body.floor_max_angle) or hit.collider is AnimatableBody3D:
			return Vector3.INF
	# Cast the actual shape, rather than putting its base at the centre ray
	# (which can bury a wider character in an uphill bank).
	var room:=PhysicsShapeQueryParameters3D.new()
	room.shape=box
	room.collision_mask=body.collision_mask
	room.exclude=exclusions
	room.transform=Transform3D(basis,at+offset+Vector3.UP*.8)
	if not space.intersect_shape(room,1).is_empty():return Vector3.INF
	room.motion=Vector3.DOWN*1.6
	var cast:=space.cast_motion(room)
	if cast.size()!=2 or cast[0]>=1.:return Vector3.INF
	var landing:=at+Vector3.UP*(.8-1.6*cast[0]+.035)
	if absf(landing.y-at.y)>.6:return Vector3.INF
	room.motion=Vector3.ZERO
	room.transform.origin=landing+offset
	if not space.intersect_shape(room,1).is_empty():return Vector3.INF
	return landing


## Resolve both sides before mutating either hero, including a fainted
## companion. A swap must not make the player cross a gap or force the old
## body into a ledge; if unavailable, leave ownership unchanged.
func _solo_swap_positions(old:Pet,next:Pet)->Dictionary:
	if not old.is_on_floor() or not old.can_return_to_checkpoint() or (old.rig and old.rig.ragdolling) or old._on_ride_surface(old):return {}
	if next.death_active or next.has_meta("jade_incline_ride") or next.has_meta("jade_cart_ride") or next.has_meta("dolphin_ride") or next.bubble_visit or (not next.fainted and next.rig and next.rig.ragdolling):return {}
	# A companion standing on a hero or transport can retain last tick's
	# moving-platform RID even after a teleport. Don't claim that state.
	if not next.fainted and not next.roster_dormant:
		if next._on_ride_surface(next):return {}
		for i in next.get_slide_collision_count():
			var hit:=next.get_slide_collision(i)
			if hit.get_collider()==old and hit.get_normal().dot(Vector3.UP)>=cos(next.floor_max_angle):return {}
	var at:=old.global_position
	var landing:=_solo_swap_landing(next,at,old)
	if not landing.is_finite():return {}
	var spots:Array[Vector3]=[]
	if not next.roster_dormant and not next.fainted and next.is_on_floor() and at.distance_to(next.global_position)<9.:
		spots.append(next.global_position)
	# Nearby deliberate companion step-aside, checked with both real widths.
	for shift:Vector3 in [Vector3(1.6,0,.8),Vector3(-1.6,0,.8),Vector3(0,0,-1.8),Vector3(0,0,1.8)]:
		spots.append(at+shift)
	for candidate:Vector3 in spots:
		if Vector2(candidate.x-at.x,candidate.z-at.z).length()<1.5:continue
		var spare:=_solo_swap_landing(old,candidate,next)
		if spare.is_finite():return {"landing":landing,"spare":spare}
	return {}


## All character-selection entry points share the actual ride guard.
func roster_ride_blocked(pl: Player, n: String) -> bool:
	if pl==null or not is_instance_valid(pl.pet) or pl.pet.char_name==n:return false
	var old:Pet=pl.pet
	if _pet_uses_ride(old):return true
	var target:Pet=stiffles if n=="Stiffles" else (larry if n=="Larry" else null)
	# A mirrored split-seat choice creates another body instead of taking
	# the existing rider. Do not restrict a separate player for that.
	if is_instance_valid(target) and not _owned(target) and not target.roster_dormant and not target.fainted:
		return _pet_uses_ride(target)
	return false


func _pet_uses_ride(p: Pet) -> bool:
	return p.has_meta("jade_incline_ride") or p.has_meta("jade_cart_ride") or p.has_meta("dolphin_ride") or p._on_ride_surface(p)


## Explicit local picks may match; auto-joins still use distinct defaults.
func play_as(pl: Player, n: String) -> bool:
	if (n=="Stiffles" and _stream_remote_restoring.has(stiffles)) or (n=="Larry" and _stream_remote_restoring.has(larry)):return false
	if pl!=null and is_instance_valid(pl.pet) and pl.pet.has_meta("dev_beelantis_visit"):return false
	if pl!=null and is_instance_valid(pl.pet) and is_instance_valid(pl.pet._wonderland_test_visit()):return false
	if pl!=null and is_instance_valid(pl.pet) and (pl.pet.has_meta("niu_mirror_review") or pl.pet.has_meta("fengxi_mirror_review") or pl.pet.has_meta("xianhe_mirror_review")):return false
	if pl==null:return false
	var def:Dictionary=load("res://scripts/dev_cheats.gd").selection_def(self,pl.slot,n)
	if def.is_empty() or pl.leaving or ferry_input_blocked(pl.slot) or pl.pet.dozing or pl.pet.bubble_visit or pl.pet.has_meta("mansion_entry_cinematic") or pl.pet.has_meta("mansion_entry_view"):
		return false
	var occupied := players.any(func(other): return other != pl and other.pet.char_name == n)
	if occupied and not local_split_menu_mode():
		return false
	if pl.pet.char_name == n:
		return true
	if roster_ride_blocked(pl,n):
		_show_local_notice(pl,"Step off the ride to change heroes.")
		return false
	if dungeon_has_visit(pl.slot):
		return not pl.remote and _dungeon_pick_allowed(pl,n) and dungeon_campaign.queue_pick(pl.slot,n)
	var old: Pet = pl.pet
	var previous_name:String=old.char_name
	var at := old.global_position
	var spare := at + Vector3(1.2, 0.3, 0.8)                       # where they stand if they're staying on as company
	var p: Pet
	var canonical: Pet = stiffles if n == "Stiffles" else (larry if n == "Larry" else null)
	var busy := canonical != null and players.any(func(other): return other != pl and other.pet == canonical)
	var solo_pair := players.size()==1 and not guest and canonical!=null and not busy and old in [stiffles,larry]
	var safe:Dictionary={}
	if solo_pair:
		safe=_solo_swap_positions(old,canonical)
		if safe.is_empty():
			_show_local_notice(pl,"Can't change characters safely here.")
			return false
	var last: Node3D = HONEY_SWAP.stand_in(old)                    # (what the old one looks like, to pop out)
	if canonical != null and not busy:
		p = canonical
		if solo_pair:
			spare=safe.spare
			# CharacterBody transforms are synchronized on the next physics tick;
			# during that tick each body can still occupy the other's old spot.
			# Reuse the ordinary squeeze-past exception lease so neither can
			# ride the other as a moving floor during the handoff.
			var held:=old._past.has(p) or p._past.has(old)
			var lease:=maxf(maxf(float(old._past.get(p,0.)),float(p._past.get(old,0.))),.35)
			# One renewal, one timer on the newly controlled actor. Godot's
			# collision exception list permits duplicates; adding on every
			# reversal would otherwise leave permanent untracked exemptions.
			old._past.erase(p)
			p._past[old]=lease
			if not held:
				if not old.get_collision_exceptions().has(p):old.add_collision_exception_with(p)
				if not p.get_collision_exceptions().has(old):p.add_collision_exception_with(old)
			if p.roster_dormant:
				_wake_hero(p,safe.landing)
			elif p.fainted:
				p.revive(safe.landing)
			p.global_position=safe.landing
			p.force_update_transform()
			p.velocity=Vector3.ZERO
			p.forced={}
			p.facing=old.facing
			p.reset_physics_interpolation()
		elif p.roster_dormant:
			_wake_hero(p, at + Vector3.UP * 0.30)
			p.facing = old.facing
		elif p.fainted:
			p.revive(at + Vector3(1.0, 0.5, 0))
		elif not p.has_meta("jade_incline_ride") and not (p.rig and p.rig.ragdolling):      # they're about already: the two change places
			if p.global_position.distance_to(at) < 9.0:
				spare = p.global_position + Vector3.UP * 0.05
			p.global_position = at + Vector3.UP * 0.05
			p.velocity = Vector3.ZERO
			p.facing = old.facing
			p.reset_physics_interpolation()
	else:
		p = _pet(def, at + Vector3(0, 0.3, 0))
		p.facing = old.facing
		if canonical == null and folk:
			folk.set_played(n, true)
	old.controlled = false
	old.forced = {}
	pl.pet = p
	pl.def = def
	p.prefix = "p%d_" % pl.slot
	p.controlled = true
	p.frozen = false
	p.adopt_injury_health(old)
	pl.cam.follow(p)
	pl.cam.arm.add_excluded_object(p.get_rid())
	pl.tag.text = "P%d  %s" % [pl.slot, p.char_name]
	pl.tag.add_theme_color_override("font_color", def.color)
	if old != stiffles and old != larry:
		_release_npc_name(old.char_name)                      # back to town
		old.queue_free()
	elif not local_split_menu_mode():
		old.global_position = spare                                # solo companion steps aside
		if solo_pair:
			old.force_update_transform()
			old.velocity=Vector3.ZERO
		old.reset_physics_interpolation()
	_sidekicks()
	_refresh_menu_pause()
	# Actual local ownership was committed above. The immediate private
	# plop replaces only this opening world plop, not the later reveal.
	var felt_swap:=UI_FEEDBACK.character_changed(self,previous_name,p.char_name,not pl.remote and not guest and not in_cutscene)
	HONEY_SWAP.swap(last,p,0.,felt_swap)                           # actual visual swap, including later honey pop/hello
	if (old == stiffles or old == larry) and not old.roster_dormant and old.visible and not old.fainted:
		HONEY_SWAP.swap(null, old, 0.22)
	_flash("P%d is now %s!" % [pl.slot, p.char_name])
	_hint()
	return true


## Solo: swap between Stiffles and Larry. (They change places: you stay where you are.)
func _drive(p: Pet) -> void:
	var pl: Player = players[0] if not players.is_empty() else null
	if pl!=null and is_instance_valid(pl.pet) and (pl.pet.has_meta("niu_mirror_review") or pl.pet.has_meta("fengxi_mirror_review") or pl.pet.has_meta("xianhe_mirror_review")):return
	if pl == null or _owned(p) or pl.pet.bubble_visit:
		return
	play_as(pl, p.char_name)


func _set_frozen(f: bool) -> void:
	stiffles.frozen = f
	larry.frozen = f


# ------------------------------------------------------------------ every frame

## Every local player's discoveries mark the party chart, but their "here" pins stay separate.
func _chart_walk(dt: float) -> void:
	_chart_clock -= dt
	if _chart_clock > 0.0:
		return
	_chart_clock = 0.30
	for pl in players:
		if pl.leaving or not is_instance_valid(pl.pet):
			continue
		var pet: Pet = pl.pet
		if pet.bubble_visit or pet.has_meta("dev_encounter_practice") or pet.has_meta("dungeon_visual_lease") or dungeon_has_visit(pl.slot):
			pl.route_hint.hide()
			continue
		var tip := "" if level.mine.has_meta("source_qa_cold_mine") and pet.global_position.y<=-150. else preload("res://scripts/jade_route.gd").hint(pet,level.mine.line_hub)
		if pl.route_hint.text != tip:
			pl.route_hint.text = tip
		pl.route_hint.visible = not tip.is_empty() and not menu_for(pl.slot)
		# Don't reveal spots just by flying, falling past them, or riding by.
		var feet := not pet.frozen and pet.is_on_floor()
		if exploration_map.observe(pl.slot, pet.global_position, feet):
			narrator.arrived(exploration_map.marker(pl.slot), pet)
			if players.size() == 1:
				_flash("New place marked on the World Map")
			else:
				_show_discovery(pl)


# The party keeps the shared pin. Place the short notification underneath
# its discoverer's tag so it cannot cover someone else's route or camera.
func _show_discovery(pl: Player) -> void:
	_show_local_notice(pl,"Map updated")


func _checkpoint_notice(slot: int, _pos: Vector3) -> void:
	var pl := player(slot)
	if not pl or pl.leaving or pl.remote:
		return
	narrator.beat("fire1", pl.pet)
	if local_split_menu_mode():
		_show_local_notice(pl,"Checkpoint updated")
	else:
		_flash("Kettle! (checkpoint)")


func _show_local_notice(pl: Player, message: String) -> void:
	pl.map_notice.text = message
	if pl.map_timer and pl.map_timer.is_valid():
		pl.map_timer.kill()
	pl.map_notice.modulate.a = 1.0
	pl.map_notice.show()
	pl.map_timer = pl.map_notice.create_tween()
	pl.map_timer.tween_interval(1.8)
	pl.map_timer.tween_property(pl.map_notice,"modulate:a",0.0,.35)
	pl.map_timer.tween_callback(pl.map_notice.hide)


func _process(dt: float) -> void:
	if _frame_profile != null: _frame_profile.begin(self,npc_visual_stream)
	if not _stream_remote_restoring.is_empty():_poll_stream_companion_restores()
	if MOBILE_RUNTIME_HEALTH.supported():
		# Startup failures retain their existing, more specific breadcrumb.
		var playing:=state!=State.TITLE and not MOBILE_STARTUP_GUARD._active and not players.is_empty()
		var phase:="cutscene" if in_cutscene else ("paused" if menu_for(1)!=null else "play")
		_runtime_health.tick(dt,playing,phase,is_instance_valid(world_stream_host),world_stream_host)
	match state:
		State.PLAYING:
			_tick_initial_hint(dt)
			_chart_walk(dt)
			for pl in players:                                    # deep in a tunnel it goes dark (Passage)
				if pl.dark and pl.pet:
					var want := 0.0 if is_instance_valid(pl.pet._wonderland_test_visit()) or pl.pet.has_meta("jade_incline_ride") or pl.pet.has_meta("fengxi_mirror_review") or pl.pet.has_meta("xianhe_mirror_review") or pl.pet.has_meta("dungeon_visual_lease") or dungeon_has_visit(pl.slot) else Passage.darkness(pl.pet.global_position)
					pl.dark.color.a = lerpf(pl.dark.color.a, want, minf(1.0, dt * 10.0))
			if not guest and players.size() == 1 and not players[0].leaving and not menu_for(players[0].slot) and not ferry_input_blocked(players[0].slot) and Input.is_action_just_pressed("p%d_swap" % players[0].slot) and not (is_instance_valid(dungeon_campaign) and dungeon_campaign.consumes_independent_edge(players[0].pet)) \
					and players[0].pet.char_name in ["Stiffles","Larry"]:
				_drive(larry if players[0].pet.char_name == "Stiffles" else stiffles)
			if not guest and Input.is_action_just_pressed("p2_jump") and player(2) == null and players.size() < Characters.MAX_PLAYERS:
				join(2, -1)                                       # player 2 on the keyboard (arrows, Period)
			for pl in players.duplicate():
				if pl.remote or pl.leaving or menu_for(pl.slot) or ferry_input_blocked(pl.slot):
					continue
				if Input.is_action_just_pressed("p%d_start" % pl.slot) 						and Engine.get_process_frames() > int(menu_start_guard.get(pl.slot, -1)):
					open_menu(pl.slot)                                 # Start: pause (that player's menu)
					break
				if _menu_leave_guard.has(pl.slot):
					if not Input.is_action_pressed("p%d_leave" % pl.slot):
						_menu_leave_guard.erase(pl.slot)
					continue # never turn the consumed release into a fresh tap
				if Input.is_action_just_released("p%d_leave" % pl.slot) and pl.hold > 0.0 and pl.hold < 0.3:
					pl.hold = 0.0
					pl.note.text = ""
					open_menu(pl.slot)                                 # a quick tap of Esc / Back opens that player's menu
					break
				if Input.is_action_pressed("p%d_leave" % pl.slot):
					pl.hold += dt
					if pl.hold > 0.3:
						pl.note.text = "Leaving%s" % ".".repeat(int(pl.hold * 3.0) + 1)
					if pl.hold >= LEAVE_HOLD:
						leave(pl)
				elif pl.hold > 0.0:
					pl.hold = 0.0
					pl.note.text = ""
		State.WON:
			if Input.is_action_just_pressed("p1_jump") or Input.is_action_just_pressed("p1_start"):
				if _bear_victory_screen:
					_continue_after_bear()
				else:
					get_tree().reload_current_scene()
	_speed_lines(dt)
	_blob(dt)
	if _frame_profile != null: _frame_profile.before_stream()
	if _startup_visual_stream_ready():npc_visual_stream.tick(self,dt)
	if _frame_profile != null: _frame_profile.before_rest()
	far_rest.tick(self,dt)
	if _frame_profile != null: _frame_profile.after_rest()
	if _mobile_mode() or GameGraphics.steam_deck():
		_mobile_title_weather()
	if snow and snow.visible:
		var c: Node3D = players[0].cam if not players.is_empty() else title_cam
		snow.global_position = c.global_position + Vector3(0, 12, 0)
	if _frame_profile != null: _frame_profile.finish(npc_visual_stream)


func _input(e: InputEvent) -> void:
	if state == State.TITLE:
		_title_input(e)
		return
	if is_instance_valid(pet_arcade) and pet_arcade.owns_event(e):
		get_viewport().set_input_as_handled();return
	if is_instance_valid(_ferry_fare_gate) and _ferry_fare_gate.owns_event(e):
		get_viewport().set_input_as_handled();return
	# Player cameras live in separate SubViewports. The root gets the desktop
	# mouse, while the view containers ignore pointer picking for the HUD.
	if e is InputEventMouseMotion:
		if state == State.PLAYING and (e.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0 and not menu_for(1) and not ferry_input_blocked(1):
			var keyboard := player(1)
			if keyboard != null and not keyboard.remote and not keyboard.leaving and is_instance_valid(keyboard.cam) and keyboard.cam.active:
				keyboard.cam.pending_drag += e.relative
		return
	# P1 owns the first unused gamepad, even when a mouse or keyboard opened
	# the adventure. A different pad must never accidentally create P2 while
	# the host's pad is unassigned.
	if state != State.PLAYING or not (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		return
	var deliberate: bool = (e is InputEventJoypadButton and e.pressed) or (e is InputEventJoypadMotion and absf(e.axis_value) > .56)
	var bridge_slot := _bridge_slot(e.device)
	if bridge_slot < 0:
		return # a resolved inactive/dummy bridge controller cannot take a seat
	if bridge_slot > 0 and not guest:
		var target := player(bridge_slot)
		if target and target.device==e.device:
			return
		if deliberate and (target!=null or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A,JOY_BUTTON_START])):
			if _assign_bridge_seat(e.device,bridge_slot):
				get_viewport().set_input_as_handled()
		return
	if players.any(func(pl): return pl.device == e.device):
		return
	# A virtual phone can change native controller type (XInput -> DS4)
	# and therefore Godot device ID. Never turn this into an extra player.
	var waiting := _disconnected_local_seats()
	if not waiting.is_empty():
		var rejoin: bool = e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]
		if waiting.size()==1:
			if (rejoin or waiting[0].slot==1 and deliberate) and _reclaim_local_pad(waiting[0],e.device):
				get_viewport().set_input_as_handled()
		elif rejoin:
			_flash("Several controllers are disconnected. Use their known SillyPad seats, or save and return to the title to assign them.")
			get_viewport().set_input_as_handled()
		return
	if deliberate and _claim_primary_pad(e.device):
		# Consume the claiming edge so it cannot also join another player.
		get_viewport().set_input_as_handled()
		return
	# Additional controllers explicitly press A or Start to join another seat.
	if guest or not (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]):
		return
	var s := free_slot()
	if s > 0:
		join(s, e.device)
		get_viewport().set_input_as_handled()


func _check_summit() -> void:
	if guest or state != State.PLAYING or (story and story.beaten):
		return
	for pl in players:
		if not pl.leaving and not level.summit.inside.has(pl.pet):
			return
	if story and story.at_summit():                                # with the map, the bear's waiting up here
		return
	var lead: Pet = players[0].pet
	for p in all_pets():                                           # everyone in the photo
		if not level.summit.inside.has(p) and not p.fainted:
			p.global_position = lead.global_position + Vector3(randf_range(-2.0, 2.0), 0.5, randf_range(1.0, 2.5))
	win()


## The bear's full of honey and fast asleep: the real ending.
func bear_beaten() -> void:
	_bear_victory_screen = true
	_bear_victory_frozen.clear()
	state = State.WON
	Game.won = true
	for p in all_pets():
		if not p.fainted:
			_bear_victory_frozen[p] = p.frozen
			p.celebrate()
	stiffles.play_sound("laugh")
	var next := "Press A to keep exploring" if guest else "Press A to save and keep exploring"
	win_label.text = "THE BEAR IS BEATEN!\n\nHe's full of honey and fast asleep.\nThe queen bee's delighted!\n\n" + next
	win_box.visible = true
	narrator.beat("bearwin")


func _continue_after_bear() -> void:
	if state != State.WON or not _bear_victory_screen:
		return
	var saved := guest or SaveGame.save(self)
	for p in _bear_victory_frozen:
		if is_instance_valid(p):
			p.celebrating = false
			p.frozen = _bear_victory_frozen[p]
	_bear_victory_frozen.clear()
	_bear_victory_screen = false
	win_box.visible = false
	state = State.PLAYING
	if not saved:
		_flash("Couldn't save. Keep exploring and try Save Game from the pause menu.")


func win() -> void:
	_bear_victory_screen = false
	state = State.WON
	Game.won = true
	for p in all_pets():
		if not p.fainted:
			p.celebrate()
	stiffles.play_sound("laugh")
	win_label.text = "SUMMIT!\n\nHoney found: %d / %d\n\nPress A to climb again" % [Game.honey, Game.honey_total]
	win_box.visible = true
	narrator.beat("win")


func _play(name_: String) -> void:
	sfx.stream = load("res://assets/sounds/%s.wav" % name_)
	sfx.play()


# ------------------------------------------------------------------ screens

func _screens() -> void:
	title_cam = Camera3D.new()                                     # the title: the two of them, from the front
	title_cam.fov = 55.0
	add_child(title_cam)
	title_cam.position = Vector3(0, 2.4, 10.5)
	title_cam.look_at(Vector3(0, 1.0, 4.0))
	title_cam.current = true
	_watch_photo_view(get_viewport())
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	screens = Control.new()
	screens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screens)
	screens.resized.connect(func(): _layout(true))
	get_viewport().size_changed.connect(func():
		for pl: Player in players:
			pl.view.sync_size())
	blob_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BLOB_SHADER
	blob_mat.shader = sh


func apply_graphics_settings() -> void:
	var scale_percent: int = SaveGame.get_setting("render_scale")
	var shadows: int = SaveGame.get_setting("shadow_quality")
	var reflections: int = SaveGame.get_setting("reflections")
	var aa: int = SaveGame.get_setting("anti_aliasing")
	GameGraphics.viewport_settings(get_viewport(), scale_percent, shadows, false, aa)
	GameGraphics.sun_settings(sun, shadows)
	GameGraphics.snow_shadow_settings(get_tree(), shadows)
	GameGraphics.environment_settings(get_world_3d().environment, reflections)
	GameGraphics.display_settings()
	GameGraphics.material_settings(SaveGame.get_setting("material_quality"))
	for pl: Player in players:
		GameGraphics.viewport_settings(pl.vp, scale_percent, shadows, pl.compact_shadows, aa)
		if is_instance_valid(pl.cam) and is_instance_valid(pl.cam.cam):
			GameGraphics.environment_settings(pl.cam.cam.environment, reflections)


func _watch_photo_view(view: Viewport) -> void:
	var photo_residency = level.get_node_or_null("PhotoVistaResidency") if level else null
	if photo_residency:
		photo_residency.watch(view)


func _make_view(pl: Player, def: Dictionary) -> void:
	pl.view = PLAYER_VIEW_PANEL.new()
	pl.vp = SubViewport.new()                                       # the same world, their own camera
	pl.vp.use_occlusion_culling = true
	pl.vp.add_child(preload("res://scripts/visual/hides_what_you_see.gd").new())
	pl.vp.audio_listener_enable_3d = false                          # enabled by _listen after seat admission
	pl.view.setup(pl.vp, not _mobile_mode())
	GameGraphics.viewport_settings(pl.vp, SaveGame.get_setting("render_scale"),
			SaveGame.get_setting("shadow_quality"), false, SaveGame.get_setting("anti_aliasing"))
	pl.cam = PetCamera.new().setup(pl.pet, "p%d_" % pl.slot,(not _mobile_mode() or GameGraphics.deck_native_profile()) and preload("res://scripts/visual/weather_particles.gd").supported())
	if _mobile_mode() or GameGraphics.steam_deck():
		MOBILE_BUDGET.trim_camera(pl.cam)
	var own_view: int = int(SaveGame.get_setting("camera_p%d" % pl.slot))
	if own_view >= 0:
		pl.cam.set_view(own_view)                                        # (each player picks their own camera)
	pl.vp.add_child(pl.cam)
	pl.cam.cam.current = true
	if not pl.remote:
		_watch_photo_view(pl.vp)
	for p in all_pets():
		pl.cam.arm.add_excluded_object(p.get_rid())
	pl.lines = ColorRect.new()                                       # speed lines (faded in with speed)
	pl.lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pl.lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lm := ShaderMaterial.new(); var lsh := Shader.new(); lsh.code = SPEED_LINES; lm.shader = lsh
	pl.lines.material = lm
	pl.lines.modulate.a = 0.0
	pl.view.add_child(pl.lines)
	pl.impact = ColorRect.new()
	pl.impact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pl.impact.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var im := ShaderMaterial.new(); var ish := Shader.new(); ish.code = IMPACT; im.shader = ish
	pl.impact.material = im
	pl.impact.visible = false
	pl.view.add_child(pl.impact)
	pl.dark = ColorRect.new()
	pl.dark.color = Color(0, 0, 0, 0)
	pl.dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pl.dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pl.view.add_child(pl.dark)
	pl.flash = ColorRect.new()
	pl.flash.color = Color(1, 1, 1, 0)
	pl.flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pl.flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pl.view.add_child(pl.flash)
	pl.tag = _label("P%d  %s" % [pl.slot, pl.pet.char_name], 22, def.color)
	pl.tag.position = Vector2(14, 10)
	pl.view.add_child(pl.tag)
	if not pl.remote:
		pl.wallet_hud = SEAT_WALLET.new().setup(net.my_slot if guest and net else pl.slot,guest,story.found if story else 0,Story.PIECES)
		pl.view.add_child(pl.wallet_hud)
		pl.wallet_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		pl.wallet_hud.grow_vertical = Control.GROW_DIRECTION_BEGIN
		pl.wallet_hud.offset_left = 14
		pl.wallet_hud.offset_bottom = -8
		if pl.slot == 5:
			pl.wallet_hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
			pl.wallet_hud.grow_horizontal = Control.GROW_DIRECTION_BOTH
			pl.wallet_hud.offset_bottom = -18
			pl.view.resized.connect(func():
				if is_instance_valid(pl.wallet_hud):
					pl.wallet_hud.offset_bottom = -maxf(18.0,pl.view.size.y*.15))
		if story: story.map_changed.connect(pl.wallet_hud.set_map)
	pl.map_notice = _label("Map updated",16,Color("#ffdf93"))
	pl.map_notice.hide()
	pl.tag.add_child(pl.map_notice)
	pl.map_notice.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	# BOTTOM_WIDE initially places a label inside its parent. Move both
	# offsets below the name, including when its text changes mid-game.
	pl.map_notice.offset_top = 3
	pl.map_notice.offset_bottom = 3 + pl.map_notice.get_combined_minimum_size().y
	pl.map_notice.grow_vertical = Control.GROW_DIRECTION_END
	pl.map_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	# A short hint belongs to the local camera, never to the shared banner.
	pl.route_hint = _label("",20,Color("#ffdf93"))
	pl.route_hint.name = "MineRoute"
	pl.route_hint.visible = false
	pl.route_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pl.route_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.route_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	pl.route_hint.offset_left = 14
	pl.route_hint.offset_right = -14
	# Leave room for two lines of narration above the player views.
	pl.route_hint.offset_top = 114
	pl.route_hint.grow_vertical = Control.GROW_DIRECTION_END
	pl.view.add_child(pl.route_hint)
	pl.note = _label("", 40, Color(1, 0.95, 0.8))
	pl.note.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pl.note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pl.view.add_child(pl.note)
	if not pl.remote:
		pl.view.add_child(preload("res://scripts/ui/context_interaction_prompt.gd").new().setup(self,pl))
	if pl.slot == 5:                                               # player 5: the blob
		pl.view.material = blob_mat
		pl.tag.position = Vector2(0, 0)
		pl.tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		pl.tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.tag.offset_top = 40
	screens.add_child(pl.view)
	# SeatWallet creates its labels in _ready, after the detached player view enters the tree.
	if not pl.remote and pl.slot == 5:
		for item in [pl.wallet_hud.map_label,pl.wallet_hud.gold_label,pl.wallet_hud.honey_label]:
			item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.cam.snap()
	pl.view.position = screens.size * 0.5
	pl.view.size = Vector2(8, 8)
	if pl.slot == 5:
		screens.move_child(pl.view, -1)                            # on top of the other four


## Where each player's view goes for this many players (fractions of the screen).
static func layout_rects(slots: Array, screen: Vector2) -> Dictionary:
	var grid := slots.filter(func(s): return s != 5)
	var out := {}
	var cells: Array
	match grid.size():
		0: cells = []
		1: cells = [Rect2(0, 0, 1, 1)]
		2: cells = [Rect2(0, 0, 0.5, 1), Rect2(0.5, 0, 0.5, 1)]
		3: cells = [Rect2(0, 0, 0.5, 1), Rect2(0.5, 0, 0.5, 0.5), Rect2(0.5, 0.5, 0.5, 0.5)]
		_: cells = [Rect2(0, 0, 0.5, 0.5), Rect2(0.5, 0, 0.5, 0.5), Rect2(0, 0.5, 0.5, 0.5), Rect2(0.5, 0.5, 0.5, 0.5)]
	if slots.has(5) and grid.is_empty():
		cells = []
	for i in grid.size():
		var c: Rect2 = cells[min(i, cells.size() - 1)]
		out[grid[i]] = Rect2(c.position * screen, c.size * screen).grow(-2.0)
	if slots.has(5):
		if grid.is_empty():
			out[5] = Rect2(Vector2.ZERO, screen)
		else:
			var d := screen.y * 0.56                                # a blob over the middle of the others
			out[5] = Rect2(screen * 0.5 - Vector2(d, d) * 0.5, Vector2(d, d))
	return out


func _layout(instant: bool) -> void:
	_update_wallet_labels()
	var on_big := players.filter(func(pl): return not pl.remote and (cast == null or not cast.is_cast(pl.slot)))
	if on_big.is_empty():
		on_big = players                                           # (everyone's on their own device: keep the big one going)
	var slots := on_big.map(func(pl): return pl.slot)
	var screen := screens.size if screens.size.x > 10 else Vector2(1280, 720)
	var rects := layout_rects(slots, screen)
	# Use final layout dimensions, never the intermediate sizes during a
	# join/leave tween. Restore full budgets for cast and full-height views.
	var quality: int = SaveGame.get_setting("shadow_quality")
	for pl: Player in players:
		var area: Rect2 = rects.get(pl.slot, Rect2(Vector2.ZERO,screen))
		pl.compact_shadows = area.size.y < screen.y*.60 and maxf(area.size.x,area.size.y) <= 1024.0
		GameGraphics.local_shadow_atlas(pl.vp,quality,pl.compact_shadows)
	for pl in on_big:
		var r: Rect2 = rects[pl.slot]
		if pl.slot == 5:
			pl.view.material = blob_mat if slots.size() > 1 else null
			pl.map_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			# Put right-hand tags clear of shared captions and the center view.
			var right := r.position.x >= screen.x * .5
			pl.tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT if right else Control.PRESET_TOP_LEFT)
			pl.tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
			pl.tag.position = Vector2(pl.view.size.x-pl.tag.size.x-14 if right else 14,10)
			pl.map_notice.grow_horizontal = pl.tag.grow_horizontal
			pl.map_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
		if instant:
			pl.view.position = r.position
			pl.view.size = r.size
		else:
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(pl.view, "position", r.position, LAYOUT_TIME)
			tw.tween_property(pl.view, "size", r.size, LAYOUT_TIME)


## All local views hear their own nearby 3D sources on the shared
## physical output. Godot 4.8 mixes one positional stream using the
## maximum contribution per speaker across enabled listeners (not a
## second copy per camera). Remote host views never become local ears.
func _listen() -> void:
	for pl in players:
		if is_instance_valid(pl.vp):
			pl.vp.audio_listener_enable_3d = not pl.leaving and not pl.remote


## The welcome controls are shared UI. Joining, leaving, and laying out the
## viewports may change their wording, but must not restart the session clock.
func _tick_initial_hint(dt: float) -> void:
	if _initial_hint_left <= 0.0:
		return
	_initial_hint_left = maxf(0.0, _initial_hint_left - dt)
	if _initial_hint_left == 0.0:
		hint_label.hide()


func _hint() -> void:
	if _initial_hint_left <= 0.0 or not is_instance_valid(hint_label):
		return
	var binding:=preload("res://scripts/ui/context_interaction_prompt.gd")
	var lines:Array[String]=[]
	var lead:Player=null
	var leave_buttons:Array[String]=[]
	var touch_menu:=false
	for pl in players:
		if pl.remote or pl.leaving:continue
		if lead==null:lead=pl
		var leave_label:String=binding.seat_binding_label(self,pl,"leave",true)
		if not leave_label.is_empty() and not leave_label in leave_buttons:leave_buttons.append(leave_label)
		touch_menu=touch_menu or binding.seat_uses_touch(self,pl,true)
	if world_stream_decision.get("stream",false):
		lines.append("Save and return to the title to change local players")
	else:
		if not guest and players.size() < Characters.MAX_PLAYERS:
			lines.append("Friends: press A/Cross/B or Start on a new controller to join")
		if not leave_buttons.is_empty():lines.append("Hold %s to leave"% " / ".join(leave_buttons))
		if touch_menu:lines.append("Quit via pause menu")
	if lead!=null:
		var pause_label:String=binding.seat_binding_label(self,lead,"start",true)
		if not pause_label.is_empty():lines.append("%s pause"%pause_label)
		if players.size()==1 and not guest and is_instance_valid(lead.pet) and lead.pet.char_name in ["Stiffles","Larry"]:
			var swap_label:String=binding.seat_binding_label(self,lead,"swap",true)
			if not swap_label.is_empty():lines.append("%s switch Stiffles / Larry"%swap_label)
	hint_label.text = "   .   ".join(lines)
	hint_label.visible=not lines.is_empty()


# ------------------------------------------------------------------ look

func _environment() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/mountain_weather_sky.gdshader")
	mat.set_shader_parameter(&"alpine", load("res://assets/scenery/west_alpine_parallax/MountDeborah.webp"))
	mat.set_shader_parameter(&"glacier", load("res://assets/scenery/glacier_parallax/FarTitlis.webp"))
	# Keep the two additional high-resolution scans off the handheld base
	# budget; the field itself still renders at the active view resolution.
	if not _mobile_mode() and not GameGraphics.steam_deck() and not OS.has_feature("ios"):
		mat.set_shader_parameter(&"western_crags", load("res://assets/scenery/west_alpine_parallax/DenaliButtress.webp"))
		mat.set_shader_parameter(&"northern_ridge", load("res://assets/scenery/spires_parallax/FarRidgePhoto.webp"))
		mat.set_shader_parameter(&"four_ranges", true)
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	preload("res://scripts/visual/daylight_grade.gd").configure(env)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.85
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.64, 0.71, 0.86)
	env.fog_density = 0.003
	env.fog_sky_affect = 0.09
	env.glow_enabled = true
	env.glow_intensity = 0.19
	env.glow_hdr_threshold = 1.36
	env.adjustment_enabled = true                                  # keep cool snow and warm light distinct
	env.adjustment_saturation = 1.04
	env.adjustment_contrast = 1.055
	env.adjustment_brightness = 1.01
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-27, -40, 0)
	sun.light_color = Color(1.0,0.875,0.755)
	sun.light_energy = 1.10
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_pancake_size = 150.0                     # (a whole mountainside shades what's below it; with less, only half of it counts close by, and there's a line across the ground)
	add_child(sun)


func _mobile_title_weather() -> void:
	# The gameplay camera already has its own snowfall and wind streams.
	# Keep world flakes behind the title, stop duplicating them after Play.
	if snow:
		var title := players.is_empty()
		if snow.visible != title:
			snow.visible = title
			snow.emitting = title


func _snow() -> void:
	snow = CPUParticles3D.new()
	GameGraphics.mark_snow_shadow(snow)
	snow.amount = 240 if _mobile_mode() or GameGraphics.steam_deck() else 500
	snow.lifetime = 6.0
	snow.preprocess = 3.0 if _mobile_mode() or GameGraphics.steam_deck() else 6.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(30, 1, 14)
	snow.direction = Vector3(-0.3, -1, 0)
	snow.spread = 20
	snow.initial_velocity_min = 1.5
	snow.initial_velocity_max = 3.0
	snow.gravity = Vector3(-0.4, -0.6, 0)
	snow.scale_amount_min = 0.5
	snow.scale_amount_max = 1.2
	var m := SphereMesh.new(); m.radius = 0.05; m.height = 0.1; m.radial_segments = 4; m.rings = 2
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color(1, 1, 1, 0.9)
	m.material = mat
	snow.mesh = m
	add_child(snow)


# ------------------------------------------------------------------ HUD

func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.15))
	l.add_theme_constant_override("outline_size", max(4, size / 6))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 1
	add_child(hud)
	honey_label = _label("", 26, Color(1.0, 0.8, 0.3))         # bottom left: clear of every view's name tag
	honey_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	honey_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	honey_label.offset_left = 16
	honey_label.offset_bottom = -8
	hud.add_child(honey_label)
	map_label = _label("Map  0 / 3", 26, Color(0.92, 0.82, 0.55))
	map_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	map_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	map_label.offset_left = 16
	map_label.offset_bottom = -72
	hud.add_child(map_label)
	gold_label = _label("", 26, Color(1.0, 0.86, 0.35))
	gold_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	gold_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	gold_label.offset_left = 16
	gold_label.offset_bottom = -40
	hud.add_child(gold_label)
	hint_label = _label("", 18, Color(0.9, 0.95, 1.0))
	hint_label.hide()
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_top = -36
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hint_label.grow_vertical=Control.GROW_DIRECTION_BEGIN
	hud.add_child(hint_label)
	banner = _label("", 40, Color(1, 0.95, 0.7))
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.offset_top = 150
	banner.modulate.a = 0.0
	hud.add_child(banner)

	_title_front = TITLE_SCREEN.new()
	title_box = _title_front
	hud.add_child(_title_front)
	# The updater is shared for the session; never create one in the UI.
	# There is no live campaign on the title, so restarting leaves saved slots untouched.
	_title_front.bind_updater(updater, func(): return state == State.TITLE and not _title_loading and not startup_world_pending() and players.is_empty())
	_title_front.configure(_open_title_saves.bind(true), _open_title_saves.bind(false), _open_title_settings, _open_title_online, _quit_from_title)
	_title_picker = TITLE_SAVE_PICKER.new()
	hud.add_child(_title_picker)
	_title_picker.dismissed.connect(_title_picker_dismissed)
	_title_picker.chosen.connect(_pick_title_adventure)

	win_box = CenterContainer.new()
	win_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win_box.visible = false
	win_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win_box.theme = UiTheme.make()
	hud.add_child(win_box)
	var win_card := PanelContainer.new(); win_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win_box.add_child(win_card)
	win_label = _label("", 46, Color(1, 0.86, 0.45))
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_card.add_child(win_label)


func _title_refresh() -> void:
	if not is_instance_valid(_title_front):
		return
	var slots := PackedInt32Array()
	for i in _title_devices.size():
		if _title_devices[i]!=TITLE_VACANT:slots.append(i+1)
	_title_front.refresh_menu(not SaveGame.list_slots().is_empty(),slots)


func _bridge_slot(device:int)->int:
	return int(sillypad_seats.slot_for_device(device)) if is_instance_valid(sillypad_seats) else 0


func _assign_bridge_seat(device:int,slot:int)->bool:
	if slot<1 or slot>Characters.MAX_PLAYERS:return false
	var target:=player(slot)
	if target and (target.remote or target.leaving):return false
	# A late identity can name an absent seat in a certified streamed
	# roster. Refuse that admission before unbinding the working fallback.
	if target==null and _streamed_roster_join_blocked(slot,device):
		_flash("Save and return to the title to change the streamed adventure's player roster safely.")
		return false
	# If the identity arrived after fallback assignment, never keep a second
	# local player silently attached to the same pad.
	for pl in players.duplicate():
		if pl.device==device and pl.slot!=slot and not pl.remote:
			Game.bind_pad(pl.slot,-1,true)
			_cancel_lost_pad_gesture(pl)
			pl.device=-1
			pl.pad_disconnected=false # intentional known logical transfer, not a lost pad
			if pl.slot>1 and not pl.leaving:leave(pl)
			break
	if target:
		var recovering := target.pad_disconnected
		target.device=device
		target.pad_disconnected=false
		Game.bind_pad(slot,device,recovering)
		_cancel_lost_pad_gesture(target)
		_refresh_pad_notices()
		return true
	return join(slot,device)!=null


func _trim_title_seats()->void:
	while not _title_devices.is_empty() and _title_devices[-1]==TITLE_VACANT:
		_title_devices.pop_back()
	if not _title_devices.is_empty() and _title_devices[0]==TITLE_VACANT:
		_title_devices[0]=-1


func _remove_title_pad(device:int)->void:
	var i:=_title_devices.find(device)
	if i>=0:
		_title_devices[i]=TITLE_VACANT
		if _title_focus_device==device:_title_focus_device=-1
		_trim_title_seats()


func _register_title_pad(device:int,requested:int=0)->bool:
	if device<0 or requested<0:return false
	var existing:=_title_devices.find(device)
	if requested==0:
		if existing>=0:return true
		var hole:=_title_devices.find(TITLE_VACANT)
		requested=hole+1 if hole>=0 else _title_devices.size()+1
	if requested>Characters.MAX_PLAYERS:return false
	while _title_devices.size()<requested:_title_devices.append(TITLE_VACANT)
	if existing>=0 and existing!=requested-1:
		_title_devices[existing]=TITLE_VACANT
	_title_devices[requested-1]=device
	if requested==1 or _title_focus_device<0 or not _title_devices.has(_title_focus_device):
		_title_focus_device=device
	_trim_title_seats()
	return true


func _title_device_changed(device: int, connected: bool) -> void:
	if state == State.TITLE:
		if not connected and _title_devices.has(device):
			if device == _title_menu_device():
				_title_axis = 0
			_remove_title_pad(device)
			_title_refresh()
		return
	if state != State.PLAYING:
		return
	if device < 0 or device >= 100:return
	if not connected:
		for pl in players:
			if pl.device == device and not pl.remote and not pl.leaving:
				# Native IDs can be reused or change after reconnect. Preserve the
				# character and seat, not stale joypad actions or an unverified ID.
				Game.bind_pad(pl.slot,-1,true)
				_cancel_lost_pad_gesture(pl)
				pl.device=-1
				pl.pad_disconnected=true
				# A synthetic release from unplugging is not a Back tap
				# or a request to leave. The replacement pad starts neutral.
				pl.hold=0.0
				if is_instance_valid(pl.note):pl.note.text=""
				var own_menu:=menu_for(pl.slot)
				if own_menu:own_menu.split_stick=Vector2i.ZERO
		_refresh_pad_notices()
		return
	# Already-assigned device notification: refresh its original mapping.
	for pl in players:
		if pl.device == device and not pl.remote and not pl.leaving:
			Game.bind_pad(pl.slot,device,true)
			return
	# Retain the original lone-host recovery, but do not take a new pad
	# intended for a disconnected secondary, or guess among waiting seats.
	var waiting := _disconnected_local_seats()
	if (waiting.is_empty() or waiting.size()==1 and waiting[0].slot==1) and Input.get_connected_joypads().size() <= 1 and _bridge_slot(device) in [0,1]:
		_claim_primary_pad(device)


## Unplugging X is not a deliberate attack release. Preserve physically
## held keyboard/touch actions and already executing moves, while cancelling
## only pending button gestures on the affected local seat.
func _cancel_lost_pad_gesture(pl: Player) -> void:
	if not is_instance_valid(pl.pet):return
	var p:Pet=pl.pet
	if not Input.is_action_pressed(p.prefix+"action") and not p.forced.get("action_held",false):
		p.winding=false
		p.wind_t=0.0
		# The ordinary scoot exit checks head clearance. Suppress its short
		# tap-to-fly branch, but still let that safe exit handle the collider.
		if p.scooting:p.scoot_t=maxf(p.scoot_t,.18)
	if not Input.is_action_pressed(p.prefix+"jump") and not p.forced.get("hold",false):
		p.buffer=0.0


## Persistent seat-local guidance: a disconnected seat remains reserved.
## Refresh only on connection/seat changes, never in the frame loop.
func _refresh_pad_notices() -> void:
	var waiting:=_disconnected_local_seats()
	for pl in players:
		var open_menu:=menu_for(pl.slot)
		if open_menu and open_menu.page=="chars":open_menu.refresh_roster_binding_text()
		if not is_instance_valid(pl.view):continue
		if not pl in waiting:
			if is_instance_valid(pl.pad_notice):pl.pad_notice.hide()
			continue
		if not is_instance_valid(pl.pad_notice):
			var label:=_label("",18,Color("#ffdf93"))
			label.name="PadRecoveryNotice"
			label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			pl.view.add_child(label)
			label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
			label.offset_left=12
			label.offset_right=-12
			label.offset_top=57
			label.offset_bottom=105
			label.grow_vertical=Control.GROW_DIRECTION_END
			pl.pad_notice=label
		var instruction:="Move a stick or press a button to reconnect" if pl.slot==1 else "Press A or Start to reconnect"
		if waiting.size()>1:instruction="Use your known SillyPad seat, or return to title"
		pl.pad_notice.text="P%d controller disconnected\n%s"%[pl.slot,instruction]
		pl.pad_notice.show()
	_hint()


func _disconnected_local_seats() -> Array[Player]:
	var seats: Array[Player] = []
	for pl: Player in players:
		if pl.pad_disconnected and pl.device < 0 and not pl.remote and not pl.leaving:
			seats.append(pl)
	return seats


## An ALWAYS-processing PauseMenu has first refusal on pad input. A
## disconnected controller still owns its reserved seat, even when all
## five slots are occupied and the globally paused Main cannot get _input.
## Only route explicit recovery attempts; ordinary menu accepts retain
## their existing owner and nobody is implicitly joined or replaced.
func recover_paused_pad(e: InputEvent) -> bool:
	if state!=State.PLAYING or not (e is InputEventJoypadButton or e is InputEventJoypadMotion):return false
	if e.device<0 or e.device>=100 or players.any(func(pl):return pl.device==e.device):return false
	var waiting:=_disconnected_local_seats()
	if waiting.is_empty():return false
	var deliberate:bool=(e is InputEventJoypadButton and e.pressed) or (e is InputEventJoypadMotion and absf(e.axis_value)>.56)
	if not deliberate:return false
	var rejoin:bool=e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]
	var known:=_bridge_slot(e.device)
	if known<0:return true # a dummy bridge must never acquire a seat
	if known>0 and not guest:
		var target:=player(known)
		if target in waiting:_reclaim_local_pad(target,e.device)
		elif target==null and rejoin and free_slot()>0:return false # existing Main join route
		return true # never guess a different seat for a known identity
	if waiting.size()==1:
		if rejoin or waiting[0].slot==1:_reclaim_local_pad(waiting[0],e.device)
		return true
	if rejoin:
		_flash("Several controllers are disconnected. Use their known SillyPad seats, or save and return to the title to assign them.")
	return true


func _reclaim_local_pad(target:Player,device:int)->bool:
	if device<0 or device>=100 or target==null or not target in _disconnected_local_seats():return false
	if players.any(func(pl):return pl.device==device):return false
	target.device=device
	target.pad_disconnected=false
	Game.bind_pad(target.slot,device,true)
	var own_menu:=menu_for(target.slot)
	if own_menu:own_menu.split_stick=Vector2i.ZERO
	_refresh_pad_notices()
	return true


func _claim_primary_pad(device: int) -> bool:
	if device < 0 or device >= 100 or players.any(func(pl):return pl.device == device):
		return false
	var primary := player(1)
	if primary == null or primary.remote or primary.leaving:
		return false
	if primary.device >= 0:
		var connected := Input.get_connected_joypads()
		if not connected.has(device) or connected.has(primary.device):
			return false
	var recovering := primary.pad_disconnected or primary.device>=0
	primary.device = device
	primary.pad_disconnected=false
	Game.bind_pad(1,device,recovering)
	_refresh_pad_notices()
	return true


# Keyboard/mouse and the first controller share P1. Only extra controllers
# deliberately joining the title party get independent gameplay seats.
func _title_menu_device() -> int:
	if not _title_devices.is_empty() and _title_devices[0]>=0:
		return _title_devices[0]
	if _title_focus_device>=0 and _title_devices.has(_title_focus_device):
		return _title_focus_device
	for device in _title_devices:
		if device>=0:return device
	return -1


func _resolved_title_devices() -> Array[int]:
	var devices := _title_devices.duplicate()
	if devices.is_empty():
		devices.append(-1)
	if devices[0] < 0:
		var candidates: Array[int] = []
		for device: int in Input.get_connected_joypads():
			if not devices.has(device) and _bridge_slot(device) in [0,1]:
				candidates.append(device)
		# A virtual bridge can enumerate neutral/dummy pads alongside a real
		# controller. Never pick arbitrarily when several are available.
		if candidates.size() == 1:
			devices[0] = candidates[0]
	return devices


func title_menu_accepts_pad(e: InputEvent) -> bool:
	var requested:=_bridge_slot(e.device)
	if requested<0:return false
	var owner := _title_menu_device()
	var deliberate: bool = (e is InputEventJoypadButton and e.pressed and e.button_index in [
			JOY_BUTTON_A, JOY_BUTTON_START, JOY_BUTTON_B, JOY_BUTTON_BACK,
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]) \
		or (e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] and absf(e.axis_value) > .56)
	var existing:=_title_devices.find(e.device)
	if deliberate and requested>0 and (requested==1 or existing>=0) and existing!=requested-1:
		_register_title_pad(e.device,requested)
		_title_refresh()
		owner=_title_menu_device()
	if owner<0 and deliberate:
		_register_title_pad(e.device,requested if requested>0 else 1)
		_title_refresh()
		owner=_title_menu_device()
	return owner>=0 and e.device==owner


func _title_input(e: InputEvent) -> void:
	if not is_instance_valid(_title_front) or not is_instance_valid(pause) or _title_loading:
		return
	if pause.is_open(): # existing settings menu gets native GUI navigation
		return
	var picking := _title_picker.visible
	if not picking and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _title_front.skip_intro():
			get_viewport().set_input_as_handled()
			return # do not click through to a button that just appeared
		if _title_front.poke_performer(e.position):
			get_viewport().set_input_as_handled()
			return
	if e is InputEventKey:
		if not picking and e.is_pressed() and not e.is_echo() and (e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_cancel")):
			if _title_front.skip_intro():
				get_viewport().set_input_as_handled()
				return
		if picking and e.is_action_pressed("ui_cancel"):
			_title_picker.dismiss()
			get_viewport().set_input_as_handled()
		elif not picking and e.is_pressed() and not e.is_echo():
			if e.physical_keycode in [KEY_PERIOD,KEY_KP_0] and (_title_devices.size() < 2 or _title_devices[1]==TITLE_VACANT):
				if _title_devices.is_empty():
					_title_devices.append(-1) # reserve the keyboard host first
				if _title_devices.size()<2:_title_devices.append(-1)
				else:_title_devices[1]=-1 # the second keyboard seat uses arrows/Period
				_title_refresh()
				get_viewport().set_input_as_handled()
			elif _title_devices.is_empty() and e.keycode in [KEY_UP,KEY_DOWN,KEY_ENTER,KEY_SPACE]:
				_title_devices.append(-1)
				_title_refresh()
		return
	if not (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		return
	var requested := _bridge_slot(e.device)
	if requested<0:
		get_viewport().set_input_as_handled()
		return
	var drives_menu := title_menu_accepts_pad(e)
	if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
		if not _title_devices.has(e.device):
			if _register_title_pad(e.device,requested):
				_title_refresh()
			get_viewport().set_input_as_handled()
			return # joining is never also selecting New Game or Load Game
		if drives_menu and not picking and _title_front.skip_intro():
			get_viewport().set_input_as_handled()
			return
	if not drives_menu:
		if not picking and e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_BACK,JOY_BUTTON_B] 				and _title_devices.has(e.device):
			_remove_title_pad(e.device)
			_title_refresh()
		get_viewport().set_input_as_handled()
		return # other seats cannot drive the host's focus
	var menu = _title_picker if picking else _title_front
	if not picking and (e.is_action_pressed("ui_up") or e.is_action_pressed("ui_down")) and _title_front.skip_intro():
		# Reveal the menu without also stepping focus. Latch a held stick until neutral.
		if e is InputEventJoypadMotion:
			_title_axis = int(signf(e.axis_value))
		get_viewport().set_input_as_handled()
		return
	if picking and e is InputEventJoypadMotion and e.axis == JOY_AXIS_LEFT_X:
		if absf(e.axis_value) < .31:
			_title_axis_x = 0
		elif absf(e.axis_value) > .56 and int(signf(e.axis_value)) != _title_axis_x:
			_title_axis_x = int(signf(e.axis_value))
			_title_picker.navigate_direction(Vector2i(_title_axis_x,0))
	elif e is InputEventJoypadMotion and e.axis == JOY_AXIS_LEFT_Y:
		if absf(e.axis_value) < .31:
			_title_axis = 0
		elif absf(e.axis_value) > .56 and int(signf(e.axis_value)) != _title_axis:
			_title_axis = int(signf(e.axis_value))
			menu.navigate(_title_axis)
	elif e is InputEventJoypadButton and e.pressed:
		# Consume first: a menu callback may remove or change the active view.
		get_viewport().set_input_as_handled()
		match e.button_index:
			JOY_BUTTON_DPAD_UP: menu.navigate(-1)
			JOY_BUTTON_DPAD_DOWN: menu.navigate(1)
			JOY_BUTTON_DPAD_LEFT:
				if picking: _title_picker.navigate_direction(Vector2i.LEFT)
			JOY_BUTTON_DPAD_RIGHT:
				if picking: _title_picker.navigate_direction(Vector2i.RIGHT)
			JOY_BUTTON_A, JOY_BUTTON_START: menu.activate_focused()
			JOY_BUTTON_B, JOY_BUTTON_BACK:
				if picking:
					_title_picker.dismiss()
		return
	get_viewport().set_input_as_handled()


func _quit_from_title() -> void:
	if state == State.TITLE and not _title_loading:
		if _building_apart:
			_leave_mid_build()
		else:
			get_tree().quit()


func _open_title_saves(fresh: bool) -> void:
	if state != State.TITLE or _title_loading:
		return
	_title_front.set_menu_active(false)
	_title_axis_x = 0
	if fresh:
		_title_picker.open_new()
	else:
		_title_picker.open_load()


func _open_title_settings() -> void:
	if state != State.TITLE or _title_loading:
		return
	_title_front.set_menu_active(false)
	pause.closed.connect(_title_unmodal, CONNECT_ONE_SHOT)
	pause.open(1, true, _title_menu_device())


func _open_title_online() -> void:
	if state != State.TITLE or _title_loading or not net:
		return
	_title_front.set_menu_active(false)
	pause.closed.connect(_title_unmodal, CONNECT_ONE_SHOT)
	pause.open(1, true, _title_menu_device(), "net")


## LAN has never been certified for a partial offline world. Explicit
## Host from the pause menu saves and resumes that same slot through the
## existing title host path; never announce a host that rejects every seat.
func requires_lan_reload() -> bool:
	return bool(world_stream_decision.get("stream",false)) and world_stream_decision.get("mode") not in ["lan_host","lan_guest"]


func request_network_host(seat: int) -> bool:
	if not is_instance_valid(net) or seat!=1 or net.mode!=NetCoop.Mode.OFF:
		return false
	if not requires_lan_reload():
		return net.host()
	if state!=State.PLAYING or guest or in_cutscene or LAN_HANDOFF.pending():
		net.status="Finish the current scene before hosting."
		return false
	if has_mirror_assignments():
		net.status="Choose different characters before starting LAN play."
		return false
	if not LAN_HANDOFF.stage(SaveGame.active_slot(),players,Characters.MAX_PLAYERS,func(): return SaveGame.save(self)):
		net.status="Could not safely save and prepare this roster for LAN. Your current adventure is still open."
		return false
	net.status="Saved. Reloading this adventure at its checkpoints to host LAN…"
	_reload_for_lan_host.call_deferred()
	return true


func _reload_for_lan_host() -> void:
	if not LAN_HANDOFF.pending(): return
	if pause: pause.close()
	if get_tree().reload_current_scene()!=OK:
		LAN_HANDOFF.cancel()
		net.status="Could not reopen the adventure. Your save was kept."
		_flash(net.status)


func _resume_lan_host() -> void:
	if not LAN_HANDOFF.pending() or state!=State.TITLE or not is_instance_valid(_title_front): return
	var request:=LAN_HANDOFF.take()
	if not SaveGame.activate_slot(str(request.slot_id)) or not SaveGame.exists():
		_flash("The saved host adventure is unavailable. Select a save from Online Co-op.")
		return
	_title_devices.assign(request.devices)
	_title_refresh()
	_title_host_picker=true
	_pick_title_adventure(str(request.slot_id),false)


func _host_title_adventure(fresh: bool) -> void:
	if state != State.TITLE or _title_loading or net.mode != NetCoop.Mode.OFF or has_deferred_startup_join():
		return
	pause.close()
	_title_host_picker = true
	_open_title_saves(fresh)


func _title_picker_dismissed() -> void:
	if _title_host_picker:
		_title_host_picker = false
		_open_title_online()
	else:
		_title_unmodal()


func _title_unmodal() -> void:
	if state == State.TITLE:
		_title_front.set_menu_active(true)
		_title_refresh()


func _pick_title_adventure(id: String, fresh: bool) -> void:
	if _title_loading:
		return
	if not SaveGame.activate_slot(id):
		_title_unmodal()
		_flash("Could not open that adventure.")
		return
	_title_loading = true
	var devices := _resolved_title_devices()
	var request := {"fresh":fresh,"devices":devices,"host":_title_host_picker,"slot_id":id}
	if startup_world_pending():
		if not _startup_gate.queue_request("adventure",request):
			_title_loading = false
			_title_unmodal()
			return
		_update_startup_status()
		# Also covers the case where the ordinary background builder began
		# before the user committed their selection.
		if is_instance_valid(_title_front):_title_front.release_loading_theater.call_deferred()
		return
	# Do not detach Main while the viewport is dispatching this input. The
	# initial world is already pristine, so no second scene load is needed.
	_finish_title_adventure.call_deferred(request)


func _finish_title_adventure(request: Dictionary) -> void:
	if state != State.TITLE:
		return
	if streamed_lan_guest():
		# The selected guest bootstrap owns no local save. A canceled connection
		# cannot silently repurpose it into a different selected adventure.
		get_tree().reload_current_scene.call_deferred()
		return
	if startup_world_pending():
		if not _startup_gate.has_request() and _startup_gate.queue_request("adventure",request):
			_title_loading = true
			_update_startup_status()
		return
	if world_stream_decision.get("stream",false) and not STREAM_SELECTION.still_selected(world_stream_decision,Game,world_stream_selection.registry):
		if is_instance_valid(_world_stream_package):
			_physical_stream_refused("selected save changed while building")
			return
		_title_loading=false
		_title_unmodal()
		_flash("The selected adventure changed. Restart from the title to load the complete world safely.")
		return
	if world_stream_decision.get("stream",false):
		if not is_instance_valid(world_stream_host) or not world_stream_host.selected_dispatch_ready():
			if is_instance_valid(_world_stream_package):
				_physical_stream_refused("actual selected checkpoint registry")
				return
			_title_loading=false
			_title_unmodal()
			_flash("The exact selected arrival is not ready. Your save has not been changed.")
			return
	# Ordinary mobile Continue deferred optional distant regions from the
	# selected save's original checkpoint centers. A changed selection/file
	# needs a fresh title/build, never restore into the stale region interest.
	if _spawn_region_interest.get("ordinary_continue",false):
		for frame in 3:
			if SPAWN_REGION_INTEREST.ordinary_pads_ready(_spawn_region_interest,Game):break
			await get_tree().physics_frame
		if not SPAWN_REGION_INTEREST.ordinary_still_selected(_spawn_region_interest):
			SPAWN_REGION_INTEREST.retry_notice="The selected adventure changed. Select it again; its save is unchanged."
			get_tree().reload_current_scene.call_deferred()
			return
		if not SPAWN_REGION_INTEREST.ordinary_pads_ready(_spawn_region_interest,Game):
			SPAWN_REGION_INTEREST.retry_on_complete_world(_spawn_region_interest)
			MOBILE_STARTUP_GUARD.mark("Saved checkpoint survey incomplete; complete-world retry")
			get_tree().reload_current_scene.call_deferred()
			return
	var arrival = ENTRY_PROFILE.begin("arrival",_frame_profile != null)
	var fresh := bool(request.get("fresh",false))
	var devices: Array = request.get("devices",[])
	if devices.is_empty():
		devices.append(-1)
	var hosting := bool(request.get("host",false))
	# New adventures must never silently fall back to Lantern Town. A
	# deferred campfire survey may still be registering on the first frame.
	if fresh:
		for i in 4:
			if STUMP_MORNING.can_wake(self): break
			await get_tree().physics_frame
			await get_tree().process_frame
		if not STUMP_MORNING.can_wake(self):
			_title_loading = false
			# The picker hid itself when the user selected a save. Dismissing
			# it now would not emit its closed signal or re-enable the title.
			if hosting:
				_title_host_picker = false
				_open_title_online()
			else:
				_title_unmodal()
			_flash("The home checkpoint is not ready. Your adventure has not started.")
			return
	var previous_poll := get_tree().multiplayer_poll
	if hosting:
		# Reserve the port before discarding the menu, but do not let incoming
		# peers join seats while the host is waiting for the title render target.
		get_tree().multiplayer_poll = false
		if not net.host():
			get_tree().multiplayer_poll = previous_poll
			_title_host_error(net.status)
			return
	if not fresh:MOBILE_STARTUP_GUARD.mark("Restoring adventure save")
	loaded = false if fresh else SaveGame.load_into(self)
	arrival.mark("checkpoint checks and save restore")
	if not fresh and not loaded:
		if hosting:
			net.stop()
			get_tree().multiplayer_poll = previous_poll
			_title_host_error("Could not read that adventure. The save was not changed.")
		else:
			_title_loading = false
			_title_unmodal()
			_flash("Could not read that save. It has not been changed.")
		return
	_title_save_resolved = true
	MOBILE_STARTUP_GUARD.mark("Releasing title theatre")
	# Stop the title world, release its own viewport and render targets, then
	# allocate player viewports on a later frame. Avoid two active theatre/world
	# allocations during GPU handover on handhelds.
	if is_instance_valid(title_box):
		title_box.hide()
		title_box.queue_free()
		title_box = null
		_title_front = null
	if is_instance_valid(_title_picker):
		_title_picker.queue_free()
		_title_picker = null
	await get_tree().process_frame
	await get_tree().process_frame
	# All current-world collision shapes must have synchronized before the
	# real opening formation/cast clearance queries. No actor staging after
	# player viewports come up, and no implicit enrollment in Main.start().
	await get_tree().physics_frame
	await get_tree().process_frame
	if state != State.TITLE:
		if hosting:get_tree().multiplayer_poll = previous_poll
		return
	arrival.mark("title release and synchronization waits")
	MOBILE_STARTUP_GUARD.mark("Preparing opening cast" if fresh else "Preparing saved cast")
	var opening_status: Dictionary = preload("res://scripts/opening_story_start.gd").prepare(self,fresh)
	print("Opening chapter: ",opening_status.get("reason","unavailable"))
	if fresh:
		MOBILE_STARTUP_GUARD.mark("Placing heroes in opening home")
		STUMP_MORNING.seed_home(self)
	if not fresh:MOBILE_STARTUP_GUARD.mark("Placing saved players")
	arrival.mark("opening cast and placement")
	start(0,int(devices[0]),devices)
	arrival.mark("player start")
	SPAWN_REGION_INTEREST.retry_notice=""
	if _windows_preview_distribution:
		if is_instance_valid(_startup_status):_startup_status.hide()
		_flash("Windows streaming hardware preview active • provisional" if world_stream_decision.get("stream",false) and is_instance_valid(_world_stream_package) and _world_stream_package.windows_preview_active() else "Windows hardware preview • ordinary world fallback")
	if _android_preview_distribution:
		if is_instance_valid(_startup_status):_startup_status.hide()
		_flash("Android streaming hardware test active • provisional" if world_stream_decision.get("stream",false) and is_instance_valid(_world_stream_package) and _world_stream_package.android_preview_active() else "Android streaming preview • ordinary world fallback")
	if fresh:
		exploration_map.from_home()
		STUMP_MORNING.wake(self)
	if hosting:
		get_tree().multiplayer_poll = previous_poll
	if net.mode == NetCoop.Mode.HOST:
		_flash("Hosting! Friends can join from Online Co-op.")
	stiffles.play_sound("hello")
	if fresh and not SaveGame.save(self):
		_flash("Could not write the first save. Try Save Game from the pause menu.")


func _title_host_error(reason: String) -> void:
	_title_loading = false
	_title_host_picker = false
	_title_front.show()
	_title_refresh()
	_open_title_online()
	net.status = reason
	pause._net_refresh()


## Something heavy at [at] ([amount] 0..1): the controllers of players close by give the slightest tick, a bit more the closer
## they are (a pad on a phone or Deck through SillyPad buzzes too). The very heaviest shake the camera a touch.
var felt := 0
var _last_felt := {}
func feel(at: Vector3, amount: float, reach := 7.0) -> void:
	var now := Time.get_ticks_msec()
	for pl in players:
		var d: float = pl.pet.global_position.distance_to(at)
		if d > reach or now - _last_felt.get(pl.slot, -1000) < 300:   # just a hint, never a buzz-storm
			continue
		var k := amount * (1.0 - d / reach)
		if k < 0.05:
			continue
		felt += 1
		_last_felt[pl.slot] = now
		if pl.device >= 0 and pl.device < 100 and SaveGame.get_setting("rumble"):
			Input.start_joy_vibration(pl.device, minf(k * 0.15, 0.15), 0.0, 0.06)   # light motor only, a tick
		if amount > 0.9 and k > 0.5:
			pl.cam.shake(0.05)


## A Giant Mode step belongs only to the current local owner. Combat/weather
## feedback still uses the separate proximity path above.
func powered_step_rumble(who: Node3D) -> void:
	if not who is Pet or who.power != "giant" or who.power_t >= who.power_until or not SaveGame.get_setting("rumble"):
		return
	for pl in players:
		if pl.pet == who and not pl.remote and not pl.leaving and pl.device >= 0 and pl.device < 100 and not who.menu_input_blocked:
			Input.start_joy_vibration(pl.device, 0.15, 0.0, 0.065)
			return


const SPEED_LINES := """
shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float ang = atan(p.y, p.x);
	float r = length(p);
	float id = floor(ang * 48.0);
	float flick = fract(sin(id * 91.7 + floor(TIME * 18.0) * 13.1) * 4375.85);
	float line = step(0.7, flick) * smoothstep(0.28, 0.62, r);
	COLOR = vec4(1.0, 1.0, 1.0, line * 0.75);
}
"""
const IMPACT := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 ink = vec3(smoothstep(0.3, 0.55, l)) * vec3(1.0, 0.96, 0.9);   // a stark ink-and-paper version...
	COLOR = vec4(ink, amount);                                         // ...washed over the picture, fading out
}
"""
var impacts := 0


## A big hit at [at]: the views of everyone close enough get a soft ink-wash impact frame that fades out
## over a quarter second (and not more than once every few seconds, so it never strobes).
var _last_impact := {}
func impact(at: Vector3, reach := 10.0) -> void:
	var now := Time.get_ticks_msec()
	for pl in players:
		if pl.pet.global_position.distance_to(at) > reach or pl.impact == null:
			continue
		if now - _last_impact.get(pl.slot, -100000) < 3000:
			continue
		_last_impact[pl.slot] = now
		impacts += 1
		pl.impact.visible = true
		var m := pl.impact.material as ShaderMaterial
		m.set_shader_parameter("amount", 0.45)
		pl.cam.shake(0.15)
		var tw := create_tween()
		tw.tween_method(func(v): m.set_shader_parameter("amount", v), 0.45, 0.0, 0.28)
		tw.tween_callback(func():
			if is_instance_valid(pl.impact):
				pl.impact.visible = false)


## Player 5's bubble in the middle: the corner players' cameras lean outwards (so their pets aren't under it),
## and whoever heads towards the middle of the screen squeezes the bubble back on their side.
var blob_push := Vector4.ZERO
func _blob(dt: float) -> void:
	# Android staged/main-thread construction can yield a frame before the
	# split-screen canvas and its material are registered. Keep the loader
	# responsive without evaluating a layout that does not yet exist.
	if not is_instance_valid(screens) or not is_instance_valid(blob_mat):return
	var five = player(5)
	var on_big := players.filter(func(pl): return not pl.remote and (cast == null or not cast.is_cast(pl.slot)))
	var active: bool = five != null and on_big.has(five) and on_big.size() > 1
	var target := Vector4.ZERO
	var mid := screens.size * 0.5
	for pl in players:
		if pl.slot == 5 or pl.cam == null:
			continue
		var off := Vector2.ZERO
		if active and on_big.has(pl):
			var c: Vector2 = pl.view.position + pl.view.size * 0.5 - mid       # which way the middle is from this view
			var sx := signf(c.x) if absf(c.x) > 8.0 else 0.0
			var sy := signf(c.y) if absf(c.y) > 8.0 else 0.0
			off = Vector2(-sx * 0.55, sy * 0.32)                                 # lean the camera away from the middle
			# moving towards the middle (on this view's screen) squeezes the bubble on this side
			var b: Basis = pl.cam.cam.global_transform.basis
			var v: Vector3 = pl.pet.velocity
			var right := v.dot(b.x); var down := v.dot(Vector3(b.z.x, 0, b.z.z).normalized())
			var toward := (right * -sx + down * -sy) / maxf(pl.pet.speed, 1.0)
			var q := (0 if sy <= 0 else 2) + (0 if sx <= 0 else 1)
			if sx == 0.0 and sy == 0.0:
				continue
			target[q] = maxf(target[q], clampf(toward, 0.0, 1.0) * 0.42)
		pl.cam.frame_offset = pl.cam.frame_offset.lerp(off, minf(1.0, dt * 3.0))
	for i in 4:
		var k := 5.0 if target[i] > blob_push[i] else 1.2                         # squeeze quickly, ease back slowly
		blob_push[i] = lerpf(blob_push[i], target[i], minf(1.0, dt * k))
	blob_mat.set_shader_parameter("push", blob_push)


func _speed_lines(dt: float) -> void:
	for pl in players:
		if pl.lines == null:
			continue
		var p: Pet = pl.pet
		var fast := 0.0
		if p.charging > 0.0 or p.glide > 0.0 or p.scooting:
			fast = 1.0
		else:
			fast = clampf((Vector2(p.velocity.x, p.velocity.z).length() - 9.0) / 5.0, 0.0, 1.0)
		pl.lines.modulate.a = lerpf(pl.lines.modulate.a, fast * 0.8, minf(1.0, dt * 8.0))


## Someone grabbed a power-up: a player gets the anime cut-in. (Townsfolk don't: no interruptions,
## you just notice them getting up to something.)
var cut_ins := 0
func powered_up(who: Node3D, kind: String) -> void:
	for pl in players:
		if pl.pet == who:
			_cut_in(pl, who.char_name, kind)
			return


const CUT_IN_SHADER := """
shader_type canvas_item;
uniform vec4 band : source_color;
uniform float t = 0.0;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float ang = atan(p.y, p.x);
	float lines = step(0.82, fract(sin(floor(ang * 60.0) * 91.7) * 4375.85 + t * 3.0)) * smoothstep(0.12, 0.6, length(p));
	float d = (UV.y - 0.5) + (UV.x - 0.5) * 0.35;                   // a slanted band across the middle
	float in_band = step(abs(d), 0.17);
	vec3 col = mix(vec3(1.0), band.rgb, in_band);
	float a = max(lines * 0.85, in_band * 0.92);
	COLOR = vec4(col, a);
}
"""


## The anime cut-in: speed lines, a slash of colour, the name and the power, SLAM.
func _cut_in(pl: Player, who: String, kind: String) -> void:
	cut_ins += 1
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = CUT_IN_SHADER; sm.shader = sh
	sm.set_shader_parameter("band", Powers.COLOR[kind])
	bg.material = sm
	box.add_child(bg)
	var title := _label("%s\n%s" % [who.to_upper(), Powers.TITLE[kind]], 54, Color(1, 1, 1))
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.grow_vertical = Control.GROW_DIRECTION_BOTH
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	title.add_theme_constant_override("outline_size", 14)
	title.rotation = -0.12
	box.add_child(title)
	pl.view.add_child(box)
	box.modulate.a = 0.0
	title.scale = Vector2(2.4, 2.4)
	title.pivot_offset = title.size * 0.5
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(title, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v): sm.set_shader_parameter("t", v), 0.0, 6.0, 1.3)
	tw.tween_interval(0.9)
	tw.tween_property(box, "modulate:a", 0.0, 0.25)
	tw.tween_callback(box.queue_free)
	pl.cam.shake(0.25)
	Sfx.play("boom", pl.pet.global_position, -6.0, 1.3, 0.4)


# ------------------------------------------------------------------ anime reaction cut-ins (see Reaction)

const REACT := {"knocked_hard": ["OUCH!!", Color(0.95, 0.2, 0.2)], "honey": ["SWEET!!", Color(1.0, 0.7, 0.1)],
	"smash": ["BOOM!", Color(1.0, 0.45, 0.1)], "splat": ["SPLAT!", Color(0.3, 0.5, 1.0)]}
var reactions := 0                  # (tests)
var react_chance := 0.35            # everyday things only sometimes get a panel (big moments always do)
const REACT_GAP := 20.0             # seconds between panels on any one view (never a flood)
const REACT_GAP_BIG := 6.0

func _react_to(p: Pet, kind: String) -> void:
	if REACT.has(kind) and randf() < react_chance:
		react(p, REACT[kind][0], REACT[kind][1])


## A reaction panel of [who]'s face, saying [word]: on the view of the player who IS [who], or else on the
## views of anyone close enough to see it. Not too often on any one view.
func react(who: Node3D, word: String, col := Color(0.95, 0.3, 0.3), big := false) -> void:
	if who == null or not is_instance_valid(who) or state != State.PLAYING or guest:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var views: Array = []
	for pl in players:
		if pl.pet == who:
			views = [pl]
			break
	if views.is_empty():
		for pl in players:
			if not pl.leaving and pl.pet.global_position.distance_to(who.global_position) < 20.0:
				views.append(pl)
	for pl in views:
		if pl.leaving or pl.remote or now < pl.react_until or not is_instance_valid(pl.view):
			continue
		pl.react_until = now + (REACT_GAP_BIG if big else REACT_GAP)
		reactions += 1
		Reaction.show_on(pl.view, pl.vp.world_3d if pl.vp.world_3d else get_viewport().world_3d, who, word, col, pl.slot % 2 == 0)


## Something happening among the folk worth a word on screen.
## Through a doorway (into the bee cave, out again): they walk on a step as their view fades to black, and
## they're through when it fades back in. Not a pop.
func pass_through(p: Pet, to: Vector3, look := Vector3.ZERO) -> void:
	if p.has_meta("passing"):
		return
	p.set_meta("passing", true)
	var pl = null
	for x in players:
		if x.pet == p:
			pl = x
	var fwd := p.facing; fwd.y = 0.0
	p.forced = {"move": fwd.normalized() * 0.6}
	var tw := create_tween()                                 # (it's already all but black down there: this just makes sure)
	if pl and pl.flash:
		pl.flash.color = Color(0, 0, 0, pl.dark.color.a if pl.dark else 0.0)
		tw.tween_property(pl.flash, "color", Color(0, 0, 0, 1), 0.2)
	else:
		tw.tween_interval(0.2)
	tw.tween_callback(func():
		p.global_position = to
		p.velocity = Vector3.ZERO
		if look != Vector3.ZERO:
			p.facing = look.normalized()
		p.forced = {"move": (look.normalized() if look != Vector3.ZERO else p.facing) * 0.6}
		if pl and pl.cam:
			pl.cam.yaw = atan2(-p.facing.x, -p.facing.z)
			pl.cam.snap()
		if pl and pl.dark:
			pl.dark.color.a = Passage.darkness(to)                 # (the other tunnel's black end)
	)
	if pl and pl.flash:
		tw.tween_property(pl.flash, "color", Color(0, 0, 0, 0), 0.35)
	else:
		tw.tween_interval(0.35)
	tw.tween_callback(func():
		p.forced = {}
		p.remove_meta("passing")
	)


## Menus belong to their own view. In local split-screen they mute only
## that player’s controls; a solo/offline menu still pauses the world.
var menus := {}
var menu_start_guard := {}
var _menu_leave_guard := {}
var _ferry_fare_gate:Node
var pet_arcade:Node # one local visual arcade manager, no campaign authority
func _ferry_gate()->Node:
	if not is_instance_valid(_ferry_fare_gate):
		_ferry_fare_gate=preload("res://scripts/ferry_fare_gate.gd").new().setup(self)
		add_child(_ferry_fare_gate)
	return _ferry_fare_gate

func ferry_offer(ferry:Node,pet:Pet)->bool:
	return _ferry_gate().offer(ferry,pet)
func ferry_close_offer(ferry:Node,pet:Pet)->void:
	if is_instance_valid(_ferry_fare_gate):_ferry_fare_gate.close_offer(ferry,pet)
func ferry_input_blocked(slot:int)->bool:
	# Shared existing seat modal guard, also used by menu/camera/swap and LAN input.
	return (is_instance_valid(_ferry_fare_gate) and _ferry_fare_gate.blocks(slot)) or (is_instance_valid(pet_arcade) and pet_arcade.blocks(slot))
func ferry_wire_offer(pet:Pet)->Array:
	return _ferry_fare_gate.wire_offer(pet) if is_instance_valid(_ferry_fare_gate) else []
func ferry_receive_offer(row:Array)->void:
	if not row.is_empty() or is_instance_valid(_ferry_fare_gate):_ferry_gate().apply_wire(row)
func ferry_remote_reply(pet:Pet,id:String,accept:bool)->bool:
	return is_instance_valid(_ferry_fare_gate) and _ferry_fare_gate.reply_remote(pet,id,accept)



## Input consumption only stops event propagation. The movement loop still
## sees the global action, so swallow this physical press *and* its release.
func consume_menu_back(slot: int) -> void:
	_menu_leave_guard[slot] = true
	var owner := player(slot)
	if owner:
		owner.hold = 0.0
		if owner.note and not owner.leaving:
			owner.note.text = ""

func open_menu(slot: int) -> void:
	if ferry_input_blocked(slot):return
	var owner := player(slot)
	if owner and owner.remote:
		return # Host-side keyboard/controller events never open a guest menu.
	if menu_for(slot):
		return
	if not pause.is_open():
		pause.open(slot)
		return
	if pause.by_slot == slot:
		return
	var m = menus.get(slot)
	if m == null:
		m = PauseMenu.new().setup(self)
		m.name = "PauseMenu%d" % slot
		add_child(m)
		menus[slot] = m
	m.open(slot)


func menu_for(slot: int) -> PauseMenu:
	if is_instance_valid(pause) and pause.is_open() and pause.by_slot == slot:
		return pause
	var own := menus.get(slot) as PauseMenu
	return own if is_instance_valid(own) and own.is_open() else null


func local_split_menu_mode() -> bool:
	if guest or (net and net.mode != NetCoop.Mode.OFF):
		return false
	var count := 0
	for pl in players:
		if not pl.remote:
			count += 1
	return count >= 2


func _refresh_menu_pause() -> void:
	var local_split := local_split_menu_mode()
	for p: Pet in all_pets():
		p.menu_input_blocked = false
	for pl in players:
		var own_menu := menu_for(pl.slot)
		var blocks:bool=own_menu!=null or ferry_input_blocked(pl.slot)
		if pl.pet and blocks:
			pl.pet.menu_input_blocked = true
			# Releasing action into a pause must not launch a queued headbutt.
			pl.pet.winding = false
			pl.pet.wind_t = 0.0
			pl.pet.buffer = 0.0
			pl.hold = 0.0
			if pl.note and not pl.leaving:
				pl.note.text = ""
		if is_instance_valid(pl.cam):
			pl.cam.menu_input_blocked = blocks
			if blocks:
				pl.cam.pending_drag = Vector2.ZERO
	# Title co-op must poll LAN discovery, ENet and the connection deadline.
	# The title already freezes the campaign actors separately.
	var title_network := state == State.TITLE and menu_for(1) != null and pause.page == "net"
	# A host's world must keep moving for guests while their menu is open.
	# Local input is still blocked above for the player who opened it.
	var network_running: bool = net != null and net.mode != NetCoop.Mode.OFF
	# The worker's physics registration and deferred pads must not be
	# suspended by a title-only Settings popup.
	get_tree().paused = any_menu_open() and not local_split and not title_network and not network_running and not startup_world_pending()


func any_menu_open() -> bool:
	if pause and pause.is_open():
		return true
	for m in menus.values():
		if is_instance_valid(m) and m.is_open():
			return true
	return false


## Letterbox the current screens (or just the supplied ferry riders).
var in_cutscene := false
func cutscene(secs: float, riders: Array = []) -> void:
	in_cutscene = true
	var bars: Array = []
	for pl in players:
		if pl.view == null or (not riders.is_empty() and pl.pet not in riders):
			continue
		for top in [true, false]:
			var b := ColorRect.new(); b.color = Color(0, 0, 0, 1); b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not riders.is_empty():
				b.name = "FerryLetterboxTop" if top else "FerryLetterboxBottom"
			b.anchor_left = 0.0; b.anchor_right = 1.0
			b.anchor_top = 0.0 if top else 1.0; b.anchor_bottom = 0.0 if top else 1.0
			var h: float = pl.view.size.y * 0.13
			b.offset_top = -h if top else 0.0; b.offset_bottom = 0.0 if top else h
			pl.view.add_child(b)
			var tw := b.create_tween()
			tw.tween_property(b, "offset_top" if not top else "offset_bottom", -h if not top else h, 0.6).set_trans(Tween.TRANS_SINE)
			if top:
				tw.parallel().tween_property(b, "offset_top", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
			else:
				tw.parallel().tween_property(b, "offset_bottom", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
			bars.append(b)
	var t := get_tree().create_timer(secs, false)
	t.timeout.connect(_end_cutscene.bind(bars))


func _end_cutscene(bars: Array) -> void:
	in_cutscene = false
	for b in bars:
		if is_instance_valid(b):
			var tw: Tween = b.create_tween()
			tw.tween_property(b, "modulate:a", 0.0, 0.6)
			tw.tween_callback(b.queue_free)


## A note about something happening in town; with [at], only if a player's near enough to see or hear it.
const NOTE_REACH := 30.0
func folk_note(text: String, at = null) -> void:
	if not is_playing():
		return
	if at != null and not all_pets().any(func(p): return p.global_position.distance_to(at) < NOTE_REACH):
		return
	_flash(text)


## Someone's hosting on the network: a little card pops up, top right, to join with one tap.
var invite: PanelContainer
var invites := 0                    # (tests)
func _invite(ip: String, who: String) -> void:
	if state == State.TITLE or net == null or net.mode != NetCoop.Mode.OFF:
		return
	invites += 1
	if invite and is_instance_valid(invite):
		invite.queue_free()
	invite = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.08, 0.06, 0.88); sb.set_corner_radius_all(16)
	sb.border_color = Color(1.0, 0.78, 0.35); sb.set_border_width_all(3)
	sb.content_margin_left = 18; sb.content_margin_right = 18; sb.content_margin_top = 12; sb.content_margin_bottom = 12
	invite.add_theme_stylebox_override("panel", sb)
	invite.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	invite.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	invite.offset_top = 70; invite.offset_right = -20
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 14)
	var l := Label.new(); l.text = "%s\nis on your network" % who
	l.add_theme_font_size_override("font_size", 22); l.add_theme_color_override("font_color", Color(1, 0.93, 0.75))
	row.add_child(l)
	var join_b := Button.new(); join_b.text = "  Join!  "; join_b.add_theme_font_size_override("font_size", 26)
	join_b.custom_minimum_size = Vector2(120, 56)
	join_b.pressed.connect(func():
		if net.join(ip):
			_flash("Joining %s..." % who)
		if is_instance_valid(invite):
			invite.queue_free())
	row.add_child(join_b)
	var close_b := Button.new(); close_b.text = "x"; close_b.flat = true; close_b.add_theme_font_size_override("font_size", 22)
	close_b.pressed.connect(func(): if is_instance_valid(invite): invite.queue_free())
	row.add_child(close_b)
	invite.add_child(row)
	hud.add_child(invite)
	invite.modulate.a = 0.0
	var tw := invite.create_tween()
	tw.tween_property(invite, "modulate:a", 1.0, 0.3)
	tw.tween_interval(14.0)
	tw.tween_property(invite, "modulate:a", 0.0, 0.6)
	tw.tween_callback(invite.queue_free)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("bell", stiffles.global_position if stiffles else Vector3.ZERO, -6.0, 1.4)


## Starting over: the fog comes in and the thief cats take everything (scripts/cat_heist.gd).
var heist: CatHeist
func start_over() -> void:
	if heist and is_instance_valid(heist):
		return
	heist = CatHeist.new()
	add_child(heist)
	heist.start(self)


var last_flash := ""                 # (tests)
func _flash(text: String) -> void:
	last_flash = text
	banner.text = text
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)


