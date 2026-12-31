extends SceneTree
func _initialize():run.call_deferred()
func run():
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(0,-1)
	for tick in range(35):await physics_frame
	var g=root.get_node("Game")
	var path=load("res://scripts/bee_latis_path.gd")
	var ids: Array=[]
	var locations: Dictionary={}
	for p in get_nodes_in_group("honeypot"):
		ids.append(p.collectible_id)
		locations[p.collectible_id]=p.authored_world_site
		assert(not path.inside(p.authored_world_site) and not path.behind_arch(p.authored_world_site))
	var want: Array=g.finite_pot_ids()
	ids.sort();want=want.duplicate();want.sort()
	print("POT_CENSUS actual=",ids.size()," canonical=",want.size())
	print("POT_CENSUS_LOCATIONS ",locations)
	for id in want:
		if not ids.has(id):print("MISSING ",id)
	for id in ids:
		if not want.has(id):print("EXTRA ",id)
	assert(ids==want and ids.size()==29)
	var fires: Array=[]
	for f in main.level.campfires:
		fires.append(str(f.get_meta("checkpoint_site","")))
		assert(not path.inside(f.global_position) and not path.behind_arch(f.global_position))
	fires.sort();var needed=main.story.checkpoint_bear.registered_ids().duplicate();needed.sort()
	print("CHECKPOINT_CENSUS actual=",fires.size()," canonical=",needed.size())
	assert(fires==needed and fires.size()==needed.size())
	print("ALL 29 ACTUAL AUTHORED POT IDS AND ALL REGISTERED CHECKPOINT IDS MATCH, NONE BEHIND LIVE ROYAL ARCH OR IN GATED ASCENT")
	quit()
