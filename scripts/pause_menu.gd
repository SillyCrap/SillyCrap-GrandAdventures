extends CanvasLayer
class_name PauseMenu

const ADVENTURE := preload("res://scripts/pause_adventure.gd")
const FIELD_BOOK := preload("res://scripts/pause_fieldbook.gd")
const CHILD_MIC := preload("res://scripts/story/child_mic_settings.gd")
var child_mic_toggle: CheckButton
var child_mic_permission_button: Button
var child_mic_help: Label
var child_ai_import_note:Label
var child_ai_import_serial:=0
var child_voice_import_note:Label
var child_voice_import_serial:=0
var fieldbook_projection: ColorRect
var fieldbook_finish: int = FIELD_BOOK.Finish.FROST
var fieldbook_finish_clock := 0.0
var fieldbook_shells: Array[PanelContainer] = []
# One short, local card turn. No SubViewport copy or duplicate live panel.
const PAGE_FLIP_SECONDS := 0.18
var page_flipping := false
var _flip_clock := 0.0
var _flip_source := ""
var _flip_target := ""
var _flip_return := ""
var _flip_direction := 1.0
var _flip_swapped := false
var _flip_swapping := false
var _flip_extent := Vector2.ONE
var _flip_edge: ColorRect
var fieldbook_spread: BoxContainer
var fieldbook_bearer: BoxContainer
var fieldbook_avatar: SubViewportContainer
var fieldbook_avatar_frame: Control
var fieldbook_main_spine: Control
var fieldbook_inventory_spine: Control
var fieldbook_medallion: Node3D
var fieldbook_honey_light: OmniLight3D
var fieldbook_caption: Label
var fieldbook_bearer_panel: PanelContainer
var fieldbook_nav: VBoxContainer
var fieldbook_inventory_spread: BoxContainer
var fieldbook_inventory_left: VBoxContainer
var fieldbook_inventory_right: VBoxContainer
var fieldbook_resources: GridContainer
const DEV_CHEATS := preload("res://scripts/dev_cheats.gd")
const TAROT_ALBUM := preload("res://scripts/tarot_inventory.gd")
const WARDROBE:=preload("res://scripts/cosmetic_wardrobe.gd")
const UI_FEEDBACK:=preload("res://scripts/ui_feedback.gd")
var _wardrobe_buttons:Dictionary={}
var _wardrobe_note:Label
var _wardrobe_result:=""
var _counter_buttons:Array[Button]=[]
var _counter_rows:Array=[]
var _counter_note:Label
var _counter_result:=""
var tarot_album
var dev_tarot_activate: Button
var dev_beast_choice: Button
var dev_beast_index := 0
var dev_beast_names: Array[String]=[]
var dev_test_restart: Button
var dev_beast_activate: Button
var dev_test_return: Button
var dev_capture_demo: Button
var dev_test_status: Label
var dev_beast_ids: Array[String]=[]
var dev_disable_all: Button
var _extras_button: Button
var _dev_settings_button: Button
var _dev_version_button: Button
var _dev_version_taps := 0
var _dev_last_tap := -10000
const DEV_TAPS := 7
const DEV_TAP_GAP_MSEC := 2000
var dev_code: LineEdit
var dev_status: Label
var dev_visit: Button
var dev_return: Button
var dev_enable_info: Label
var dev_enable_button: Button
## The pause menu (Start on a controller; Enter or a quick tap of Esc on the keyboard). The world stops
## while it's up. Explore the map, browse the journal, or manage your game.
## Works with a controller (d-pad/stick + A/B), the keyboard (arrows, Enter, Esc) or the mouse.

signal closed

var main
var root_box: Control
var pages := {}
var page := ""
var poster: WantedPoster
var outgoing_poster: WantedPoster
const LIVE_ATLAS := preload("res://scripts/mountain_atlas.gd")
const MAP_NARRATOR:=preload("res://scripts/ui/map_narrator_panel.gd")
var live_atlas: Control
var map_zoom_in: Button
var map_zoom_out: Button
var map_zoom_hint: Label
var _map_zoom_device := -1
var _map_trigger_left := 0.0
var _map_trigger_right := 0.0
var map_filter: Button
var map_pictures: Button
var map_narrator_button:Button
var map_narrator_panel:Control
var _map_pictures_visible:=true
var _map_selected_photos:Dictionary={}
var _map_seat_photo_state:Dictionary={}
var _map_restoring_pictures:=false
var _map_table:Control
var _map_shake:Tween
var map_recenter: Button
var map_pan: Button
var _live_tools: HBoxContainer
var _fragment_use: Button
var _fragment_stop: Button
var _fragment_slots: Array[TextureRect] = []
var _track_buttons: Dictionary = {}
var _track_note: Label
var _track_back: Button
var _inventory_back: Button
var map_count: Label
var map_back: Button
const ATLAS_PLATE := preload("res://scripts/atlas_plate.gd")
var map_plate:Control
var map_heading:Label
var map_location: Label
var _pause_summary: Label
var _pause_location: Label
var _inventory := {}
const JUI_CONVERSION := preload("res://scripts/jui_conversion_runtime.gd")
const JUI_STATE := preload("res://scripts/jui_conversion_state.gd")
const WONDERLAND_PROOF := preload("res://scripts/story/wonderland_door_proof.gd")
var _wonderland_keys: VBoxContainer
var _jui_buttons:Dictionary={}
var _jui_tool_buttons:Dictionary={}
var _doc_quest_button:Button
var _doc_machine_button:Button
var _talisman_panel:VBoxContainer
var _talisman_button:Button
var _talisman_note:Label
var _talisman_preview:TextureRect
var _jui_tools_note:Label
var _jui_note:Label
var _jui_local_result:=""
var _jui_last_action:=""

var _quest_cards := {}
var _quest_empty: Label
var _journal_filters: HBoxContainer
var _journal_groups := {}
var _journal_buttons := {}
var _journal_filter := "main"
var _journal_compact := false
var _adventure_refresh := 0.0
var _plate_entries:Dictionary={}
var _plate_open:=false
var _map_generation:=0
var reset_prompt: Label
var menu_buttons := {}
var posters_back: Button
var remembered_focus: Control
var _local_ai_panel:Control
const LOCAL_AI_PANEL=preload("res://scripts/story/child_ai_setup_panel.gd")
const PAGE_PARENT := {"local_ai_setup":"voice_conversation","track_quest":"inventory","posters": "journal", "confirm": "game", "discard": "game", "graphics": "settings", "graphics_advanced": "graphics", "graphics_neural": "graphics", "voice_conversation": "settings", "settings_audio": "settings", "settings_gameplay": "settings", "extras": "settings", "dev_enable": "extras", "dev_cheats": "extras"}
const GRAPHICS_CHOICES := {
	"output_resolution": ["Output Resolution"],
	"render_scale": ["3D Render Scale", [50, 65, 75, 85, 100, 125, 150, 200], ["50%", "65%", "75%", "85%", "100%", "125%", "150%", "200%"]],
	"anti_aliasing": ["Anti-Aliasing"],
	"material_quality": ["Materials", [0, 1, 2], ["Auto", "Lightweight", "Full"]],
	"texture_detail": ["Texture Detail", [0, 1, 2], ["Standard", "High", "Ultra"]],
	"shadow_quality": ["Shadows", [0, 1, 2], ["Off", "Low", "High"]],
	"reflections": ["Screen Reflections", [0, 1], ["Off", "On"]],
	"fluid_refraction": ["Fluid Refraction", [0, 1], ["Off", "Subtle"]],
	"frame_limit": ["Frame Limit", [0, 30, 40, 45, 60, 90, 120, 144, 165, 240], ["Unlimited", "30 FPS", "40 FPS", "45 FPS", "60 FPS", "90 FPS", "120 FPS", "144 FPS", "165 FPS", "240 FPS"]],
	"vsync": ["VSync", [0, 1], ["Off", "On"]],
	"scaling_filter": ["Upscaling", [0, 1, 2], ["Bilinear", "FSR 1", "FSR 2.2"]],
	"anisotropy": ["Texture Filtering", [0, 1, 2, 3, 4], ["Off", "2×", "4×", "8×", "16×"]],
	"mesh_detail": ["Mesh Detail (LOD)", [0, 1, 2, 4], ["Full", "Standard", "Reduced", "Low"]],
	"bloom": ["Bloom / Glow", [0, 1], ["Off", "On"]],
	"ambient_occlusion": ["Ambient Occlusion", [0, 1], ["Off", "On"]],
	"indirect_light": ["Indirect Light (SSIL)", [0, 1], ["Off", "On"]],
	"debanding": ["Debanding", [0, 1], ["Off", "On"]],
	"asset_physics": ["Asset Physics", [0, 1], ["Off", "On"]],
	"snow_footprints": ["Snow Footprints", [0, 1], ["Off", "On"]],
	"decorative_particle_rest": ["Distant Effects Rest (Test)", [0, 1], ["Off", "On"]],
	"opaque_panel_occlusion": ["Building Occlusion (Test)", [0, 1], ["Off", "On"]],
}
const GRAPHICS_ADVANCED := ["frame_limit", "vsync", "scaling_filter", "anisotropy", "mesh_detail", "bloom", "ambient_occlusion", "indirect_light", "debanding", "asset_physics", "snow_footprints", "decorative_particle_rest", "opaque_panel_occlusion"]
const GRAPHICS_PAGES := ["graphics", "graphics_advanced"]
const SETTINGS_SLIDER_PAGES := ["settings_audio", "settings_gameplay"]

var graphics_buttons := {}
var graphics_help: Label
var graphics_advanced_help: Label
var settings_sliders := {}
var slider_marked: HSlider
var slider_normal_box: StyleBoxFlat
var slider_selected_box: StyleBoxFlat
var slider_normal_thumb: Texture2D
var slider_selected_thumb: Texture2D
var slider_track: StyleBoxFlat
var slider_fill: StyleBoxFlat
var slider_selected_fill: StyleBoxFlat
var _graphics_refresh_time := 0.0
var frame_test_button: Button
var frame_test: CanvasLayer
const FRAME_TEST := preload("res://scripts/frame_test.gd")
var poster_i := 0
var poster_holder: Control
var toast: Label
var opened := 0
var game_page_button: Button


func setup(main_) -> PauseMenu:
	main = main_
	Input.joy_connection_changed.connect(_map_pad_connection)
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "PauseMenu"
	root_box = Control.new()
	root_box.clip_contents = true
	root_box.theme = UiTheme.make()                                  # (the game's one look: see ui_theme.gd)
	FIELD_BOOK.game_theme(root_box.theme)
	root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_box)
	var dim := ColorRect.new()
	_background_dim = dim
	dim.color = Color(0.04, 0.05, 0.07, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_box.add_child(dim)
	fieldbook_projection=FIELD_BOOK.backdrop()
	root_box.add_child(fieldbook_projection)
	pages.main = _main_page()
	pages.map = _map_page()
	pages.journal = _journal_page()
	pages.inventory = _inventory_page()
	pages.track_quest = _track_quest_page()
	pages.game = _game_page()
	pages.confirm = _confirm_page()
	pages.discard = _discard_page()
	pages.settings = _settings_page()
	pages.settings_audio = _settings_audio_page()
	pages.settings_gameplay = _settings_gameplay_page()
	pages.voice_conversation = _voice_conversation_page(OS.get_name() == "Android")
	if OS.get_name() in ["Windows","Linux"]:pages.local_ai_setup=_local_ai_setup_page()
	pages.extras = _extras_page()
	pages.dev_enable = _dev_enable_page()
	pages.graphics = _graphics_page()
	pages.graphics_advanced = _graphics_page(true)
	pages.posters = _posters_page()
	pages.chars = _chars_page()
	pages.net = _net_page()
	for p in pages.values():
		root_box.add_child(p)
		_track_focus(p)
	toast = Label.new()
	toast.add_theme_font_size_override("font_size", 26)
	toast.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = -80
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_box.add_child(toast)
	_title_mascot = TITLE_MASCOT.new().setup(root_box,true)
	root_box.add_child(_title_mascot)
	_title_mascot.set_active(false)
	visible = false
	return self


func is_open() -> bool:
	return visible


var fit_rect := Rect2()
var title_settings := false
var title_device := -1
var title_root_page := "settings"
const TITLE_MASCOT := preload("res://scripts/title_menu_mascot.gd")
var _title_mascot: TITLE_MASCOT
var by_slot := 1                    # the player who opened it (their view is the one "Send my view" moves)

func open(slot := 1, from_title := false, device := -1, from_title_page := "settings") -> void:
	if visible:
		return
	by_slot = slot
	_jui_last_action=""
	_jui_local_result=""
	title_settings = from_title
	fieldbook_finish_clock = 0.5
	_update_location_finish()
	fieldbook_projection.visible=not from_title
	_title_mascot.set_active(from_title)
	title_device = device
	title_root_page = from_title_page
	_background_dim.color = Color(.045,.035,.032,.49) if from_title and from_title_page=="net" else Color("#121418",.74)
	split_stick = Vector2i.ZERO
	opened += 1
	visible = true
	_fit_to_player()
	var five = main.player(5)
	if slot != 5 and five and main.players.size() > 1 and main.narrator:      # (player 5's bubble sits in the middle: covered)
		main.narrator.beat("blob%d" % clampi(slot, 1, 4), five.pet)
	toast.text = ""
	_show(title_root_page if title_settings else "main","",false)
	main._refresh_menu_pause()
	if main.get("in_cutscene")!=true:UI_FEEDBACK.play(self,"click")


func close(audible:=true) -> void:
	if not visible:
		return
	_cancel_page_flip()
	_leave_page()
	visible = false
	_title_mascot.set_active(false)
	title_settings = false
	title_device = -1
	main._refresh_menu_pause()
	if audible and main.get("in_cutscene")!=true:UI_FEEDBACK.play(self,"click")
	closed.emit()


func _leave_page() -> void:
	if page=="chars":roster_touch_id=-1;roster_touch_dragging=false
	if page == "graphics_neural" and pages.has("graphics_neural"):
		var preview:Control = pages["graphics_neural"]
		pages.erase("graphics_neural")
		fieldbook_shells.erase(preview.get_meta("flip_card"))
		preview.hide()
		preview.queue_free()
	elif page=="local_ai_setup" and is_instance_valid(_local_ai_panel):
		_local_ai_panel.leave()
	elif page == "posters":
		_clear_posters()
	elif page == "settings":
		_dev_version_taps = 0
		_dev_last_tap = -10000
	elif page == "net" and main.net:
		if title_settings and main.has_method("cancel_startup_join"): main.cancel_startup_join()
		main.net.stop_looking()
		if title_settings and main.net.mode == NetCoop.Mode.CLIENT and main.net.my_slot == 0:
			main.net.stop() # Back cancels a pending title connection, not a successful join.
	elif page == "map":
		_clear_map_zoom()
		_map_generation+=1
		_close_map_narrator()
		_close_plate()


func _back() -> void:
	if page == "graphics_neural":
		_show("graphics")
		return
	if page_flipping:
		var switched := _flip_swapped
		_cancel_page_flip()
		if not switched:
			return # A deliberate Back before edge-on keeps the original card.
	if page == "main" or (title_settings and page == title_root_page):
		close()
	else:
		_navigate_page(PAGE_PARENT.get(page, "main"), page)


func _show(which: String, from := "", audible:=true) -> void:
	if page_flipping and not _flip_swapping:
		_cancel_page_flip()
	if which=="track_quest" and (_compass()==null or _compass().available_fragments(by_slot)<1): return
	if title_settings and which in ["extras","dev_enable","dev_cheats"]:
		return
	if which == "dev_cheats":
		if not DEV_CHEATS.available(main,by_slot):
			return
		if not pages.has("dev_cheats"):
			var panel:=_dev_cheats_page()
			pages.dev_cheats=panel
			root_box.add_child(panel)
			_track_focus(panel)
	var before:=page
	if page != which:
		_leave_page()
	page = which
	for k in pages:
		pages[k].visible = k == which
	if visible:
		_fit_to_player()
	if is_instance_valid(me_vp):
		me_vp.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE if which=="main" else SubViewport.UPDATE_DISABLED
	var focus: Control
	match which:
		"main":
			var seat = main.player(by_slot)
			checkpoint_button.visible = seat != null and not seat.remote and not seat.leaving and not main.guest
			game_page_button.text = "Save & Exit" if _owns_game() and not main.guest else ("Exit Game" if main.guest else "Save / Leave Player %d" % by_slot)
			_show_me()
			_play_as_label()
			_refresh_adventure()
		"inventory","journal":
			_refresh_adventure()
		"track_quest":
			_refresh_track_chooser()
		"graphics", "graphics_advanced":
			_refresh_graphics()
		"settings":
			# Extras is an adventure-only category. The title has no cheat entry.
			_extras_button.visible = not title_settings
			if from.is_empty():
				(pages.settings as ScrollContainer).scroll_vertical = 0
			_refresh_settings_sliders()
		"settings_audio", "settings_gameplay":
			if which == "settings_gameplay":_refresh_fight_controls()
			(pages[which] as ScrollContainer).scroll_vertical = 0
			_refresh_settings_sliders()
		"voice_conversation":
			(pages.voice_conversation as ScrollContainer).scroll_vertical = 0
			_refresh_child_mic_controls()
		"local_ai_setup":
			(pages.local_ai_setup as ScrollContainer).scroll_vertical=0
			_local_ai_panel.open()
		"extras":
			# The single visible cheat entry remains the same regardless of
			# opt-in state; the next page explains offline/player permissions.
			_dev_settings_button.visible = not title_settings
		"dev_enable":
			dev_enable_button.visible = DEV_CHEATS.can_opt_in(main,by_slot)
			if dev_enable_button.visible:
				dev_enable_info.text = "Player 1 can enable offline cheat codes for this adventure session. Cheats are temporary and are not saved. Online play will not use them."
			elif main.guest or (main.net and main.net.mode != NetCoop.Mode.OFF):
				dev_enable_info.text = "Cheat codes are unavailable during online play. Return to an offline adventure to enable them."
			else:
				dev_enable_info.text = "The primary player can enable cheat codes for all local players. Ask them to open Pause → Settings → Extras → Cheat Codes."
		"game":
			var owns_game := _owns_game()
			var seat = main.player(by_slot)
			save_game_button.visible = seat != null and not seat.remote and not seat.leaving and not main.guest
			back_to_title_button.visible = owns_game and not main.guest
			return_to_title_button.visible = owns_game
			return_to_title_button.text = "Return to Title" if main.guest else "Save & Return to Title"
			reset_game_button.visible = owns_game and not main.guest
			quit_game_button.visible = _may_leave_local() or (owns_game and not OS.has_feature("web"))
			quit_game_button.text = ("Quit Game" if main.guest else "Save & Quit Game") if owns_game else "Quit Player %d" % by_slot
			(pages.game.get_meta("title") as Label).text = "EXIT GAME" if main.guest else ("SAVE & EXIT" if owns_game else "SAVE & LEAVE")
		"dev_cheats":
			dev_code.clear()
			dev_status.text = "Temporary codes; nothing is saved."
			_dev_refresh()
		"map":
			_refresh_map()
			focus = map_back
		"posters":
			_poster(poster_i, 0)
			focus = posters_back
		"net":
			if main.net and main.net.mode == NetCoop.Mode.OFF:
				main.net.look()
			_cast_label()
			_net_refresh()
		"chars":
			var pl = main.player(by_slot)
			var cur: String = pl.pet.char_name if pl else "Stiffles"
			var roster:Array=DEV_CHEATS.roster_entries(main,by_slot)
			for k in roster.size():
				if roster[k].name == cur:
					char_i = k
			_char(char_i, 0)
			focus = char_back if pick_button.disabled else pick_button
	# Visibility is seat-specific; fit after refreshing the page’s options.
	if visible and which in ["main", "game", "journal", "inventory", "track_quest", "settings", "settings_audio", "settings_gameplay", "voice_conversation", "local_ai_setup", "extras", "graphics", "graphics_advanced", "graphics_neural"]:
		_fit_to_player()
		if which in ["main","inventory","journal","track_quest"]:
			_adventure_refresh=0.0
			_fit_to_player.call_deferred()
	if which == "extras" and from in ["dev_cheats","dev_enable"] and _dev_settings_button.is_visible_in_tree():
		focus = _dev_settings_button
	if visible and which in ["settings", "settings_audio", "settings_gameplay", "voice_conversation", "local_ai_setup", "extras", "graphics", "graphics_advanced"]:
		_fit_to_player.call_deferred()
	if from=="track_quest" and which=="inventory": focus=_fragment_use if not _fragment_use.disabled else null
	if not from.is_empty() and menu_buttons.has(from):
		var returning := menu_buttons[from] as Control
		if returning.is_visible_in_tree():
			focus = returning
	if not focus:
		focus = _first_focus(pages[which].find_child("List", true, false))
	if focus:
		remembered_focus = focus
		if not main.local_split_menu_mode():
			_grab_focus_on_page.call_deferred(weakref(focus),which)
	# _show commits a page at the real flip midpoint (or a direct successful
	# navigation). Canceled flips and denied/same-page requests stay silent.
	if visible and main.get("in_cutscene")!=true:UI_FEEDBACK.page_changed(self,before,page,audible)


func _grab_focus_on_page(target_ref: WeakRef, expected_page: String) -> void:
	var target:=target_ref.get_ref() as Control
	if visible and page == expected_page and is_instance_valid(target) and target.is_inside_tree() and target.is_visible_in_tree():
		target.grab_focus()


## Page presses turn the existing card over its vertical centerline. The
## previous content stays alive until edge-on; only one page is ever visible.
## Immediate _show remains the programmatic entry point (initial open, etc).
func _navigate_page(which: String, from := "") -> void:
	if page_flipping or which == page:
		return
	if not visible or page.is_empty() or not pages.has(page):
		_show(which, from)
		return
	if not pages.has(which) and which != "dev_cheats":
		return
	if which == "track_quest" and (_compass() == null or _compass().available_fragments(by_slot) < 1):
		return
	if title_settings and which in ["extras","dev_enable","dev_cheats"]:
		return
	if which == "dev_cheats" and not DEV_CHEATS.available(main, by_slot):
		return
	_flip_source = page
	_flip_target = which
	_flip_return = from
	_flip_direction = 1.0 if from.is_empty() else -1.0
	_flip_swapped = false
	_flip_clock = 0.0
	_flip_extent = _flip_face_extent(pages[page])
	# Normalize to the player's rectangle so a resize during the turn cannot
	# leave a physical card sized for the old viewport.
	var seat_size := _player_rect().size
	_flip_extent /= Vector2(maxf(1.0, seat_size.x), maxf(1.0, seat_size.y))
	page_flipping = true
	if not is_instance_valid(_flip_edge):
		_flip_edge = ColorRect.new()
		_flip_edge.name = "CardEdge"
		_flip_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flip_edge.z_index = 4
		root_box.add_child(_flip_edge)
	_flip_edge.hide()
	_set_flip_pose(0.0)


func _flip_face_extent(face: Control) -> Vector2:
	var card := face.get_meta("flip_card", face) as Control
	var card_size := card.size
	if card_size.x < 2.0 or card_size.y < 2.0:
		card_size = card.get_combined_minimum_size()
	return Vector2(maxf(1.0,card_size.x),maxf(1.0,card_size.y)) * root_box.scale


func _reset_flip_face(id: String) -> void:
	var face := pages.get(id) as Control
	if is_instance_valid(face):
		face.scale = Vector2.ONE
		face.rotation = 0.0
		face.pivot_offset = Vector2.ZERO
		face.modulate = Color.WHITE


func _cancel_page_flip() -> void:
	if page_flipping:
		_reset_flip_face(_flip_source)
		_reset_flip_face(page)
	page_flipping = false
	_flip_clock = 0.0
	_flip_source = ""
	_flip_target = ""
	_flip_return = ""
	_flip_swapped = false
	if is_instance_valid(_flip_edge):
		_flip_edge.hide()


func _set_flip_pose(progress: float) -> void:
	var face := pages.get(page) as Control
	if not is_instance_valid(face):
		return
	# All journal shells are centered in the seat. Keep the hinge fixed
	# there even during the midpoint's deferred container layout; deriving
	# it from the new shell before that sort could make two separate edges.
	face.pivot_offset = root_box.size * 0.5 - face.position
	var angle := PI * progress
	var thickness := sin(angle)
	var side := maxf(0.012,absf(cos(angle)))
	var physical_extent := _flip_extent * _player_rect().size
	var compensation := Vector2.ONE
	if _flip_swapped:
		# Preserve the first face's silhouette at edge-on, then settle only
		# as much as needed for the destination's original readable layout.
		var extent := _flip_face_extent(face)
		var ratio := physical_extent / extent
		ratio = ratio.clamp(Vector2(.35,.35),Vector2(2.7,2.7))
		compensation = ratio.lerp(Vector2.ONE,smoothstep(.5,1.0,progress))
	face.scale = Vector2(side,1.0-thickness*.018) * compensation
	face.rotation = deg_to_rad(1.8) * _flip_direction * sin(angle*2.0)
	var shade := 1.0 - thickness*.23
	face.modulate = Color(shade,shade,shade,1.0)
	# One narrow reflective binding at the exact crossover hides the seam
	# between old and new contents. Never another full card or a fade.
	if is_instance_valid(_flip_edge):
		var lit := smoothstep(.985,.9998,thickness)
		_flip_edge.visible = lit > .02
		var extent_y := physical_extent.y / maxf(.01,root_box.scale.y)
		_flip_edge.color = Color(.86,.71,.45,lit*.88)
		_flip_edge.size = Vector2(3.0,extent_y*.982)
		_flip_edge.position = (root_box.size-_flip_edge.size)*.5


func _advance_page_flip(dt: float) -> void:
	if not page_flipping:
		return
	_flip_clock = minf(PAGE_FLIP_SECONDS,_flip_clock+maxf(0.0,dt))
	var progress := _flip_clock/PAGE_FLIP_SECONDS
	if progress >= .5 and not _flip_swapped:
		_reset_flip_face(_flip_source)
		_flip_swapping = true
		_show(_flip_target,_flip_return)
		_flip_swapping = false
		if page != _flip_target:
			_cancel_page_flip()
			return
		_flip_swapped = true
	if progress >= 1.0:
		_cancel_page_flip()
		return
	_set_flip_pose(progress)


## A seat's own input is consumed during the turn. Back is deliberate:
## before halfway cancel; after halfway start the normal reverse turn.
func _guard_flip_input(e: InputEvent) -> bool:
	if not page_flipping:
		return false
	get_viewport().set_input_as_handled()
	if e is InputEventJoypadMotion:
		if e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var axis := 0 if e.axis == JOY_AXIS_LEFT_X else 1
			if absf(e.axis_value) < .38:
				split_stick[axis] = 0
			elif absf(e.axis_value) > .57:
				split_stick[axis] = int(signf(e.axis_value))
	elif e.is_pressed() and not e.is_echo():
		if (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START) or _is_start(e):
			main.menu_start_guard[by_slot] = Engine.get_process_frames() + 1
			close()
		elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("p%d_leave" % by_slot):
			_back_from_event(e)
	return true


## The camera choice is the player's own (whoever opened the menu): saved for their slot.
func _camera_pick(v: float, cname: Label) -> void:
	var i := int(v)
	cname.text = PetCamera.VIEWS[i][0]
	SaveGame.set_setting("camera_p%d" % by_slot, i)
	var pl = main.player(by_slot)
	if pl and pl.cam:
		pl.cam.set_view(i)


## Sit the menu inside the screen of the player who opened it (shrunk to fit a small split).
func _player_rect() -> Rect2:
	var pl = main.player(by_slot)
	var full: Vector2 = root_box.get_viewport_rect().size if root_box.is_inside_tree() else Vector2(1280, 720)
	var r := Rect2(Vector2.ZERO, full)
	if pl and pl.view and main.players.size() > 1 and not pl.remote:
		r = Rect2(pl.view.position, pl.view.size)
	return r


func _fit_to_player() -> void:
	var pl = main.player(by_slot)
	var r := _player_rect()
	fit_rect = r
	if is_instance_valid(fieldbook_spread) and page == "main":
		var spread: bool = r.size.x >= 850.0 and r.size.x / maxf(1.0,r.size.y)>=1.35
		fieldbook_spread.vertical=not spread
		fieldbook_bearer.vertical=spread
		fieldbook_avatar_frame.custom_minimum_size=Vector2(224.,224.) if spread else Vector2(132.,132.)
		fieldbook_main_spine.visible=spread
		fieldbook_bearer_panel.custom_minimum_size.x=262. if spread else 0.
		fieldbook_nav.custom_minimum_size.x=545. if spread else 0.
		fieldbook_nav.alignment=BoxContainer.ALIGNMENT_CENTER if spread else BoxContainer.ALIGNMENT_BEGIN
		fieldbook_caption.text="Adventure\nPaused" if spread else "ADVENTURE PAUSED"
		fieldbook_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if spread else HORIZONTAL_ALIGNMENT_LEFT
	if is_instance_valid(fieldbook_inventory_spread) and page == "inventory":
		var spread: bool = r.size.x>=990.0 and r.size.x/maxf(1.0,r.size.y)>=1.35
		fieldbook_inventory_spread.vertical=not spread
		fieldbook_inventory_left.custom_minimum_size.x=448. if spread else 0.
		fieldbook_inventory_right.custom_minimum_size.x=448. if spread else 0.
		fieldbook_resources.columns=1 if spread else 2
		fieldbook_inventory_spine.visible=spread
	if page == "journal":
		_layout_journal(r.size)
	if page == "chars":
		_fit_roster_layout(r.size)

	var k := clampf(minf(r.size.x / 1280.0, r.size.y / 720.0) * 1.35, 0.5, 1.0)   # (small views: the whole menu shrinks, still readable)
	var list := pages[page].find_child("List", true, false) as Control if page != "" and pages.has(page) else null
	if list:                                                          # and shrinks to fit everything on this page: no scrolling
		var safe_x:=74.0 if page!="chars" else 78.0
		var vertical_safe := 96.0 if r.size.x >= 850.0 and r.size.y >= 600.0 else 82.0
		var need := list.get_combined_minimum_size().y + vertical_safe
		k = clampf(minf(k, r.size.y / need), 0.42, 1.0)
		k = minf(k, r.size.x / (list.get_combined_minimum_size().x + safe_x))
		if page in ["main","inventory","journal","track_quest","chars","settings","settings_audio","settings_gameplay","voice_conversation","local_ai_setup","extras","graphics","graphics_advanced","graphics_neural"]:
			# Fit the content itself, not a 1280-wide reference screen. This
			# recovers useful text size in portrait, split and P5 bubble seats.
			k = minf(1.0,minf(r.size.y / need,r.size.x / (list.get_combined_minimum_size().x + safe_x)))
		if page == "inventory" and (r.size.x<990.0 or r.size.y<600.0):
			# Inventory is already a focus-following ScrollContainer. Keep
			# compact touch/split labels readable; scroll vertically instead
			# of shrinking every row as owned collections grow.
			var inv_width_fit := r.size.x / (list.get_combined_minimum_size().x + safe_x)
			k = minf(1.0, minf(inv_width_fit, maxf(.65, r.size.y / 720.0)))
		if page in ["journal","track_quest"]:
			# These pages already use a native focus-following ScrollContainer.
			# Long quest histories/guide lists must scroll instead of shrinking
			# every active objective to a few illegible pixels.
			var reading_scale:=minf(1.0,minf(r.size.x/(list.get_combined_minimum_size().x+safe_x),maxf(.65,r.size.y/720.0)))
			k=maxf(k,reading_scale)

	if page == "chars":
		var row := pages.chars.get_child(0) as Control
		k = minf(k, r.size.x / (row.get_combined_minimum_size().x + 24.0))
	elif page == "posters":
		k = minf(k, minf(r.size.x / 620.0, r.size.y / 730.0))
	root_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root_box.position = r.position
	root_box.scale = Vector2(k, k)
	root_box.size = r.size / k
	if is_instance_valid(map_count):
		map_count.visible = root_box.size.x >= 595.0
	if is_instance_valid(map_narrator_panel):map_narrator_panel.fit_width(root_box.size.x-28.)
	var game_settings := pages.get("settings_gameplay") as Control
	var cs := game_settings.find_child("CameraPick", true, false) as HSlider if game_settings else null
	if cs and pl and pl.cam:
		cs.set_value_no_signal(pl.cam.view)
		(cs.get_parent().get_child(2) as Label).text = PetCamera.VIEWS[pl.cam.view][0]


func _first_focus(n: Node) -> Control:
	if n == null:
		return null
	for c in n.get_children():
		if c is Control:
			if not c.is_visible_in_tree():
				continue
			if c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and c.disabled):
				return c
		var inner := _first_focus(c)
		if inner:
			return inner
	return null


## A menu sound (not in the 3D world: the world's paused).
# The root viewport has one native focus owner. Split-screen selection is
# logical and local to this menu; never forward another seat's pad press/release.
var split_stick := Vector2i.ZERO
var split_ring: Panel

func _split_input(e: InputEvent) -> void:
	var pad := e is InputEventJoypadButton or e is InputEventJoypadMotion
	if not pad and not e is InputEventKey:
		return
	var owner := _split_event_owner(e)
	if owner != by_slot:
		if owner == 0 and main.has_method("recover_paused_pad") and main.recover_paused_pad(e):
			get_viewport().set_input_as_handled()
			return
		if owner == 0 and e is InputEventJoypadButton and e.pressed 				and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_START] and main.free_slot() > 0:
			return # the main game handles joining a controller that has no seat
		if owner > 0 and main.menu_for(owner):
			return # the other open menu gets its own copy of this event
		if owner > 0 and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
			main.open_menu(owner)
		get_viewport().set_input_as_handled()
		return

	if _guard_flip_input(e):
		return
	if _consume_map_zoom(e):return
	var control := _split_selection()
	# Only the seat that owns keyboard typing may use native text editing.
	if e is InputEventKey and control is LineEdit and control.has_focus() \
			and not e.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if e.is_echo():
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		# Main also polls Start to open menus. Ignore this closing press there.
		main.menu_start_guard[by_slot] = Engine.get_process_frames() + 1
		close()
		return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("p%d_leave" % by_slot):
		_back_from_event(e)
		return

	var dir := Vector2i.ZERO
	if e is InputEventJoypadMotion:
		# Use the left stick as discrete direction taps, never as continuous
		# movement or accidental right-stick menu input.
		if e.axis != JOY_AXIS_LEFT_X and e.axis != JOY_AXIS_LEFT_Y:
			return
		var axis := 0 if e.axis == JOY_AXIS_LEFT_X else 1
		if absf(e.axis_value) < .38:
			split_stick[axis] = 0
		elif absf(e.axis_value) > .57 and int(signf(e.axis_value)) != split_stick[axis]:
			split_stick[axis] = int(signf(e.axis_value))
			dir[axis] = split_stick[axis]
	elif e.is_pressed():
		for row: Array in [["left", Vector2i.LEFT], ["right", Vector2i.RIGHT],
				["up", Vector2i.UP], ["down", Vector2i.DOWN]]:
			if e.is_action_pressed("ui_" + str(row[0])) or e.is_action_pressed("p%d_%s" % [by_slot, row[0]]):
				dir = row[1]
				break
	if dir != Vector2i.ZERO:
		_split_move(control, dir)
		return
	if not e.is_action_pressed("ui_accept") and not e.is_action_pressed("p%d_jump" % by_slot):
		return
	if control==live_atlas and page=="map":
		if not live_atlas.inspect_center():remembered_focus=map_pan
		return
	if control is BaseButton and not control.disabled:
		if control.toggle_mode:
			control.set_pressed_no_signal(not control.button_pressed)
			control.toggled.emit(control.button_pressed)
		control.pressed.emit()
	elif control is LineEdit and e is InputEventKey:
		control.grab_focus()


func _split_event_owner(e: InputEvent) -> int:
	if not e is InputEventKey:
		for pl in main.players:
			if not pl.remote and not pl.leaving and pl.device >= 0 and pl.device == e.device:
				return pl.slot
		return 0
	var keyboard_two = main.player(2)
	if keyboard_two and keyboard_two.device < 0 and not keyboard_two.remote and not keyboard_two.leaving:
		for action: String in Game.ACTIONS:
			if e.is_action("p2_" + action):
				return 2
	var keyboard_one = main.player(1)
	return 1 if keyboard_one and not keyboard_one.remote and not keyboard_one.leaving else 0


func _split_selection() -> Control:
	var pane := pages[page] as Control
	if _split_focus_valid(remembered_focus, pane):
		return remembered_focus
	return _first_focus(pane.find_child("List", true, false))


func _split_focus_valid(control: Control, pane: Control) -> bool:
	return is_instance_valid(control) and pane.is_ancestor_of(control) and control.is_visible_in_tree() \
		and control.focus_mode != Control.FOCUS_NONE and not (control is BaseButton and control.disabled)


func _split_move(control: Control, dir: Vector2i) -> void:
	if page=="inventory" and dir.x!=0 and control==dev_beast_choice and is_instance_valid(dev_beast_choice):
		_cycle_dev_beast(dir.x)
		return
	if page=="inventory" and is_instance_valid(tarot_album) and dir.x!=0 and tarot_album.is_card_control(control):
		tarot_album.cycle(dir.x)
		return
	if control==live_atlas and page=="map":
		live_atlas.pan(Vector2(dir)); return
	if page=="chars":
		_roster_direction(dir)
		return
	if dir.x:
		if page == "posters":
			_poster(poster_i + dir.x, dir.x)
			return
		if control is HSlider:
			control.value += dir.x * control.step
			return
		if page in GRAPHICS_PAGES:
			for key: String in graphics_buttons:
				if graphics_buttons[key] == control and not control.disabled:
					_cycle_graphic(key, dir.x)
					return
	if not control:
		return
	var side := SIDE_LEFT if dir.x < 0 else SIDE_RIGHT if dir.x > 0 else SIDE_TOP if dir.y < 0 else SIDE_BOTTOM
	var next := control.find_valid_focus_neighbor(side)
	var pane := pages[page] as Control
	if not _split_focus_valid(next, pane):
		# Native focus can search past this pane. Keep the fallback local.
		var origin := control.get_global_rect().get_center()
		var direction := Vector2(dir)
		var best := INF
		for item: Control in pane.find_children("*", "Control", true, false):
			if item == control or item.focus_mode != Control.FOCUS_ALL or not _split_focus_valid(item, pane):
				continue
			var offset := item.get_global_rect().get_center() - origin
			var ahead := offset.dot(direction)
			if ahead < 1.0:
				continue
			var cost := ahead + 3.0 * absf(offset.cross(direction))
			if cost < best:
				best = cost
				next = item
	if _split_focus_valid(next, pane):
		remembered_focus = next
		if control!=next:UI_FEEDBACK.play(self,"click")
		var scroll := pages[page] as ScrollContainer
		if scroll:
			scroll.ensure_control_visible(next)


func _split_highlight() -> void:
	if is_instance_valid(live_atlas):
		live_atlas.set_pan_focus(visible and page=="map" and main.local_split_menu_mode() and _split_selection()==live_atlas)
	if not visible or page in GRAPHICS_PAGES or not main.local_split_menu_mode():
		if is_instance_valid(split_ring):
			split_ring.hide()
		return
	var control := _split_selection()
	if not control or (page in SETTINGS_SLIDER_PAGES and control is HSlider):
		if is_instance_valid(split_ring):
			split_ring.hide()
		return
	if not is_instance_valid(split_ring):
		split_ring = Panel.new()
		split_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		split_ring.focus_mode = Control.FOCUS_NONE
		var border := StyleBoxFlat.new()
		border.bg_color = Color.TRANSPARENT
		border.border_color = Color(.98, .8, .53, .9)
		border.set_border_width_all(2)
		border.set_corner_radius_all(5)
		split_ring.add_theme_stylebox_override("panel", border)
		control.add_child(split_ring)
	elif split_ring.get_parent() != control:
		split_ring.reparent(control, false)
	split_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split_ring.show()


## Godot's GUI focus is viewport-wide. Restore this player's last control before
## forwarding their pad event to the GUI, and never swallow another open menu's pad.
func _input(e: InputEvent) -> void:
	if not visible:
		return
	if page_flipping and (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):
		if _player_rect().has_point(e.position):
			get_viewport().set_input_as_handled()
			return
	if not page_flipping and page=="chars" and _roster_touch_input(e):
		get_viewport().set_input_as_handled()
		return
	if not page_flipping and page=="inventory" and is_instance_valid(tarot_album) and tarot_album.handle_pointer(e):
		get_viewport().set_input_as_handled()
		return
	if main.local_split_menu_mode():
		_split_input(e)
		return
	if e is InputEventKey and _guard_flip_input(e):
		return
	if e is InputEventKey and _consume_map_zoom(e):return
	if e is InputEventKey and (e.is_action("ui_cancel") or e.is_action("p%d_leave" % by_slot)):
		# Catch Esc on the original edge, even while GUI focus is in a field.
		get_viewport().set_input_as_handled()
		if e.is_pressed() and not e.is_echo():
			_back_from_event(e)
		return
	if (page in ["chars", "settings", "settings_audio", "settings_gameplay", "voice_conversation", "local_ai_setup", "inventory"] or page in GRAPHICS_PAGES or page == "graphics_neural") and e is InputEventKey and not e.is_echo() and _menu_navigation(e):
		get_viewport().set_input_as_handled()
		return
	if not (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		return
	var owner_slot := by_slot if title_settings and main.title_menu_accepts_pad(e) else 0
	for pl in main.players:
		if pl.device == e.device:
			owner_slot = pl.slot
			break
	if owner_slot != by_slot:
		if owner_slot == 0 and not title_settings and main.has_method("recover_paused_pad") and main.recover_paused_pad(e):
			get_viewport().set_input_as_handled()
			return
		var other = main.pause if main.pause.is_open() and main.pause.by_slot == owner_slot else main.menus.get(owner_slot)
		if is_instance_valid(other) and other.is_open():
			return
		if owner_slot > 0 and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
			main.open_menu(owner_slot)
		get_viewport().set_input_as_handled()
		return
	if _guard_flip_input(e):
		return
	if _consume_map_zoom(e):return
	var current := get_viewport().gui_get_focus_owner()
	if current and root_box.is_ancestor_of(current):
		remembered_focus = current
	elif is_instance_valid(remembered_focus) and remembered_focus.is_visible_in_tree():
		remembered_focus.grab_focus()
	if (title_settings or page in ["chars", "settings", "settings_audio", "settings_gameplay", "voice_conversation", "local_ai_setup", "inventory"] or page in GRAPHICS_PAGES or page == "graphics_neural") and e is InputEventJoypadMotion:
		# Use edge-triggered stick steps on the title's modal pages too, rather
		# than relying on the viewport's gamepad repeat and directional focus.
		get_viewport().set_input_as_handled()
		if e.axis != JOY_AXIS_LEFT_X and e.axis != JOY_AXIS_LEFT_Y:
			return
		var axis := 0 if e.axis == JOY_AXIS_LEFT_X else 1
		if absf(e.axis_value) < .38:
			split_stick[axis] = 0
		elif absf(e.axis_value) > .57 and int(signf(e.axis_value)) != split_stick[axis]:
			split_stick[axis] = int(signf(e.axis_value))
			var direction := Vector2i.ZERO
			direction[axis] = split_stick[axis]
			_split_move(_split_selection(), direction)
			if _split_focus_valid(remembered_focus, pages[page]):
				remembered_focus.grab_focus()
		return
	if _menu_navigation(e):
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if page_flipping or not visible or main.local_split_menu_mode() or e is InputEventJoypadButton or e is InputEventJoypadMotion:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus and not root_box.is_ancestor_of(focus):
		return
	if _menu_navigation(e):
		get_viewport().set_input_as_handled()


func _menu_navigation(e: InputEvent) -> bool:
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("p%d_leave" % by_slot):
		_back_from_event(e)
		return true
	if _is_start(e):
		main.menu_start_guard[by_slot] = Engine.get_process_frames() + 1
		close()
		return true
	if page=="chars":
		for item:Array in [["left",Vector2i.LEFT],["right",Vector2i.RIGHT],["up",Vector2i.UP],["down",Vector2i.DOWN]]:
			if e.is_action_pressed("ui_"+str(item[0])) or e.is_action_pressed("p%d_%s"%[by_slot,item[0]]):
				_roster_direction(item[1])
				return true
	# Controller d-pad (and keyboard through _unhandled_input) changes
	# the visibly selected slider/value; do not depend on Slider's
	# platform-specific native focus adjustment behavior.
	var adjust := int(e.is_action_pressed("ui_right")) - int(e.is_action_pressed("ui_left"))
	if adjust != 0:
		var focus := get_viewport().gui_get_focus_owner()
		if _split_focus_valid(focus, pages[page]):
			if page=="inventory" and focus==dev_beast_choice and is_instance_valid(dev_beast_choice):
				_cycle_dev_beast(adjust)
				return true
			if page=="inventory" and is_instance_valid(tarot_album) and tarot_album.is_card_control(focus):
				tarot_album.cycle(adjust)
				return true
			if page in SETTINGS_SLIDER_PAGES and focus is HSlider:
				focus.value += adjust * focus.step
				return true
			if page in GRAPHICS_PAGES and focus is Button:
				for key: String in graphics_buttons:
					if focus == graphics_buttons[key] and not focus.disabled:
						_cycle_graphic(key, adjust)
						return true
	if page == "posters":
		var dir := int(e.is_action_pressed("ui_right")) - int(e.is_action_pressed("ui_left"))
		if dir != 0:
			_poster(poster_i + dir, dir)
			return true
	return false


func _back_from_event(e: InputEvent) -> void:
	if e.is_action_pressed("p%d_leave" % by_slot):
		main.consume_menu_back(by_slot)
	_back()


func _is_start(e: InputEvent) -> bool:
	for s in range(1, 6):
		if InputMap.has_action("p%d_start" % s) and e.is_action_pressed("p%d_start" % s) and not e.is_action_pressed("ui_accept"):
			return true
	return false


# ------------------------------------------------------------------ pages

func _panel(title: String) -> Control:
	# a scrolling page (on a small screen everything's still reachable; it follows the highlighted button)
	var page_ := ScrollContainer.new()
	page_.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page_.follow_focus = true
	var center := CenterContainer.new(); center.name = "Center"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_.add_child(center)
	var col := VBoxContainer.new()
	col.name = "List"
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size = Vector2(420, 0)
	var shell := PanelContainer.new()
	shell.add_theme_stylebox_override("panel", ADVENTURE.carved_frame())
	fieldbook_shells.append(shell)
	FIELD_BOOK.decorate(shell,func():return remembered_focus)
	center.add_child(shell)
	shell.add_child(col)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	FIELD_BOOK.heading(t,44)
	t.add_theme_color_override("font_color", Color("#f6d397"))
	t.add_theme_color_override("font_outline_color", Color("#0B1020"))
	t.add_theme_constant_override("outline_size", 0)
	page_.set_meta("flip_card", shell)
	page_.set_meta("title", t)
	return page_


func _track_focus(node: Node) -> void:
	if node is Control and node.focus_mode == Control.FOCUS_ALL:
		node.focus_entered.connect(func(): remembered_focus = node)
	for child in node.get_children():
		_track_focus(child)


func _button(text: String, into: Control, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 26)
	b.custom_minimum_size = Vector2(420, 48)
	b.pressed.connect(f)
	b.focus_entered.connect(func(): remembered_focus = b)
	into.add_child(b)
	return b


func _page_button(text: String, into: Control, target: String) -> Button:
	var b := _button(text, into, func(): _navigate_page(target))
	menu_buttons[target] = b
	return b


## Remote guests leave through Multiplayer; the primary slot owns the game.
func _may_leave_local() -> bool:
	if by_slot <= 1 or main.guest:
		return false
	var pl = main.player(by_slot)
	return pl != null and not pl.remote and not pl.leaving


func _leave_local() -> void:
	if not _may_leave_local():
		return
	var pl = main.player(by_slot)  # capture the owner before closing
	close()
	main.leave(pl)


func _main_page() -> Control:
	var p := _panel("PAUSED")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.custom_minimum_size = Vector2(590, 0)
	col.add_theme_constant_override("separation", 7)
	fieldbook_spread=BoxContainer.new()
	fieldbook_spread.vertical=true
	fieldbook_spread.add_theme_constant_override("separation",16)
	col.add_child(fieldbook_spread)
	fieldbook_bearer_panel=PanelContainer.new()
	fieldbook_bearer_panel.add_theme_stylebox_override("panel",FIELD_BOOK.plaque(ADVENTURE.TEAL,"normal",12.0,12))
	fieldbook_spread.add_child(fieldbook_bearer_panel)
	fieldbook_main_spine=FIELD_BOOK.spine();fieldbook_spread.add_child(fieldbook_main_spine);fieldbook_main_spine.hide()
	fieldbook_bearer=BoxContainer.new()
	fieldbook_bearer.add_theme_constant_override("separation",13)
	fieldbook_bearer.alignment=BoxContainer.ALIGNMENT_CENTER
	fieldbook_bearer_panel.add_child(fieldbook_bearer)
	fieldbook_bearer.add_child(_me_box())
	var heading := VBoxContainer.new(); heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL; heading.alignment=BoxContainer.ALIGNMENT_CENTER; fieldbook_bearer.add_child(heading)
	var title: Label=p.get_meta("title"); title.text="ADVENTURE PAUSED"; title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT; FIELD_BOOK.heading(title,38); heading.add_child(title)
	fieldbook_caption=title
	heading.add_child(ADVENTURE.section("YOUR FIELD GUIDE",ADVENTURE.BLUE))
	_pause_summary = ADVENTURE.note("",20,ADVENTURE.HONEY); heading.add_child(_pause_summary)
	_pause_location = ADVENTURE.note("",18,ADVENTURE.DIM); heading.add_child(_pause_location)
	fieldbook_nav=VBoxContainer.new()
	fieldbook_nav.add_theme_constant_override("separation",7)
	fieldbook_nav.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	fieldbook_spread.add_child(fieldbook_nav)
	# Keep navigation order and focus links identical to the compact layout.
	col=fieldbook_nav
	var resume := _button("Resume",col,close); resume.name="ResumeButton"
	resume.custom_minimum_size.x=340
	ADVENTURE.button_style(resume,ADVENTURE.GREEN,true)
	checkpoint_button = _button("Return to Checkpoint",col,_return_to_checkpoint)
	checkpoint_button.name = "ReturnToCheckpointButton"
	checkpoint_button.custom_minimum_size.x=340
	ADVENTURE.button_style(checkpoint_button,ADVENTURE.HONEY)
	col.add_child(ADVENTURE.section("EXPLORE & COLLECT",ADVENTURE.TEAL))
	var grid := GridContainer.new(); grid.columns=2; grid.add_theme_constant_override("h_separation",8); grid.add_theme_constant_override("v_separation",7); col.add_child(grid)
	_main_tile("World Map",grid,"map",ADVENTURE.TEAL)
	_main_tile("Inventory",grid,"inventory",ADVENTURE.HONEY)
	_main_tile("Quest Tracker",grid,"journal",ADVENTURE.VIOLET)
	_main_tile("Character",grid,"chars",ADVENTURE.BLUE).name="PlayAsButton"
	col.add_child(ADVENTURE.section("SESSION",ADVENTURE.BLUE))
	var session := GridContainer.new(); session.columns=2; session.add_theme_constant_override("h_separation",8); col.add_child(session)
	_main_tile("Multiplayer",session,"net",ADVENTURE.GREEN)
	_main_tile("Settings",session,"settings",ADVENTURE.BLUE)
	game_page_button = _page_button("Save & Exit",col,"game")
	game_page_button.name = "SaveExitButton"
	game_page_button.custom_minimum_size.x=340
	ADVENTURE.button_style(game_page_button,ADVENTURE.HONEY)
	col.add_child(ADVENTURE.note("A / Enter: Select  •  B / Esc: Back  •  Start: Resume",16))
	var map: Button=menu_buttons.map; var inventory:Button=menu_buttons.inventory
	var journal:Button=menu_buttons.journal; var chars:Button=menu_buttons.chars
	var net:Button=menu_buttons.net; var settings:Button=menu_buttons.settings
	_link_vertical(resume,checkpoint_button); _link_vertical(checkpoint_button,map)
	_link_vertical(map,journal); _link_vertical(inventory,chars); _link_vertical(journal,net); _link_vertical(chars,settings)
	_link_vertical(net,game_page_button); settings.focus_neighbor_bottom=settings.get_path_to(game_page_button)
	inventory.focus_neighbor_top=inventory.get_path_to(checkpoint_button)
	_link_horizontal(map,inventory); _link_horizontal(journal,chars); _link_horizontal(net,settings)
	return p

func _link_vertical(a: Control, b: Control) -> void:
	a.focus_neighbor_bottom=a.get_path_to(b); b.focus_neighbor_top=b.get_path_to(a)

func _link_horizontal(a: Control, b: Control) -> void:
	a.focus_neighbor_right=a.get_path_to(b); b.focus_neighbor_left=b.get_path_to(a)

func _main_tile(label: String, parent: Control, target: String, tint: Color) -> Button:
	var b := _page_button(label,parent,target)
	b.custom_minimum_size=Vector2(270,49)
	b.add_theme_font_size_override("font_size",24)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	ADVENTURE.button_style(b,tint)
	var pictogram: String={"map":"map","inventory":"honey","journal":"quest","chars":"pet","net":"people","settings":"gear"}.get(target,"quest")
	b.icon=ADVENTURE.icon(pictogram,tint)
	b.add_theme_constant_override("icon_max_width",26)
	return b

func _map_page() -> Control:
	var p := MarginContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "top", "right", "bottom"]:
		p.add_theme_constant_override("margin_" + edge, 14)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	p.add_child(col)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	col.add_child(bar)
	map_back = _map_button("Back",bar,_back,72.)
	map_heading=Label.new()
	map_heading.text="Mountain Atlas"
	map_heading.clip_text=true
	FIELD_BOOK.heading(map_heading,31)
	map_heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.add_child(map_heading)
	map_count=Label.new()
	map_count.add_theme_font_size_override("font_size",18)
	map_count.add_theme_color_override("font_color",ADVENTURE.HONEY)
	bar.add_child(map_count)
	map_narrator_button=_map_button("Narrator",bar,_toggle_map_narrator,104.)
	map_narrator_button.tooltip_text="Ask the narrator about your adventure."
	var tools := HBoxContainer.new(); tools.add_theme_constant_override("separation",6); col.add_child(tools)
	map_location=ADVENTURE.note("Uncharted ground",18,ADVENTURE.TEAL); map_location.clip_text=true; map_location.autowrap_mode=TextServer.AUTOWRAP_OFF; tools.add_child(map_location)
	map_pictures=_map_button("Hide pictures",tools,_atlas_toggle_pictures,128.)
	_live_tools=HBoxContainer.new(); _live_tools.add_theme_constant_override("separation",5); col.add_child(_live_tools)
	map_zoom_out=_map_button("−",_live_tools,_atlas_zoom.bind(1./1.4),40.)
	map_zoom_in=_map_button("+",_live_tools,_atlas_zoom.bind(1.4),40.)
	map_zoom_hint=ADVENTURE.note("",14,ADVENTURE.TEAL)
	_live_tools.add_child(map_zoom_hint)
	_map_button("Fit",_live_tools,func():live_atlas.reset_view(),46.)
	map_recenter=_map_button("Here",_live_tools,_atlas_reset,60.)
	map_pan=_map_button("Pan",_live_tools,_atlas_pan_focus,60.)
	map_filter=_map_button("All landmarks",_live_tools,_atlas_filter,150.)
	map_filter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var body:=HBoxContainer.new();body.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_theme_constant_override("separation",8);col.add_child(body)
	var panel:=Control.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	panel.clip_contents=true
	body.add_child(panel)
	map_narrator_panel=MAP_NARRATOR.new();body.add_child(map_narrator_panel);map_narrator_panel.hide()
	map_narrator_panel.fit_width(root_box.size.x-28.)
	# Shift the map and its pins together during Larry's brief table shake.
	# The atlas's underlying metre-to-pixel projection never changes.
	_map_table=Control.new()
	_map_table.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_map_table.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(_map_table)
	live_atlas=LIVE_ATLAS.new(); live_atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _map_table.add_child(live_atlas)
	live_atlas.pin_selected.connect(_inspect_map_pin)
	live_atlas.view_changed.connect(_position_map_plate)
	live_atlas.exit_pan.connect(func():
		remembered_focus=map_pan
		if not main.local_split_menu_mode(): map_pan.grab_focus())
	map_plate=ATLAS_PLATE.new()
	map_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_table.add_child(map_plate)
	map_plate.hide()
	map_plate.dismissed.connect(func():
		if map_plate.cards.is_empty() and not map_plate.larry_active():map_plate.hide())
	map_plate.larry_finished.connect(_atlas_larry_finished)
	return p


func _map_button(title:String,parent:Control,callback:Callable,width:float) -> Button:
	var b:=_button(title,parent,callback)
	b.add_theme_font_size_override("font_size",18)
	b.custom_minimum_size=Vector2(width,40)
	return b


func _bind_map_photo_seat()->void:
	# Main.open_menu reuses its primary PauseMenu for any local seat.
	# Store lightweight selected IDs/preferences on Main by numbered seat,
	# not by whichever menu instance happened to open first.
	var seats:Dictionary=main.get_meta("atlas_photo_views",{})
	if not seats.has(by_slot):
		seats[by_slot]={"selected":{},"visible":true}
		main.set_meta("atlas_photo_views",seats)
	_map_seat_photo_state=seats[by_slot]
	_map_selected_photos=_map_seat_photo_state.selected
	_map_pictures_visible=bool(_map_seat_photo_state.visible)

func _refresh_map() -> void:
	_clear_map_zoom()
	_close_map_narrator()
	_bind_map_photo_seat()
	var snap:Dictionary=main.exploration_map.snapshot(by_slot) if main.exploration_map else {}
	var entries:Array=snap.get("entries",[])
	_plate_entries.clear()
	for site:Dictionary in entries:
		if not site.get("plate",{}).is_empty():
			var id:=String(site["id"])
			_plate_entries[id]=site
	_close_plate()
	var place:=String(snap.get("marker_id",""))
	var player=main.player(by_slot)
	var position:=Vector3(INF,INF,INF)
	if player and is_instance_valid(player.pet) and player.pet.is_inside_tree():
		var pet:Node3D=player.pet
		var other_world:bool=main.has_method("dungeon_has_visit") and main.dungeon_has_visit(by_slot)
		other_world=other_world or (pet.has_method("_wonderland_test_visit") and is_instance_valid(pet.call("_wonderland_test_visit")))
		if "bubble_visit" in pet:other_world=other_world or is_instance_valid(pet.get("bubble_visit"))
		for tag in ["dev_encounter_practice","dungeon_visual_lease","niu_mirror_review","fengxi_mirror_review","xianhe_mirror_review"]:
			other_world=other_world or pet.has_meta(tag)
		if not other_world:position=pet.global_position
	live_atlas.refresh(main.get("level"),snap,position,by_slot)
	for id in _plate_entries.keys():
		if live_atlas._feature(id).is_empty():_plate_entries.erase(id)
	for id in _map_selected_photos.keys():
		if not _plate_entries.has(id):_map_selected_photos.erase(id)
	live_atlas.set_photo_selection(_map_selected_photos.keys())
	_position_map_plate(false)
	map_filter.text=live_atlas.FILTERS[live_atlas.filter]
	_refresh_map_tools()
	map_count.text="%d/%d charted" % [entries.size(),int(snap.get("total",ExplorationMap.SITES.size()))]
	var location := "Uncharted ground"
	for site: Dictionary in entries:
		if site.id==place: location=site.title; break
	map_location.text="P%d • %s"%[by_slot,location]
	_refresh_map_tools()
	var id:=String(main.exploration_map.take_atlas_reveal(by_slot)) if main.exploration_map else ""
	_map_generation+=1
	# Newly discovered art is available only through a deliberate pin tap.
	if _plate_entries.has(id):map_location.text += "  •  Illustration added"

func _close_map_narrator()->void:
	if is_instance_valid(map_narrator_panel):map_narrator_panel.clear_help()
	if is_instance_valid(map_narrator_button):map_narrator_button.text="Narrator"

func _toggle_map_narrator()->void:
	if not is_instance_valid(map_narrator_panel) or page!="map":return
	if map_narrator_panel.visible:
		_close_map_narrator()
		remembered_focus=map_narrator_button
	else:
		map_narrator_panel.context(main,by_slot,live_atlas)
		map_narrator_panel.fit_width(root_box.size.x-28.)
		map_narrator_panel.show()
		map_narrator_button.text="Close narrator"
		remembered_focus=map_narrator_panel.quick_buttons[0]
	if not main.local_split_menu_mode():remembered_focus.grab_focus()

func _refresh_map_tools() -> void:
	var pad := _map_owner_device() >= 0
	map_zoom_out.visible=not pad
	map_zoom_in.visible=not pad
	map_zoom_hint.text="LT zoom out / RT zoom in" if pad else "Pinch / scroll / ±"
	live_atlas.set_controller_hint(pad)
	map_pictures.text="Hide pictures" if _map_pictures_visible else "Show pictures"
	map_pictures.tooltip_text="Tap a discovered pin to add or remove its picture."
	live_atlas.show()
	_live_tools.show()

func _inspect_map_pin(id:String)->void:
	var feature:Dictionary=live_atlas._feature(id)
	if feature.is_empty() or not live_atlas.pin_visible(id):return
	live_atlas.set_selected(id)
	map_location.text="P%d • %s"%[by_slot,feature.title]
	if not _plate_entries.has(id):return
	if _map_selected_photos.has(id):
		_map_selected_photos.erase(id)
		map_plate.remove_entry(id,_map_pictures_visible)
	else:
		_map_selected_photos[id]=true
	live_atlas.set_photo_selection(_map_selected_photos.keys())
	_position_map_plate()
	if visible:UI_FEEDBACK.play(self,"page")

func _position_map_plate(animate:=true)->void:
	if not is_instance_valid(map_plate) or not _map_pictures_visible or _map_restoring_pictures:return
	map_plate.set_pin_obstacles(live_atlas.visible_pin_positions())
	for id in map_plate.cards.keys():
		if not _map_selected_photos.has(id) or not live_atlas.pin_visible(id):map_plate.remove_entry(id,false)
	for id in _map_selected_photos:
		if _plate_entries.has(id) and live_atlas.pin_visible(id):
			map_plate.show_entry(_plate_entries[id],live_atlas.pin_position(id),animate)
	_plate_open=not map_plate.cards.is_empty()
	map_plate.visible=_plate_open or not map_plate._old_cards.is_empty() or map_plate.larry_active()

# Retain a programmatic entry point for old callers; it is the same known,
# visible pin selection, not an independent gallery or automatic discovery.
func _select_illustration(id:String) -> void:
	_inspect_map_pin(id)

func _close_plate(_animate:=false) -> void:
	_plate_open=false
	_map_restoring_pictures=false
	_cancel_map_shake()
	map_heading.text="Mountain Atlas"
	map_back.text="Back"
	live_atlas.set_selected("")
	map_plate.hide()
	map_plate.clear_plate()
	_refresh_map_tools()

func _map_owner_device() -> int:
	if title_settings or not is_instance_valid(main):return -1
	var pl=main.player(by_slot)
	if pl==null or not "device" in pl:return -1
	if ("remote" in pl and pl.remote) or ("leaving" in pl and pl.leaving):return -1
	return pl.device

func _map_pad_connection(device:int,connected:bool)->void:
	if not connected and device==_map_zoom_device:_clear_map_zoom()

func _clear_map_zoom()->void:
	_map_zoom_device=-1
	_map_trigger_left=0.
	_map_trigger_right=0.

func _trigger_strength(value:float)->float:
	return clampf((value-.15)/.85,0.,1.)

func _consume_map_zoom(e:InputEvent)->bool:
	if page!="map" or not visible or page_flipping or not is_instance_valid(live_atlas):return false
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		if e.device!=_map_owner_device() or e.device<0:return false
		if _map_zoom_device!=e.device:
			_clear_map_zoom()
			_map_zoom_device=e.device
		if e.axis==JOY_AXIS_TRIGGER_LEFT:_map_trigger_left=_trigger_strength(e.axis_value)
		else:_map_trigger_right=_trigger_strength(e.axis_value)
		get_viewport().set_input_as_handled()
		return true
	if e is InputEventKey and e.keycode in [KEY_PLUS,KEY_EQUAL,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT]:
		if e.pressed and not e.echo:
			_atlas_zoom(1./1.4 if e.keycode in [KEY_MINUS,KEY_KP_SUBTRACT] else 1.4)
		get_viewport().set_input_as_handled()
		return true
	return false

func _tick_map_zoom(dt:float)->void:
	if not visible or page!="map" or page_flipping or not is_instance_valid(live_atlas):
		_clear_map_zoom()
		return
	if _map_zoom_device<0:return
	if _map_zoom_device!=_map_owner_device():
		_clear_map_zoom()
		return
	var direction:=_map_trigger_right-_map_trigger_left
	if absf(direction)>.001:
		_atlas_zoom(pow(2.,1.7*direction*clampf(dt,0.,.10)))

func _atlas_zoom(mult: float) -> void: live_atlas.zoom_by(mult)
func _atlas_reset() -> void: live_atlas.here()
func _atlas_filter() -> void:
	live_atlas.cycle_filter()
	map_filter.text=live_atlas.FILTERS[live_atlas.filter]
	_position_map_plate(false)

func _atlas_toggle_pictures() -> void:
	if _map_pictures_visible:
		_map_pictures_visible=false
		_map_restoring_pictures=false
		_cancel_map_shake()
		if map_plate.larry_active():map_plate.clear_plate()
		map_plate.tear_all()
		_plate_open=false
		map_plate.visible=not map_plate._old_cards.is_empty()
	else:
		_map_pictures_visible=true
		_map_restoring_pictures=true
		map_plate.clear_plate()
		map_plate.show()
		map_plate.play_larry()
		_map_shake=create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_map_shake.tween_method(_map_shake_step,0.,1.,.48)
		_map_shake.tween_callback(_finish_table_shake)
	_map_seat_photo_state.visible=_map_pictures_visible
	_refresh_map_tools()
	remembered_focus=map_pictures
	if not main.local_split_menu_mode():map_pictures.grab_focus()

func _map_shake_step(t:float)->void:
	if not is_instance_valid(_map_table):return
	var envelope:=sin(PI*t)
	_map_table.position=Vector2(sin(TAU*t*3.)*6.,sin(TAU*t*2.)*2.)*envelope

func _finish_table_shake()->void:
	if is_instance_valid(_map_table):_map_table.position=Vector2.ZERO

func _cancel_map_shake()->void:
	if _map_shake:_map_shake.kill()
	_finish_table_shake()

func _atlas_larry_finished()->void:
	_finish_table_shake()
	_map_restoring_pictures=false
	if not _map_pictures_visible or page!="map":
		map_plate.hide()
		return
	# Restore only the deliberately selected discovered pins still on screen.
	_position_map_plate()
func _atlas_pan_focus() -> void:
	remembered_focus=live_atlas
	if not main.local_split_menu_mode(): live_atlas.grab_focus()

func _focus_map_back() -> void:
	remembered_focus = map_back
	if not main.local_split_menu_mode():
		map_back.grab_focus()


func _inventory_page() -> Control:
	var p := _panel("INVENTORY")
	var col: VBoxContainer=p.find_child("List",true,false)
	col.custom_minimum_size=Vector2(590,0); col.add_theme_constant_override("separation",7)
	col.add_child(p.get_meta("title"))
	tarot_album = TAROT_ALBUM.new()
	col.add_child(tarot_album)
	tarot_album.populate(self)
	dev_tarot_activate=_button("Activate Tarot Test",col,func():_activate_practice("tarot"));dev_tarot_activate.name="DevTarotActivate";ADVENTURE.button_style(dev_tarot_activate,ADVENTURE.VIOLET);dev_tarot_activate.hide()
	# No OptionButton popup: it would steal the one native focus owner from
	# other local controllers. A seat-owned button cycles on press or left/right.
	dev_beast_choice=_button("‹ Creature 1/5 ›",col,_cycle_dev_beast.bind(1));dev_beast_choice.name="DevBeastPicker";dev_beast_choice.add_theme_font_size_override("font_size",20);ADVENTURE.button_style(dev_beast_choice,ADVENTURE.TEAL);dev_beast_choice.hide()
	dev_beast_activate=_button("Activate Beast Test",col,func():_activate_practice("beast"));dev_beast_activate.name="DevBeastActivate";ADVENTURE.button_style(dev_beast_activate,ADVENTURE.VIOLET);dev_beast_activate.hide()
	dev_capture_demo=_button("Demonstrate Capture (test only)",col,_dev_capture);dev_capture_demo.name="DevCaptureDemo";ADVENTURE.button_style(dev_capture_demo,ADVENTURE.TEAL);dev_capture_demo.hide()
	dev_test_restart=_button("Restart Test Encounter",col,_restart_practice);dev_test_restart.name="DevEncounterRestart";ADVENTURE.button_style(dev_test_restart,ADVENTURE.VIOLET);dev_test_restart.hide()
	dev_test_return=_button("Return to Adventure",col,_return_practice);dev_test_return.name="DevEncounterReturn";ADVENTURE.button_style(dev_test_return,ADVENTURE.HONEY);dev_test_return.hide()
	dev_test_status=ADVENTURE.note("",16,ADVENTURE.DIM);col.add_child(dev_test_status);dev_test_status.hide()
	tarot_album.selection_updated.connect(_refresh_practice_controls)
	fieldbook_inventory_spread=BoxContainer.new()
	fieldbook_inventory_spread.vertical=true
	fieldbook_inventory_spread.add_theme_constant_override("separation",18)
	col.add_child(fieldbook_inventory_spread)
	fieldbook_inventory_left=VBoxContainer.new();fieldbook_inventory_left.add_theme_constant_override("separation",7);fieldbook_inventory_left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	fieldbook_inventory_right=VBoxContainer.new();fieldbook_inventory_right.add_theme_constant_override("separation",7);fieldbook_inventory_right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	fieldbook_inventory_spread.add_child(fieldbook_inventory_left)
	fieldbook_inventory_spine=FIELD_BOOK.spine();fieldbook_inventory_spread.add_child(fieldbook_inventory_spine);fieldbook_inventory_spine.hide()
	fieldbook_inventory_spread.add_child(fieldbook_inventory_right)
	col=fieldbook_inventory_left
	col.add_child(ADVENTURE.section("MY ADVENTURE POUCH",ADVENTURE.HONEY))
	var resources := GridContainer.new(); resources.columns=2; resources.add_theme_constant_override("h_separation",8); resources.add_theme_constant_override("v_separation",7); col.add_child(resources)
	fieldbook_resources=resources
	_inventory.honey=ADVENTURE.card(resources,"honey","Honey",ADVENTURE.HONEY,"Collected from pots","0")
	_inventory.gold=ADVENTURE.card(resources,"gold","Gold",ADVENTURE.HONEY,"Owned by this player","0")
	col.add_child(ADVENTURE.section("MAP COLLECTION",ADVENTURE.TEAL))
	_inventory.map=ADVENTURE.card(col,"map","Story map clues",ADVENTURE.TEAL,"Shared permanent story progress","0 / 3")
	var scraps:=HBoxContainer.new(); scraps.add_theme_constant_override("separation",10); col.add_child(scraps)
	for i in 3:
		var slot:=PanelContainer.new();slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL;slot.add_theme_stylebox_override("panel",ADVENTURE.box(Color("#182229"),Color("#537e70"),6,8)); scraps.add_child(slot)
		var im:=TextureRect.new();im.texture=load("res://assets/textures/map_piece_%d.png"%(i+1));im.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;im.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;im.custom_minimum_size=Vector2(66,46);slot.add_child(im);_fragment_slots.append(im)
	_inventory.fragments=ADVENTURE.card(col,"map","My usable map fragments",ADVENTURE.TEAL,"One consumed per new quest compass","0")
	_inventory.fragments.icon.texture=load("res://assets/textures/map_piece_1.png")
	_fragment_use=_page_button("Use Map Fragment (1)",col,"track_quest");ADVENTURE.button_style(_fragment_use,ADVENTURE.TEAL)
	_fragment_stop=_button("Put Map Away (no refund)",col,_stop_track);ADVENTURE.button_style(_fragment_stop,ADVENTURE.HONEY);_fragment_stop.hide()
	col=fieldbook_inventory_right
	col.add_child(ADVENTURE.section("THIS PLAYER",ADVENTURE.BLUE))
	_inventory.power=ADVENTURE.card(col,"power","Active power-up",ADVENTURE.GREEN,"Wild power-ups act immediately and cannot be stored.")
	col.add_child(ADVENTURE.section("JUI JUI • DOC’S WORKSHOP",ADVENTURE.VIOLET))
	_inventory.jui=ADVENTURE.card(col,"power","Ordinary Jui Jui",ADVENTURE.GREEN,"Ten ordinary berries per crafted charge.","0")
	_jui_note=ADVENTURE.note("Recovered tools grant personal workshop access; only converted charges can be equipped.",16,ADVENTURE.DIM)
	col.add_child(_jui_note)
	_jui_tools_note=ADVENTURE.note("No dungeon tools carried.",16,ADVENTURE.DIM)
	col.add_child(_jui_tools_note)
	_doc_quest_button=_button("Accept Doc’s dungeon quest",col,_jui_action.bind("","accept_doc"))
	_doc_quest_button.name="AcceptDocDungeonQuest"
	ADVENTURE.button_style(_doc_quest_button,ADVENTURE.VIOLET);_doc_quest_button.hide()
	_doc_machine_button=_button("Ask to use Doc’s machines",col,_jui_action.bind("","inspect_machine"))
	_doc_machine_button.name="InspectDocWorkshopAccess"
	ADVENTURE.button_style(_doc_machine_button,ADVENTURE.VIOLET);_doc_machine_button.hide()
	for tool:String in JUI_STATE.TOOLS.TOOLS:
		var delivery:=_button("Give Doc • "+JUI_STATE.TOOLS.TOOLS[tool].name,col,_jui_action.bind(tool,"deliver"))
		delivery.name="Jui_Deliver_"+tool;delivery.add_theme_font_size_override("font_size",18)
		ADVENTURE.button_style(delivery,ADVENTURE.VIOLET);delivery.hide()
		_jui_tool_buttons[tool]=delivery
	for kind in JUI_STATE.KINDS:
		for action in ["convert","equip"]:
			var button:=_button(JUI_STATE.LABELS[kind],col,_jui_action.bind(kind,action))
			button.name="Jui_"+kind+"_"+action
			button.add_theme_font_size_override("font_size",18)
			ADVENTURE.button_style(button,ADVENTURE.VIOLET)
			button.hide() # Locked/empty recipes are explained in the note, not extra mobile rows.
			_jui_buttons[kind+":"+action]=button

	_talisman_panel=VBoxContainer.new();col.add_child(_talisman_panel);_talisman_panel.hide()
	_talisman_panel.add_child(ADVENTURE.section("MARTY • DIMENSIONAL DEVICE",ADVENTURE.VIOLET))
	_talisman_note=ADVENTURE.note("Jade Chrono Talisman • personal, permanent. Use near a discovered dimensional tear.",16,ADVENTURE.DIM);_talisman_panel.add_child(_talisman_note)
	_talisman_button=_button("Use Jade Chrono Talisman",_talisman_panel,_jui_action.bind("","use_talisman"));_talisman_button.name="UseJadeChronoTalisman";ADVENTURE.button_style(_talisman_button,ADVENTURE.VIOLET)
	_wonderland_keys=load("res://scripts/ui/wonderland_key_inventory.gd").new()
	col.add_child(_wonderland_keys)
	_wonderland_keys.setup(WONDERLAND_PROOF)
	_inventory.cargo=ADVENTURE.card(col,"cargo","Quest cargo",ADVENTURE.TEAL,"Nothing carried by this player.")
	_inventory.nearby_shop=ADVENTURE.card(col,"gold","Nearby vendor",ADVENTURE.HONEY,"Walk to a counter to see its stock.")
	_counter_buttons.clear()
	for i in 16:
		var purchase:=_button("Shop Item",col,_counter_action.bind(i));purchase.name="CounterItem%d"%i
		purchase.add_theme_font_size_override("font_size",18);ADVENTURE.button_style(purchase,ADVENTURE.HONEY);purchase.hide()
		_counter_buttons.append(purchase)
	_counter_note=ADVENTURE.note("",15,ADVENTURE.DIM);col.add_child(_counter_note);_counter_note.hide()

	col.add_child(ADVENTURE.section("WARDROBE • COSMETIC ONLY",ADVENTURE.VIOLET))
	_wardrobe_note=ADVENTURE.note("Visit a wardrobe counter to buy; use Inventory to equip or remove.",16,ADVENTURE.DIM)
	col.add_child(_wardrobe_note)
	_wardrobe_buttons.clear()
	for id in WARDROBE.IDS:
		var fit_button:=_button(WARDROBE.CATALOG[id].label,col,_wardrobe_action.bind(id))
		fit_button.name="Wardrobe_"+id
		fit_button.add_theme_font_size_override("font_size",18)
		ADVENTURE.button_style(fit_button,ADVENTURE.VIOLET)
		fit_button.hide()
		_wardrobe_buttons[id]=fit_button
	col.add_child(ADVENTURE.section("PLANNED COLLECTIONS • COMING LATER",ADVENTURE.VIOLET))
	var planned := GridContainer.new(); planned.columns=2; planned.add_theme_constant_override("h_separation",8); planned.add_theme_constant_override("v_separation",6); col.add_child(planned)
	ADVENTURE.card(planned,"pet","Pal pets",ADVENTURE.VIOLET)
	ADVENTURE.card(planned,"dungeon","More dungeon loot",ADVENTURE.VIOLET)
	var page_spacer:=Control.new();page_spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE;page_spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(page_spacer)
	_inventory_back=_button("Back",col,_back); _inventory_back.name="InventoryBack"; ADVENTURE.button_style(_inventory_back,ADVENTURE.BLUE)
	if is_instance_valid(tarot_album.primary_card):
		_link_vertical(tarot_album.primary_card,tarot_album.flip_button)
		_link_vertical(tarot_album.flip_button,_fragment_use)
	_link_vertical(_fragment_use,_fragment_stop); _link_vertical(_fragment_stop,_inventory_back)
	_fragment_use.focus_neighbor_right=_fragment_use.get_path_to(_inventory_back)
	_inventory_back.focus_neighbor_left=_inventory_back.get_path_to(_fragment_use)
	return p

func _refresh_tarot() -> void:
	if not is_instance_valid(tarot_album): return
	# Guest only sees the authenticated host projection for its own seat.
	var owned:Array=Game.tarot_for(by_slot) if not main.guest else []
	if main.guest and main.net and main.net.get("guest_tarot_cards") is Array:owned=main.net.guest_tarot_cards
	tarot_album.set_access(owned,DEV_CHEATS.tarot_preview(main,by_slot))
	_refresh_practice_controls()


func _refresh_practice_controls() -> void:
	if not is_instance_valid(dev_tarot_activate) or not is_instance_valid(main) or title_settings:return
	var tarot_on: bool=DEV_CHEATS.test_enabled(main,by_slot,"tarot")
	var beast_on: bool=DEV_CHEATS.test_enabled(main,by_slot,"beast")
	var active: bool=DEV_CHEATS.practice_active(main,by_slot)
	var card: int=tarot_album.selected_card_id()
	dev_tarot_activate.visible=tarot_on and not active
	dev_tarot_activate.disabled=not DEV_CHEATS.can_activate(main,by_slot,"tarot",card) or tarot_album.showing_back
	dev_tarot_activate.text="Activate Tarot #%d (Test)"%card if not dev_tarot_activate.disabled else "Tarot #%d — test unavailable"%card
	dev_beast_choice.visible=beast_on and not active
	dev_beast_activate.visible=beast_on and not active
	if beast_on and dev_beast_ids.is_empty():
		for row: Dictionary in DEV_CHEATS.beast_catalog():
			dev_beast_ids.append(str(row.id));dev_beast_names.append(str(row.name))
		dev_beast_index=0
	var chosen:=dev_beast_index
	if chosen>=0 and chosen<dev_beast_names.size():
		dev_beast_choice.text="‹ %d/%d • %s ›"%[chosen+1,dev_beast_names.size(),dev_beast_names[chosen]]
	else:
		dev_beast_choice.text="No available creatures"
	dev_beast_choice.disabled=dev_beast_ids.is_empty()
	dev_beast_activate.disabled=chosen<0 or chosen>=dev_beast_ids.size() or not DEV_CHEATS.can_activate(main,by_slot,"beast",dev_beast_ids[chosen])
	dev_test_return.visible=active
	dev_test_restart.visible=active
	var session=main.get_node_or_null(DEV_CHEATS.SESSION_NAME)
	var record: Dictionary=session.practice_visits.get(by_slot,{}) if active and session else {}
	dev_capture_demo.visible=active and record.get("mode","")=="beast"
	var practice_actor=record.get("arena").actor if is_instance_valid(record.get("arena")) else null
	dev_capture_demo.disabled=not (is_instance_valid(practice_actor) and practice_actor.has_method("snapshot") and practice_actor.snapshot().get("capturable",false))
	dev_capture_demo.text="Demonstrate Capture (test only)" if not dev_capture_demo.disabled else "Capture ready after practice defeat"
	dev_test_status.visible=tarot_on or beast_on or active
	if dev_test_status.visible and dev_test_status.text.is_empty():dev_test_status.text="Development tests only • No cards, creatures, Honey Pots or progress awarded."
	if not dev_test_status.visible:dev_test_status.text=""
	_link_inventory_practice_controls()
	if remembered_focus in [dev_tarot_activate,dev_beast_choice,dev_beast_activate,dev_capture_demo,dev_test_restart,dev_test_return] and (not remembered_focus.visible or (remembered_focus is BaseButton and remembered_focus.disabled)):
		remembered_focus=tarot_album.flip_button
		if visible and page=="inventory" and not main.local_split_menu_mode():remembered_focus.grab_focus.call_deferred()

## One authoritative focus chain. The periodic wallet/fragment refresh must
## not jump over the newly visible cheat controls or select a disabled stock.
func _link_inventory_practice_controls() -> void:
	if not is_instance_valid(tarot_album) or not is_instance_valid(tarot_album.flip_button):return
	var controls: Array[Control]=[tarot_album.flip_button]
	var candidates:Array=[dev_tarot_activate,dev_beast_choice,dev_beast_activate,dev_capture_demo,dev_test_restart,dev_test_return,_fragment_use,_fragment_stop]
	candidates.append(_talisman_button);candidates.append(_doc_quest_button);candidates.append(_doc_machine_button);candidates.append_array(_jui_tool_buttons.values());candidates.append_array(_jui_buttons.values());candidates.append_array(_counter_buttons);candidates.append_array(_wardrobe_buttons.values());candidates.append(_inventory_back)
	for button: Control in candidates:
		if is_instance_valid(button) and button.visible and (not button is BaseButton or not button.disabled):controls.append(button)
	for i in controls.size()-1:_link_vertical(controls[i],controls[i+1])

func _jui_projection()->Array:
	if main.guest:return main.net.guest_jui if is_instance_valid(main.net) else []
	return JUI_CONVERSION.projection(main,Game,by_slot)

func _jui_refresh()->void:
	if not is_instance_valid(_jui_note):return
	var view:=_jui_projection()
	var ready:=not view.is_empty() and JUI_CONVERSION.valid_view(view)
	var row:Dictionary=view[0] if ready else JUI_STATE.empty_row()
	var near:bool=ready and view[1]
	var equipped:String=row.equipped
	var pending:bool=main.guest and is_instance_valid(main.net) and main.net._jui_request_serial!=main.net._jui_request_ack
	_refresh_talisman(view,ready,pending)
	_refresh_wonderland_keys()
	ADVENTURE.update(_inventory.jui,"Collected ordinary wild berries; 10 per approved conversion." if ready else "Waiting for host","%d"%row.berries if ready else "—")
	var binding:=preload("res://scripts/ui/context_interaction_prompt.gd").seat_binding_label(main,main.player(by_slot),"jui",true)
	var note:="Equipped: %s. %s after closing Inventory."%[JUI_STATE.LABELS[equipped],("Press "+binding if not binding.begins_with("Tap ") else binding) if not binding.is_empty() else "Use your Jui Jui action"] if equipped!="" else "No converted charge equipped."
	if not near:note+=" Visit Professor Chan (Doc) inside Rider–Waite Mansion to accept the quest or return recovered tools."
	if row.parts.is_empty():
		var delivered:bool=row.tools.values().has("delivered")
		note+=" Personal machine permission earned." if delivered else " Return a recovered dungeon tool to earn personal machine permission."
		if JUI_STATE.TOOLS.APPROVED_RECIPES.is_empty():note+=" Crafting recipes have not been assigned in this build; stored berries are retained."
		else:note+=" Deliver the appropriate recovered tool to unlock its approved recipe."
	var result:String=main.net.guest_jui_result if main.guest and is_instance_valid(main.net) else _jui_local_result
	if pending and _jui_last_action!="use_talisman":note+=" Awaiting host…"
	elif not result.is_empty() and _jui_last_action!="use_talisman":note+=" "+{"ok":"Done.","unavailable":"Unavailable.","locked":"Personal workshop access or the required recipe is locked.","too_far":"Move closer to Doc.","need_berries":"Collect ten berries.","no_charge":"No charge available.","busy":"Cannot use right now."}.get(result,"")
	_jui_note.text=note
	if is_instance_valid(_doc_quest_button):
		_doc_quest_button.visible=near and not row.doc_quest
		_doc_quest_button.disabled=not ready or pending
	if is_instance_valid(_doc_machine_button):
		_doc_machine_button.visible=near and (not main.guest or (is_instance_valid(main.net) and "guest_doc_installed_ready" in main.net and main.net.guest_doc_installed_ready))
		_doc_machine_button.disabled=not ready or pending
	var statuses:Array[String]=[]
	for tool:String in JUI_STATE.TOOLS.TOOLS:
		var status:String=row.tools.get(tool,"")
		var delivery:Button=_jui_tool_buttons[tool]
		delivery.visible=status=="carried" and near
		delivery.disabled=not ready or pending
		if not status.is_empty():statuses.append(JUI_STATE.TOOLS.TOOLS[tool].name+(" • at Doc" if status=="delivered" else " • carried"))
	_jui_tools_note.text="Dungeon tools: "+("None collected." if statuses.is_empty() else "\n".join(statuses))
	for kind in JUI_STATE.KINDS:
		var unlocked:bool=row.parts.has(kind)
		var count:int=row.converted.get(kind,0)
		var craft:Button=_jui_buttons[kind+":convert"]
		var equip:Button=_jui_buttons[kind+":equip"]
		craft.text=("Convert 10 • "+JUI_STATE.LABELS[kind]) if unlocked else (JUI_STATE.LABELS[kind]+" • dungeon component locked")
		craft.disabled=not ready or pending or not unlocked or not near or row.berries<JUI_STATE.COST
		craft.visible=unlocked
		equip.text=("Remove • " if equipped==kind else "Equip • ")+JUI_STATE.LABELS[kind]+" (%d)"%count
		equip.disabled=not ready or pending or count<=0
		equip.visible=count>0
	if remembered_focus in (_jui_buttons.values()+_jui_tool_buttons.values()+[_doc_quest_button,_doc_machine_button,_talisman_button]) and (not remembered_focus.visible or remembered_focus.disabled):
		remembered_focus=_inventory_back
		if visible and page=="inventory" and not main.local_split_menu_mode():remembered_focus.grab_focus.call_deferred()

func _refresh_wonderland_keys()->void:
	if not is_instance_valid(_wonderland_keys):return
	var view:=_jui_projection()
	var ready:=JUI_CONVERSION.valid_view(view)
	var testing:bool=not main.guest and DEV_CHEATS.wonderland_keys(main,by_slot)
	# Keep the mystery until the device is earned; developer mode can preview
	# even before Marty acceptance. No coordinates or door/character spoilers.
	_wonderland_keys.visible=testing or (ready and view[2].has_talisman)
	_wonderland_keys.display_rows(WONDERLAND_PROOF.inventory_rows(view[2] if ready else null,testing))


func _refresh_talisman(view:Array,ready:bool,pending:bool)->void:
	if not is_instance_valid(_talisman_panel):return
	var owned:bool=ready and view[2].has_talisman
	_talisman_panel.visible=owned;_talisman_button.visible=owned;_talisman_button.disabled=not owned or pending
	if not owned:
		if is_instance_valid(_talisman_preview):_talisman_preview.queue_free();_talisman_preview=null
		return
	if not is_instance_valid(_talisman_preview) and page=="inventory":
		var preview=load("res://scripts/story/jade_talisman_inventory_preview.gd").new()
		if preview.build():
			_talisman_preview=preview;_talisman_panel.add_child(preview);_talisman_panel.move_child(preview,1)
		else:preview.free()
	var result:String=(main.net.guest_jui_result if main.guest and is_instance_valid(main.net) else _jui_local_result) if _jui_last_action=="use_talisman" else ""
	var detail="Jade Chrono Talisman • personal, permanent. Use near a discovered dimensional tear."
	# An active actual source encounter takes precedence over an already
	# repaired different beast. The permanent device is never consumed.
	var active_source=false
	if not main.guest:
		var runtime=main.get_node_or_null("MartyDisturbanceRuntime")
		var seat=main.player(by_slot)
		if is_instance_valid(runtime) and seat!=null:
			if is_instance_valid(runtime.mirror) and runtime.mirror.has_battle_owner(seat.pet):
				active_source=true
				detail="Jade Chrono Talisman • Niu Hu must yield. Stand nearby with a clear view to stabilize."
				if result=="busy":detail+=" Wait for Niu Hu to yield."
				elif result=="too_far":detail+=" Move closer; keep a clear view."
			elif is_instance_valid(runtime.xianhe) and runtime.xianhe.owns(seat.pet) and is_instance_valid(runtime.xianhe.battle_runtime) and is_instance_valid(runtime.xianhe.battle_runtime.actor):
				var crane=runtime.xianhe.battle_runtime.actor
				active_source=true
				detail="Jade Chrono Talisman • Xianhe must yield. Stand nearby with a clear view of its head."
				if crane.complete_review:detail="Jade Chrono Talisman • Xianhe stabilized. Return through the tear." if crane.awarded else "Jade Chrono Talisman • Native review completed. Return through the tear."
				elif result=="busy":detail+=" Wait for Xianhe to yield."
				elif result=="too_far":detail+=" Move closer; keep a clear view."
			elif is_instance_valid(runtime.fengxi) and runtime.fengxi.owns(seat.pet) and is_instance_valid(runtime.fengxi.battle_runtime) and is_instance_valid(runtime.fengxi.battle_runtime.actor):
				var beast=runtime.fengxi.battle_runtime.actor
				active_source=true
				detail="Jade Chrono Talisman • Fengxi must yield. Stand nearby with a clear view of its head."
				if beast.complete_review:detail="Jade Chrono Talisman • Fengxi stabilized. Return through the tear." if beast.snapshot().awarded else "Jade Chrono Talisman • Native review completed. Return through the tear."
				elif result=="busy":detail+=" Wait for Fengxi to yield."
				elif result=="too_far":detail+=" Move closer; keep a clear view."
	if not active_source and not view[2].stabilized_ids.is_empty():
		detail="Jade Chrono Talisman • "+JUI_CONVERSION.MARTY_STATE.stabilized_summary(view[2].stabilized_ids)+" Keep your personal device."
	if pending and _jui_last_action=="use_talisman":detail+=" Awaiting host…"
	elif result=="locked":detail+=" This disturbance is already stabilized. Keep the device and investigate another tear."
	elif result=="busy" and not active_source:detail+=" Another dimensional realm may be occupied, or use is temporarily blocked. Your device is retained."
	elif result in ["no_talisman","not_near_tear","talisman_dormant"]:
		var dormant="The tear is still unstable; the battle is not active."
		var rt=main.get_node_or_null("MartyDisturbanceRuntime")
		if is_instance_valid(rt) and is_instance_valid(rt.mirror) and rt.mirror.SITE.CAMPAIGN_MOUNT_READY:
			if main.guest or not rt.mirror.visit_available():dormant="Dimensional battles currently require an offline local resident adventure. Your talisman is retained."
			elif rt.mirror.preparing or (is_instance_valid(rt.fengxi) and (rt.fengxi.preparing or rt.fengxi.campaign_available())) or (is_instance_valid(rt.xianhe) and rt.xianhe.preparing):dormant="The dimensional realm is preparing. Try again shortly."
			dormant+=" Your talisman is retained." if not dormant.contains("retained") else ""
		detail+=" "+{"no_talisman":"Marty has not given you the device.","not_near_tear":"Find a nearby dimensional tear.","talisman_dormant":dormant}[result]
	_talisman_note.text=detail

func _jui_action(kind:String,action:String)->void:
	if page!="inventory":return
	if main.guest:
		if is_instance_valid(main.net) and main.net.request_jui(kind,action):_jui_last_action=action
	else:
		_jui_last_action=action
		_jui_local_result=JUI_CONVERSION.request(main,Game,by_slot,kind,action)
		if action=="use_talisman" and _jui_local_result=="ok":close();return
	_jui_refresh()
	_link_inventory_practice_controls()

func _refresh_counter_shop(rows:Array)->void:
	if not is_instance_valid(_counter_note):return
	_counter_rows=rows.duplicate(true)
	for i in _counter_buttons.size():
		var button:Button=_counter_buttons[i]
		button.visible=i<rows.size()
		if not button.visible:continue
		var row:Array=rows[i]
		var product:String=Folk.SHOP.get(row[1],{}).get("item",row[1])
		button.disabled=int(row[3])<=0 or (main.guest and is_instance_valid(main.net) and main.net._map_request_serial!=main.net._map_ack)
		button.text=("Buy • %s • %dg"%[product,row[2]]) if int(row[3])>0 else "%s • %ds restock"%[product,row[6]]
	_counter_note.visible=not rows.is_empty()
	_counter_note.text=main.net.guest_counter_result if main.guest and is_instance_valid(main.net) else _counter_result
	_link_inventory_practice_controls()

func _counter_action(index:int)->void:
	if page!="inventory" or index<0 or index>=_counter_rows.size():return
	var row:Array=_counter_rows[index]
	if main.guest:
		if is_instance_valid(main.net):main.net.request_counter_item(row[0],row[1])
	else:
		_counter_result="Purchased." if main.folk.buy_counter_item(by_slot,row[0],row[1]) else "Unavailable, too far, or not enough gold."
	var pl=main.player(by_slot)
	var rows:Array=main.net.guest_nearby_shops if main.guest and is_instance_valid(main.net) else load("res://scripts/lan_shop_map.gd").nearby(main,pl.pet) if pl!=null and is_instance_valid(pl.pet) else []
	_refresh_counter_shop(rows)

func _wardrobe_rows()->Array:
	if main.guest:
		return main.net.guest_wardrobe if is_instance_valid(main.net) else []
	return Game.wardrobe.projection(main,by_slot)

func _refresh_wardrobe()->void:
	if not is_instance_valid(_wardrobe_note):return
	var pl=main.player(by_slot)
	var who_:String=pl.pet.who if pl!=null and is_instance_valid(pl.pet) else ""
	var rows:=_wardrobe_rows()
	var has_look:=false
	var note:="New outfits are being fitted to each character."
	var lookup:Dictionary={}
	for row in rows:
		if row is Array and row.size()==7:lookup[row[0]]=row
	var visiting:=""
	var sold_out:=false
	for id in WARDROBE.IDS:
		var info:Dictionary=WARDROBE.CATALOG[id]
		var button:Button=_wardrobe_buttons[id]
		button.visible=who_==info.character and WARDROBE.assets_present(id)
		if not button.visible:continue
		has_look=true
		var row:Array=lookup.get(id,[])
		button.disabled=true
		button.text=info.label
		if row.size()!=7:continue
		if row[3]:visiting="%s • %s"%[WARDROBE.display_vendor(info.vendor),info.region]
		if row[1]:
			button.disabled=false
			button.text=("Remove • " if row[2] else "Equip • ")+info.label
		elif row[3] and row[4]>0:
			button.disabled=false
			button.text="Buy & equip • %s • %dg"%[info.label,info.price]
		elif row[3] and row[5]!="":
			button.text="%s • %ds restock"%[info.label,row[6]]
			sold_out=sold_out or row[5]=="thief"
		else:
			button.text="%s • %dg • %s"%[info.label,info.price,info.region]
		if main.guest and main.net._wardrobe_serial!=main.net._wardrobe_ack:button.disabled=true
	if has_look:
		note=(visiting+" • " if visiting!="" else "Visit the indicated counter to buy. " )+"Cosmetic only. Fit by slot; owned items equip free."
		if rows.is_empty() and main.guest:note+=" Waiting for host."
		if sold_out:note+=" Thief Cat took some stock!"
		var result:String=main.net.guest_wardrobe_result if main.guest and is_instance_valid(main.net) else _wardrobe_result
		if not result.is_empty():note+=" "+WARDROBE.result_label(result)
	_wardrobe_note.text=note

func _wardrobe_action(id:String)->void:
	if page!="inventory" or not WARDROBE.CATALOG.has(id):return
	var row:Array=[]
	for candidate in _wardrobe_rows():
		if candidate is Array and candidate.size()==7 and candidate[0]==id:row=candidate;break
	if row.is_empty():return
	var action:String="toggle" if row[1] else "buy"
	if main.guest:
		if is_instance_valid(main.net):main.net.request_wardrobe(id,action)
	else:
		_wardrobe_result=Game.wardrobe.request(main,Game,by_slot,id,action)
		var pl=main.player(by_slot)
		if pl!=null and is_instance_valid(pl.pet):pl.pet.cosmetic_wearable.auto_update(pl.pet,0.)
	_refresh_wardrobe();_link_inventory_practice_controls()

func _cycle_dev_beast(direction: int) -> void:
	if not is_instance_valid(dev_beast_choice) or not dev_beast_choice.visible or dev_beast_ids.is_empty():return
	dev_beast_index=posmod(dev_beast_index+direction,dev_beast_ids.size())
	_refresh_practice_controls()

func _restart_practice() -> void:
	var response: String=DEV_CHEATS.restart_test(main,by_slot)
	if response.is_empty():close()
	else:dev_test_status.text=response;_refresh_practice_controls()

func _activate_practice(mode: String) -> void:
	var chosen:=dev_beast_index
	var identifier: Variant=tarot_album.selected_card_id() if mode=="tarot" else (dev_beast_ids[chosen] if chosen>=0 and chosen<dev_beast_ids.size() else "")
	var response: String=DEV_CHEATS.activate_test(main,by_slot,mode,identifier)
	if response.is_empty():close()
	else:dev_test_status.text=response;_refresh_practice_controls()

func _return_practice() -> void:
	var response: String=DEV_CHEATS.return_test(main,by_slot)
	if response.is_empty():close()
	else:dev_test_status.text=response;_refresh_practice_controls()

func _dev_capture() -> void:
	dev_test_status.text=DEV_CHEATS.demo_capture(main,by_slot)
	_refresh_practice_controls()

func _track_quest_page() -> Control:
	var p:=_panel("USE MAP FRAGMENT")
	var col:VBoxContainer=p.find_child("List",true,false);col.custom_minimum_size=Vector2(590,0)
	col.add_child(p.get_meta("title"))
	_track_note=ADVENTURE.note("Choose an active quest. Using it consumes one map fragment.",20,ADVENTURE.TEAL);col.add_child(_track_note)
	for key in ["opening","story"]+ADVENTURE.SIDE_JOB_IDS+["rocco","tarot_medusa"]:
		var b:=_button("",col,_choose_track.bind(key));ADVENTURE.button_style(b,ADVENTURE.TEAL);_track_buttons[key]=b;b.hide()
	_track_back=_button("Back to Inventory",col,_back);ADVENTURE.button_style(_track_back,ADVENTURE.BLUE)
	return p

func _compass(): return main.get("quest_compass") if main else null
const GUIDE_LABELS:Dictionary={"opening":"Opening chapter","story":"The lost honey","delivery":"Honey for the monks","hat":"Old Wen's missing hat","cheeks_drill":"Cheeks’ hurdle drill","tiny_snowman":"Tiny’s snowman","carl_milk_run":"Carl’s milk run","kids_hide_seek":"Hide and seek (search area)","bean_tag_challenge":"Bean’s tag challenge (play area)","gomez_barrel":"Gomez’s barrel fire","granny_chimes":"Granny’s wind chimes","alf_band_practice":"Alf’s band practice","alf_honey_weed":"Alf’s honey weed","purrcy_berry_errand":"Purrcy’s unpaid favour","purrcy_gold_trick":"Purrcy’s little errand","walter_ground_school":"Walter’s ground school","casey_spare_jug":"Casey’s spare jug","ralph_missing_creel":"Ralph’s missing fishing trap","belton_footwork":"Belton’s footwork drill","moo_shu_patrol":"Honey Patrol","pip_rope_practice":"Pip’s rope practice","rusty_loading":"Rusty’s loading bay","wu_lunch_cover":"Wu’s lunch cover","tenzo_stillness":"Brother Tenzo’s stillness","croaker_laughing_fit":"Old Croaker’s laughing fit","ja_wu_perimeter_test":"Ja-Wu’s perimeter test","rocco":"Rocco's missing bell clapper","tarot_medusa":"Tarot • visit Medusa"}

func _guide_title(id:String)->String:
	return str(GUIDE_LABELS.get(id,id.replace("_"," ").capitalize()))

func _refresh_track_chooser()->void:
	var compass=_compass()
	var count:=0
	var selected:String=compass.saved_quest(by_slot) if compass else ""
	var active:String=compass.selected_quest(by_slot) if compass else ""
	for key in _track_buttons:
		var button:Button=_track_buttons[key]
		button.visible=compass!=null and (key==selected or compass.can_track(by_slot,key))
		button.disabled=key==selected
		button.text=_guide_title(key)+(("  •  Already tracking" if key==active else "  •  Guide waiting") if key==selected else "  •  1 fragment")
		if button.visible and not button.disabled:count+=1
	if count>0:
		_track_note.text="Select one objective to spend 1 map fragment • %d available. The compass appears in the world."%compass.available_fragments(by_slot)
	elif not selected.is_empty():
		_track_note.text=("Compass active: " if active==selected else "Paid guide waiting: ")+_guide_title(selected)+". Use another fragment only to switch objectives."
	elif compass!=null and compass.available_fragments(by_slot)>0:
		_track_note.text="No currently reachable quest objective. Read your journal or wait for the destination. No fragment spent."
	else:
		_track_note.text="No usable map fragments. Buy one from a map seller to track a quest."
	if page=="track_quest" and remembered_focus and (not remembered_focus.is_visible_in_tree() or (remembered_focus is BaseButton and remembered_focus.disabled)):
		remembered_focus=_track_back
		if not main.local_split_menu_mode(): _track_back.grab_focus.call_deferred()

func _choose_track(id:String)->void:
	var compass=_compass()
	if compass and compass.saved_quest(by_slot)!=id and compass.can_track(by_slot,id) and compass.select_quest(by_slot,id): close()
func _stop_track()->void:
	var compass=_compass()
	if compass:
		compass.clear_quest(by_slot);_refresh_adventure()
		remembered_focus=_inventory_back if _fragment_use.disabled else _fragment_use
		if not main.local_split_menu_mode(): remembered_focus.grab_focus.call_deferred()

func _journal_page() -> Control:
	var p := _panel("QUEST TRACKER")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.custom_minimum_size=Vector2(590,0); col.add_theme_constant_override("separation",7)
	col.add_child(p.get_meta("title"))
	# In a small split/portrait seat, filter the same journal by section
	# instead of making every newly added quest unreadably tiny. The
	# spacious full-size card still presents all live records.
	_journal_filters=HBoxContainer.new()
	_journal_filters.add_theme_constant_override("separation",6)
	col.add_child(_journal_filters)
	for key in ["main","side","tarot"]:
		var title: String={"main":"Main","side":"Side Jobs","tarot":"My Tarot"}[key]
		var b:=_button(title,_journal_filters,_set_journal_filter.bind(key))
		b.custom_minimum_size=Vector2(0,44)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",20)
		b.toggle_mode=true
		ADVENTURE.button_style(b,ADVENTURE.TEAL)
		b.alignment=HORIZONTAL_ALIGNMENT_CENTER
		_journal_buttons[key]=b
	_journal_filters.hide()
	var main_group:=VBoxContainer.new()
	main_group.add_theme_constant_override("separation",7)
	col.add_child(main_group);_journal_groups.main=main_group
	main_group.add_child(ADVENTURE.section("MAIN ADVENTURE",ADVENTURE.HONEY))
	_quest_cards.opening=ADVENTURE.card(main_group,"quest","Opening chapter",ADVENTURE.HONEY)
	_quest_cards.opening.panel.hide()
	_quest_cards.story=ADVENTURE.card(main_group,"map","The lost honey",ADVENTURE.HONEY,"Find the torn map fragments.","0 / 3")
	_quest_cards.doc=ADVENTURE.card(main_group,"dungeon","Doc’s lost technology",ADVENTURE.VIOLET)
	_quest_cards.doc.panel.hide()
	_quest_cards.marty=ADVENTURE.card(main_group,"quest","Marty’s dimensional disturbance",ADVENTURE.TEAL)
	_quest_cards.marty.panel.hide()
	var side_group:=VBoxContainer.new()
	side_group.add_theme_constant_override("separation",7)
	col.add_child(side_group);_journal_groups.side=side_group
	side_group.add_child(ADVENTURE.section("ACCEPTED & COMPLETED SIDE JOBS",ADVENTURE.TEAL))
	_quest_empty=ADVENTURE.note("No accepted side jobs. Talk to villagers as you explore.",19); side_group.add_child(_quest_empty)
	for id in ADVENTURE.SIDE_JOB_IDS+["rocco"]:
		_quest_cards[id]=ADVENTURE.card(side_group,"quest","",ADVENTURE.TEAL)
		_quest_cards[id].panel.hide()
	var tarot_group:=VBoxContainer.new()
	col.add_child(tarot_group);_journal_groups.tarot=tarot_group
	tarot_group.add_theme_constant_override("separation",7)
	tarot_group.add_child(ADVENTURE.section("PERSONAL DISCOVERIES",ADVENTURE.VIOLET))
	_quest_cards.tarot=ADVENTURE.card(tarot_group,"tarot","My Tarot keys",ADVENTURE.VIOLET)
	_quest_cards.tarot.panel.hide();tarot_group.hide()
	# Individual read-only cards are native focus targets. A controller or
	# keyboard can scroll to each record without any accept action.
	for id in _quest_cards:
		var accent:Color=ADVENTURE.HONEY if id in ["opening","story"] else (ADVENTURE.VIOLET if id in ["doc","tarot"] else ADVENTURE.TEAL)
		_make_journal_card_focusable(_quest_cards[id],accent)
	var wanted:=_page_button("Wanted Posters",col,"posters"); ADVENTURE.button_style(wanted,ADVENTURE.VIOLET)
	var back:=_button("Back",col,_back); back.name="QuestBack"; ADVENTURE.button_style(back,ADVENTURE.BLUE)
	return p

func _make_journal_card_focusable(card:Dictionary,accent:Color)->void:
	var panel:PanelContainer=card.panel
	panel.focus_mode=Control.FOCUS_ALL
	var normal:=panel.get_theme_stylebox("panel")
	var focus:=FIELD_BOOK.plaque(accent,"focus",11.,9)
	panel.focus_entered.connect(func():
		remembered_focus=panel
		panel.add_theme_stylebox_override("panel",focus))
	panel.focus_exited.connect(func():panel.add_theme_stylebox_override("panel",normal))

func _refresh_journal_jobs(jobs:Array,chosen:String,saved:String)->void:
	_quest_empty.visible=jobs.is_empty()
	_quest_empty.text="No accepted side jobs. Talk to villagers as you explore."
	var shown:Dictionary={}
	# Current next steps before completed receipts, stable order within
	# each section. Avoid hiding/reparenting live rows on every refresh.
	var ordered:=jobs.filter(func(job):return job.status!="Completed")+jobs.filter(func(job):return job.status=="Completed")
	var index:=2 # heading and empty-state note
	var group:Container=_journal_groups.side
	for job:Dictionary in ordered:
		if not _quest_cards.has(job.id):continue
		var c:Dictionary=_quest_cards[job.id]
		shown[job.id]=true
		if c.panel.get_index()!=index:group.move_child(c.panel,index)
		index+=1
		c.panel.show();c.heading.text=job.title
		ADVENTURE.update(c,job.detail+(" • Compass active" if chosen==job.id else (" • Guide waiting" if saved==job.id else "")),job.status)
	for id in ADVENTURE.SIDE_JOB_IDS+["rocco"]:_quest_cards[id].panel.visible=shown.has(id)

func _set_journal_filter(key: String) -> void:
	if not _journal_compact or key not in _journal_groups:return
	if key=="tarot" and not _quest_cards.tarot.panel.visible:return
	_journal_filter=key
	_fit_to_player()
	_fit_to_player.call_deferred()

func _layout_journal(area:Vector2) -> void:
	if not is_instance_valid(_journal_filters):return
	var has_tarot:bool=_quest_cards.tarot.panel.visible
	_journal_compact=area.x<780. or area.y<610.
	if _journal_filter=="tarot" and not has_tarot:_journal_filter="main"
	_journal_filters.visible=_journal_compact
	for key in _journal_groups:
		_journal_groups[key].visible=(key!="tarot" or has_tarot) and (not _journal_compact or key==_journal_filter)
		var b:Button=_journal_buttons[key]
		b.visible=key!="tarot" or has_tarot
		b.set_pressed_no_signal(key==_journal_filter)
	# If a captured/cleared personal record or a screen resize hides an
	# existing tab, preserve valid seat-local focus, never a hidden target.
	if page=="journal" and is_instance_valid(remembered_focus) and not remembered_focus.is_visible_in_tree():
		remembered_focus=_journal_buttons[_journal_filter] if _journal_compact else _first_focus(pages.journal.find_child("List",true,false))
		if is_instance_valid(remembered_focus) and not main.local_split_menu_mode():remembered_focus.grab_focus.call_deferred()


func _refresh_adventure() -> void:
	if not main: return
	var snap: Dictionary=ADVENTURE.snapshot(main,by_slot)
	var guest: bool=snap.guest
	_pause_summary.text="GOLD %s  •  HONEY %s" % [str(snap.gold) if snap.wallet_ready else "—",str(snap.honey) if snap.wallet_ready else "—"]
	_pause_location.text=snap.where
	if page=="inventory":
		_refresh_tarot()
		ADVENTURE.update(_inventory.honey,"Awaiting your wallet" if not snap.wallet_ready else "Personal pouch • collected from pots",str(snap.honey) if snap.wallet_ready else "—")
		ADVENTURE.update(_inventory.gold,"Awaiting your wallet" if not snap.wallet_ready else "Owned by this player",str(snap.gold) if snap.wallet_ready else "—")
		var compass=_compass()
		var chosen:String=compass.saved_quest(by_slot) if compass else ""
		var active:String=compass.selected_quest(by_slot) if compass else ""
		var map_ready:bool=not guest or (compass!=null and compass.guest_ready())
		var mask:int=compass.guest_map_mask() if guest and map_ready else (main.story.save_map() if main.story and not guest else 0)
		for i in _fragment_slots.size(): _fragment_slots[i].modulate=Color.WHITE if mask&(1<<i) else Color(.22,.25,.28,.65)
		var stock:int=compass.available_fragments(by_slot) if compass else 0
		ADVENTURE.update(_inventory.map,"Waiting for host" if not map_ready else "Shared permanent clues", "—" if not map_ready else "%d / 3"%[int(bool(mask&1))+int(bool(mask&2))+int(bool(mask&4))])
		var summary:String="Buy a map fragment from a map seller to track a quest." if stock==0 else "Spend one to activate a physical quest compass."
		if not chosen.is_empty(): summary+=(" Compass active: " if chosen==active else " Paid guide waiting: ")+_guide_title(chosen)+"."
		ADVENTURE.update(_inventory.fragments,"Waiting for host" if not map_ready else summary,"—" if not map_ready else str(stock))
		_fragment_use.disabled=not map_ready or stock<1 or compass==null
		_fragment_stop.visible=not chosen.is_empty()
		_refresh_wardrobe()
		_jui_refresh()
		# Both landscape pages and the compact vertical menu keep Back reachable.
		_link_inventory_practice_controls()
		var power_name: String={"honey":"Honey Rush","gloves":"Boxing Gloves","giant":"Giant Mode"}.get(snap.power,"None")
		ADVENTURE.update(_inventory.power,"%s • temporary, not stored"%power_name if snap.remaining>0.0 else "No active power-up. Wild power-ups are immediate; crafted Jui Jui are stored separately.","%ds"%ceili(snap.remaining) if snap.remaining>0.0 else "")
		var shops:Array=[]
		var player_row=main.player(by_slot)
		if guest and is_instance_valid(main.net):shops=main.net.guest_nearby_shops
		elif player_row!=null and is_instance_valid(player_row.pet):shops=load("res://scripts/lan_shop_map.gd").nearby(main,player_row.pet)
		if shops.is_empty():ADVENTURE.update(_inventory.nearby_shop,"Walk to a counter to see its stock.","")
		else:
			var store:Array=shops[0]
			var goods:Dictionary=Folk.SHOP.get(store[1],{"item":WARDROBE.CATALOG.get(store[1],{}).get("label",store[1])})
			var description:String="%s • %s • %d gold" %[WARDROBE.display_vendor(store[0]),goods.get("item",store[1]),store[2]]
			if store[3]==0:description+=" • %s; back in %ds"%["Thief Cat took it all" if store[5]=="thief" else "Sold out",store[6]]
			ADVENTURE.update(_inventory.nearby_shop,description,"%d / %d"%[store[3],store[4]])
		_refresh_counter_shop(shops)
		ADVENTURE.update(_inventory.cargo,"Carrying: "+", ".join(snap.cargo) if not snap.cargo.is_empty() else "Nothing carried by this player.")
	elif page=="journal":
		var objective: String="Next: find the torn map fragments."
		var status: String="%d / %d"%[snap.found,snap.parts]
		var honey_progress: String = ""
		if is_instance_valid(main.story):
			var ordinary: int = Game.finite_pot_receipts_to_save().size()
			var battle: int = main.story.checkpoint_bear.receipts.size()
			var total: int = Game.finite_pot_ids().size() + main.story.checkpoint_bear.required_ids().size()
			honey_progress = "%d / %d honey pots" % [ordinary + battle, total]
		if is_instance_valid(main.story) and main.story.honey_gate_unlocked():
			objective="All honey pots recovered; Bee-Lantis can be explored."
			status="Completed"
		elif guest:
			objective="Recover every honey pot to open Bee-Lantis."
			status=honey_progress
		elif is_instance_valid(main.story) and main.story.checkpoint_bear.has_pending():
			objective="Defeat the Bear before another kettle can be unlocked."
			status=honey_progress
		elif snap.beaten: objective="The summit Bear is defeated. Recover every honey pot to open Bee-Lantis."; status=honey_progress
		elif snap.fight: objective="Next: feed the bear honey until he falls asleep."; status="%d left"%snap.hunger
		elif snap.found>=snap.parts: objective="Next: find the bear at the summit with the completed map."; status="Active"
		var compass=_compass()
		var chosen:String=compass.selected_quest(by_slot) if compass else ""
		var saved:String=compass.saved_quest(by_slot) if compass else ""
		_quest_cards.opening.panel.visible=not snap.opening.is_empty()
		if not snap.opening.is_empty():
			var detail:String=snap.opening.detail
			if chosen=="opening": detail+=" • Compass active"
			elif saved=="opening": detail+=" • Guide waiting"
			ADVENTURE.update(_quest_cards.opening,detail,snap.opening.status)
		_quest_cards.tarot.panel.visible=not snap.tarot.is_empty()
		if not snap.tarot.is_empty():
			ADVENTURE.update(_quest_cards.tarot,snap.tarot.detail+(" • Compass active" if chosen=="tarot_medusa" else (" • Guide waiting" if saved=="tarot_medusa" else "")),snap.tarot.status)
		if chosen=="story": objective+=" • Compass active"
		elif saved=="story": objective+=" • Guide waiting"
		ADVENTURE.update(_quest_cards.story,objective,status)
		var doc_view:=_jui_projection()
		var doc_row:Dictionary=doc_view[0] if JUI_CONVERSION.valid_view(doc_view) else JUI_STATE.empty_row()
		_quest_cards.doc.panel.visible=doc_row.doc_quest or not doc_row.tools.is_empty()
		if _quest_cards.doc.panel.visible:
			var journal=preload("res://scripts/dungeons/doc_quest_journal.gd")
			var doc_line:Dictionary=journal.summarize(doc_row,guest or (is_instance_valid(main.net) and main.net.mode!=0),journal.streamed_world(main),journal.available_rooms(main))
			ADVENTURE.update(_quest_cards.doc,doc_line.detail,doc_line.status)
		var marty_rows:Array=JUI_CONVERSION.MARTY_STATE.journal_rows(doc_view[2]) if JUI_CONVERSION.valid_view(doc_view) else []
		_quest_cards.marty.panel.visible=not marty_rows.is_empty()
		if _quest_cards.marty.panel.visible:
			var mr:Dictionary=marty_rows[0]
			_quest_cards.marty.heading.text=mr.title
			var details:Array[String]=[]
			for quest:Dictionary in marty_rows:details.append(quest.detail)
			ADVENTURE.update(_quest_cards.marty,"\n".join(details),mr.status)
		_refresh_journal_jobs(snap.jobs,chosen,saved)
		_layout_journal(_player_rect().size)


var checkpoint_button: Button
var save_game_button: Button
var back_to_title_button: Button
var discard_cancel_button: Button
var discard_confirm_button: Button
var quit_game_button: Button
var return_to_title_button: Button
var reset_game_button: Button


## A secondary local menu must never end or reset the shared session.
## P1 owns the game; every other local seat can leave only itself.
func _owns_game() -> bool:
	var seat = main.player(by_slot)
	return not title_settings and by_slot == 1 and seat != null and not seat.remote and not seat.leaving


func _back_to_title() -> void:
	if not _owns_game() or main.guest:
		return
	_navigate_page("discard")


func _discard_and_return() -> void:
	if not _owns_game() or main.guest or page != "discard":
		return
	close()
	main.get_tree().reload_current_scene.call_deferred()


func _quit_game() -> void:
	if _may_leave_local():
		_leave_local()
	elif _owns_game() and not OS.has_feature("web"):
		if not main.guest and not SaveGame.save(main):
			toast.text = "Could not save. Your adventure is still open."
			return
		main.get_tree().quit()

func _return_to_checkpoint() -> void:
	var seat = main.player(by_slot)
	if not seat or seat.remote or seat.leaving or main.guest or not seat.pet.can_return_to_checkpoint():
		toast.text = "Wait until you're off the ride to return."
		return
	var pet: Pet = seat.pet
	var wonder=pet.call("_wonderland_test_visit")
	if is_instance_valid(wonder):close();wonder.return_now();return
	var bee=pet.call("_beelantis_test_visit")
	if is_instance_valid(bee):
		var blocked:String=bee.return_now()
		if blocked.is_empty():close()
		else:toast.text=blocked
		return
	close()
	pet.respawn()


func _open_cheat_codes() -> void:
	if title_settings or page != "extras":
		return
	_navigate_page("dev_cheats" if DEV_CHEATS.available(main,by_slot) else "dev_enable")


func _enable_cheat_codes() -> void:
	if title_settings or page != "dev_enable":
		return
	if DEV_CHEATS.opt_in(main,by_slot):
		_show("dev_cheats")
		dev_status.text = "Offline cheat codes enabled for this session."
	else:
		_show("dev_enable")


## Optional adventure tools live in one separate card. Save & Exit stays
## focused on saving/leaving, while audio and graphics controls stay put.
func _extras_page() -> Control:
	var p := _panel("EXTRAS")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_child(p.get_meta("title"))
	var note := ADVENTURE.note("Optional tools for your adventure. Cheat codes are offline and temporary, and Player 1 must enable them for the session.", 20)
	note.custom_minimum_size.x = 420
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(note)
	_dev_settings_button = _button("Cheat Codes",col,_open_cheat_codes)
	_dev_settings_button.name = "CheatCodesButton"
	_dev_settings_button.tooltip_text = "Temporary offline cheat codes. The primary player must enable them for this session."
	menu_buttons["dev_cheats"] = _dev_settings_button
	menu_buttons["dev_enable"] = _dev_settings_button
	_button("Back",col,_back).name = "ExtrasBack"
	return p


func _dev_enable_page() -> Control:
	var p := _panel("CHEAT CODES")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_child(p.get_meta("title"))
	dev_enable_info = Label.new()
	dev_enable_info.name = "CheatCodeAvailability"
	dev_enable_info.custom_minimum_size.x = 420
	dev_enable_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dev_enable_info.add_theme_font_size_override("font_size", 24)
	col.add_child(dev_enable_info)
	# Safe focus initially; opt-in is a separate intentional action.
	_button("Back", col, _back).name = "CheatOptInBack"
	dev_enable_button = _button("Enable for This Session", col, _enable_cheat_codes)
	dev_enable_button.name = "EnableCheatCodes"
	return p


func _dev_cheats_page() -> Control:
	var p := _panel("CHEAT CODES")
	var col: VBoxContainer = p.find_child("List",true,false)
	col.add_child(p.get_meta("title"))
	# Named actions work directly with touch, keyboard and controller; the
	# text field is optional, so a platform without a keyboard is not blocked.
	_button("ROSTERALL — Unlock Roster",col,func(): _dev_apply(DEV_CHEATS.ROSTER_CODE)).name = "RosterCode"
	_button("BEELANTIS — Visit Bee-lantis / Return",col,func(): _dev_apply(DEV_CHEATS.GATE_CODE)).name = "GateCode"
	_button("TAROTALL — Preview / Hide Deck",col,func(): _dev_apply(DEV_CHEATS.TAROT_CODE)).name = "TarotPreviewCode"
	_button("TAROTTEST — Tarot Boss Testing",col,func(): _dev_apply(DEV_CHEATS.TAROT_TEST_CODE)).name = "TarotTestCode"
	_button("BEASTTEST — Dimension Beast Testing",col,func(): _dev_apply(DEV_CHEATS.BEAST_TEST_CODE)).name = "BeastTestCode"
	_button("WONDERKEYS — All Five Test Keys",col,func(): _dev_apply(DEV_CHEATS.WONDERLAND_KEYS_CODE)).name = "WonderlandKeysCode"
	_button("WONDERLAND — Test Visit / Return",col,func(): _dev_apply(DEV_CHEATS.WONDERLAND_VISIT_CODE)).name = "WonderlandVisitCode"
	dev_disable_all=_button("Disable All Cheats",col,_disable_all_cheats);dev_disable_all.name="DisableAllCheats";ADVENTURE.button_style(dev_disable_all,ADVENTURE.HONEY)
	dev_code = LineEdit.new()
	dev_code.name = "DevCodeEntry"
	dev_code.placeholder_text = "Or type a code"
	dev_code.virtual_keyboard_enabled = true
	dev_code.max_length = 24
	dev_code.custom_minimum_size.y = 48
	dev_code.text_submitted.connect(_dev_apply)
	col.add_child(dev_code)
	_button("Apply typed code",col,func(): _dev_apply(dev_code.text)).name = "ApplyCode"
	dev_visit = _button("Visit Test Gate",col,func(): _dev_travel(true))
	dev_return = _button("Return to Adventure",col,func(): _dev_travel(false))
	dev_status = Label.new()
	dev_status.name = "DevCodeStatus"
	dev_status.custom_minimum_size.x = 415
	dev_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dev_status.add_theme_font_size_override("font_size",20)
	col.add_child(dev_status)
	_button("Back",col,_back)
	return p


func _dev_apply(code: String) -> void:
	dev_status.text = DEV_CHEATS.run_code(main,by_slot,code)
	if code.strip_edges().to_upper() in [DEV_CHEATS.WONDERLAND_VISIT_CODE,DEV_CHEATS.GATE_CODE] and dev_status.text.is_empty():close();return
	_refresh_wonderland_keys()
	_dev_refresh()


func _disable_all_cheats() -> void:
	var message: String=DEV_CHEATS.disable_all(main,by_slot)
	dev_status.text=message
	_refresh_tarot()
	if not DEV_CHEATS.available(main,by_slot) and pages.has("extras"):
		_show("extras")
	else:_dev_refresh()
	if is_instance_valid(toast):toast.text=message


func _dev_refresh() -> void:
	if is_instance_valid(dev_disable_all):dev_disable_all.visible=DEV_CHEATS.can_opt_in(main,by_slot)
	var session = main.get_node_or_null(DEV_CHEATS.SESSION_NAME)
	var visiting: bool = session != null and session.is_visiting(by_slot)
	dev_visit.visible = false # BEELANTIS itself now requests the actual visit
	dev_return.visible = visiting


func _dev_travel(enter: bool) -> void:
	if not DEV_CHEATS.available(main,by_slot):
		return
	var session = main.get_node_or_null(DEV_CHEATS.SESSION_NAME)
	if session == null:
		return
	var result: String = session.go_to_gate(by_slot) if enter else session.return_to_adventure(by_slot)
	if result.is_empty():
		close()
	else:
		dev_status.text = result
		_dev_refresh()


func _game_page() -> Control:
	var p := _panel("SAVE & EXIT")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_child(p.get_meta("title"))
	save_game_button = _button("Save Game", col, _save)
	save_game_button.name = "SaveGameButton"
	return_to_title_button = _button("Save & Return to Title", col, _return_to_title)
	return_to_title_button.name = "SaveReturnToTitleButton"
	quit_game_button = _button("Save & Quit Game", col, _quit_game)
	quit_game_button.name = "QuitGameButton"
	back_to_title_button = _button("Discard & Return to Title…", col, _back_to_title)
	back_to_title_button.name = "BackToTitleButton"
	back_to_title_button.tooltip_text = "Return to the title without saving new progress."
	reset_game_button = _button("Start Adventure Over…", col, _ask_reset)
	reset_game_button.name = "ResetGameButton"
	_button("Back", col, _back)
	return p


func _discard_page() -> Control:
	var p := _panel("DISCARD CHANGES?")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_child(p.get_meta("title"))
	var explanation := Label.new()
	explanation.text = "Return to the title without saving? Changes since your last save will be lost. Your saved adventure will be kept."
	explanation.custom_minimum_size.x = 420
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explanation.add_theme_font_size_override("font_size", 24)
	col.add_child(explanation)
	discard_cancel_button = _button("Keep Playing", col, _back)
	discard_cancel_button.name = "DiscardCancelButton"
	discard_confirm_button = _button("Return Without Saving", col, _discard_and_return)
	discard_confirm_button.name = "DiscardConfirmButton"
	return p


func _confirm_page() -> Control:
	var p := _panel("ERASE PROGRESS?")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_child(p.get_meta("title"))
	reset_prompt = Label.new()
	reset_prompt.custom_minimum_size.x = 420
	reset_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reset_prompt.add_theme_font_size_override("font_size", 24)
	col.add_child(reset_prompt)
	_button("Keep my progress", col, _back)
	_button("Erase my progress", col, func():
		if _owns_game() and not main.guest:
			close()
			main.start_over())
	return p


func _ask_reset() -> void:
	if not _owns_game() or main.guest:
		return
	reset_prompt.text = "Start Over erases progress in the currently loaded adventure. Other saves are not changed."
	_navigate_page("confirm")


func _cast_toggle() -> void:
	var pl = main.player(by_slot)
	if pl == null or main.cast == null:
		return
	var was: bool = main.cast.is_cast(by_slot)
	main.cast.toggle(pl)
	if main.cast.is_cast(by_slot) != was:
		close()
	else:
		toast.text = "Run SillyPad Bridge on this PC (and connect your phone / Deck) first."


func _play_as_label() -> void:
	var b := pages.main.find_child("PlayAsButton", true, false) as Button
	var pl = main.player(by_slot)
	if b and pl:
		b.text = "Character"
		b.tooltip_text = "Player %d: %s" % [by_slot, pl.pet.char_name]


func _cast_label() -> void:
	var b := pages.net.find_child("CastButton", true, false) as Button
	if b and main.cast:
		b.text = ("Bring P%d's view back to the big screen" if main.cast.is_cast(by_slot) else "Send P%d's view to their phone / Deck") % by_slot


func _save() -> void:
	if main.guest:
		toast.text = "Only the host can save this adventure."
		return
	var session = main.get_node_or_null(DEV_CHEATS.SESSION_NAME)
	if session and session.has_visitors():
		toast.text = "Switch back to an earned character before saving." if session.has_test_roster_bodies() else "Return from the development test before saving."
		return
	var ok := SaveGame.save(main)
	toast.text = "Saved! Progress and checkpoints kept." if ok else "Couldn't save, sorry."


func _return_to_title() -> void:
	if not _owns_game():
		return
	if not main.guest and not SaveGame.save(main):
		toast.text = "Could not save. Your adventure is still open."
		return
	close()
	main.get_tree().reload_current_scene.call_deferred()


func _settings_page() -> Control:
	var p := _panel("SETTINGS")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.custom_minimum_size.x = 500.0
	col.add_theme_constant_override("separation", 10)
	col.add_child(p.get_meta("title"))
	_page_button("Graphics", col, "graphics").tooltip_text = "Display, materials, effects and performance."
	_page_button("Audio", col, "settings_audio").tooltip_text = "Music, sound effects, character voices and narrator volume."
	_page_button("Gameplay", col, "settings_gameplay").tooltip_text = "Camera, opening film, controller rumble and display mode."
	var conversations := _page_button("Voice Conversation", col, "voice_conversation")
	conversations.name = "VoiceConversationButton"
	conversations.tooltip_text = "Talk to nearby story characters. Microphone access and optional local AI."
	_extras_button = _page_button("Extras",col,"extras")
	_extras_button.name = "ExtrasButton"
	_extras_button.tooltip_text = "Optional adventure tools."
	_extras_button.hide()
	var build_version:=str(ProjectSettings.get_setting("application/config/version",""))
	_dev_version_button = _button("Game Version "+build_version,col,_tap_dev_version)
	_dev_version_button.name = "GameVersion"
	_button("Back", col, _back)
	return p


func _settings_audio_page() -> Control:
	var p := _panel("AUDIO")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_child(p.get_meta("title"))
	_init_slider_styles()
	for e in [["Volume", "master"], ["Music", "music"], ["Sound effects", "effects"], ["Voices", "voices"]]:
		var slider := HSlider.new()
		slider.min_value = 0.0; slider.max_value = 1.0; slider.step = 0.05
		slider.value = SaveGame.get_setting(e[1])
		var key: String = e[1]
		slider.name = "SettingSlider_" + key
		var value_label := _settings_slider_row(col, slider, e[0], key)
		value_label.text = "%d%%" % roundi(slider.value * 100.0)
		slider.value_changed.connect(func(v):
			SaveGame.set_setting(key, v)
			value_label.text = "%d%%" % roundi(v * 100.0)
			_sync_audio_slider(key))
	_settings_toggle("narrator", "Narrator's voice", col)
	_button("Back", col, _back)
	return p


const FIGHT_PREFS := preload("res://scripts/combat/preferences.gd")
var _fight_buttons := {}

func _refresh_fight_controls() -> void:
	var slot := clampi(by_slot,1,5)
	var view := FIGHT_PREFS.read(slot,"view")
	_fight_buttons.aim.text = "P%d   Fight look speed   ·   %s" % [slot,FIGHT_PREFS.AIM[FIGHT_PREFS.read(slot,"aim")]]
	_fight_buttons.view.text = "P%d   Combat camera   ·   %s" % [slot,FIGHT_PREFS.VIEWS[view]]

	_fight_buttons.pad.text = "Pad   ·   "+("LT Guard   /   R3 Strike" if FIGHT_PREFS.read(slot,"pad") else "LT Strike   /   R3 Guard")
	_fight_buttons.key_button.visible = slot <= 2
	var keys := ["Z","X"] if slot==1 else ["Backslash","Quote"]
	if FIGHT_PREFS.read(slot,"keys"):keys.reverse()
	_fight_buttons.key_button.text = "Keys   ·   %s Strike   /   %s Guard" % keys

func _cycle_fight(key:String) -> void:
	var slot := clampi(by_slot,1,5)
	if key in ["view","aim"]:FIGHT_PREFS.cycle(slot,key)
	else:Game.swap_fight_controls(slot,key)
	_refresh_fight_controls()

func _settings_gameplay_page() -> Control:
	var p := _panel("GAMEPLAY")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_child(p.get_meta("title"))
	var cs := HSlider.new()
	cs.min_value = 0; cs.max_value = PetCamera.VIEWS.size() - 1; cs.step = 1
	cs.tick_count = PetCamera.VIEWS.size(); cs.ticks_on_borders = true
	cs.value = int(SaveGame.get_setting("camera"))
	cs.name = "CameraPick"
	var cname := _settings_slider_row(col, cs, "Camera", "camera")
	cname.text = PetCamera.VIEWS[int(cs.value)][0]
	cs.value_changed.connect(_camera_pick.bind(cname))
	_fight_buttons.view = _button("Combat camera",col,_cycle_fight.bind("view"))
	_fight_buttons.aim = _button("Fight look speed",col,_cycle_fight.bind("aim"))
	_fight_buttons.pad = _button("Pad controls",col,_cycle_fight.bind("pad"))
	_fight_buttons.key_button = _button("Keyboard controls",col,_cycle_fight.bind("keys"))
	for b in _fight_buttons.values():b.add_theme_font_size_override("font_size",20)
	_refresh_fight_controls()
	var guide := ADVENTURE.note("Tap Guard just before impact to parry. Hold to circle.\nStrike after a parry or timed dodge to counter.\nWhen a partner parries, strike to assist. Watch your aim!",16,Color("#9CE2CC"))
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(guide)
	var adjust_hint := ADVENTURE.note("↑ / ↓ Choose setting   •   ← / → Adjust   •   Tap or drag on touch", 18, Color("#BFE9F8"))
	adjust_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	adjust_hint.custom_minimum_size.x = 440
	col.add_child(adjust_hint)
	for e in [["Opening film", "intro_film"], ["Controller rumble", "rumble"], ["Fullscreen", "fullscreen"]]:
		_settings_toggle(e[1], e[0], col)
	_button("Back", col, _back)
	return p


func _voice_conversation_page(show_android_permission := false) -> Control:
	var p := _panel("VOICE CONVERSATION")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_child(p.get_meta("title"))
	_build_child_mic_controls(col, show_android_permission)
	_build_child_ai_controls(col, show_android_permission)
	_button("Back", col, _back)
	return p


func _build_child_mic_controls(col: Control, show_android_permission: bool) -> void:
	# Both title and pause reach this dedicated local conversation page.
	child_mic_toggle = _settings_toggle("child_voice_conversation", CHILD_MIC.game_label(bool(SaveGame.get_setting("child_voice_conversation"))), col)
	child_mic_toggle.tooltip_text = "Talk to the narrator’s daughter or son nearby in gameplay. No audio is saved or sent. Android also needs system microphone permission."
	child_mic_toggle.custom_minimum_size.y = 52.0
	if show_android_permission:
		child_mic_permission_button = _button("", col, _request_child_mic_permission)
		child_mic_permission_button.name = "ChildMicAndroidPermission"
		child_mic_permission_button.add_theme_font_size_override("font_size", 24)
		child_mic_permission_button.tooltip_text = "Request Android microphone access. This does not start listening."
	child_mic_help = ADVENTURE.note("Daughter / son • Nearby only. Nothing saved or sent.", 16, ADVENTURE.TEAL)
	child_mic_help.name = "ChildMicPermissionHelp"
	child_mic_help.custom_minimum_size.x = 420.0
	child_mic_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(child_mic_help)
	_refresh_child_mic_controls()


func _build_child_ai_controls(col:Control, android_ui:bool)->void:
	var toggle_ai:=_settings_toggle("child_ai_experimental","Local conversation AI (experimental)",col)
	toggle_ai.name="SettingToggle_child_ai_experimental"
	toggle_ai.tooltip_text="Use installed on-device AI and local character speech if both are ready; fixed replies otherwise. No cloud or transcript. Model downloads require an explicit setup action."
	toggle_ai.custom_minimum_size.y=52.
	var hint:=ADVENTURE.note("Optional local dialogue and voice packs. Fixed replies remain available if either is unavailable." if android_ui else "Auto checks installed local models. Set up or change your service below; fixed replies remain available.",16,ADVENTURE.TEAL)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;hint.custom_minimum_size.x=420.
	col.add_child(hint)
	if android_ui:
		if OS.get_name()=="Android":
			if Engine.has_singleton("ChildLocalAI"):
				var local_ai=Engine.get_singleton("ChildLocalAI")
				if local_ai.has_method("import_model"):
					var import_button:=_button("Import local dialogue model",col,func():
						child_ai_import_serial=int(Time.get_ticks_msec() & 0x7fffffff)
						if is_instance_valid(child_ai_import_note):child_ai_import_note.text="Choose a supported local GGUF file…"
						local_ai.import_model(child_ai_import_serial))
					import_button.name="ImportChildLocalModel"
					import_button.tooltip_text="Choose a supported local GGUF model. Nothing is downloaded."
					child_ai_import_note=ADVENTURE.note("",16,ADVENTURE.TEAL)
					child_ai_import_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;col.add_child(child_ai_import_note)
					if not local_ai.status_result.is_connected(_child_ai_import_status):local_ai.status_result.connect(_child_ai_import_status)
			if Engine.has_singleton("ChildLocalVoice"):
				var local_voice=Engine.get_singleton("ChildLocalVoice")
				if local_voice.has_method("import_voice_pack"):
					var voice_button:=_button("Import local character voice pack",col,func():
						child_voice_import_serial=int(Time.get_ticks_msec() & 0x7fffffff)
						if is_instance_valid(child_voice_import_note):child_voice_import_note.text="Choose the local voice pack…"
						local_voice.import_voice_pack(child_voice_import_serial))
					voice_button.name="ImportChildLocalVoice"
					voice_button.tooltip_text="Choose your existing local character voice pack."
					child_voice_import_note=ADVENTURE.note("",16,ADVENTURE.TEAL)
					child_voice_import_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;col.add_child(child_voice_import_note)
					if local_voice.has_signal("import_result") and not local_voice.import_result.is_connected(_child_voice_import_status):local_voice.import_result.connect(_child_voice_import_status)
			if not Engine.has_singleton("ChildLocalAI") or not Engine.has_singleton("ChildLocalVoice"):
				hint.text="This APK does not contain the optional local AI and voice plugins. Fixed replies still work."
		return
	if OS.get_name() in ["Windows","Linux"]:
		_page_button("Set up local AI",col,"local_ai_setup")


func _local_ai_setup_page()->Control:
	var p:=_panel("LOCAL AI SETUP")
	var col:VBoxContainer=p.find_child("List",true,false)
	col.add_child(p.get_meta("title"))
	_local_ai_panel=LOCAL_AI_PANEL.new().setup(SaveGame.get_setting,SaveGame.set_setting,main.get_node_or_null("LocalAISetupAuto"),_fit_to_player)
	col.add_child(_local_ai_panel)
	_button("Back",col,_back)
	return p


# First explicit interaction may offer setup without leaving the game.
func show_local_ai_setup(slot:int=1)->bool:
	if not pages.has("local_ai_setup") or main.get("in_cutscene")==true:return false
	if visible and by_slot!=slot:return false
	if not visible:open(slot)
	if not visible:return false
	_show("local_ai_setup","voice_conversation")
	return true


func _child_ai_import_status(serial:int,status:String,_detail:String)->void:
	if serial!=child_ai_import_serial or not is_instance_valid(child_ai_import_note):return
	child_ai_import_note.text="Local dialogue model installed" if status=="available" else "Local model: "+status.replace("_"," ")

func _child_voice_import_status(serial:int,status:String,_problem:String)->void:
	if serial!=child_voice_import_serial or not is_instance_valid(child_voice_import_note):return
	child_voice_import_note.text="Local character voice pack installed" if status=="imported" else "Local voice pack: "+status.replace("_"," ")


func _settings_toggle(key: String, title: String, col: Control) -> CheckButton:
	var c := CheckButton.new()
	c.text = title
	c.add_theme_font_size_override("font_size", 26)
	c.button_pressed = bool(SaveGame.get_setting(key))
	var normal := ADVENTURE.box(Color("#202630"), Color("#46566B"), 10, 8)
	var hovered := ADVENTURE.box(Color("#2C3945"), Color("#6E91A4"), 10, 8)
	var focussed := ADVENTURE.box(Color.TRANSPARENT, Color("#A1E8FF"), 10, 8)
	focussed.draw_center = false
	focussed.set_border_width_all(4)
	# Button.pressed is checked state for a CheckButton, not row focus.
	for state in ["normal","pressed"]:
		c.add_theme_stylebox_override(state,normal)
	for state in ["hover","hover_pressed"]:
		c.add_theme_stylebox_override(state,hovered)
	c.add_theme_stylebox_override("focus",focussed)
	for color_name in ["font_color","font_pressed_color","font_hover_pressed_color","font_hover_color","font_focus_color"]:
		c.add_theme_color_override(color_name,Color("#E8EAF0"))
	c.name = "SettingToggle_" + key
	if key == "fullscreen" and not GameGraphics.can_set_window_resolution():
		c.text = "Fullscreen (managed by display)"
		c.disabled = true
		c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(on):
		var previous_value:bool=bool(SaveGame.get_setting(key))
		SaveGame.set_setting(key, on)
		if visible and previous_value!=bool(SaveGame.get_setting(key)):UI_FEEDBACK.play(self,"click")
		if key == "narrator" and main.narrator:
			main.narrator.speak = on
		if key == "child_voice_conversation":
			_refresh_child_mic_controls())
	col.add_child(c)
	return c


func _refresh_child_mic_controls() -> void:
	if not is_instance_valid(child_mic_toggle): return
	var enabled := bool(SaveGame.get_setting("child_voice_conversation"))
	child_mic_toggle.set_pressed_no_signal(enabled)
	child_mic_toggle.text = CHILD_MIC.game_label(enabled)
	if not is_instance_valid(child_mic_permission_button): return
	# Merely opening this menu neither requests OS access nor records audio.
	var state: Dictionary = CHILD_MIC.android_permission_presentation(enabled, CHILD_MIC.android_permission_granted())
	child_mic_permission_button.text = state.label
	child_mic_permission_button.disabled = not state.can_request
	child_mic_permission_button.focus_mode = Control.FOCUS_ALL if state.can_request else Control.FOCUS_NONE
	if is_instance_valid(child_mic_help) and child_mic_help.text != state.hint:
		child_mic_help.text = state.hint
		if page == "voice_conversation" and visible: _fit_to_player.call_deferred()


func _request_child_mic_permission() -> void:
	# Explicit local Settings tap only. It does not enable speech or open a
	# recognizer. Normal proximity, cutscene, focus and menu gates still apply.
	if OS.get_name() != "Android" or not visible or page != "voice_conversation": return
	if not bool(SaveGame.get_setting("child_voice_conversation")): return
	CHILD_MIC.request_android_permission()
	_refresh_child_mic_controls()


## The slider's whole row is marked, including its label and numeric value.
## Native focus and per-seat logical focus share the same visual, so a second
## controller does not steal the first controller's selection.
func _init_slider_styles() -> void:
	slider_normal_box = ADVENTURE.box(Color("#202630"), Color("#46566B"), 8, 8)
	slider_selected_box = ADVENTURE.box(Color("#285885"), Color("#A1E8FF"), 8, 8)
	slider_selected_box.set_border_width_all(4)
	# Same content margins in both states: highlighting never changes layout.
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		slider_selected_box.set_content_margin(side, slider_normal_box.get_content_margin(side))
	slider_track = ADVENTURE.box(Color("#121418"), Color("#8799AD"), 0, 6)
	slider_track.content_margin_top = 6
	slider_track.content_margin_bottom = 6
	slider_fill = ADVENTURE.box(Color("#4798BE"), Color("#83CBDD"), 0, 6)
	slider_fill.content_margin_top = 6
	slider_fill.content_margin_bottom = 6
	slider_selected_fill = slider_fill.duplicate() as StyleBoxFlat
	slider_selected_fill.bg_color = Color("#FFD23F")
	slider_selected_fill.border_color = Color("#FFF4B5")
	slider_normal_thumb = _slider_jewel(false)
	slider_selected_thumb = _slider_jewel(true)


func _slider_jewel(selected: bool) -> Texture2D:
	# Small native vector jewel, no external textures/font icon dependencies.
	var edge := "#ECFAFF" if selected else "#CDE9F2"
	var center := "#FFD23F" if selected else "#72BFCE"
	var outer := "#B5F5FF" if selected else "#506878"
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="34" height="34" viewBox="0 0 34 34"><circle cx="17" cy="17" r="15" fill="%s" opacity=".70"/><circle cx="17" cy="17" r="11.5" fill="%s" stroke="%s" stroke-width="3"/><path d="M17 10l6 7-6 7-6-7z" fill="#f9ffff" opacity=".90"/></svg>' % [outer, center, edge]
	var im := Image.new()
	im.load_svg_from_string(svg)
	return ImageTexture.create_from_image(im)


func _settings_slider_row(parent: Control, slider: HSlider, title: String, key: String) -> Label:
	var panel := PanelContainer.new()
	panel.name = "SliderRow_" + key
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", slider_normal_box)
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 198
	label.add_theme_font_size_override("font_size", 24)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	slider.custom_minimum_size = Vector2(205, 42)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.add_theme_stylebox_override("slider", slider_track)
	slider.add_theme_stylebox_override("grabber_area", slider_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", slider_fill)
	slider.add_theme_icon_override("grabber", slider_normal_thumb)
	slider.add_theme_icon_override("grabber_highlight", slider_normal_thumb)
	slider.focus_mode = Control.FOCUS_ALL
	row.add_child(slider)
	var value := Label.new()
	value.name = "Value"
	value.custom_minimum_size.x = 100
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 21)
	value.add_theme_color_override("font_color", Color("#D9F1F8"))
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(value)
	settings_sliders[slider] = {"panel": panel, "label": label, "value": value, "title": title, "key": key}
	return value


func _sync_audio_slider(key: String) -> void:
	for pl in main.players:
		var other = main.menu_for(pl.slot)
		if not is_instance_valid(other) or other == self or not other.is_open() or other.page != "settings_audio":
			continue
		for slider: HSlider in other.settings_sliders:
			var data: Dictionary = other.settings_sliders[slider]
			if data.key == key:
				slider.set_value_no_signal(float(SaveGame.get_setting(key)))
				data.value.text = "%d%%" % roundi(slider.value * 100.0)


func _refresh_settings_sliders() -> void:
	_refresh_child_mic_controls()
	for slider: HSlider in settings_sliders:
		var data: Dictionary = settings_sliders[slider]
		if data.key == "camera":
			var pl = main.player(by_slot)
			var v: int = pl.cam.view if pl and is_instance_valid(pl.cam) else int(SaveGame.get_setting("camera_p%d" % by_slot))
			if v < 0:
				v = int(SaveGame.get_setting("camera"))
			slider.set_value_no_signal(v)
			data.value.text = PetCamera.VIEWS[int(slider.value)][0]
		else:
			slider.set_value_no_signal(float(SaveGame.get_setting(data.key)))
			data.value.text = "%d%%" % roundi(slider.value * 100.0)


func _slider_highlight() -> void:
	var next: HSlider
	if visible and page in SETTINGS_SLIDER_PAGES:
		var selection := _split_selection()
		if not main.local_split_menu_mode():
			var native := get_viewport().gui_get_focus_owner()
			if _split_focus_valid(native, pages[page]):
				selection = native
		if selection is HSlider and settings_sliders.has(selection):
			next = selection as HSlider
	if next == slider_marked:
		return
	if is_instance_valid(slider_marked):
		_style_slider(slider_marked, false)
	slider_marked = next
	if is_instance_valid(next):
		_style_slider(next, true)


func _style_slider(slider: HSlider, selected: bool) -> void:
	var data: Dictionary = settings_sliders[slider]
	data.panel.add_theme_stylebox_override("panel", slider_selected_box if selected else slider_normal_box)
	data.label.text = "› " + data.title if selected else data.title
	data.label.add_theme_color_override("font_color", Color("#FFFFFF") if selected else Color("#E8EAF0"))
	data.value.add_theme_color_override("font_color", Color("#FFF1A4") if selected else Color("#D9F1F8"))
	var fill := slider_selected_fill if selected else slider_fill
	var thumb := slider_selected_thumb if selected else slider_normal_thumb
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.add_theme_icon_override("grabber", thumb)
	slider.add_theme_icon_override("grabber_highlight", thumb)


func _tap_dev_version() -> void:
	if title_settings or page!="settings" or not visible:
		return
	var now:=Time.get_ticks_msec()
	if now-_dev_last_tap>DEV_TAP_GAP_MSEC:_dev_version_taps=0
	_dev_last_tap=now
	_dev_version_taps+=1
	if _dev_version_taps<DEV_TAPS:return
	_dev_version_taps=0
	if DEV_CHEATS.opt_in(main,by_slot):
		_show("dev_cheats")
		dev_status.text="Offline developer mode enabled for this session."


## Kept inside the normal pause panel so the same fit, scroll, controller
## focus, touch targets, and split-screen margins apply to graphics too.
func _graphics_page(advanced := false) -> Control:
	var p := _panel("ADVANCED GRAPHICS" if advanced else "GRAPHICS")
	var col: VBoxContainer = p.find_child("List", true, false)
	col.add_theme_constant_override("separation", 6)
	col.custom_minimum_size.x = 510
	col.add_child(p.get_meta("title"))
	for key: String in GRAPHICS_CHOICES:
		if (key in GRAPHICS_ADVANCED) != advanced:
			continue
		if advanced and key in ["frame_limit", "bloom", "decorative_particle_rest"]:
			var section := "DISPLAY & PERFORMANCE" if key == "frame_limit" else ("LIGHTING & IMAGE FINISH" if key == "bloom" else "EXPERIMENTAL PERFORMANCE")
			col.add_child(ADVENTURE.section(section, ADVENTURE.TEAL))
		var button := _button("", col, _cycle_graphic.bind(key, 1))
		button.name = "Graphics_" + key
		button.custom_minimum_size.y = 52
		button.add_theme_font_size_override("font_size", 24)
		match key:
			"output_resolution": button.tooltip_text = "Window presets and Fit display use your current monitor; Auto allows manual window resizing. Fullscreen uses the monitor’s native desktop size, including ultrawide."
			"render_scale": button.tooltip_text = "3D buffer scale; 125–200% supersamples on desktop at high GPU cost. Menus stay native."
			"anti_aliasing": button.tooltip_text = "Smooths 3D edges. FSR 2.2 uses its own temporal AA; other choices resume when it is off."
			"texture_detail": button.tooltip_text = "High and Ultra sharpen select textures."
			"shadow_quality": button.tooltip_text = "Only High shadows include dynamic snow."
			"frame_limit": button.tooltip_text = "Limits how many frames the game renders per second. Unlimited leaves the cap off."
			"vsync": button.tooltip_text = "Synchronize to the display to reduce screen tearing. The driver or compositor may override this."
			"scaling_filter": button.tooltip_text = "Forward+: FSR 1 spatial below 100%; FSR 2.2 temporal below 100% or native AA at 100%. Above 100% uses bilinear SSAA."
			"anisotropy": button.tooltip_text = "Sharpen angled ground and building textures that use anisotropic sampling."
			"mesh_detail": button.tooltip_text = "Controls imported mesh LOD. Full always renders the original mesh; distance culling is unchanged."
			"bloom": button.tooltip_text = "Soft light around bright lamps, honey and jade highlights."
			"ambient_occlusion": button.tooltip_text = "Adds shading in contact creases and corners. Screen-space, not a gameplay change."
			"indirect_light": button.tooltip_text = "Forward+ screen-space bounce light. More realistic lighting at increased GPU cost."
			"debanding": button.tooltip_text = "Reduces visible steps in color gradients; Forward+ / Mobile renderer."
			"asset_physics": button.tooltip_text = "Decorative tree and grass bending. Collision, attacks and player physics are unchanged."
			"snow_footprints": button.tooltip_text = "Show lasting hoof marks, scoot grooves and ground prints. Snow contact and traction are unchanged."
			"decorative_particle_rest": button.tooltip_text = "Experimental: pause distant decorative waterfall CPU effects only when all cameras are far away. Keeps full nearby quality, physics and cues."
			"opaque_panel_occlusion": button.tooltip_text = "Experimental: hide geometry behind certified opaque wall panels only when every relevant view can safely use the proxy. Windows, interiors and collision unchanged. Hardware testing required."
		button.gui_input.connect(func(event: InputEvent):
			var dir := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
			if dir != 0 and not button.disabled:
				_cycle_graphic(key, dir)
				button.accept_event())
		graphics_buttons[key] = button
	var help := Label.new()
	help.custom_minimum_size.x = 510
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 18)
	help.add_theme_color_override("font_color", Color("#F6D397"))
	col.add_child(help)
	if advanced:
		graphics_advanced_help = help
		_button("Back to Graphics", col, _back)
	else:
		graphics_help = help
		var more := _page_button("Advanced Graphics  ›", col, "graphics_advanced")
		ADVENTURE.button_style(more, ADVENTURE.BLUE)
		var neural_lab := _button("Neural Rendering • Experimental  ›", col, _open_neural_rendering)
		neural_lab.name = "Graphics_neural_rendering"
		neural_lab.tooltip_text = "Try learned materials, lighting and smoke on isolated scenery, photographic materials, animated Larry, honey steam, single-picture cardboard proxies, an implicit honey jar, or a local inference-device test. Normal adventure rendering stays unchanged."
		frame_test_button = _button("Run Frame Test", col, _run_frame_test)
		_button("Back to Settings", col, _back)
	return p


var graphics_marked: Button
var graphics_arrow: Label
var graphics_selected_fill: StyleBoxFlat
var graphics_selected_focus: StyleBoxFlat
var graphics_original_styles := {}


func _graphics_highlight() -> void:
	var next: Button
	if visible and page in GRAPHICS_PAGES:
		var selection := _split_selection()
		if not main.local_split_menu_mode():
			var native := get_viewport().gui_get_focus_owner()
			if _split_focus_valid(native,pages[page]):
				selection = native
		next = selection as Button
	if next == graphics_marked:
		return
	if is_instance_valid(graphics_marked):
		for state: String in ["normal","hover","pressed","focus"]:
			if graphics_original_styles.has(state):
				graphics_marked.add_theme_stylebox_override(state, graphics_original_styles[state])
			else:
				graphics_marked.remove_theme_stylebox_override(state)
	graphics_original_styles.clear()
	if is_instance_valid(graphics_arrow):
		graphics_arrow.queue_free()
		graphics_arrow = null
	graphics_marked = next
	if not is_instance_valid(next):
		return
	# The fieldbook theme uses StyleBoxTexture, not StyleBoxFlat. Make
	# a deliberate high-contrast fill instead of casting the textured
	# plaque to the wrong style class, which silently broke selection.
	var normal := next.get_theme_stylebox("normal")
	for state: String in ["normal", "hover", "pressed", "focus"]:
		if next.has_theme_stylebox_override(state):
			graphics_original_styles[state] = next.get_theme_stylebox(state)
	graphics_selected_fill = ADVENTURE.box(Color("#285885"), Color("#A1E8FF"), 12, 8)
	graphics_selected_fill.set_border_width_all(4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		graphics_selected_fill.set_content_margin(side, normal.get_content_margin(side))
	graphics_selected_focus = graphics_selected_fill.duplicate() as StyleBoxFlat
	graphics_selected_focus.draw_center = false
	graphics_selected_focus.shadow_size = 0
	for state: String in ["normal","hover","pressed"]:
		next.add_theme_stylebox_override(state,graphics_selected_fill)
	next.add_theme_stylebox_override("focus",graphics_selected_focus)
	# A solid fill and a shape remain distinguishable on small split views
	# and are not dependent on noticing a thin, colored border.
	graphics_arrow = Label.new()
	graphics_arrow.name = "GraphicsSelectionArrow"
	graphics_arrow.text = "›"
	graphics_arrow.add_theme_font_size_override("font_size",32)
	graphics_arrow.add_theme_color_override("font_color",Color("#F5FCFF"))
	graphics_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	next.add_child(graphics_arrow)
	graphics_arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	graphics_arrow.position.x = 12


func _available_graphics_values(key: String) -> Array:
	match key:
		"material_quality": return [1] if GameGraphics.deck_native_profile() else GRAPHICS_CHOICES[key][1]
		"output_resolution": return GameGraphics.available_output()
		"render_scale": return GameGraphics.available_render_scales()
		"anti_aliasing": return GameGraphics.available_aa()
		"vsync": return GRAPHICS_CHOICES[key][1] if GameGraphics.can_set_vsync() else [0]
		"scaling_filter": return GameGraphics.available_scaling_filter()
		"reflections", "bloom", "ambient_occlusion", "indirect_light", "debanding":
			return GRAPHICS_CHOICES[key][1] if GameGraphics.supports_effect(key, RenderingServer.get_current_rendering_method()) else [0]
		_: return GRAPHICS_CHOICES[key][1]


func _refresh_graphics() -> void:
	if is_instance_valid(frame_test_button):
		frame_test_button.visible = not title_settings
	var player = main.player(by_slot)
	frame_test_button.disabled = player == null
	frame_test_button.focus_mode = Control.FOCUS_NONE if frame_test_button.disabled else Control.FOCUS_ALL
	var output := Vector2i(get_window().size)
	for key: String in GRAPHICS_CHOICES:
		var options: Array = GRAPHICS_CHOICES[key]
		var values := _available_graphics_values(key)
		var chosen := int(SaveGame.get_setting(key))
		var idx := values.find(chosen)
		var b := graphics_buttons[key] as Button
		b.disabled = values.size() < 2
		b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
		var setting := ""
		match key:
			"output_resolution":
				if not GameGraphics.can_set_window_resolution():
					setting = "Display managed"
				elif GameGraphics.is_fullscreen():
					setting = "Native fullscreen (%s)" % GameGraphics.pixel_label(output)
				elif b.disabled:
					setting = "Auto (no presets fit)"
				elif chosen == 0:
					setting = "Auto"
				elif idx < 0:
					setting = "Auto (saved size won't fit)"
				else:
					setting = GameGraphics.output_preset_label(chosen)
			"anti_aliasing":
				if GameGraphics.temporal_aa_active():
					setting = "FSR 2.2 (built-in AA)"
				elif b.disabled:
					setting = "Unavailable"
				elif idx < 0:
					setting = "Off (%s unavailable)" % GameGraphics.AA_LABELS[chosen]
				else:
					setting = GameGraphics.AA_LABELS[chosen]
			"material_quality":
				setting = "Lightweight (Deck build)" if GameGraphics.deck_native_profile() else options[2][maxi(0, idx)]
			"render_scale":
				setting = "%d%%" % GameGraphics.effective_render_scale(chosen)
				if idx < 0: setting += " (handheld cap)"
			"vsync":
				if b.disabled:
					setting = "Display managed"
				else:
					var on := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
					setting = "On" if on else "Off"
					if on != (chosen != 0): setting += " (driver managed)"
			"scaling_filter":
				# At native resolution the choices are [0,2], not consecutive
				# IDs. Label the actual effective filter rather than list index.
				setting = GameGraphics.scaling_filter_label(RenderingServer.get_current_rendering_method(),
					GameGraphics.effective_render_scale(SaveGame.get_setting("render_scale")), chosen)
			_: setting = "Unavailable" if b.disabled else options[2][maxi(0, idx)]
		b.text = "%s: %s" % [options[0], setting]
	var vp: Viewport = player.vp if player != null and is_instance_valid(player.vp) else get_viewport()
	var seat_px: Vector2i = vp.size if vp is SubViewport else output
	var internal := Vector2i((Vector2(seat_px) * vp.scaling_3d_scale).round())
	graphics_help.text = "%s · Output %s\n%s3D ≈ %s" % [
		GameGraphics.renderer_label(), GameGraphics.pixel_label(output),
		"P%d " % by_slot if vp is SubViewport else "", GameGraphics.pixel_label(internal),
	]
	if not GameGraphics.supports_screen_reflections():
		graphics_help.text += " · Screen reflections require Forward+"
	graphics_advanced_help.text = "%s · Device-wide settings\n← / → Adjust  •  Higher settings can reduce FPS." % GameGraphics.renderer_label()
	var stream_host=main.get("world_stream_host")
	if is_instance_valid(stream_host) and stream_host.material_deferred_notice:
		graphics_help.text += "\nMaterial quality saved • applies after title reload"
		graphics_advanced_help.text += "\nMaterial quality saved • applies after title reload"
	if visible and page in GRAPHICS_PAGES and not main.local_split_menu_mode():
		var current := get_viewport().gui_get_focus_owner()
		if is_instance_valid(current) and pages[page].is_ancestor_of(current) and not _split_focus_valid(current, pages[page]):
			var next := _first_focus(pages[page].find_child("List", true, false))
			if next:
				remembered_focus = next
				next.grab_focus()


func _open_neural_rendering() -> void:
	if pages.has("graphics_neural") or page_flipping:
		return
	var pane := _panel("NEURAL RENDERING")
	var col := pane.find_child("List", true, false) as VBoxContainer
	col.add_child(pane.get_meta("title"))
	var selector := GridContainer.new()
	selector.name = "NeuralExperimentSelector"
	selector.columns = 2
	col.add_child(selector)
	var scene_button := _button("Scenery", selector, _select_neural_experiment.bind("scenery"))
	scene_button.name = "NeuralScenery"
	scene_button.custom_minimum_size = Vector2(152, 44)
	var photo_button := _button("Photo scenery", selector, _select_neural_experiment.bind("photo"))
	photo_button.name = "NeuralPhoto"
	photo_button.custom_minimum_size = Vector2(215, 44)
	var larry_button := _button("Larry", selector, _select_neural_experiment.bind("larry"))
	larry_button.name = "NeuralLarry"
	larry_button.custom_minimum_size = Vector2(142, 44)
	var volume_button := _button("Smoke / Honey Steam", selector, _select_neural_experiment.bind("volume"))
	volume_button.name = "NeuralVolume"
	volume_button.custom_minimum_size = Vector2(245, 44)
	var device_button := _button("Inference Device Test", selector, _select_neural_experiment.bind("device"))
	device_button.name = "NeuralDeviceTest"
	device_button.custom_minimum_size = Vector2(245, 44)
	var cardboard_button := _button("Cardboard", selector, _select_neural_experiment.bind("cardboard"))
	cardboard_button.name = "NeuralCardboard"
	cardboard_button.custom_minimum_size = Vector2(245, 44)
	var implicit_button := _button("Implicit Honey Jar", selector, _select_neural_experiment.bind("implicit_jar"))
	implicit_button.name = "NeuralImplicitJar"
	implicit_button.custom_minimum_size = Vector2(245, 44)
	pages["graphics_neural"] = pane
	root_box.add_child(pane)
	_track_focus(pane)
	_select_neural_experiment("scenery", false)
	_show("graphics_neural")


func _select_neural_experiment(experiment: String, focus_content := true) -> void:
	if not pages.has("graphics_neural"):
		return
	var pane: Control = pages["graphics_neural"]
	var col := pane.find_child("List", true, false) as VBoxContainer
	var old := col.get_node_or_null("NeuralExperimentContent")
	if is_instance_valid(old):
		# One lab viewport at a time. Stop its render/simulation immediately,
		# then free it before creating the new isolated experiment.
		col.remove_child(old)
		old.queue_free()
	var path := "res://scripts/visual/neural_shading_lab.gd"
	if experiment == "larry":
		path = "res://scripts/visual/larry_neural_lab.gd"
	elif experiment == "photo":
		path = "res://scripts/visual/photo_neural_lab.gd"
	elif experiment == "volume":
		path = "res://scripts/visual/neural_volume_lab.gd"
	elif experiment == "device":
		path = "res://scripts/visual/neural_device_lab.gd"
	elif experiment == "cardboard":
		path = "res://scripts/visual/cardboard_neural_lab.gd"
	elif experiment == "implicit_jar":
		path = "res://scripts/visual/implicit_jar_lab.gd"
	var lab: Control = load(path).new()
	lab.name = "NeuralExperimentContent"
	col.add_child(lab)
	lab.connect("close_requested", func(): _show("graphics"))
	_track_focus(lab)
	var scene_button := col.find_child("NeuralScenery", true, false) as Button
	var larry_button := col.find_child("NeuralLarry", true, false) as Button
	scene_button.text = "✓ Scenery" if experiment == "scenery" else "Scenery"
	larry_button.text = "✓ Larry" if experiment == "larry" else "Larry"
	var photo_button := col.find_child("NeuralPhoto", true, false) as Button
	photo_button.text = "✓ Photo scenery" if experiment == "photo" else "Photo scenery"
	var volume_button := col.find_child("NeuralVolume", true, false) as Button
	volume_button.text = "✓ Smoke / Honey Steam" if experiment == "volume" else "Smoke / Honey Steam"
	var device_button := col.find_child("NeuralDeviceTest", true, false) as Button
	device_button.text = "✓ Inference Device Test" if experiment == "device" else "Inference Device Test"
	var cardboard_button := col.find_child("NeuralCardboard", true, false) as Button
	cardboard_button.text = "✓ Cardboard" if experiment == "cardboard" else "Cardboard"
	var implicit_button := col.find_child("NeuralImplicitJar", true, false) as Button
	implicit_button.text = "✓ Implicit Honey Jar" if experiment == "implicit_jar" else "Implicit Honey Jar"
	if focus_content:
		_fit_to_player()
		var focus := _first_focus(lab)
		if focus:
			remembered_focus = focus
			if not main.local_split_menu_mode():
				_grab_focus_on_page.call_deferred(weakref(focus), "graphics_neural")


func _run_frame_test() -> void:
	var player = main.player(by_slot)
	if player == null or not is_instance_valid(player.vp):
		return
	close()
	if get_tree().paused:
		return
	if is_instance_valid(frame_test):
		frame_test.queue_free()
	frame_test = FRAME_TEST.new()
	main.add_child(frame_test)
	frame_test.begin(by_slot, player.vp)


func _cycle_graphic(key: String, direction: int) -> void:
	var values := _available_graphics_values(key)
	if values.size() < 2:
		return
	var current := maxi(0, values.find(int(SaveGame.get_setting(key))))
	var next_value:int=values[posmod(current + direction, values.size())]
	var previous_value:int=int(SaveGame.get_setting(key))
	SaveGame.set_setting(key,next_value)
	if visible and previous_value!=int(SaveGame.get_setting(key)):UI_FEEDBACK.play(self,"click")
	_refresh_graphics()
	# Render options are device-wide. Other open split menus update
	# immediately without stealing their controller's logical selection.
	for pl in main.players:
		var other = main.menu_for(pl.slot)
		if is_instance_valid(other) and other != self and other.is_open() and other.page in GRAPHICS_PAGES:
			other._refresh_graphics()


func _posters_page() -> Control:
	var p := Control.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	poster_holder = Control.new()
	poster_holder.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.add_child(poster_holder)
	posters_back = _button("Back to Journal", p, _back)
	posters_back.custom_minimum_size = Vector2(230, 46)
	posters_back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	posters_back.offset_left = -115
	posters_back.offset_right = 115
	posters_back.offset_top = -57
	posters_back.offset_bottom = -11
	for side in [-1, 1]:                                              # big arrows (for the mouse / touch)
		var b := Button.new()
		b.text = "<" if side < 0 else ">"
		b.add_theme_font_size_override("font_size", 48)
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if side < 0 else Control.PRESET_CENTER_RIGHT)
		b.offset_left = 30 if side < 0 else -90
		b.offset_right = b.offset_left + 60
		var sd: int = side
		b.pressed.connect(func(): _poster(poster_i + sd, sd))
		p.add_child(b)
	return p


# ------------------------------------------------------------------ network play

var net_status: Label
var net_games: VBoxContainer
var net_refresh_t := 0.0
var _net_host_fresh: Button
var _net_host_load: Button
var _net_title_help: Label
var _net_join_direct: Button
var _net_manual_address: LineEdit
var _net_cancel: Button
var _trail_net_board: PanelContainer
var _trail_net_theme: Theme
var _net_info: Label
var _background_dim: ColorRect
var _net_rule: ColorRect

## Host a game for others on your network to join, or join one: the games found nearby are listed.
func _net_page() -> Control:
	var p := _panel("NETWORK PLAY")
	var col: VBoxContainer = p.find_child("List", true, false)
	var center := col.get_parent()
	center.remove_child(col)
	_trail_net_board = PanelContainer.new()
	center.add_child(_trail_net_board)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,20)
	_trail_net_board.add_child(margin)
	margin.add_child(col)
	var heading := p.get_meta("title") as Label
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(heading)
	_net_rule = ColorRect.new()
	_net_rule.color = Color("#8c6947")
	_net_rule.custom_minimum_size.y = 1
	_net_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_net_rule)
	var hb := _button("Host a game on this network", col, func():
		if main.net and main.request_network_host(by_slot):
			UI_FEEDBACK.play(self,"click")
		_net_refresh())
	hb.name = "HostButton"
	_net_host_fresh = _button("Host New Game", col, func(): main._host_title_adventure(true))
	_net_host_fresh.name = "HostNewAdventure"
	_net_host_load = _button("Host Saved Game", col, func(): main._host_title_adventure(false))
	_net_host_load.name = "HostSavedAdventure"
	_net_title_help = Label.new()
	_net_title_help.text = "Nearby Games works on your home network. If the list is empty, enter the host’s IP address below. There’s no public matchmaking."
	_net_title_help.custom_minimum_size.x = 420
	_net_title_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_net_title_help)
	_net_info = Label.new(); _net_info.text = "Games on your network:"
	_net_info.add_theme_font_size_override("font_size", 20)
	col.add_child(_net_info)
	net_games = VBoxContainer.new(); net_games.name = "Games"
	col.add_child(net_games)
	var manual := HBoxContainer.new()                                  # (or type the host's address in)
	_net_manual_address = LineEdit.new()
	_net_manual_address.name = "HostAddress"
	_net_manual_address.placeholder_text = "Host IP address"
	_net_manual_address.max_length = 253
	_net_manual_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_manual_address.custom_minimum_size = Vector2(260, 44)
	_net_manual_address.add_theme_font_size_override("font_size", 20)
	manual.add_child(_net_manual_address)
	_net_join_direct = Button.new()
	_net_join_direct.name = "JoinAddress"
	_net_join_direct.text = "Join"
	_net_join_direct.add_theme_font_size_override("font_size", 22)
	_net_join_direct.pressed.connect(func(): _join_network_address(_net_manual_address.text))
	_net_manual_address.text_submitted.connect(_join_network_address)
	manual.add_child(_net_join_direct)
	col.add_child(manual)
	net_status = Label.new(); net_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	net_status.custom_minimum_size = Vector2(420, 0)
	net_status.add_theme_font_size_override("font_size", 22)
	net_status.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
	col.add_child(net_status)
	_net_cancel = _button("Stop network play", col, func():
		if main.net:
			if not main.has_method("cancel_startup_join") or not main.cancel_startup_join(): main.net.stop()
			main.net.status = "Connection canceled."
		_net_refresh())
	_button("Send my view to my phone / Deck", col, _cast_toggle).name = "CastButton"
	_button("Back", col, _back)
	_trail_net_theme = UiTheme.make()
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#25211d")
	plate.border_color = Color("#af8756")
	plate.border_width_left = 2
	plate.border_width_bottom = 1
	plate.set_corner_radius_all(13)
	plate.shadow_color = Color(0.,0.,0.,.39)
	plate.shadow_size = 12
	_trail_net_theme.set_stylebox("panel","PanelContainer",plate)
	for state in ["normal","hover","focus","pressed","disabled"]:
		var row := StyleBoxFlat.new()
		row.bg_color = Color("#4a3527") if state in ["focus","hover","pressed"] else Color("#302922")
		row.border_color = Color("#eed1a1") if state in ["focus","hover"] else Color("#6d513a")
		row.border_width_left = 3 if state=="focus" else 1
		row.border_width_bottom = 1
		row.corner_radius_top_right = 6
		row.corner_radius_bottom_right = 6
		row.content_margin_left = 13
		row.content_margin_right = 10
		_trail_net_theme.set_stylebox(state,"Button",row)
	return p


func _join_network_address(address: String) -> void:
	var clean := address.strip_edges()
	if not main.net or main.net.mode != NetCoop.Mode.OFF:
		return
	if clean.is_empty():
		main.net.status = "Enter the host’s IP address first."
	else:
		var accepted: bool = main.request_title_network_join(clean) if title_settings and main.has_method("request_title_network_join") else main.net.join(clean)
		if accepted: UI_FEEDBACK.play(self,"click")
	_net_refresh()


func _net_refresh() -> void:
	if main.net == null or net_games == null:
		return
	var net_off: bool = main.net.mode == NetCoop.Mode.OFF and not (main.has_method("has_deferred_startup_join") and main.has_deferred_startup_join())
	var title_online := title_settings and title_root_page == "net"
	var heading := pages.net.get_meta("title") as Label
	heading.text = "◆   ONLINE CO-OP" if title_online else "NETWORK PLAY"
	heading.add_theme_font_size_override("font_size",30 if title_online else 46)
	heading.add_theme_color_override("font_color",Color("#f1cca0") if title_online else UiTheme.TEXT)
	heading.add_theme_constant_override("outline_size",3 if title_online else 8)
	_trail_net_board.theme = _trail_net_theme if title_online else null
	if not title_online and not _trail_net_board.has_theme_stylebox_override("panel"):
		_trail_net_board.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	elif title_online and _trail_net_board.has_theme_stylebox_override("panel"):
		_trail_net_board.remove_theme_stylebox_override("panel")
	_net_rule.visible = title_online
	_net_info.text = "NEARBY GAMES  /  JOIN A FRIEND" if title_online else "Games on your network:"
	var host_button := pages.net.find_child("HostButton", true, false) as Button
	host_button.visible = not title_online
	host_button.disabled = not net_off or (not title_online and by_slot!=1)
	host_button.text = "Save & host (reload at checkpoint)" if main.requires_lan_reload() else "Host a game on this network"
	_net_host_fresh.visible = title_online
	_net_host_fresh.disabled = not net_off
	_net_host_load.visible = title_online
	_net_host_load.disabled = not net_off or SaveGame.list_slots().is_empty()
	_net_title_help.visible = title_online
	(pages.net.find_child("CastButton", true, false) as Button).visible = not title_online
	_net_cancel.visible = not title_online or not net_off
	_net_cancel.text = "Cancel Connection" if title_online else "Stop network play"
	_net_join_direct.disabled = not net_off
	_net_manual_address.editable = net_off
	net_status.text = main.net.status
	var have := {}
	for c in net_games.get_children():
		have[c.get_meta("ip")] = c
	if main.net.found.is_empty():
		_net_info.text = "NO NEARBY GAMES YET" if title_online else "No nearby games found yet."
	for ip in main.net.found:
		var g: Dictionary = main.net.found[ip]
		var addr: String = ip
		var b: Button = have.get(ip)
		if not b:
			b=_button("", net_games, func(): _join_network_address(addr))
			b.set_meta("ip", ip)
		var full: bool = int(g.players)>=NetCoop.MAX_GUESTS+1
		b.text = "%s  (%s · %d playing%s)" % [g.name,addr,g.players," · Full" if full else ""]
		b.disabled=not net_off or full
	for ip in have:
		if not main.net.found.has(ip):
			have[ip].queue_free()


# ------------------------------------------------------------------ character select

const BLURBS := {
	"Stiffles": "A goat of few words and fewer steps. Naps whenever possible.",
	"Larry": "A deadpan llama with a gassy sense of direction. Runs fast, jumps low.",
	"Carl": "Hopelessly devoted to Stiffles and Larry.",
	"Belton": "A gruff bull who punches first and asks about chicks later.",
	"Alf": "A laid-back alpaca. Whistles everywhere; his guitar stops the whole town.",
	"Casey": "Never walks in a straight line. Never puts the bottle down.",
	"Cheeks": "Leader of the chicks. Commands his squad at Chick Camp.",
	"Chef Whiskers": "A frantic chef cat whose favorite ingredient is trouble.",
	"Walter": "Can fly. Chooses not to. Leads the penguin line.",
	"Granny Ram": "Listens to her wind chime. Hits like a truck.",
	"Ralph": "Flips everybody off. Thinks it's hilarious.",
	"Gomez": "A hobo dog with the warmest barrel in town. Used to be a sled dog. Don't ask.",
	"Super Slug": "A very suspicious slug with an extraordinary ring.",
}
const MOVE_GUIDE := preload("res://scripts/roster_moves.gd")
const ROSTER_CARDS := preload("res://scripts/roster_cards.gd")
var roster_cards: ROSTER_CARDS
var char_back: Button
var roster_refresh := 0.0
var char_i := 0
var char_name_label: Label
var char_info: Label
var char_taken: Label
var pick_button: Button
var turntable: Node3D                # the spinning character in the preview
var preview_vp: SubViewport
var roster_preview_frame: Control
var roster_character_row: BoxContainer
var roster_info_panel: VBoxContainer
var roster_title: Label
var roster_hint: Label
var roster_scroll: ScrollContainer
var roster_touch_id:=-1
var roster_touch_start:=Vector2.ZERO
var roster_touch_scroll:=0
var roster_touch_card:=-1
var roster_touch_dragging:=false
var roster_layout := ""
var roster_layout_size := Vector2.ZERO
var roster_blurb := ""
var roster_moves := ""
var roster_preview_slug: Node3D
var fieldbook_preview_slug: Node3D

## Responsive, scrollable card grid: keep the preview, buttons and legible
## cards inside even the smallest split seat; extra rows scroll inside it.
func _fit_roster_layout(seat: Vector2) -> void:
	if roster_preview_frame == null: return
	var mode := "portrait" if seat.x / maxf(1.0,seat.y) < .95 and seat.y >= 500.0 else ("compact" if seat.x < 920.0 or seat.y < 570.0 else "wide")
	if mode == roster_layout and seat == roster_layout_size: return
	roster_layout=mode
	roster_layout_size=seat
	var portrait := mode=="portrait"
	var compact := mode=="compact"
	roster_character_row.vertical=portrait
	roster_preview_frame.custom_minimum_size=Vector2(212,192) if portrait else (Vector2(190,166) if compact else Vector2(280,220))
	# Short landscape splits have width to spare but can lose text size
	# when Larry/Carl's longer guides wrap into a tall narrow column.
	# Keep the narrow P5/portrait column; widen only short landscape seats.
	var compact_info:=405. if seat.x>=560. and seat.x/maxf(1.,seat.y)>=1.3 else 322.
	roster_info_panel.custom_minimum_size=Vector2(344 if portrait else (compact_info if compact else 435),0)
	char_info.custom_minimum_size=roster_info_panel.custom_minimum_size
	roster_title.visible=not compact
	roster_title.add_theme_font_size_override("font_size",33 if portrait else 40)
	char_name_label.add_theme_font_size_override("font_size",36 if compact else (41 if portrait else 52))
	char_name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
	char_info.add_theme_font_size_override("font_size",20)
	char_info.text=roster_blurb+("\n" if compact else "\n\n")+roster_moves
	char_taken.add_theme_font_size_override("font_size",18)
	roster_cards.set_window(3 if portrait else (4 if compact else 0),char_i)
	# Fixed viewport, not the minimum height of every roster row. Reserve
	# scrollbar width so the full final column remains reachable.
	var card_width:=92. if portrait else (101. if compact else 112.)
	var cols:=roster_cards.columns
	roster_scroll.custom_minimum_size=Vector2(cols*card_width+(cols-1)*6.+20.,(214. if portrait else (116. if compact else 270.)))
	_reveal_roster_selection.call_deferred(char_i)
	var width := 324 if portrait else (308 if compact else 380)
	pick_button.custom_minimum_size=Vector2(width,36 if compact else (42 if portrait else 44))
	char_back.custom_minimum_size=Vector2(width,34 if compact else 36)
	pick_button.add_theme_font_size_override("font_size",22 if compact else 26)
	char_back.add_theme_font_size_override("font_size",22 if compact else 26)
	roster_hint.add_theme_font_size_override("font_size",16 if portrait or compact else 18)
	# Re-evaluate after containers have applied changed child visibility/minimums.
	_fit_to_player.call_deferred()

## Gameplay variants are separate assets. Do not show the smaller town NPC
## where the player expects the actual selected character form.
func _preview_path(d: Dictionary) -> String:
	match str(d.model):
		"casey": return "res://assets/models/folk/casey_overdrive.glb"
		"walter": return "res://assets/models/folk/walter_playable.glb"
		"cheeks": return "res://assets/models/folk/cheeks_playable_airhorn.glb"
	return "res://assets/models/folk/%s.glb" % d.model if d.get("folk",false) else "res://assets/models/%s.glb" % d.model

func _fit_preview_model(m: Node3D, width_factor: float) -> void:
	var acc: Array=[null]
	_bounds(m,Transform3D.IDENTITY,acc,true)
	if acc[0] == null: return
	var a:AABB=acc[0]
	# Horizontal diagonal bounds every turntable angle, unlike max(x,z).
	var k:=1.0/maxf(a.size.y,Vector2(a.size.x,a.size.z).length()*width_factor)
	m.scale=Vector3.ONE*k
	m.position=-Vector3(a.position.x+a.size.x*.5,a.position.y,a.position.z+a.size.z*.5)*k

func _chars_page() -> Control:
	var p := CenterContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	layout.name = "List"
	layout.add_theme_constant_override("separation", 7)
	var carved := PanelContainer.new()
	carved.add_theme_stylebox_override("panel",FIELD_BOOK.book())
	fieldbook_shells.append(carved)
	FIELD_BOOK.decorate(carved,func():return remembered_focus)
	p.set_meta("flip_card", carved)
	p.add_child(carved)
	carved.add_child(layout)
	var heading := Label.new()
	roster_title=heading
	heading.text = "Choose your adventurer"
	heading.add_theme_font_override("font", ROSTER_CARDS.HAND)
	heading.add_theme_font_size_override("font_size", 42)
	heading.add_theme_color_override("font_color", Color("#ffd28b"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(heading)
	var row := BoxContainer.new()
	roster_character_row=row
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	layout.add_child(row)
	# the preview: the character turning on a little stage, in its own world
	var holder := SubViewportContainer.new()
	holder.stretch = true
	roster_preview_frame=Control.new()
	roster_preview_frame.custom_minimum_size=Vector2(280,220)
	roster_preview_frame.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	roster_preview_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	roster_preview_frame.add_child(FIELD_BOOK.portrait_halo())
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_vp = SubViewport.new()
	preview_vp.own_world_3d = true
	preview_vp.transparent_bg = true
	holder.add_child(preview_vp)
	var cam := Camera3D.new(); cam.name = "Cam"; cam.fov = 35.0
	preview_vp.add_child(cam)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.7, 0.6, 0); sun.light_energy = 1.3
	preview_vp.add_child(sun)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.9); env.environment.ambient_light_energy = 0.7
	preview_vp.add_child(env)
	var stage := MeshInstance3D.new(); var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55; cyl.bottom_radius = 0.6; cyl.height = 0.06
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color("#214e46"); sm.metallic=.30; sm.roughness=.34
	cyl.material = sm; stage.mesh = cyl; stage.position.y = -0.04
	preview_vp.add_child(stage)
	var frame:=MeshInstance3D.new();var rim:=TorusMesh.new()
	rim.inner_radius=.51;rim.outer_radius=.55;rim.rings=48;rim.ring_segments=8
	var trim:=StandardMaterial3D.new();trim.albedo_color=Color("#dbb576");trim.emission_enabled=true;trim.emission=Color("#d3a453");trim.emission_energy_multiplier=.38
	rim.material=trim;frame.mesh=rim;frame.position.y=-.005
	preview_vp.add_child(frame)
	turntable = Node3D.new()
	preview_vp.add_child(turntable)
	roster_preview_frame.add_child(FIELD_BOOK.portrait_outline(preview_vp.get_texture()))
	roster_preview_frame.add_child(holder)
	row.add_child(roster_preview_frame)

	var col := VBoxContainer.new()
	roster_info_panel=col
	col.custom_minimum_size = Vector2(435, 0)
	col.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	char_name_label = Label.new()
	char_name_label.add_theme_font_override("font", ROSTER_CARDS.HAND)
	char_name_label.add_theme_font_size_override("font_size", 52)
	char_name_label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.15))
	char_name_label.add_theme_constant_override("outline_size", 5)
	col.add_child(char_name_label)
	char_info = Label.new()
	char_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	char_info.custom_minimum_size = Vector2(435, 0)
	char_info.add_theme_font_size_override("font_size", 20)
	char_info.add_theme_color_override("font_color", Color("#efe5ce"))
	col.add_child(char_info)
	char_taken = Label.new()
	char_taken.add_theme_font_size_override("font_size", 18)
	col.add_child(char_taken)
	var selector := HBoxContainer.new()
	selector.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(selector)
	for side in [-1, 1]:
		if side == 1:
			roster_scroll=ScrollContainer.new()
			roster_scroll.name="RosterScroll"
			roster_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
			roster_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
			roster_scroll.scroll_deadzone=12 # touch drag scrolls, does not click a card
			roster_scroll.follow_focus=false # preview only follows explicit card/navigation choice
			roster_scroll.custom_minimum_size=Vector2(722,270)
			roster_scroll.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
			selector.add_child(roster_scroll)
			roster_cards = ROSTER_CARDS.new()
			roster_cards.chosen.connect(func(i: int): _char(i, 1 if i > char_i else -1))
			roster_scroll.add_child(roster_cards)
		var arrows:=VBoxContainer.new()
		arrows.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		arrows.add_theme_constant_override("separation",4)
		selector.add_child(arrows)
		for vertical:bool in [false,true]:
			var b := Button.new()
			b.text = ("↑" if side<0 else "↓") if vertical else ("‹" if side < 0 else "›")
			b.name="RosterUp" if vertical and side<0 else ("RosterDown" if vertical else ("RosterLeft" if side<0 else "RosterRight"))
			b.tooltip_text=("Previous row" if side<0 else "Next row") if vertical else ("Previous character" if side<0 else "Next character")
			b.add_theme_font_size_override("font_size", 25)
			b.custom_minimum_size = Vector2(38, 34)
			b.focus_mode = Control.FOCUS_NONE
			var direction:=Vector2i(0,side) if vertical else Vector2i(side,0)
			b.pressed.connect(func(): _roster_direction(direction))
			arrows.add_child(b)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(actions)
	# Vertical arrangement makes controller focus predictable.
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation",3)
	actions.add_child(controls)
	pick_button = _button("Play as Stiffles", controls, _pick)
	pick_button.name = "PickButton"
	char_back = _button("Back", controls, _back)
	pick_button.custom_minimum_size = Vector2(380,44)
	char_back.custom_minimum_size = Vector2(380,36)
	var hint := Label.new()
	roster_hint=hint
	hint.text = "← → ↑ ↓ Browse    A Play    B Back"
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color("#e0bb82"))
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(hint)
	return p


## Route raw touchscreen drags into the native ScrollContainer's vertical
## bar. Godot's emulated mouse also reaches GUI controls on Android; consume
## only emulated mouse inside this grid, so a swipe never activates a card.
## Ordinary desktop mouse wheel/clicks keep the native ScrollContainer path.
func _roster_touch_point(point:Vector2)->bool:
	if not is_instance_valid(roster_scroll) or not roster_scroll.get_global_rect().has_point(point):return false
	# The fifth center bubble is above other split seats. Do not intercept a
	# touch through it if it owns the physical screen point.
	if main.local_split_menu_mode() and by_slot!=5:
		var front=main.menu_for(5)
		if is_instance_valid(front) and front.is_open() and front._player_rect().has_point(point):return false
	return true


func _roster_card_at(point:Vector2)->int:
	if not _roster_touch_point(point):return -1
	for i in roster_cards.cards.size():
		if roster_cards.cards[i].get_global_rect().has_point(point):return i
	return -1


func _roster_touch_input(e:InputEvent)->bool:
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:
		return roster_touch_id>=0 or _roster_touch_point(e.position)
	if e is InputEventScreenTouch:
		if e.pressed and roster_touch_id<0 and _roster_touch_point(e.position):
			roster_touch_id=e.index
			roster_touch_start=e.position
			roster_touch_scroll=roster_scroll.scroll_vertical
			roster_touch_card=_roster_card_at(e.position)
			roster_touch_dragging=false
			return true
		if not e.pressed and e.index==roster_touch_id:
			var chosen:=_roster_card_at(e.position)
			var tap:=not roster_touch_dragging and chosen>=0 and chosen==roster_touch_card
			roster_touch_id=-1;roster_touch_dragging=false
			if tap and chosen!=char_i:_char(chosen,1 if chosen>char_i else -1)
			return true
	if e is InputEventScreenDrag and e.index==roster_touch_id:
		var delta:Vector2=e.position-roster_touch_start
		var scale_y:=maxf(.1,root_box.scale.y)
		if delta.length()>=roster_scroll.scroll_deadzone*scale_y:roster_touch_dragging=true
		if roster_touch_dragging:
			roster_scroll.scroll_vertical=maxi(0,roster_touch_scroll-roundi(delta.y/scale_y))
		return true
	return false


## Horizontal browse retains the familiar cyclic roster order. Vertical
## browse stays in the real grid column; a ragged last row clamps to its
## last card rather than skipping a playable character.
func _roster_direction(direction:Vector2i) -> void:
	var count:=DEV_CHEATS.roster_entries(main,by_slot).size()
	if count==0:return
	if direction.x!=0:
		_char(char_i+direction.x,direction.x)
		return
	if direction.y==0:return
	var cols:=maxi(1,roster_cards.columns)
	var row:=int(char_i/cols)
	var next_row:=clampi(row+direction.y,0,int((count-1)/cols))
	if next_row==row:return
	var next:=mini(next_row*cols+posmod(char_i,cols),count-1)
	_char(next,direction.y)


func _reveal_roster_selection(index:int)->void:
	if not visible or page!="chars" or index!=char_i or not is_instance_valid(roster_scroll) or index<0 or index>=roster_cards.cards.size():return
	# Wait for the real GridContainer layout before calculating its card rect.
	await get_tree().process_frame
	if not visible or page!="chars" or index!=char_i or not is_instance_valid(roster_scroll) or index>=roster_cards.cards.size():return
	roster_scroll.ensure_control_visible(roster_cards.cards[index])


## Show character [i] in the preview (from [dir]: -1 left, 1 right, 0 none).
func _char(i: int, dir: int) -> void:
	var previous:=char_i
	var roster:Array=DEV_CHEATS.roster_entries(main,by_slot)
	char_i = posmod(i, roster.size())
	var d: Dictionary = roster[char_i]
	char_name_label.text = d.name
	char_name_label.add_theme_color_override("font_color", d.color.lightened(0.32))
	refresh_roster_binding_text(d)
	_refresh_roster_status()
	_reveal_roster_selection.call_deferred(char_i)
	if dir != 0:
		remembered_focus = char_back if pick_button.disabled else pick_button
		if not main.local_split_menu_mode(): remembered_focus.grab_focus()
	_fit_to_player.call_deferred()
	for c in turntable.get_children():
		turntable.remove_child(c)
		c.queue_free()
	roster_preview_slug=null
	var path:=_preview_path(d)
	if ResourceLoader.exists(path):
		var m: Node3D = preload("res://scripts/honey_slug.gd").new().build(true) if d.model=="super_slug" else (load(path) as PackedScene).instantiate()
		if d.model=="super_slug": roster_preview_slug=m
		else: Anime.toonify(m)
		turntable.add_child(m)
		_fit_preview_model(m,.92)
		var ap := _anim_in(m)
		if ap and ap.has_animation("idle"):
			ap.play("idle")
			ap.animation_finished.connect(func(which:StringName): if which==&"idle": ap.play("idle"))
	var cam := preview_vp.get_node("Cam") as Camera3D
	cam.position = Vector3(0, 0.95, 2.60)
	cam.look_at(Vector3(0, 0.48, 0))
	turntable.rotation.y = -dir * 0.9
	if visible:UI_FEEDBACK.preview_changed(self,previous,char_i,dir!=0)


## Rebind an open card without recreating its model or restarting preview.
func refresh_roster_binding_text(d:Dictionary={}) -> void:
	if not is_instance_valid(char_info):return
	if d.is_empty():
		var roster:Array=DEV_CHEATS.roster_entries(main,by_slot)
		if char_i<0 or char_i>=roster.size():return
		d=roster[char_i]
	var offline: bool = not main.guest and (not main.net or main.net.mode == NetCoop.Mode.OFF)
	var binding:=preload("res://scripts/ui/context_interaction_prompt.gd")
	var owner=main.player(by_slot)
	var labels:Dictionary={}
	for action in ["action","jump","signature","combat_strike"]:
		var label:String=binding.seat_binding_label(main,owner,action,true).trim_prefix("Tap ")
		if not label.is_empty():labels["direct" if action=="combat_strike" else action]=label
	if binding.seat_uses_touch(main,owner,true):
		labels["signature"]=TouchControls.signature_button_label(d.model,true,offline)
		labels["still_signature"]=TouchControls.signature_button_label(d.model,false,offline)
	var moves := MOVE_GUIDE.hint(d.model,offline,labels)
	roster_blurb=BLURBS.get(d.name,"")
	roster_moves=moves
	char_info.text=roster_blurb+("\n" if roster_layout=="compact" else "\n\n")+roster_moves
	if visible and page=="chars":_fit_to_player.call_deferred()


func _refresh_roster_status() -> void:
	var roster:Array=DEV_CHEATS.roster_entries(main,by_slot)
	if char_i >= roster.size():
		_char(0,0)
		return
	var d: Dictionary = roster[char_i]
	var pl = main.player(by_slot)
	var mine: bool = pl != null and pl.pet.char_name == d.name
	var who_has := ""
	for o in main.players:
		if o != pl and not o.leaving and o.pet.char_name == d.name:
			who_has = "P%d" % o.slot
	var can_mirror: bool = main.local_split_menu_mode()
	var claim := ("Also played by %s" if can_mirror else "Taken by %s") % who_has
	var ride_blocked:bool = pl != null and not mine and main.has_method("roster_ride_blocked") and main.roster_ride_blocked(pl,d.name)
	char_taken.text = "Step off the ride to change heroes." if ride_blocked else ("You're playing them" if mine else (claim if who_has != "" else ""))
	char_taken.visible=not char_taken.text.is_empty()
	char_taken.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if not ride_blocked and (mine or can_mirror) else Color(1.0, 0.55, 0.45))
	pick_button.disabled = ride_blocked or mine or (who_has != "" and not can_mirror) or not DEV_CHEATS.can_select(main,by_slot,d.name)
	pick_button.text = "Play as %s" % d.name
	var states: Array[String] = []
	for entry: Dictionary in roster:
		var label := ""
		for o in main.players:
			if not o.leaving and o.pet.char_name == entry.name:
				label = "YOU" if o == pl else ("P%d"%o.slot if label != "YOU" else label)
		if not DEV_CHEATS.can_select(main,by_slot,entry.name):
			label = "LOCKED"
		states.append(label)
	var resized_roster:=roster_cards.cards.size()!=roster.size()
	roster_cards.refresh(roster,char_i,states)
	if resized_roster:_reveal_roster_selection.call_deferred(char_i)
	if roster_hint:
		roster_hint.text="%d/%d   ← → ↑ ↓ Browse    A Play    B Back" % [char_i+1,roster.size()]
	if pick_button.disabled and remembered_focus == pick_button:
		remembered_focus=char_back
		if not main.local_split_menu_mode(): char_back.grab_focus()


func _bounds(n: Node, xf: Transform3D, acc: Array, top := false) -> void:
	var t := xf if top or not (n is Node3D) else xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var b: AABB = t * (n as MeshInstance3D).get_aabb()
		acc[0] = b if acc[0] == null else (acc[0] as AABB).merge(b)
	for c in n.get_children():
		_bounds(c, t, acc)


func _anim_in(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _anim_in(c)
		if f:
			return f
	return null


func _pick() -> void:
	_refresh_roster_status()
	var pl = main.player(by_slot)
	var roster:Array=DEV_CHEATS.roster_entries(main,by_slot)
	var d: Dictionary = roster[char_i]
	if pick_button.disabled: return
	if not DEV_CHEATS.can_select(main,by_slot,d.name):
		return
	if main.guest and main.net:                                         # (over the network: the host decides)
		main.net.pick(d.name)
		close(false) # success sound only when the reliable host welcome changes our body
		return
	if pl and main.play_as(pl, d.name):
		close(false) # Main owns actual committed swap feedback, including queued dungeon changes


## At the top of the menu: a little live model of the character this player's playing, bobbing and swaying.
var me_vp: SubViewport
var me_holder: Node3D
var me_name: Label
var me_shown := ""
var me_t := 0.0
func _me_box() -> Control:
	var box := VBoxContainer.new(); box.name = "Me"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var holder := SubViewportContainer.new()
	holder.stretch = true
	fieldbook_avatar_frame=Control.new()
	fieldbook_avatar_frame.custom_minimum_size=Vector2(132,132)
	fieldbook_avatar_frame.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	fieldbook_avatar_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fieldbook_avatar_frame.add_child(FIELD_BOOK.portrait_halo())
	fieldbook_avatar=holder
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	me_vp = SubViewport.new(); me_vp.own_world_3d = true; me_vp.transparent_bg = true
	holder.add_child(me_vp)
	var cam := Camera3D.new(); cam.fov = 32.0; cam.position = Vector3(0, 0.62, 2.6)
	me_vp.add_child(cam)
	cam.rotation.x = -0.05
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.6, 0.5, 0); sun.light_energy = 1.4
	me_vp.add_child(sun)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.84, 0.95); env.environment.ambient_light_energy = 0.8
	me_vp.add_child(env)
	var platform:=MeshInstance3D.new()
	var disk:=CylinderMesh.new()
	disk.top_radius=.54;disk.bottom_radius=.63;disk.height=.08;disk.radial_segments=48
	var lacquer:=StandardMaterial3D.new()
	lacquer.albedo_color=Color("#214e46");lacquer.roughness=.32;lacquer.metallic=.25
	disk.material=lacquer;platform.mesh=disk;platform.position.y=-.085
	fieldbook_medallion=Node3D.new();me_vp.add_child(fieldbook_medallion)
	fieldbook_medallion.add_child(platform)
	var lower:=MeshInstance3D.new();var base:=CylinderMesh.new()
	base.top_radius=.56;base.bottom_radius=.46;base.height=.075;base.radial_segments=48
	var dark_jade:=StandardMaterial3D.new();dark_jade.albedo_color=Color("#103c36");dark_jade.roughness=.44;dark_jade.metallic=.24
	base.material=dark_jade;lower.mesh=base;lower.position.y=-.16
	fieldbook_medallion.add_child(lower)
	var ring:=MeshInstance3D.new();var rim:=TorusMesh.new()
	rim.inner_radius=.48;rim.outer_radius=.54;rim.rings=48;rim.ring_segments=8
	var amber:=StandardMaterial3D.new();amber.albedo_color=Color("#e4c181");amber.emission_enabled=true;amber.emission=Color("#cf9e45");amber.emission_energy_multiplier=.25
	rim.material=amber;ring.mesh=rim;ring.position.y=-.029
	fieldbook_medallion.add_child(ring)
	fieldbook_honey_light=OmniLight3D.new();fieldbook_honey_light.light_color=Color("#f4b65c");fieldbook_honey_light.light_energy=.7;fieldbook_honey_light.omni_range=2.0
	fieldbook_honey_light.position=Vector3(.25,.14,.75);me_vp.add_child(fieldbook_honey_light)
	var rim_light:=DirectionalLight3D.new();rim_light.rotation=Vector3(-.5,2.55,0.);rim_light.light_color=Color("#89d9bf");rim_light.light_energy=.65;me_vp.add_child(rim_light)
	me_holder = Node3D.new()
	me_vp.add_child(me_holder)
	fieldbook_avatar_frame.add_child(FIELD_BOOK.portrait_outline(me_vp.get_texture()))
	fieldbook_avatar_frame.add_child(holder)
	box.add_child(fieldbook_avatar_frame)
	me_name = Label.new(); me_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	FIELD_BOOK.heading(me_name,25)
	me_name.add_theme_color_override("font_color", UiTheme.GOLD)
	box.add_child(me_name)
	return box


func _show_me() -> void:
	var pl = main.player(by_slot)
	var who: String = pl.pet.char_name if pl and pl.pet else "Stiffles"
	me_name.text = "P%d  %s" % [by_slot, who]
	if who == me_shown:
		return
	me_shown = who
	fieldbook_preview_slug=null
	for c in me_holder.get_children():
		me_holder.remove_child(c)
		c.queue_free()
	var d:Dictionary=DEV_CHEATS.selection_def(main,by_slot,who)
	if d.is_empty():
		return
	var path:=_preview_path(d)
	if d.model!="super_slug" and not ResourceLoader.exists(path):
		return
	var m: Node3D = preload("res://scripts/honey_slug.gd").new().build(true) if d.model=="super_slug" else (load(path) as PackedScene).instantiate()
	if d.model=="super_slug": fieldbook_preview_slug=m
	else: Anime.toonify(m)
	me_holder.add_child(m)
	_fit_preview_model(m,1.10)
	var ap := _anim_in(m)
	if ap:
		for anim_name in ["dance", "happy", "idle"]:
			if ap.has_animation(anim_name):
				ap.play(anim_name)
				ap.animation_finished.connect(func(which:StringName): if which==StringName(anim_name): ap.play(anim_name))
				break


## Every seat owns its own journal finish and shader material. Atlas
## region lookup is read-only and never moves the controller selection.
func _update_location_finish() -> void:
	var next: int = FIELD_BOOK.Finish.FROST
	if not title_settings and main and main.exploration_map:
		var pl = main.player(by_slot)
		if pl and is_instance_valid(pl.pet) and pl.pet.is_inside_tree() and not pl.pet.bubble_visit:
			next = FIELD_BOOK.finish_for_marker(main.exploration_map.decorative_site(by_slot, pl.pet.global_position))
	_apply_location_finish(next)


func _apply_location_finish(next: int) -> void:
	if next == fieldbook_finish:
		return
	fieldbook_finish = next
	var skin := FIELD_BOOK.book(next)
	# UiTheme.make returns a fresh Theme for this menu. Never mutate a
	# shared stylebox or the immutable source texture cached by Fieldbook.
	root_box.theme.set_stylebox("panel", "PanelContainer", skin)
	for shell: PanelContainer in fieldbook_shells:
		if is_instance_valid(shell):
			shell.add_theme_stylebox_override("panel", skin)
	(fieldbook_projection.material as ShaderMaterial).set_shader_parameter("finish", next)


func _process(dt: float) -> void:
	_tick_map_zoom(dt)
	if visible and page=="dev_cheats" and not DEV_CHEATS.available(main,by_slot):_show("extras","",false)
	if visible and page_flipping:
		_advance_page_flip(dt)
	if visible:
		fieldbook_finish_clock -= dt
		if fieldbook_finish_clock <= 0.0:
			fieldbook_finish_clock = 0.5
			_update_location_finish()
	if visible and page in ["main","inventory","journal","track_quest"]:
		_adventure_refresh-=dt
		if _adventure_refresh<=0.0:
			_adventure_refresh=.35
			if page=="track_quest": _refresh_track_chooser()
			else: _refresh_adventure()
			# Autowrapped rich text reports its tall, unconstrained minimum
			# until the container has laid out at least once. Refit all live
			# adventure pages after that layout, not just the quest tracker.
			_fit_to_player.call_deferred()
	_split_highlight()
	if visible and (page in GRAPHICS_PAGES or page in SETTINGS_SLIDER_PAGES or page in ["settings", "voice_conversation"]):
		_graphics_refresh_time -= dt
		if _graphics_refresh_time <= 0.0:
			_graphics_refresh_time = 0.25
			if page == "settings" or page in SETTINGS_SLIDER_PAGES:
				_refresh_settings_sliders()
			elif page == "voice_conversation":
				_refresh_child_mic_controls()
			else:
				_refresh_graphics()
	_graphics_highlight()
	_slider_highlight()
	if visible and _player_rect() != fit_rect:
		_fit_to_player()
	if visible and page == "main" and me_holder:                       # the little model: bob, sway, a squash
		me_t += dt
		if is_instance_valid(fieldbook_preview_slug): fieldbook_preview_slug.pose(dt,0.0)
		me_holder.rotation.y = sin(me_t * 1.3) * 0.7
		var float_y:=.03+sin(me_t*1.65)*.055
		fieldbook_medallion.position.y=float_y
		fieldbook_honey_light.light_energy=.67+sin(me_t*2.1)*.10
		me_holder.position.y = float_y+absf(sin(me_t * 3.2)) * 0.05
		var sq := 1.0 + sin(me_t * 6.4) * 0.03
		me_holder.scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))
	if visible and page == "net":
		net_refresh_t -= dt
		if net_refresh_t <= 0.0:
			net_refresh_t = 0.5
			_net_refresh()
	if visible and page == "chars" and turntable:
		turntable.rotation.y += dt * 0.9
		if is_instance_valid(roster_preview_slug): roster_preview_slug.pose(dt,0.0)
		roster_refresh -= dt
		if roster_refresh <= 0.0:
			roster_refresh = 0.4
			_refresh_roster_status()


func _remove_outgoing() -> void:
	if is_instance_valid(outgoing_poster):
		outgoing_poster.hide()
		outgoing_poster.queue_free()
	outgoing_poster = null


func _clear_posters() -> void:
	_remove_outgoing()
	if is_instance_valid(poster):
		poster.hide()
		poster.queue_free()
	poster = null


## Show poster [i], letting the pinned paper peel and settle.
func _poster(i: int, dir: int) -> void:
	var previous:=poster_i
	poster_i = posmod(i, WantedPoster.CAST.size())
	_remove_outgoing()
	if is_instance_valid(poster):
		if dir == 0:
			poster.hide()
			poster.queue_free()
		else:
			outgoing_poster = poster
			outgoing_poster.animate_out(dir)
	poster = WantedPoster.new().build(poster_i)
	poster_holder.add_child(poster)
	poster.animate_in(dir, Vector2(-220, -320))
	if visible and dir!=0 and previous!=poster_i:UI_FEEDBACK.play(self,"page")
