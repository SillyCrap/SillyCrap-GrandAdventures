extends SceneTree
## Screenshot-only lightweight fixture. It instantiates the exact production
## PauseMenu, Fieldbook and UI themes; excludes mountain geometry to fit
## software-rendered cloud GPU. Gameplay/controller checking is separate.
class Seat:
	var slot := 1
	var device := 0
	var remote := false
	var leaving := false
	var view: Control
	var cam
	var vp
class PreviewMain extends Node:
	var players: Array = []
	var menus := {}
	var pause
	var narrator
	var net
	var guest := false
	var split := false
	func player(slot: int):
		for p in players:
			if p.slot == slot: return p
		return null
	func local_split_menu_mode() -> bool: return split
	func title_menu_accepts_pad(e: InputEvent) -> bool: return e.device == 0
	func _refresh_menu_pause(): pass
	func menu_for(slot: int): return menus.get(slot)
	func free_slot() -> int: return 0
	func consume_menu_back(_slot: int): pass

func _initialize() -> void:
	run.call_deferred()

func capture(name_: String, menu) -> void:
	for i in 8: await process_frame
	menu._fit_to_player()
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	print("CAPTURE ", name_, " ", img.save_png(OS.get_environment("GRAPHICS_SHOT_DIR").path_join(name_ + ".png")))

func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280,720)
	var bg := ColorRect.new()
	bg.color = Color("#263645")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var game := PreviewMain.new(); root.add_child(game)
	var seat := Seat.new()
	seat.vp = root
	game.players.append(seat)
	var menu = load("res://scripts/pause_menu.gd").new().setup(game)
	root.add_child(menu); game.pause = menu; game.menus[1] = menu
	menu.visible = true
	menu.fieldbook_projection.show()
	menu._show("settings_audio")
	await process_frame
	menu.pages.settings_audio.find_child("SettingSlider_master", true, false).grab_focus()
	await capture("settings-slider-focus",menu)
	menu._show("graphics_advanced")
	await process_frame
	menu.graphics_buttons.anisotropy.grab_focus()
	await capture("advanced-graphics",menu)
	root.size = Vector2i(420,700)
	menu._show("settings_gameplay")
	await process_frame
	menu.pages.settings_gameplay.find_child("CameraPick", true, false).grab_focus()
	await capture("portrait-slider-focus",menu)
	root.size = Vector2i(1280,720)
	game.split = true
	seat.view = Control.new(); seat.view.position = Vector2.ZERO; seat.view.size = Vector2(640,720)
	var other := Seat.new(); other.slot = 2; other.device = 1; other.vp = root
	other.view = Control.new(); other.view.position = Vector2(640,0); other.view.size = Vector2(640,720)
	game.players.append(other)
	var two = load("res://scripts/pause_menu.gd").new().setup(game)
	root.add_child(two); game.menus[2] = two
	two.visible = true; two.by_slot = 2; two._show("settings_audio")
	menu._show("settings_audio")
	menu.remembered_focus = menu.pages.settings_audio.find_child("SettingSlider_master", true, false)
	two.remembered_focus = two.pages.settings_audio.find_child("SettingSlider_music", true, false)
	await capture("split-slider-focus",menu)
	menu.queue_free(); two.queue_free(); seat.view.free(); other.view.free()
	game.queue_free()
	await process_frame
	quit()
