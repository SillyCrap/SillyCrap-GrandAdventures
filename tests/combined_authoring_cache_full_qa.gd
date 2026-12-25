extends SceneTree
## Exact assembled Main source proof. Only test harness, no game-side instrumentation.
var CACHE
var SAVE
var LANTERN
var JADE
var BOG
var checks:=0
var bad:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String)->bool:
	checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label);return ok
func frames(n:int):
	for i in n:await physics_frame
func _visit(n:Node,land_roots:Array,admitted:Array):
	if n.has_meta("land"):land_roots.append(n)
	if n.has_meta("region_cache_geometry") or n.has_meta("region_cache_scatter"):admitted.append(n)
	for child in n.get_children():_visit(child,land_roots,admitted)
func probe(space:PhysicsDirectSpaceState3D,land,p:Vector2,label:String):
	var y:float=land.ground_y(p.x,p.y)
	var ray=PhysicsRayQueryParameters3D.create(Vector3(p.x,y+2.5,p.y),Vector3(p.x,y-2.5,p.y),1)
	var hit=space.intersect_ray(ray)
	print("ROUTE_RAY ",label," at=",p," plan_y=",y," hit=",hit.get("position",Vector3.INF))
	check(not hit.is_empty() and absf(hit.position.y-y)<2.5,"registered native route floor "+label)
func _run():
	CACHE=load("res://tools/land/region_bake_cache.gd")
	SAVE=load("res://scripts/save_game.gd")
	LANTERN=load("res://scripts/world/lantern_land.gd")
	JADE=load("res://scripts/world/jade_land.gd")
	BOG=load("res://scripts/world/bog_land.gd")
	var opt=OS.get_environment("GAD_REGION_CACHE_PROOF")=="1"
	check(not OS.get_environment("XDG_DATA_HOME").is_empty() and not FileAccess.file_exists("user://save.json"),"disposable data and no previous legacy save")
	var start=Time.get_ticks_usec()
	var main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	print("REGION_FULL_MAIN_READY_US ",Time.get_ticks_usec()-start," optin=",opt)
	await frames(20)
	var level=main.level
	_building_evidence(level)
	var land_roots:Array=[];var admitted:Array=[]
	_visit(level,land_roots,admitted)
	var identified:=0
	var expected=["lantern","jade","bog"]
	if "--expanded-regions" in OS.get_cmdline_user_args():expected.append_array(["farm","dock"])
	if "--stump-region" in OS.get_cmdline_user_args():expected.append("stump")
	for region in expected:
		var piece=load(CACHE.REGIONS[region])
		var actual=land_roots.filter(func(n):return is_same(n.get_meta("land"),piece._land))
		check(actual.size()==1,"one assembled Works for "+region)
		if actual.is_empty():continue
		var node=actual[0]
		var geom=node.has_meta("region_cache_geometry");var scatter=node.has_meta("region_cache_scatter")
		print("REGION_ADMISSION ",region," geometry=",geom," scatter=",scatter," location=",node.get_path())
		if geom or scatter:identified+=1
		check(geom==opt and scatter==opt,"explicit config parity "+region)
	check(admitted.size()==identified,"no other Works admitted")
	check(identified==(expected.size() if opt else 0),"only specified exact opt-in regions")
	var record=SAVE.create_slot("Regional cache QA")
	check(not record.is_empty(),"fresh named save")
	if not record.is_empty():check(SAVE.activate_slot(record.id),"fresh save active")
	var begin_play=Time.get_ticks_usec()
	await main._finish_title_adventure({"fresh":true,"devices":[-1,100],"host":false})
	await frames(3)
	print("REGION_FULL_PLAYING_US ",Time.get_ticks_usec()-begin_play)
	check(main.players.size()==2 and main.is_playing(),"actual fresh two-seat adventure")
	if main.players.size()!=2:quit(1);return
	var game=root.get_node("Game");var home=level.home;var fire=home.fire(level)
	check(home.indoors(main.player(1).pet.global_position) and home.indoors(main.player(2).pet.global_position),"both seats wake at actual home")
	check(game.checkpoint_for(1).is_equal_approx(fire.checkpoint_position()) and game.checkpoint_for(2).is_equal_approx(fire.checkpoint_position()),"both registered home checkpoint positions")
	check(game.checkpoint_spawn_for(1).distance_to(game.checkpoint_spawn_for(2))>1.0,"distinct seat safe pads")
	var space=level.get_world_3d().direct_space_state
	for at in [Vector2(0,20),Vector2(0,30),Vector2(0,42)]:probe(space,LANTERN,at,"Lantern "+str(at))
	for at in [Vector2(-84.4,-65),Vector2(-84.4,-70),Vector2(-84.4,-74)]:probe(space,JADE,at,"Jade "+str(at))
	for at in [Vector2(-150,-80),Vector2(-150,-95),Vector2(-153,-110)]:probe(space,BOG,at,"Bog "+str(at))
	if "--expanded-regions" in OS.get_cmdline_user_args():
		var farm=load(CACHE.REGIONS["farm"]);var dock=load(CACHE.REGIONS["dock"])
		for at in [Vector2(47.4,27.4),Vector2(60.2,30.2),Vector2(62.0,39.0)]:probe(space,farm,at,"Farm "+str(at))
		for at in [Vector2(52.5,-45.8),Vector2(52.6,-49),Vector2(53.2,-52.6)]:probe(space,dock,at,"Dock "+str(at))
	if "--stump-region" in OS.get_cmdline_user_args():
		var stump=load(CACHE.REGIONS["stump"])
		for at in [Vector2(-258,-13),Vector2(-246,-24),Vector2(-239,-36)]:probe(space,stump,at,"Stump "+str(at))
	var water=LANTERN.water_y(Vector2(31,5));print("REGION_WATER_Y ",water)
	check(is_finite(water) and LANTERN._land.rivers.size()==3 and JADE._land.rivers.size()==1 and BOG._land.lakes.size()==1,"actual live river/lake topology")
	var honey_point=Vector3(-193,BOG.HONEY-0.1,-94)
	var honey=load("res://scripts/liquid/liquid.gd").under(honey_point)
	print("REGION_HONEY_UNDER ",honey_point," result=",honey)
	check(not honey.is_empty() and honey[0]=="honey" and is_equal_approx(float(honey[1]),BOG.HONEY),"actual live honey lake registration")
	var net=level.passenger_network
	check(is_instance_valid(net) and net.ferries.size()==2 and net.saddles.size()==4 and net.landings.size()==4,"actual two-ferry/four-port network registered")
	for ferry in net.ferries:
		check(ferry.is_inside_tree() and ferry.main==main and ferry.is_physics_processing(),"actual ferry activated "+ferry.name)
		for i in 4:
			check(ferry.dock_saddle(i).is_finite() and ferry.dock_landing(i).is_finite(),"finite actual ferry landing "+str(i))
	for name_ in ["CloudDock","CloudIslandHarbor"]:
		var nodes=level.find_children(name_,"Node3D",true,false)
		var found=nodes.filter(func(n):return n.has_method("_queue_live_sounds"))
		check(found.size()==1 and found[0].has_meta("live_sounds_started"),"actual attached dock sound registration "+name_)
	print("REGION FULL MAIN QA ",checks-bad,"/",checks," optin=",opt)
	quit(0 if bad==0 else 1)


func _sha(v:Variant)->String:
	var h=HashingContext.new();h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes(v));return h.finish().hex_encode()
func _canonical_raw(v:Variant)->Variant:
	if v is Dictionary:
		var keys=v.keys();keys.sort_custom(func(a,b):return str(a)<str(b))
		var out:Array=[]
		for key in keys:out.append([key,_canonical_raw(v[key])])
		return out
	if v is Array:
		var out:Array=[]
		for x in v:out.append(_canonical_raw(x))
		return out
	return v
func _building_mesh(mesh:ArrayMesh,materials:Dictionary,bake,own_names:Dictionary)->String:
	if mesh==null:return ""
	var raw=mesh.get("_surfaces")
	if not raw is Array or raw.size()!=mesh.get_surface_count():return ""
	var h=HashingContext.new();h.start(HashingContext.HASH_SHA256)
	for i in mesh.get_surface_count():
		var desc=bake._material_descriptor(mesh.surface_get_material(i),materials)
		if desc.is_empty():return ""
		var name_=mesh.surface_get_name(i)
		if name_.begins_with("own:"):
			var stable="own:"+_sha(desc)
			own_names[name_]=stable;name_=stable
		var row=raw[i].duplicate(false)
		row.erase("material");row.erase("name")
		if not bake.pure(row):return ""
		h.update(var_to_bytes([_canonical_raw(row),name_,desc]))
	return h.finish().hex_encode()
func _building_cache_records(maker,bake)->Dictionary:
	var records:={}
	var standard=0;var skipped=0
	var keys=maker._kept.keys();keys.sort()
	for key in keys:
		if not str(key).begins_with("{"):continue
		# Non-value plan keys are outside the admitted immutable cache.
		if str(key).contains("Object(") or str(key).contains("Callable("):continue
		var plan=str_to_var(str(key))
		var built=maker._kept[key]
		if not plan is Dictionary or not built is Dictionary or not built.has_all(["near","far","doors","levels","ties","route","far_triangles"]):continue
		standard+=1
		if not bake.pure(plan):skipped+=1;continue
		var materials=maker._bake_materials(plan)
		var own_names:={}
		var near=_building_mesh(built.near,materials,bake,own_names)
		var far=_building_mesh(built.far,materials,bake,own_names)
		if near.is_empty() or far.is_empty():skipped+=1;continue
		var doors:Array=[]
		var ok=true
		for door in built.doors:
			var leaf=_building_mesh(door.mesh,materials,bake,own_names)
			if leaf.is_empty():ok=false;break
			var data=door.duplicate(false);data.erase("mesh")
			if not bake.pure(data):ok=false;break
			doors.append([leaf,data])
		if not ok:skipped+=1;continue
		var meta=built.duplicate(true)
		meta.erase("near");meta.erase("far");meta.erase("doors")
		if not bake.pure(meta):skipped+=1;continue
		for item in meta.loose:
			if str(item.get("finish","")).begins_with("own:"):
				if not own_names.has(item.finish):ok=false;break
				item.finish=own_names[item.finish]
		if not ok:skipped+=1;continue
		records[_sha(key)]=[_sha(meta),near,far,_sha(doors)]
	print("COMBINED_BUILDING_RECORD_COUNTS standard=",standard," exact=",records.size()," unsupported=",skipped," total_kept=",maker._kept.size())
	return {"records":records,"standard":standard,"unsupported":skipped}
func _placement_records(node:Node,out:Array,bake):
	if node is Node3D and node.has_meta("order") and node.has_meta("sockets") and node.has_meta("levels") and node.has_meta("triangles"):
		var data:Array=[]
		for name_ in ["order","size","sockets","levels","bore","ties","route","triangles"]:data.append(node.get_meta(name_,null))
		if bake.pure(data):
			var names:Array=[]
			var owner=node
			for i in 8:
				if not is_instance_valid(owner):break
				var n=str(owner.name)
				names.append(owner.get_class() if n.begins_with("@") else n)
				owner=owner.get_parent()
			out.append(_sha([names,node.transform,data]))
	for child in node.get_children():_placement_records(child,out,bake)
func _building_evidence(level):
	var maker=load("res://scripts/buildings/building_maker.gd")
	var bake=load("res://scripts/buildings/assembly_bake.gd")
	var stats=bake.stats()
	print("COMBINED_BUILDING_STATS ",JSON.stringify(stats))
	var writer=bake.writing();var reader=bake.reading()
	if writer or reader:print("COMBINED_BUILDING_SOURCE ",bake.source_context())
	var data=_building_cache_records(maker,bake)
	var placements:Array=[]
	_placement_records(level,placements,bake)
	placements.sort()
	data["placements"]=placements
	data["pack_writes"]=stats.writes
	print("COMBINED_BUILDING_PLACEMENTS ",placements.size()," digest=",_sha(placements))
	check(data.records.size()>0 and placements.size()>0,"actual full world standard building payloads and placements captured")
	if writer:check(stats.writes>0 and stats.hits==0,"actual full writer creates eligible immutable packs")
	elif reader:check(stats.hits>0 and stats.writes==0,"actual full reader admits building cache")
	else:check(stats.hits==0 and stats.writes==0,"actual normal full launch no building disk access")
	var ref_path="user://combined_building_reference.bin"
	if writer:
		var f=FileAccess.open(ref_path,FileAccess.WRITE)
		if not check(f!=null,"write actual full procedural reference fingerprints"):return
		f.store_var(data);f.close()
	else:
		var f=FileAccess.open(ref_path,FileAccess.READ)
		if not check(f!=null,"independent prior procedural reference present"):return
		var expected=f.get_var();f.close()
		if reader:check(stats.hits==expected.pack_writes,"all successfully written actual building packs hit in fresh reader")
		check(expected.standard==data.standard and expected.unsupported==data.unsupported,"same standard/fallback building key counts")
		var equal=0;var mismatch=0
		for key in expected.records:
			if data.records.has(key) and expected.records[key]==data.records[key]:equal+=1
			else:
				mismatch+=1;print("COMBINED_BUILDING_MISMATCH key=",key)
		check(mismatch==0 and equal==data.records.size(),"all supported standard building raw meshes/material labels/doors/body descriptors exact")
		print("COMBINED_BUILDING_MATCH ",equal,"/",expected.records.size())
		check(expected.placements==data.placements,"actual building root local placement and original plan/socket/route metadata exact")

