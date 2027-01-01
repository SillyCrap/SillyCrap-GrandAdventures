extends SceneTree
## Run with a disposable XDG_DATA_HOME, with and without -- --dev-cheats.
var DEV: Script
const SAVE := "user://dev-cheats-qa.json"

var scene: Node

func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, message: String) -> bool:
	if not ok:
		printerr("DEV CHEATS FAIL: ",message)
		quit(1)
	return ok


func ticks(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func settle(menu) -> void:
	var deadline := Time.get_ticks_msec()+1500
	while is_instance_valid(menu) and menu.page_flipping and Time.get_ticks_msec()<deadline:
		await process_frame
	for i in 3: await process_frame


func open_codes(menu) -> void:
	menu.call("_show","settings")
	menu.menu_buttons.extras.pressed.emit()
	await settle(menu)
	menu.get("_dev_settings_button").pressed.emit()
	await settle(menu)


func run() -> void:
	DEV = load("res://scripts/dev_cheats.gd")
	var save_api := load("res://scripts/save_game.gd") as Script
	var roster := load("res://scripts/characters.gd") as Script
	save_api.set_setting("intro_film",false)
	scene = load("res://scenes/main.tscn").instantiate()
	scene.force_mobile_budget = true
	root.add_child(scene)
	current_scene = scene
	for _i in 420:
		if scene.pause != null and scene.is_processing(): break
		await process_frame
	if not expect(scene.pause != null,"Main loaded"): return
	var title_deadline := Time.get_ticks_msec()+10000
	while scene._title_loading and Time.get_ticks_msec()<title_deadline:await process_frame
	scene._open_title_settings()
	var title = scene.pause
	if not expect(title.title_settings and title.page=="settings" and not title.get("_extras_button").is_visible_in_tree() and title.pages.settings.find_child("CheatCodesButton",true,false)==null,"title has no Extras or cheat entry"):return
	title.call("_show","extras")
	title.call("_show","dev_enable")
	title.call("_show","dev_cheats")
	if not expect(title.page=="settings" and not title.pages.has("dev_cheats"),"title direct navigation cannot open cheat pages"):return
	title.close()
	scene.start(4,0)
	if not expect(scene.players.size() == 5,"five local seats"): return
	await ticks(3)
	var game = root.get_node("Game")
	var checkpoints := {}
	for slot in range(1,6):
		checkpoints[slot] = game.checkpoint_for(slot)
	var ending: bool = scene.story.beaten
	scene.open_menu(5)
	var menu = scene.menu_for(5)
	menu.call("_show","game")
	if not expect(menu.pages.game.find_child("DeveloperCheatsButton",true,false)==null and menu.pages.game.find_child("CheatCodesButton",true,false)==null,"Save & Exit never contains cheat controls"):return
	if not DEV.enabled():
		if not expect(not menu.pages.has("dev_cheats"),"ordinary launches must not expose the active developer page"): return
		if not expect(DEV.run_code(scene,5,DEV.GATE_CODE).contains("opt-in"),"ordinary launch cannot bypass UI"): return
		menu.call("_show","settings")
		var version_5 := menu.pages.settings.find_child("GameVersion",true,false) as Button
		for i in 7:version_5.pressed.emit()
		if not expect(menu.page=="settings" and not DEV.available(scene,5),"secondary seat cannot enable developer mode"):return
		await open_codes(menu)
		if not expect(menu.page=="dev_enable" and not menu.dev_enable_button.visible and menu.dev_enable_info.text.contains("Extras"),"secondary seat sees instructions but cannot opt in"):return
		menu.call("_back"); await settle(menu)
		if not expect(menu.page=="extras" and menu.remembered_focus==menu.get("_dev_settings_button"),"Back returns to Extras' only Cheat Codes row"):return
		menu.call("_back"); await settle(menu)
		if not expect(menu.page=="settings" and menu.remembered_focus==menu.menu_buttons.extras,"Extras Back restores Settings focus"):return
		menu.close()
		scene.open_menu(1)
		var primary=scene.menu_for(1)
		primary.call("_show","settings")
		var version_1 := primary.pages.settings.find_child("GameVersion",true,false) as Button
		scene.net.mode=1
		for i in 7:version_1.pressed.emit()
		if not expect(primary.page=="settings" and not scene.has_meta(DEV.MENU_OPT_IN),"version shortcut cannot enable LAN cheats"):return
		scene.net.mode=0
		version_1.pressed.emit()
		primary.set("_dev_last_tap",Time.get_ticks_msec()-2200)
		for i in 6:version_1.pressed.emit()
		if not expect(primary.page=="settings" and not scene.has_meta(DEV.MENU_OPT_IN),"partial or stale taps cannot opt in"):return
		version_1.pressed.emit()
		if not expect(primary.page=="dev_cheats" and DEV.available(scene,5),"seven primary taps must open offline developer settings"):return
		primary.call("_back"); await settle(primary)
		if not expect(primary.page=="extras" and primary.remembered_focus==primary.get("_dev_settings_button"),"legacy shortcut Back enters the single Extras location"): return
		primary.call("_back"); await settle(primary)
		if not expect(primary.page=="settings" and primary.remembered_focus==primary.menu_buttons.extras,"Extras Back restores Settings focus"):return
		# Reset only the disposable test's opt-in before testing the visible
		# flow independently; no code or world was activated by the shortcut.
		scene.remove_meta(DEV.MENU_OPT_IN)
		await open_codes(primary)
		if not expect(primary.page=="dev_enable" and primary.dev_enable_button.visible and primary.remembered_focus.name=="CheatOptInBack","visible flow has explicit opt-in and safe initial Back"):return
		primary.dev_enable_button.pressed.emit()
		if not expect(primary.page=="dev_cheats" and DEV.available(scene,5),"visible primary opt-in activates only this offline session"):return
		primary.close()
		if not expect(not scene.has_node(DEV.SESSION_NAME),"enabling menu cannot create the test world"):return
		scene.open_menu(5)
		menu=scene.menu_for(5)
		menu.call("_show","game")
		print("DEV CHEATS IN-GAME OPT-IN PASS")
	await open_codes(menu)
	if not expect(menu.page == "dev_cheats" and not menu.pages.game.has_node("DeveloperCheatsButton"),"actual developer page opened exclusively through Extras"): return
	if not expect(not DEV.can_select(scene,5,"Walter",false),"not-yet-unlocked policy starts closed"): return
	menu.dev_code.text_submitted.emit("not a cheat")
	if not expect(menu.dev_status.text.begins_with("Unknown") and not scene.has_node(DEV.SESSION_NAME),"unknown code is inert"): return
	menu.dev_code.text_submitted.emit("  rosterall ")
	var dev = scene.get_node_or_null(DEV.SESSION_NAME)
	if not expect(dev != null and dev.force_roster and DEV.can_select(scene,5,"Walter",false),"roster flag is real and session-only"): return
	for c: Dictionary in roster.ALL:
		if not expect(DEV.can_select(scene,5,c.name,false),"unlocked %s" % c.name): return
	if not expect(not DEV.can_select(scene,5,"Not A Character",true),"invalid roster entry rejected"): return
	scene.net.mode = 1
	if not expect(not DEV.can_select(scene,5,"Walter",false) and DEV.run_code(scene,5,DEV.GATE_CODE).contains("offline") and not is_instance_valid(dev.bee_visit),"LAN never gets override"): return
	scene.net.mode = 0
	# A plain retired scenic study remains closed, even if its old
	# development-only method is called without an apron.
	var stock := load("res://scenes/grand_bee_latis_overlook.tscn").instantiate() as Node3D
	stock.position = Vector3(1400,470,-1300)
	scene.add_child(stock)
	stock.call("open_development_gate")
	if not expect(stock.get_node("ClosedBeeLatisGate").collision_layer == 1 and stock.get_node_or_null("DevApronFloor") == null,"stock scenic gate remains sealed and has no QA apron"): return
	stock.queue_free()
	var other = scene.player(4)
	var other_at: Vector3 = other.pet.global_position
	scene.open_menu(4)
	var pin = scene.player(5)
	var pet = pin.pet
	var old: Vector3 = pet.global_position
	var gate:Node3D=scene.level.find_child("GrandBeeLatisGate",true,false)
	if not expect(is_instance_valid(gate) and gate.get_node("RoyalSeal").collision_layer==1,"actual campaign gate remains closed before test"):return
	menu.pages.dev_cheats.find_child("GateCode",true,false).pressed.emit()
	if not expect(scene.menu_for(5) == null and scene.menu_for(4) != null,"only owning split menu closes"): return
	scene.menu_for(4).close()
	if not expect(dev.is_visiting(5) and not dev.is_visiting(4) and other.pet.global_position.distance_to(other_at)<.15,"only owning seat visits"): return
	if not expect(not save_api.save(scene,SAVE) and not FileAccess.file_exists(SAVE),"test visit cannot save"): return
	if not expect(not scene.net.host() and not scene.net.join("localhost"),"test visit cannot start LAN"): return
	await ticks(120)
	if not expect(is_instance_valid(gate.road) and gate.get_node("RoyalSeal").collision_layer==1,"actual original city prepared with campaign seal still closed"):return
	var city:Node3D=gate.road.get_node("GrandBeeLatis")
	var VIEW=load("res://scripts/bee_latis_view_access.gd")
	if not expect(VIEW.player_inside(city,pet.global_position) and pet.is_on_floor(),"original actual city arrival grounded"):return
	var target:=city.to_global(Vector3(.55,-.70,-9.))
	for _i in 240:
		var delta:Vector3=target-pet.global_position;delta.y=0.
		if delta.length()<.3:break
		pet.forced={"move":delta.normalized()*.65}
		await ticks(1)
	pet.forced={"move":Vector3.ZERO}
	if not expect(pet.is_on_floor() and pet.global_position.distance_to(target)<.6,"native player walked along original city bridge"):return
	scene.open_menu(5)
	menu = scene.menu_for(5)
	await open_codes(menu)
	menu.dev_return.pressed.emit()
	await ticks(22)
	if not expect(not dev.has_visitors() and pet.global_position.distance_to(old)<.2 and not is_instance_valid(gate.road),"return restores the owning seat's location"): return
	if not expect(scene.story.beaten == ending,"no ending flag changes"): return
	for slot in range(1,6):
		if not expect(game.checkpoint_for(slot) == checkpoints[slot],"checkpoint changed for seat %s" % slot): return
	if not expect(save_api.save(scene,SAVE),"ordinary saves resume after returning"): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not expect(data is Dictionary and not data.has("force_roster") and not data.has("visits") and data.bear_ending_completed == ending,"override omitted from ordinary save"): return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("DEV CHEATS PASS: opt-in code entry, ALL %d picks, LAN restriction, fifth-seat original city round trip with campaign gate sealed, and unchanged save" % roster.ALL.size())
	quit()
