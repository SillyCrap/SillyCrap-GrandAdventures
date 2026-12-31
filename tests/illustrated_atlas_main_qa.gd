extends SceneTree
var game:Node
var screenshot_dir:=""
const HONEY:=Vector3(-166.,-30.8,-94.)
const COUNT_NEW:=24
func _initialize()->void:
	call_deferred("run")


func _site(snapshot:Dictionary,id:String)->Dictionary:
	for entry:Dictionary in snapshot.entries:
		if entry.id==id:
			return entry
	return {}


func _check(assertion:bool,label_:String)->bool:
	if not assertion:
		push_error("ATLAS FAIL: "+label_)
		quit(3)
	return assertion


func _capture(name_:String)->void:
	if screenshot_dir.is_empty():return
	for n in 2:await RenderingServer.frame_post_draw
	var code:=root.get_texture().get_image().save_jpg(screenshot_dir.path_join(name_+".jpg"),.95)
	print("CAPTURE ",name_," ",code)


func _arrivals(live) -> bool:
	var sites := ["pit_coliseum","three_lantern_city","haunted_mansion","two_spoons","granny_ram","gomez_stop","goat_shrine","chick_camp","boots_club","snowy_ridge_outpost","casey_tavern",
		"chasm_settlements","pirate_docks","carl_terrace","brassworks","cliffworks",
		"honeyvein_lower","ash_adit","old_survey_walk","golden_chasm","monk_forest","high_lake_bridge","great_wall_lakeshore","great_wall_play_shore"]
	var old := ["lantern_town","ice_canyon","summit_camp","jade_mine","mount_gloom"]
	live.restore(old + ["grand_bee_latis"])
	var clean: Dictionary = live.snapshot(1)
	if not _check(clean.total==COUNT_NEW+sites.size() and clean.discovered==old.size(),"unvisited sites count only assembled locations"):return false
	var space := root.world_3d.direct_space_state
	var plates := 0
	for id in sites:
		if not _check(live._built.has(id),"missing floor registration "+id):return false
		var site: Dictionary = live._built[id]
		var at: Vector3 = site.at
		var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.46,at-Vector3.UP*.54,1)
		var floor_hit := space.intersect_ray(ray)
		if not _check(not floor_hit.is_empty() and floor_hit.normal.y>.74 and absf(floor_hit.position.y-at.y)<.24,
				"walkable arrival for %s at %s, hit %s" % [id,at,floor_hit.get("position")]):return false
		if not _check(not live.observe(2,at,false) and not live.to_save().has(id),"flyby "+id):return false
		if not _check(live.observe(2,floor_hit.position,true) and live.snapshot(2).marker_id==id,"feet on "+id):return false
		var entry := _site(live.snapshot(1),id)
		if not _check(not entry.is_empty() and entry.ferry_links.is_empty(),"no invented ferry at "+id):return false
		var plate: bool = id in ["casey_tavern","chasm_settlements","pirate_docks","carl_terrace","brassworks","monk_forest","high_lake_bridge","three_lantern_city","haunted_mansion","boots_club","pit_coliseum"]
		if not _check(plate==not entry.plate.is_empty() and live.take_atlas_reveal(1)=="" and live.take_atlas_reveal(2)==(id if plate else ""),"seat-specific illustration at "+id):return false
		if plate: plates+=1
	var saved: Array = live.to_save()
	live.restore(saved)
	if not _check(live.to_save()==saved and live.take_atlas_reveal(2)=="" and plates==11,"save and resume 24 landmarks"):return false
	if not _check(_site(live.snapshot(1),"golden_chasm").links.has("old_survey_walk"),"secret path connected after visit"):return false
	live.restore(old)
	if not _check(not live.observe(1,Vector3(8,8.4,-118.5),true) and live.observe(1,Vector3(-7,8.4,-118.5),true) and live.snapshot(1).marker_id=="chasm_settlements","lower crossing, separate from the prize pillar"):return false
	print("PASS 24 floor-backed locations, 11 illustrations, save, lower crossing and flight exclusion.")
	return true


func run()->void:
	screenshot_dir=OS.get_environment("ATLAS_SHOTS")
	if not screenshot_dir.is_empty(): root.disable_3d=true
	# Check the serialized gameplay model before wiring the real menu.
	var model = load("res://scripts/exploration_map.gd").new()
	model.restore(["lantern_town","west_pass","east_terraces","jade_valley","honey_bog","cloud_dock"])
	var before:Dictionary=model.snapshot(1)
	if not _check(before.total==COUNT_NEW and before.entries.size()==6,"future sites excluded from completion count"):return
	if not _check(_site(before,"grand_bee_latis").is_empty() and not str(before).contains("grand_bee_latis"),"no postgame art, name, route or pin in player snapshot"):return
	if not _check(before.rumors.size()>=2 and before.rumors[0] is Vector2,"rumors are only anonymous chart coordinates"):return
	var plans:Array=model.planning_snapshot()
	if not _check(plans.size()>=8 and not str(plans).contains("concept_atlas"),"proposed spots carry no art and stay off live snapshot"):return
	if not _check(str(plans).contains("Sealed postgame district") and not str(plans).contains("Grand Bee-lantis"),"unbuilt postgame marker is still anonymous"):return
	if not _check(not model.observe(1,Vector3(-181.,-30.,-134.8),false),"flyby rejected"):return
	if not _check(model.observe(2,Vector3(-181.,-30.,-134.8),true),"grounded co-op player discovers Bee Cave"):return
	if not _check(not _site(model.snapshot(1),"bee_cave").plate.is_empty(),"share only unlocked completed artwork"):return
	if not _check(model.take_atlas_reveal(1)=="" and model.take_atlas_reveal(2)=="bee_cave" and model.take_atlas_reveal(2)=="","delight queues once for discoverer, not both"):return
	var saved:Array=model.to_save()
	model.restore(saved)
	if not _check(not _site(model.snapshot(1),"bee_cave").plate.is_empty() and model.take_atlas_reveal(2)=="","save reopens the plate without replaying the reveal"):return
	var fake_gate:=Vector3(450.,300.,-1200.)
	if not _check(model.register_atlas_site("grand_bee_latis",fake_gate,"bee_cave"),"postgame extension registration"):return
	if not _check(_site(model.snapshot(1),"grand_bee_latis").is_empty() and not str(model.snapshot(1)).contains("grand_bee_latis"),"registration alone does not reveal city"):return
	if not _check(model.observe(1,fake_gate,true) and not _site(model.snapshot(1),"grand_bee_latis").plate.is_empty(),"landed discovery reveals precisely that city's art"):return
	print("PASS map: anonymous rumors and proposals, grounded discovery, separate seat queues, reload, secret gated art, real count.")

	game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game)
	current_scene=game
	while game.get("pause") == null or not game.is_processing():
		await process_frame
	game.call("start",0)
	if not screenshot_dir.is_empty():
		for pl in game.get("players"): pl.vp.disable_3d=true
	var live=game.get("exploration_map")
	await physics_frame
	if not _arrivals(live):return
	if not screenshot_dir.is_empty():
		live.restore(live._sites().map(func(site):return site.id))
		var full_menu=game.get("pause")
		full_menu.call("open",1)
		full_menu.call("_show","map")
		await _capture("05 - All live destinations")
		var full_ink=full_menu.live_atlas
		full_ink.zoom_by(4.)
		full_ink.focus_pin("chick_camp")
		var inspect:=InputEventScreenTouch.new()
		inspect.pressed=true
		inspect.position=full_ink.pin_position("chick_camp")
		full_ink._gui_input(inspect)
		inspect.pressed=false
		full_ink._gui_input(inspect)
		if not _check(full_ink._selected=="chick_camp" and not full_menu.map_plate.visible,"inspect a camp without artwork"):return
		full_menu.call("close")
	live.restore(["lantern_town","west_pass","jade_valley","east_terraces","glacier_overlook","cloud_dock","ice_canyon","summit_camp","lantern_pass"])
	var menu:Node=game.get("pause")
	menu.call("open",1)
	menu.call("_show","map")
	await process_frame
	var ink:Control=menu.get("live_atlas")
	var panel:Control=menu.get("map_plate")
	if not _check(menu.live_atlas.visible and not panel.visible,"live terrain map opened from actual pause menu"):return
	await _capture("01 - Mountain Atlas - Before Discovery")
	if not _check(ink.get("survey") is Texture2D and ink.zoom==1., "actual orthographic plate fits on opening") :return
	if not _check(ink._feature("grand_bee_latis").is_empty(), "undiscovered and proposed locations do not leak onto map"):return
	for entry in live.snapshot(1).entries:
		var world:Vector3=entry.at
		var pin:Vector2=ink.pin_position(entry.id)
		if not _check(pin.is_finite() and pin.is_equal_approx(ink._project(Vector2(world.x,world.z))),"accurate pin "+entry.id):return
	await _capture("04 - Mountain Atlas - Full World")
	menu.call("close")
	# Move to a dry boardwalk point and let Main's real grounded chart poll discover it.
	var p:CharacterBody3D=game.get("stiffles")
	var buddy:CharacterBody3D=game.get("larry")
	var ray:=PhysicsRayQueryParameters3D.create(HONEY+Vector3.UP*2,HONEY-Vector3.UP*5)
	var floor_hit:=p.get_world_3d().direct_space_state.intersect_ray(ray)
	if not _check(not floor_hit.is_empty(),"live Honey Bog has a real floor"):return
	p.global_position=floor_hit.position+Vector3.UP*.12
	p.velocity=Vector3.ZERO
	p.set("forced",{"move":Vector3.ZERO})
	buddy.global_position=p.global_position+Vector3(.8,.10,1.0)
	buddy.set("forced",{"move":Vector3.ZERO})
	for i in 180:
		await physics_frame
		if _site(live.snapshot(1),"honey_bog").has("plate"):break
	if not _check(not _site(live.snapshot(1),"honey_bog").is_empty(),"real player landing unlocked Honey Bog"):return
	menu.call("open",1)
	menu.call("_show","map")
	await create_timer(1.47,true).timeout
	if not _check(not panel.visible and ink.visible,"actual discovery remains on the useful chart until the player selects Art"):return
	menu.call("_select_illustration","honey_bog")
	if not _check(panel.visible and panel.get("_image") is Texture2D,"newly discovered art can be explicitly opened"):return
	if not _check(String(panel.get("_entry").id)=="honey_bog","shows newly found place, not an unrelated plate"):return
	await _capture("02 - Mountain Atlas - Honey Bog Revealed")
	menu.call("_back")
	if not _check(ink.visible and not panel.visible,"Back first returns to chart"):return
	var e:=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	if not screenshot_dir.is_empty():
		ink.zoom_by(4.)
		ink.focus_pin("honey_bog")
		e.position=ink.pin_position("honey_bog")
		ink.call("_gui_input",e)
		e.pressed=false
		ink.call("_gui_input",e)
		if not _check(panel.visible,"mouse pin opens illustration"):return
		menu.call("_back")
		var touch:=InputEventScreenTouch.new()
		touch.pressed=true
		touch.position=e.position
		ink.call("_gui_input",touch)
		touch.pressed=false
		ink.call("_gui_input",touch)
		if not _check(panel.visible,"touch pin opens illustration"):return
		menu.call("_back")
	menu.call("_browse_illustrations")
	var original:String=panel.get("_entry").id
	var pad:=InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_DPAD_RIGHT
	pad.pressed=true
	menu.call("_menu_navigation",pad)
	if not _check(panel.get("_entry").id!=original,"controller D-pad browses charted plates"):return
	menu.call("close")
	game.call("join",2,1)
	await process_frame
	game.call("open_menu",1)
	var first:Node=game.call("menu_for",1)
	first.call("_show","map")
	game.call("open_menu",2)
	var second:Node=game.call("menu_for",2)
	if not _check(is_instance_valid(second) and second.get("by_slot")==2,"second player opens its own pause atlas"):return
	second.call("_show","map")
	if not _check(not second.get("map_plate").visible and second.get("live_atlas").visible,"other seat does not inherit first seat's illustration popup"):return
	if not _check(not paused,"local split-screen menu does not freeze the party"):return
	second.call("_browse_illustrations")
	var previous:String=second.get("map_plate").get("_entry").id
	pad.device = 1
	root.push_input(pad,true)
	if not _check(second.get("map_plate").get("_entry").id != previous and not first.get("map_plate").visible,
			"Second controller browses only its own artwork with both map panels open"):return
	print("PASS assembled Main: real grounded reveal, back, atlas browsing, and independent split screen.")
	game.queue_free()
	await process_frame
	quit()
