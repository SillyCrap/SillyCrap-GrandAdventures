extends SceneTree
## Real PauseMenu map page, actual discovery model and concept assets.
## Deliberately isolated from expensive full-world construction.
class MapMain extends Node:
	var exploration_map
	var level
	var hero
	func player(_slot:int):
		return hero
	func local_split_menu_mode()->bool:
		return false
class Player:
	var pet:Node3D
var checks:=0
var failed:=0
func _initialize()->void:
	call_deferred("run")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failed+=1;push_error("FAIL "+label)
func capture(label:String)->void:
	var directory:=OS.get_environment("ATLAS_SHOTS")
	if directory.is_empty():return
	for i in range(2):await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(directory.path_join(label+".png"))
func run()->void:
	var main:=MapMain.new()
	main.exploration_map=load("res://scripts/exploration_map.gd").new()
	main.exploration_map.restore(["lantern_town","west_pass","honey_bog","bee_cave","bears_peak","cloud_dock","summit_camp"])
	# Match actual production ferry registration, not the old approach
	# anchor at the mainland side of the floating harbor.
	main.exploration_map._passenger_arrivals["cloud_dock"]=load("res://scripts/world/sky_harbour.gd").LANDING
	main.exploration_map.set_anchor("bee_cave",Valley.MOUTH+Vector3(0,0,.6))
	main.hero=Player.new()
	main.hero.pet=Node3D.new()
	root.add_child(main)
	main.add_child(main.hero.pet)
	main.hero.pet.position=Vector3(-176,-31,-90)
	main.exploration_map.observe(1,main.hero.pet.position,true)
	var m=load("res://scripts/pause_menu.gd").new()
	m.main=main
	root.add_child(m)
	m.set_process(false)
	m.root_box=Control.new()
	m.root_box.clip_contents=true
	m.root_box.theme=UiTheme.make()
	var field_book=load("res://scripts/pause_fieldbook.gd")
	field_book.game_theme(m.root_box.theme)
	var dim:=ColorRect.new();dim.color=Color(.04,.05,.07,.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.root_box.add_child(dim)
	m.root_box.add_child(field_book.backdrop())
	m.root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_child(m.root_box)
	m.page="map"
	var page:Control=m._map_page()
	m.root_box.add_child(page)
	m.pages["map"]=page
	await process_frame
	m._refresh_map()
	await process_frame
	var atlas=m.live_atlas
	check(atlas.zoom==1.,"entire world fit at opening")
	check(atlas.features.size()==7,"only discovered public pins")
	check(atlas._feature("grand_bee_latis").is_empty() and atlas._feature("haunted_mansion").is_empty(),"no proposed or undiscovered pins")
	for e in atlas.features:
		var pin:Vector2=atlas.pin_position(e.id)
		check(pin.is_equal_approx(atlas._center_pixel()+(atlas.uv(e.pos)-atlas.center)*atlas._extent()*atlas.zoom),"accurate projection "+e.id)
		check(atlas.pin_visible(e.id),"fit visibility "+e.id)
	check(atlas.has_position,"current player marker")
	check(atlas._feature("cloud_dock").pos.is_equal_approx(Vector2(297.,-102.4)),"floating harbor pin uses current real ferry landing")
	main.hero.pet.set_meta("dungeon_visual_lease",true)
	m._refresh_map()
	check(not atlas.has_position,"alternate-world seat cannot reveal a real-world position")
	main.hero.pet.remove_meta("dungeon_visual_lease")
	m._refresh_map()
	check(atlas.survey!=null,"native survey texture loaded")
	await capture("map-fit")
	atlas.zoom_by(3.)
	atlas.focus_pin("honey_bog")
	var touch:=InputEventScreenTouch.new()
	touch.index=0;touch.position=atlas.pin_position("honey_bog");touch.pressed=true
	atlas._gui_input(touch)
	touch.pressed=false;atlas._gui_input(touch)
	check(m.map_plate.visible and m.map_plate._entry.id=="honey_bog","touch releases on real discovered concept pin")
	check(m.map_plate._image!=null,"authentic honey bog concept")
	await create_timer(.7).timeout
	check(m.map_plate._pin.is_equal_approx(atlas.pin_position("honey_bog")),"card follows exact projected pin")
	await capture("map-polaroid")
	m._show_illustration("bears_peak",false)
	check(m.map_plate._old_image!=null and m.map_plate._old_entry.id=="honey_bog","previous photo tears off")
	await create_timer(.19).timeout
	await capture("map-tear")
	await create_timer(.5).timeout
	check(m.map_plate._old_image==null and m.map_plate._entry.id=="bears_peak","old card falls out")
	m._close_plate()
	check(not m.map_plate.visible,"close card returns to chart")
	atlas.here()
	check(atlas.zoom==3. and atlas.has_position,"Here centers real player")
	var center:Vector2=atlas.center
	atlas.pan(Vector2.UP)
	check(atlas.center!=center,"pan changes map center")
	atlas.reset_view()
	check(atlas.zoom==1.,"Fit returns whole world")
	var t1:=InputEventScreenTouch.new(); t1.index=0;t1.pressed=true;t1.position=Vector2(100.,140.)
	var t2:=InputEventScreenTouch.new(); t2.index=1;t2.pressed=true;t2.position=Vector2(160.,140.)
	atlas._gui_input(t1);atlas._gui_input(t2)
	var drag:=InputEventScreenDrag.new();drag.index=1;drag.position=Vector2(210.,140.);drag.relative=Vector2(50.,0.)
	atlas._gui_input(drag)
	check(atlas.zoom>1.,"two-finger pinch zoom")
	t1.pressed=false;t2.pressed=false;atlas._gui_input(t1);atlas._gui_input(t2)
	atlas.zoom_by(3.)
	atlas.focus_pin("honey_bog")
	atlas.center=atlas.uv(atlas._feature("honey_bog").pos)
	atlas._clamp_center()
	check(atlas.inspect_center(),"controller A inspects real visible pin")
	m._close_plate()
	atlas.focus_pin("honey_bog")
	var click:=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true;click.position=atlas.pin_position("honey_bog")
	atlas._gui_input(click);click.pressed=false;atlas._gui_input(click)
	check(m.map_plate.visible and m.map_plate._entry.id=="honey_bog","mouse click selects actual pin")
	m._inspect_map_pin("west_pass")
	check(not m._plate_open and m.map_plate._old_image!=null,"selecting a pin with no art also tears off old photo")
	await create_timer(.65).timeout
	check(not m.map_plate.visible and m.map_plate._old_image==null,"old photo disappears after fall")
	m._close_plate()
	atlas.refresh(null,main.exploration_map.snapshot(1),Vector3(-350,-5,40),1)
	check(not atlas.has_position,"secret home marker withheld")
	atlas.refresh(null,main.exploration_map.snapshot(1),Vector3(-239.,-5.,40.),1)
	check(not atlas.has_position,"private forest inside image bounds still hides player")
	atlas.refresh(null,main.exploration_map.snapshot(1),Vector3(137.,176.38,-899.),1)
	check(not atlas.has_position,"hidden high-lake cottage position withheld")
	var p:Vector2=atlas.pin_position("bears_peak")
	check(p.y<atlas.pin_position("lantern_town").y,"north faces up")
	print("WORLD ATLAS ",checks-failed,"/",checks)
	quit(1 if failed else 0)
