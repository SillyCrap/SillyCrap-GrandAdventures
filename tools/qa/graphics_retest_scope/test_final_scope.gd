extends SceneTree
## Actual candidate functions extracted unchanged into a small scene; no world geometry.
var pass_count := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, reason: String) -> void:
	if ok:
		pass_count+=1
		print("PASS ",reason)
	else:
		failures+=1
		push_error(reason)
func tap(device: int,index: int) -> void:
	for pressed in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=device
		e.button_index=index
		e.pressed=pressed
		e.pressure=float(pressed)
		root.push_input(e,true)
func frames() -> void:
	for i in 8: await process_frame
func shot(name_:String) -> void:
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://shots/"+name_+".png")
func mark(menu,slider:HSlider)->bool:
	if menu.slider_marked != slider:return false
	var d:Dictionary=menu.settings_sliders[slider]
	var style:=d.panel.get_theme_stylebox("panel") as StyleBoxFlat
	return style.border_width_top>=4 and style.bg_color.b>.4 and d.label.text.begins_with("› ") and slider.get_theme_icon("grabber")==menu.slider_selected_thumb
func run() -> void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	for slot in [1,2]:
		for action:String in Game.ACTIONS:
			var key:="p%d_%s" % [slot,action]
			if not InputMap.has_action(key):InputMap.add_action(key)
	var saves:Script=load("res://scripts/save_game.gd")
	saves.load_settings()
	var host=load("res://scripts/host_scope.gd").new()
	root.add_child(host)
	var p1=host.add_player(1,Rect2(0,0,640,720))
	var p2=host.add_player(2,Rect2(640,0,640,720))
	host.apply_graphics_settings()
	var script:Script=load("res://scripts/pause_scope.gd")
	var one=script.new();root.add_child(one);host.menus[1]=one;one.setup_scope(host,1,p1.area)
	var two=script.new();root.add_child(two);host.menus[2]=two;two.setup_scope(host,2,p2.area)
	var ap = preload("res://scripts/visual/asset_physics.gd")
	var fp = preload("res://scripts/visual/snow_footprints.gd")
	expect(saves.get_setting("asset_physics")==0 and saves.get_setting("snow_footprints")==0,"fresh default both OFF")
	saves.apply_settings(false)
	expect(not ap.enabled() and not fp.enabled(),"fresh backend both OFF")
	one.remembered_focus=one.graphics_buttons.asset_physics
	two.remembered_focus=two.graphics_buttons.snow_footprints
	await frames()
	tap(1,JOY_BUTTON_DPAD_RIGHT)
	expect(fp.enabled() and not ap.enabled(),"P2 D-pad independently enables footprints")
	expect(one.graphics_buttons.snow_footprints.text.ends_with("On") and two.graphics_buttons.snow_footprints.text.ends_with("On"),"both menu labels update")
	expect(one.remembered_focus==one.graphics_buttons.asset_physics and two.remembered_focus==two.graphics_buttons.snow_footprints,"focus isolated")
	saves.load_settings()
	saves.apply_settings(false)
	expect(fp.enabled() and not ap.enabled(),"mixed setting survives reload")
	tap(0,JOY_BUTTON_DPAD_RIGHT)
	expect(fp.enabled() and ap.enabled(),"P1 independently enables asset physics")
	tap(1,JOY_BUTTON_DPAD_LEFT)
	expect(ap.enabled() and not fp.enabled(),"P2 disables only footprints")
	saves.set_setting("asset_physics",123)
	expect(not ap.enabled(),"invalid asset physics fails off")
	one.remembered_focus=one.graphics_buttons.frame_limit
	two.remembered_focus=two.graphics_buttons.anisotropy
	await frames()
	expect(one.graphics_marked==one.graphics_buttons.frame_limit and two.graphics_marked==two.graphics_buttons.anisotropy,"initial independent advanced markers")
	tap(1,JOY_BUTTON_DPAD_RIGHT)
	# No frames or periodic refresh here: this is the precise pre-reset failure.
	expect(saves.get_setting("anisotropy")==3,"P2 native event changes actual save preference to 8x")
	expect(one.graphics_buttons.anisotropy.text.contains("8×") and two.graphics_buttons.anisotropy.text.contains("8×"),"cross-seat label update is synchronous")
	expect(one.remembered_focus==one.graphics_buttons.frame_limit and two.remembered_focus==two.graphics_buttons.anisotropy,"immediate refresh does not move either selection")
	expect(root.anisotropic_filtering_level==3 and p1.vp.anisotropic_filtering_level==3 and p2.vp.anisotropic_filtering_level==3,"actual graphics host applies to all three viewports")
	await frames()
	await shot("final-advanced-split")
	one._show("settings");two._show("settings")
	var s1:=one.pages.settings.find_child("SettingSlider_master",true,false) as HSlider
	var s2:=two.pages.settings.find_child("SettingSlider_music",true,false) as HSlider
	one.remembered_focus=s1
	two.remembered_focus=two.pages.settings.find_child("SettingSlider_master",true,false)
	await frames()
	tap(1,JOY_BUTTON_DPAD_DOWN)
	await frames()
	expect(mark(one,s1) and mark(two,s2),"exact slider functions highlight two separate owned rows")
	var v:=s2.value
	var other_music:=one.pages.settings.find_child("SettingSlider_music",true,false) as HSlider
	var other_camera:=one.pages.settings.find_child("CameraPick",true,false) as HSlider
	var prior_cam:=other_camera.value
	tap(1,JOY_BUTTON_DPAD_LEFT)
	expect(is_equal_approx(other_music.value,s2.value) and one.settings_sliders[other_music].value.text==two.settings_sliders[s2].value.text,"audio same-key immediately synchronized across two open menus")
	expect(is_equal_approx(other_camera.value,prior_cam) and one.remembered_focus==s1 and two.remembered_focus==s2,"audio sync preserves own camera and independent focus")
	await frames()
	expect(is_equal_approx(s2.value,v-.05) and two.settings_sliders[s2].value.text=="%d%%" % roundi(s2.value*100),"real D-pad changes selected slider and value label")
	expect(mark(one,s1) and mark(two,s2),"slider selection stays independent")
	await shot("final-slider-split")
	# Single wide screenshot of exact panel/theme functions after the last patch.
	two.hide()
	p1.area=Rect2(0,0,1280,720)
	one._fit_to_player()
	one.remembered_focus=s1
	await frames()
	await shot("final-slider-focus")
	one._show("graphics_advanced")
	one.remembered_focus=one.graphics_buttons.anisotropy
	await frames()
	await shot("final-advanced-graphics")
	saves.load_settings()
	expect(saves.get_setting("anisotropy")==3 and is_equal_approx(saves.get_setting("music"),s2.value),"actual local settings.cfg round-trip")
	print("SCOPED FINAL GRAPHICS QA ",pass_count," passed / ",failures," failed")
	quit(0 if failures==0 else 1)
