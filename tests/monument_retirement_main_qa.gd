extends SceneTree
## Real Main / Level native complete map test, no graphical/render overrides.
var main
var good:=0
var bad:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func run()->void:
	main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);current_scene=main
	var end:=Time.get_ticks_msec()+240000
	while Time.get_ticks_msec()<end:
		if is_instance_valid(main.level) and main.level.is_inside_tree() and main.level.campfires.size()>20 and is_instance_valid(main.stiffles):break
		await process_frame
	if not is_instance_valid(main.level) or not main.level.is_inside_tree() or not is_instance_valid(main.stiffles):
		printerr("Actual Main did not finish assembling Level")
		quit(2);return
	main.start(0)
	for i in 10:await physics_frame
	var lv=main.level
	check(main.is_playing() and main.players.size()==1,"actual fresh Main start, native controlled seat")
	check(lv.town.is_inside_tree() and lv.town.statues.is_empty(),"actual mounted Lantern Town has no retired character monuments")
	check(lv.town.find_children("Statue_*","Node3D",true,false).is_empty(),"actual town has no monument-only trees")
	check(lv.town.made.size()==35 and lv.town.houses().size()==16 and lv.town.pots.size()==18,"all original authored town placement, 16 houses and 18 pots")
	check(is_instance_valid(lv.town.sky) and is_instance_valid(lv.town.flock) and is_instance_valid(lv.town.snowman),"actual sky, flock and snowman remain active")
	check(lv.find_children("GuruStatue","StaticBody3D",true,false).is_empty(),"duplicate terrace statue and collider absent globally")
	check(is_instance_valid(lv.goat_shrine) and is_instance_valid(lv.goat_shrine.statue) and lv.goat_shrine.statue.is_inside_tree(),"original Goat Shrine worshipper-facing altar anchor remains")
	var exact_gurus:Array=[]
	for n:Node3D in lv.find_children("*","Node3D",true,false):
		if n.scene_file_path=="res://assets/models/props/stiffles_guru.glb":exact_gurus.append(n)
	# Monk Forest is a streamed part of Three Lantern City. A remote spawn
	# must not instantiate the sole sculpture before actual city residency.
	var city=lv.high.get_node_or_null("Three Lantern City")
	var keeper=city.meditation_guru if is_instance_valid(city) else null
	var resident:bool=is_instance_valid(city) and city.is_resident()
	check(is_instance_valid(city) and ((resident and is_instance_valid(keeper) and keeper.is_inside_tree() and keeper.get_parent()==city.get_node_or_null("StifflesMonkForest")) or (not resident and not is_instance_valid(keeper))),"Monk Forest sole keeper honors actual city residency")
	check((resident and exact_gurus.size()==1 and is_instance_valid(keeper) and keeper.is_ancestor_of(exact_gurus[0])) or (not resident and exact_gurus.is_empty()),"authentic guru only in resident Monk Forest, never duplicate")
	check(lv.goat_shrine.statue.get_node_or_null("OfferingAltarTray")!=null and lv.goat_shrine.statue.get_node_or_null("OfferingAltarCollision")!=null,"original shrine anchor now visible low altar, not statue volume")
	check(lv.goat_shrine.offerings.size()==3 and is_instance_valid(lv.goat_shrine.crossing) and is_instance_valid(lv.goat_shrine.temple),"three original honey offers now at real old temple and crossing")
	check(is_instance_valid(lv.hollow) and lv.hollow.statues.size()>=3,"Medusa petrified story victims untouched")
	var cp=lv.get_node_or_null("GoatShrineSummitFire")
	var migration=load("res://scripts/world/goat_shrine_checkpoint_migration.gd")
	var game=root.get_node("Game")
	check(is_instance_valid(cp) and cp.get_meta("checkpoint_site")=="goat_shrine" and cp.seat_pads.size()==5,"same ordinary kettle ID and five physically registered pads")
	var previous=migration.OLD_CHECKPOINT
	var old:=[previous.x,previous.y,previous.z]
	if is_instance_valid(cp):
		check(cp.checkpoint_position().distance_to(migration.NEW_CHECKPOINT)<.05,"native new kettle agrees with exact legacy migration")
		var preview=load("res://scripts/world/save_arrival_preview.gd").from_progress({"checkpoint":old,"seat_checkpoints":{"2":old,"3":old,"4":old,"5":old}},[1,2,3,4,5],game)
		check(preview.ok and preview.all_have_survey,"old shrine saved all-five-seat preview binds actual new pads")
		game.restore_checkpoints(old,{"2":old,"3":old,"4":old,"5":old})
		var match_all:=true
		for seat in range(1,6):
			match_all=match_all and game.checkpoint_for(seat).distance_to(cp.checkpoint_position())<.05 and game.checkpoint_spawn_for(seat).distance_to(cp.seat_pads[seat-1])<.02
		check(match_all,"old primary and four secondary save centers migrate to real new kettle")
		check(main.story.checkpoint_bear._last_kettle(1)==cp,"ordinary Bear retry resolves actual migrated kettle")
	var originals=load("res://scripts/world/goat_shrine_route.gd").LEGACY_HONEY
	var got:Array=[]
	for hp in lv.goat_shrine.offerings:got.append(hp.collectible_id)
	check(got==originals,"three original finite honey IDs retained exactly")
	var sites:Dictionary=lv.get_meta("honey_collectible_sites",{})
	var required:Array=game.finite_pot_ids()
	var kettles:Array=main.story.checkpoint_bear.required_ids()
	var actual_kettles:Array=lv.campfires.map(func(f):return str(f.get_meta("checkpoint_site","")))
	check(sites.size()==29 and required.size()==29 and required.all(func(id):return sites.has(id)) and kettles.size()==56 and kettles.all(func(id):return actual_kettles.has(id)),"all exact 29 original pot IDs and 56 ordinary kettle IDs: 85 unchanged")
	var congr:Array=main.folk.all.filter(func(n):return n.role=="goat" and n.extra.has("faces"))
	check(congr.size()==6 and congr.all(func(n):return n.global_position.distance_to(lv.goat_shrine.statue.global_position)<7. and n.extra.faces.distance_to(lv.goat_shrine.statue.global_position)<.02),"all six original altar worshippers at new shrine only")
	check(actual_kettles.count("goat_shrine")==1,"no duplicate checkpoint or old pillar kettle")
	var bridge=lv.goat_shrine.crossing.get_node("AncientRopeBridge")
	var space:=main.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var direction:Vector3=(bridge.b-bridge.a).slide(Vector3.UP).normalized()
	var across:=Vector3.UP.cross(direction)
	var floor_probes:=0;var blockers:=0
	for i in 175:
		var p:Vector3=bridge.point(float(i)/174.)
		for sx:float in [-.78,0.,.78]:
			var at:=p+across*sx
			var result=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.9,at+Vector3.DOWN*1.2,1))
			floor_probes+=1
			if result.is_empty() or result.normal.y<.76 or absf(result.position.y-p.y)>.28:blockers+=1
	check(floor_probes==525 and blockers==0,"actual assembled map has all 525 bridge floor probes clear of other landmarks")
	var saves=load("res://scripts/honey_collectible_save.gd")
	var snap:Dictionary=saves.capture(main)
	check(originals.all(func(id):return snap[saves.KEY].get(id)=="pot"),"fresh save captures the three stable shrine pot IDs")
	# This fresh test world is isolated. Restore a synthetic historical v2
	# consumed pot, then old coordinate-only list. Never write a user slot.
	saves.restore(main,{saves.KEY:{originals[0]:"taken",originals[1]:"pot",originals[2]:"pot"}})
	await process_frame
	var mid:Dictionary=saves.capture(main)
	check(mid[saves.KEY].get(originals[0])=="taken" and mid[saves.KEY].get(originals[1])=="pot" and mid[saves.KEY].get(originals[2])=="pot","old v2 saved shrine pot remains taken, other two preserved")
	var legacy:Array=mid[saves.LEGACY_KEY].filter(func(xz):return Vector2(float(xz[0]),float(xz[1])).distance_to(Vector2(-31.,-31.7))>.1)
	saves.restore(main,{saves.LEGACY_KEY:legacy});await process_frame
	var end_save:Dictionary=saves.capture(main)
	check(end_save[saves.KEY].get(originals[0])=="taken" and end_save[saves.KEY].get(originals[1])=="taken" and end_save[saves.KEY].get(originals[2])=="pot","legacy coordinate save uses original shrine identities after relocation")
	print("MONUMENT RETIREMENT ACTUAL MAIN ",good,"/",good+bad)
	main.queue_free()
	await process_frame
	quit(int(bad>0))
