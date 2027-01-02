extends SceneTree
## Real Godot title, settings, menu controls and viewport layout; native OS
## display switching is covered by hardware playtesting, never faked here.
var G:Script
var TITLE:Script
class MenuHost extends Node:
	var players:Array=[]
	var menus:Dictionary={}
	func player(_seat):return null
	func menu_for(seat):return menus.get(seat)
	func local_split_menu_mode()->bool:return false
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(b:bool,label:String):
	checks+=1
	if not b:
		failures+=1
		push_error(label)
func run():
	G=load("res://scripts/game_graphics.gd")
	TITLE=load("res://scripts/cliffside_title.gd")
	# No output mode ID changed in old settings files.
	var existing:=[Vector2i.ZERO,Vector2i(960,540),Vector2i(1280,720),Vector2i(1280,800),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(2560,1440),Vector2i(3840,2160)]
	for i:int in existing.size():
		check(G.OUTPUT_MODES[i]==existing[i] and G.clean_value("output_resolution",i)==i,"legacy preset ID "+str(i))
	check(G.output_choices(Vector2i(1280,800))==[0,1,2,3],"old deck capability matrix remains intact")
	for entry:Vector3i in [Vector3i(2560,1080,12),Vector3i(3440,1440,13),Vector3i(3840,1080,14),Vector3i(5120,1440,16),Vector3i(5120,2160,17),Vector3i(7680,2160,18),Vector3i(2560,1600,19),Vector3i(2880,1800,20)]:
		var mode:=Vector2i(entry.x,entry.y)
		check(G.output_choices(mode,mode).has(entry.z) and G.output_target(entry.z,mode,mode)==mode,"available monitor preset "+str(mode))
		check(not G.output_choices(mode-Vector2i.ONE,mode).has(entry.z) and G.output_target(entry.z,mode-Vector2i.ONE,mode)==Vector2i.ZERO,"don't offer a window bigger than client work area")
		check(G.output_preset_label(entry.z)==G.pixel_label(mode),"exact preset label")
	for monitor:Vector2i in [Vector2i(1280,800),Vector2i(1920,1080),Vector2i(3440,1440),Vector2i(3840,1080),Vector2i(5120,1440),Vector2i(4097,1231),Vector2i(1440,2560)]:
		var limit:=monitor-Vector2i(12,56)
		var fit:Vector2i=G.output_target(G.OUTPUT_DISPLAY_FIT,limit,monitor)
		check(G.output_choices(limit,monitor).has(G.OUTPUT_DISPLAY_FIT),"dynamic choice for any monitor")
		check(fit.x<=limit.x and fit.y<=limit.y and absf(float(fit.x)/fit.y-float(monitor.x)/monitor.y)<.005,"fit stays inside usable area and preserves nonstandard aspect")
		check(G.fit_display(monitor,monitor)==monitor,"native monitor dimensions when nothing obstructs them")
	check(G.output_target(G.OUTPUT_DISPLAY_FIT,Vector2i.ZERO,Vector2i.ZERO)==Vector2i.ZERO,"invalid monitor safe fallback")
	check(G.output_target(16,Vector2i(1920,1080),Vector2i(1920,1080))==Vector2i.ZERO,"saved 32:9 preset on smaller replacement monitor falls back")
	for broken in [-1,21,999999,1.2,NAN,INF,"16",Vector2i(5120,1440)]:
		check(G.clean_value("output_resolution",broken)==0,"reject invalid setting")
	var saves=load("res://scripts/save_game.gd")
	for value:int in [G.OUTPUT_DISPLAY_FIT,14,16,20,0]:
		saves.set_setting("output_resolution",value)
		saves.load_settings()
		check(int(saves.get_setting("output_resolution"))==value,"actual config file roundtrip "+str(value))
	check(G.available_output()==[0] and not G.can_set_window_resolution(),"headless output remains display-managed")
	# Check actual project stretch and title, including 32:9. Preserve crop/
	# stretch ratio and keep the real menu usable at each physical dimension.
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size=Vector2i(1280,720)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(1920,1080)
	var title=TITLE.new()
	root.add_child(title)
	await process_frame
	title.skip_intro()
	title.set_process(false)
	for dimensions:Vector2i in [Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(3440,1440),Vector2i(3840,1080),Vector2i(5120,1440),Vector2i(1440,2560)]:
		root.size=dimensions
		await process_frame
		await process_frame
		var stage:Vector2i=title._stage.size
		var aspect:=float(dimensions.x)/dimensions.y
		check(absf(float(stage.x)/stage.y-aspect)<.006,"actual title viewport preserves "+str(dimensions))
		check(stage.x*stage.y<=2080000,"bounded title pixel cost")
		if aspect>3.4:check(stage.x>2500 and stage.y>=700,"32:9 title is not reduced to 540p")
		check((title._theater.size*title._theater.scale).distance_to(title.size)<.01,"title stage covers logical UI")
		check(title.play_button.is_visible_in_tree() and Rect2(Vector2.ZERO,title.size).encloses(title._menu.get_global_rect()),"actual title options in logical bounds")
		var constrained:Vector2=TITLE.theater_pixel_size(Vector2(dimensions),Vector2(dimensions),true)
		check(constrained.x*constrained.y<=930000.0 and absf(constrained.x/constrained.y-aspect)<.007,"mobile title budget and aspect")
	# Actual graphics menu control and real split viewport display scaling.
	title.release_loading_theater()
	title.queue_free()
	await process_frame
	root.size=Vector2i(5120,1440)
	await process_frame
	var host:=MenuHost.new();root.add_child(host)
	var m=load("res://scripts/pause_menu.gd").new()
	m.main=host
	m.title_settings=true
	m.root_box=Control.new()
	m.root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_child(m.root_box)
	root.add_child(m)
	m.set_process(false);m.set_process_input(false)
	var basic:Control=m._graphics_page(false)
	var advanced:Control=m._graphics_page(true)
	m.root_box.add_child(basic);m.root_box.add_child(advanced);advanced.hide()
	m.pages.graphics=basic;m.pages.graphics_advanced=advanced
	m.page="graphics";m.visible=true;m._refresh_graphics();m._fit_to_player()
	await process_frame
	await process_frame
	check(m.graphics_buttons.output_resolution.disabled and m.graphics_buttons.output_resolution.text.contains("Display managed"),"actual graphics menu doesn't misrepresent headless monitor switches")
	var scale:Button=m.graphics_buttons.render_scale
	check(scale.focus_mode==Control.FOCUS_ALL and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(scale.get_global_rect()),"actual 32:9 graphics controls stay inside view and focusable")
	scale.grab_focus();await process_frame
	check(root.gui_get_focus_owner()==scale,"actual controller focus")
	var main_script:Script=load("res://scripts/main.gd")
	var logical:=root.get_visible_rect().size
	var bounds:Dictionary=main_script.layout_rects([1,2,3,4,5],logical)
	for seat:int in bounds:
		var panel=load("res://scripts/player_view_panel.gd").new()
		var vp:=SubViewport.new()
		panel.setup(vp,true)
		root.add_child(panel);panel.position=bounds[seat].position;panel.size=bounds[seat].size
		panel.sync_size()
		check(Rect2(Vector2.ZERO,logical).encloses(bounds[seat]) and vp.size==Vector2i((bounds[seat].size*root.get_stretch_transform().get_scale()).round()),"actual 32:9 split seat physical buffer "+str(seat))
		panel.queue_free()
	m.queue_free();host.queue_free()
	await process_frame
	print("ULTRAWIDE DISPLAY QA SAME SOURCE ",checks-failures,"/",checks)
	quit(0 if failures==0 else 1)
