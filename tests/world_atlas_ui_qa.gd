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
	var device:=-1
	var slot:=1
	var remote:=false
	var leaving:=false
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
	main.hero.device=4
	m._refresh_map_tools()
	check(not m.map_zoom_in.visible and not m.map_zoom_out.visible and m.map_zoom_hint.text.contains("LT") and m.map_zoom_hint.text.contains("RT"),"controller uses triggers, not plus/minus controls")
	var axis:=InputEventJoypadMotion.new();axis.device=4;axis.axis=JOY_AXIS_TRIGGER_RIGHT;axis.axis_value=.12
	check(m._consume_map_zoom(axis),"owner trigger consumed")
	m._tick_map_zoom(.1);check(atlas.zoom==1.,"analog deadzone")
	axis.axis_value=1.;m._consume_map_zoom(axis);m._tick_map_zoom(.1)
	var z:float=atlas.zoom;check(z>1.,"RT zooms in")
	m._tick_map_zoom(.1);check(atlas.zoom>z,"held RT zooms smoothly without repeat events")
	axis.device=8;axis.axis_value=0.;check(not m._consume_map_zoom(axis),"other seat trigger rejected")
	axis.device=4;axis.axis=JOY_AXIS_TRIGGER_LEFT;axis.axis_value=1.;m._consume_map_zoom(axis);z=atlas.zoom;m._tick_map_zoom(.1);check(is_equal_approx(z,atlas.zoom),"both triggers cancel")
	axis.axis=JOY_AXIS_TRIGGER_RIGHT;axis.axis_value=0.;m._consume_map_zoom(axis);m._tick_map_zoom(.1);check(atlas.zoom<z,"LT zooms out")
	main.hero.device=8;z=atlas.zoom;m._tick_map_zoom(.1);check(is_equal_approx(atlas.zoom,z) and m._map_zoom_device==-1,"controller reassignment clears held state")
	main.hero.device=-1;m._refresh_map_tools()
	check(m.map_zoom_in.visible and m.map_zoom_out.visible,"keyboard/touch zoom retained")
	var key:=InputEventKey.new();key.keycode=KEY_EQUAL;key.pressed=true;z=atlas.zoom
	check(m._consume_map_zoom(key) and atlas.zoom>z,"keyboard zoom in")
	key.keycode=KEY_MINUS;z=atlas.zoom;m._consume_map_zoom(key);check(atlas.zoom<z,"keyboard zoom out")
	atlas.reset_view()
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
	check(m._map_selected_photos.is_empty() and m.map_plate.cards.is_empty(),"map opening and discovery never display a photograph")
	await capture("map-fit")
	atlas.zoom_by(4.)
	atlas.center=atlas.uv(Vector2(20.,-82.));atlas._clamp_center();atlas._changed()
	atlas.focus_pin("honey_bog")
	check(m.map_plate.cards.is_empty(),"programmatic focus never opens art")
	var touch:=InputEventScreenTouch.new()
	touch.index=0;touch.position=atlas.pin_position("honey_bog");touch.pressed=true
	atlas._gui_input(touch);touch.pressed=false;atlas._gui_input(touch)
	check(m.map_plate.cards.has("honey_bog") and m._map_selected_photos.size()==1,"touch selects one discovered picture")
	check(m.map_plate.cards.honey_bog.image!=null,"authentic Honey Bog concept")
	await create_timer(.7).timeout
	check(m.map_plate.cards.honey_bog.pin.is_equal_approx(atlas.pin_position("honey_bog")),"photo anchored to exact pin")
	var click:=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true;click.position=atlas.pin_position("bee_cave")
	atlas._gui_input(click);click.pressed=false;atlas._gui_input(click)
	check(m._map_selected_photos.size()==2 and m.map_plate.cards.has("honey_bog") and m.map_plate.cards.has("bee_cave"),"second distinct pin adds photograph without replacing first")
	check(m.map_plate._old_cards.is_empty(),"adding a pin does not tear any photo")
	await create_timer(.7).timeout
	var layouts:Dictionary=m.map_plate._layouts()
	var r1:=Rect2(layouts.honey_bog.position+atlas.pin_position("honey_bog"),layouts.honey_bog.size)
	var r2:=Rect2(layouts.bee_cave.position+atlas.pin_position("bee_cave"),layouts.bee_cave.size)
	check(not r1.intersects(r2),"nearby photographs use nonoverlapping layout")
	for pin in atlas.visible_pin_positions():
		check(not r1.grow(12.).has_point(pin) and not r2.grow(12.).has_point(pin),"photos preserve visible pin/player marker")
	check(m.map_plate.cards.bee_cave.pin==atlas.pin_position("bee_cave"),"both photo leaders anchor to actual locations")
	await capture("two-pinned-photos")
	click.pressed=true;atlas._gui_input(click);click.pressed=false;atlas._gui_input(click)
	check(not m._map_selected_photos.has("bee_cave") and m.map_plate.cards.has("honey_bog") and m.map_plate._old_entry.id=="bee_cave","same pin toggles only that print off")
	m.map_plate._swipe.pause();m.map_plate._fall.pause();m.map_plate._advance_swipe(.48)
	await capture("deselect-one-photo")
	m.map_plate._swipe.play();m.map_plate._fall.play()
	await create_timer(.75).timeout
	check(m.map_plate._old_cards.is_empty() and m.map_plate.cards.size()==1,"removed texture released, remaining photo retained")
	m._inspect_map_pin("bee_cave")
	m._inspect_map_pin("west_pass")
	check(m.map_plate.cards.size()==2,"pin without art does not clear other photos")
	m._inspect_map_pin("haunted_mansion")
	check(not m._map_selected_photos.has("haunted_mansion"),"undiscovered art cannot be selected")
	var prior_center:Vector2=atlas.center;var prior_zoom:float=atlas.zoom;var prior_filter:int=atlas.filter
	var prior_pin:Vector2=atlas.pin_position("honey_bog");var prior_discovery:Array=main.exploration_map.to_save()
	m.map_plate._departures=0
	m.map_pictures.pressed.emit()
	check(not m._map_pictures_visible and m.map_pictures.text=="Show pictures" and m._map_selected_photos.size()==2,"Hide pictures retains selected set only")
	check(m.map_plate.cards.is_empty() and m.map_plate._old_cards.size()==2,"Stiffles sweeps all selected displayed prints")
	check(atlas.has_position and atlas.pin_visible("honey_bog") and atlas.pin_position("honey_bog")==prior_pin and atlas.center==prior_center and atlas.zoom==prior_zoom and atlas.filter==prior_filter,"all markers, position, pan, zoom and category retained")
	m.map_plate._swipe.pause();m.map_plate._fall.pause();m.map_plate._advance_swipe(.48)
	await capture("stiffles-multi-swipe")
	m.map_plate._swipe.play();m.map_plate._fall.play()
	await create_timer(.8).timeout
	check(m.map_plate._old_cards.is_empty() and not m.map_plate.visible,"all pictures clear completely")
	await capture("pins-without-pictures")
	m.map_pictures.pressed.emit()
	check(m._map_pictures_visible and m.map_plate.larry_active() and m.map_plate.cards.is_empty(),"Larry starts before restoring selected prints")
	await create_timer(.15).timeout
	check(m._map_table.position.length()>.01 and atlas.pin_position("honey_bog")==prior_pin,"table shake keeps all pin coordinates")
	m.map_plate._larry.pause();m._map_shake.pause();m.map_plate._advance_larry(.47);m._map_shake_step(.47)
	await capture("larry-restore")
	m.map_plate._larry.play();m._map_shake.play()
	await create_timer(.75).timeout
	check(m.map_plate.cards.size()==2 and m.map_plate.cards.has("honey_bog") and m.map_plate.cards.has("bee_cave") and m._map_table.position.is_zero_approx(),"Larry brings back only the two selected pictures")
	check(main.exploration_map.to_save()==prior_discovery and atlas.center==prior_center and atlas.zoom==prior_zoom and atlas.filter==prior_filter,"photos don't change discovery or view")
	# Main.open_menu can reuse this exact primary PauseMenu for another slot.
	m.by_slot=2;m._refresh_map()
	check(m._map_selected_photos.is_empty() and m.map_plate.cards.is_empty() and m._map_pictures_visible and atlas._selected.is_empty(),"reused primary menu does not reveal P1 photo selections to P2")
	m.map_pictures.pressed.emit();m._inspect_map_pin("bee_cave")
	check(not m._map_pictures_visible and m._map_selected_photos.has("bee_cave") and m.map_plate.cards.is_empty(),"P2 can select while hidden without P1 state mutation")
	m.by_slot=1;m._refresh_map()
	check(m._map_pictures_visible and m._map_selected_photos.size()==2 and m.map_plate.cards.size()==2,"returning P1 gets own selected photos and visible preference")
	m.by_slot=2;m._refresh_map()
	check(not m._map_pictures_visible and m._map_selected_photos.size()==1 and m.map_plate.cards.is_empty(),"P2 hidden preference and distinct selection preserved")
	m.by_slot=1;m._refresh_map()

	m._atlas_filter()
	check(m._map_selected_photos.size()==2 and m.map_filter.text==atlas.FILTERS[atlas.filter],"category independent and label matches")
	while atlas.filter!=prior_filter:m._atlas_filter()
	check(m.map_plate.cards.size()==2,"return to category redraws selected visible pictures only")
	atlas.zoom_by(1.2)
	for id in m.map_plate.cards:
		check(m.map_plate.cards[id].pin==atlas.pin_position(id),"zoom live anchor "+id)
	atlas.reset_view()
	check(atlas.zoom==1.,"Fit returns whole world")
	var t1:=InputEventScreenTouch.new();t1.index=0;t1.pressed=true;t1.position=Vector2(100,140)
	var t2:=InputEventScreenTouch.new();t2.index=1;t2.pressed=true;t2.position=Vector2(160,140)
	atlas._gui_input(t1);atlas._gui_input(t2)
	var drag:=InputEventScreenDrag.new();drag.index=1;drag.position=Vector2(210,140);drag.relative=Vector2(50,0)
	atlas._gui_input(drag);check(atlas.zoom>1.,"two-finger pinch zoom")
	t1.pressed=false;t2.pressed=false;atlas._gui_input(t1);atlas._gui_input(t2)
	atlas.zoom_by(3.)
	atlas.focus_pin("honey_bog");atlas.center=atlas.uv(atlas._feature("honey_bog").pos);atlas._clamp_center();atlas._changed()
	check(atlas.inspect_center() and not m._map_selected_photos.has("honey_bog"),"controller A toggles the same actual selected pin")
	m._inspect_map_pin("honey_bog")
	m.map_plate._departures=m.map_plate.THREAD_EVERY-1
	m._inspect_map_pin("honey_bog")
	await create_timer(.3).timeout
	check(m.map_plate._old_hanging and m.map_plate._old_entry.id=="honey_bog","fifth toggled-off print hangs on thread")
	m.map_plate._fall.pause();await capture("thread-delayed");m.map_plate._fall.play()
	await create_timer(.25).timeout
	check(m.map_plate._old_hanging and m.map_plate._fall_t==0.,"hangs a dramatic beat")
	await create_timer(1.1).timeout
	check(m.map_plate._old_cards.is_empty() and not m._map_selected_photos.has("honey_bog"),"stubborn print falls and releases")
	m._inspect_map_pin("honey_bog");m.map_plate._departures=m.map_plate.THREAD_EVERY-1;m._inspect_map_pin("honey_bog")
	m._inspect_map_pin("honey_bog");m._inspect_map_pin("honey_bog")
	check(m.map_plate._old_cards.size()==1 and not m.map_plate._old_delayed,"rapid repeat deselect cannot pile up departing prints")
	await create_timer(.8).timeout
	check(m.map_plate._old_cards.is_empty(),"interrupted departure releases")
	m._close_plate()
	check(m.map_plate.cards.is_empty() and m.map_plate._old_cards.is_empty(),"leaving releases all displayed textures")
	atlas.refresh(null,main.exploration_map.snapshot(1),Vector3(-350,-5,40),1)
	check(not atlas.has_position,"secret home marker withheld")
	atlas.refresh(null,main.exploration_map.snapshot(1),Vector3(-239.,-5.,40.),1)
	check(not atlas.has_position,"private forest inside image bounds still hides player")
	atlas.refresh(null,main.exploration_map.snapshot(1),Vector3(137.,176.38,-899.),1)
	check(not atlas.has_position,"hidden high-lake cottage position withheld")
	check(atlas.pin_position("bears_peak").y<atlas.pin_position("lantern_town").y,"north faces up")
	print("WORLD ATLAS MULTI ",checks-failed,"/",checks)
	m.queue_free();main.queue_free();await process_frame;await process_frame
	quit(1 if failed else 0)
