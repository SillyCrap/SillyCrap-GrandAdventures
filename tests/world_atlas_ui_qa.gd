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
	main.exploration_map.set_anchor("bee_cave",load("res://scripts/valley.gd").MOUTH+Vector3(0,0,.6))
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
	m.root_box.theme=load("res://scripts/ui_theme.gd").make()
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
	# Pictures are independent of all pin/filter/seat/navigation data.
	atlas.reset_view()
	atlas.zoom_by(4.)
	atlas.center=atlas.uv(Vector2(20.,-82.))
	atlas._clamp_center()
	atlas._changed()
	m._inspect_map_pin("honey_bog")
	check(m._plate_open,"opening charted photo before toggle")
	await create_timer(.65).timeout
	var prior_center:Vector2=atlas.center
	var prior_zoom:float=atlas.zoom
	var prior_filter:int=atlas.filter
	var prior_pin:Vector2=atlas.pin_position("honey_bog")
	var prior_discovery:Array=main.exploration_map.to_save()
	m.map_pictures.pressed.emit()
	check(not m._map_pictures_visible and m.map_pictures.text=="Show pictures" and not m.map_illustrations.visible,"Hide pictures keeps an intuitive restore control")
	check(atlas.has_position and atlas.pin_visible("honey_bog") and atlas.pin_position("honey_bog")==prior_pin and atlas.center==prior_center and atlas.zoom==prior_zoom and atlas.filter==prior_filter,"all position, pins, pan, zoom, category retained")
	check(not m._plate_open and m.map_plate._old_image!=null and m.map_plate._swipe_t<1.,"Stiffles authentic hoof swipes the dismissed print")
	# Freeze visual phase for the review capture, not gameplay; software
	# rendering two frames can outlast the entire quick hoof gesture.
	m.map_plate._swipe.pause()
	m.map_plate._fall.pause()
	m.map_plate._advance_swipe(.48)
	await capture("stiffles-photo-swipe")
	m.map_plate._swipe.play()
	m.map_plate._fall.play()
	await create_timer(.7).timeout
	check(not m.map_plate.visible and m.map_plate._old_image==null,"pictures hidden after swipe and fall")
	m._inspect_map_pin("bee_cave")
	check(atlas._selected=="bee_cave" and not m._plate_open and not m.map_plate.visible and m.map_location.text.contains("Bee Cave"),"picture-off selection retains labelled pin inspection")
	m._browse_illustrations()
	check(not m._plate_open,"hidden photographs cannot reopen through browse")
	m._atlas_filter()
	check(atlas.filter!=prior_filter and not m._map_pictures_visible,"category filters remain independently functional")
	while atlas.filter!=prior_filter:m._atlas_filter()
	check(m.map_filter.text==atlas.FILTERS[atlas.filter],"filter toolbar and renderer share category")
	m._inspect_map_pin("honey_bog")
	await capture("pins-without-pictures")
	var before_larry:Vector2=atlas.pin_position("honey_bog")
	m.map_pictures.pressed.emit()
	check(m._map_pictures_visible and m.map_pictures.text=="Hide pictures" and m.map_plate.larry_active(),"Show pictures starts authentic Larry side gesture")
	await create_timer(.16).timeout
	check(m._map_table.position.length()>.03 and atlas.pin_position("honey_bog")==before_larry,"table shake moves the rendered map as one, exact projection unchanged")
	await capture("larry-table-shake")
	await create_timer(.65).timeout
	check(m._map_table.position.is_zero_approx() and not m.map_plate.larry_active() and m._plate_open and m.map_plate._entry.id=="honey_bog","Larry restores last visible discovered picture and settles exactly")
	check(main.exploration_map.to_save()==prior_discovery and atlas.filter==prior_filter and atlas.center==prior_center and atlas.zoom==prior_zoom,"restoration never mutates discoveries, category, pan or zoom")
	# Force the occasional fifth clear, not an arbitrary RNG outcome.
	m.map_plate._departures=m.map_plate.THREAD_EVERY-1
	m._inspect_map_pin("bee_cave")
	await create_timer(.43).timeout
	check(m.map_plate._old_image!=null and m.map_plate._old_hanging and m.map_plate._old_delayed,"fifth photo hangs from the remaining corner thread")
	m.map_plate._fall.pause()
	await capture("delayed-thread")
	m.map_plate._fall.play()
	await create_timer(.24).timeout
	check(m.map_plate._old_hanging and m.map_plate._fall_t==0.,"thread hangs for a full dramatic beat")
	await create_timer(.98).timeout
	check(m.map_plate._old_image==null and m._plate_open and m.map_plate._entry.id=="bee_cave","delayed print drops and frees; current photo retained")
	# A new selection during the lingering thread must never stack prints.
	m.map_plate._departures=m.map_plate.THREAD_EVERY-1
	m._inspect_map_pin("honey_bog")
	await create_timer(.2).timeout
	m._inspect_map_pin("bee_cave")
	check(m.map_plate._old_entry.id=="honey_bog" and not m.map_plate._old_delayed,"rapid pin selection replaces the one departing resource")
	await create_timer(.68).timeout
	check(m.map_plate._old_image==null,"interruptible departure clears normally")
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
	m.queue_free()
	main.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
