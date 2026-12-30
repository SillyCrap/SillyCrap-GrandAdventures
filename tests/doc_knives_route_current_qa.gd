extends "res://tests/doc_dungeon_lan_main_qa.gd"
## Fresh current native resident source route check, no network shortcuts.
## Both real playable bodies start on the authored original public path,
## then move every recorded waypoint to the original legal Knives gate.
func run()->void:
	role="local_route";dir=""
	var game=root.get_node("Game");game.reset()
	main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame
	main.start(true);await frames(25);net=main.net
	var p1=main.player(1).pet;var p2=main.player(2).pet
	check(main.is_playing() and not main.world_stream_decision.get("stream",false),"actual resident native Main/Stiffles/Larry")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/asset-audits/knives-site-native-mounted-route.json"))
	var route:Array=[]
	for strp:String in data.route:route.append(vec(strp))
	var cut:int=route.size()-data.corner.size()-5
	for hero in [p1,p2]:
		hero.global_position=route[0]+Vector3.UP*.12;hero.velocity=Vector3.ZERO;hero.forced={"move":Vector3.ZERO}
		await frames(25)
		check(hero.is_on_floor() and hero.global_position.distance_to(route[0])<.6,"native supported public-road start for "+hero.char_name)
		if not check(await wait_for(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("mountain_of_knives"),120.),"actual current native Knives gate/landing mounts"):break
		var site:Dictionary=main.dungeon_campaign.sites.mountain_of_knives
		var gate:Node3D=site.surface.get_node("Threshold")
		var points:Array=route.slice(0,-2)
		points.append(gate.to_global(Vector3(0,0,1.3)))
		var ok:=await local_walk(hero,points.slice(0,cut),.32)
		check(ok,"actual "+hero.char_name+" public-road native source route")
		if not ok:
			print("KNIVES ROUTE STOP ",hero.char_name," actual=",hero.global_position," floor=",hero.is_on_floor()," velocity=",hero.velocity," death=",hero.death_active," meta=",hero.get_meta_list());break
		ok=await local_walk(hero,points.slice(cut),.14)
		check(ok and POLICY.in_front(gate,hero,site.row.aperture),"actual "+hero.char_name+" native original stair/corner aperture")
		if not ok:break
		# Move finished test body away via original ordinary checkpoint
		# (same registered checkpoint, no new checkpoint or reward).
		hero.respawn();await frames(8)
	print("KNIVES CURRENT ROUTE RESULT ",pass_count,"/",pass_count+fail_count)
	main.queue_free();await process_frame;quit(int(fail_count>0))
