extends RefCounted
## Explicit headless-only packaged release diagnostic; never opens, creates,
## activates or writes an adventure/save. Production path does not load this.
const GATE=preload("res://scripts/land/cache/package_cache.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const CONTEXT=preload("res://scripts/land/cache/region_cache_context.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const MAKER=preload("res://scripts/buildings/building_maker.gd")
var total:=0
var bad:=0
func check(ok:bool,label:String):
	total+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func _visit(node:Node,roots:Array,admitted:Array):
	if node.has_meta("land"):roots.append(node)
	if node.has_meta("region_cache_geometry") or node.has_meta("region_cache_scatter"):admitted.append(node)
	for child in node.get_children():_visit(child,roots,admitted)
func run(main:Node):
	var tree=main.get_tree()
	for i in 20:await tree.physics_frame
	var gate=GATE.shared(FINE.lite,FINE.plain_materials(),FINE.handheld)
	check(OS.has_feature("template") and not OS.is_debug_build(),"official non-debug exported runtime")
	check(GATE.requested() and gate!=null,"automatic embedded exact package gate")
	check(is_instance_valid(main.level) and main.level.is_inside_tree() and is_instance_valid(main.pause) and main.state==0 and not main.loaded,"actual registered title/world without save activation")
	if gate==null or not is_instance_valid(main.level):
		print("SHIPPED_CACHE_SMOKE ",total-bad,"/",total);tree.quit(1);return
	var level=main.level
	var roots:Array=[];var admitted:Array=[]
	_visit(level,roots,admitted)
	var pieces=CONTEXT.new().REGIONS
	for region in pieces:
		var piece=load(pieces[region])
		var match_=roots.filter(func(n):return is_same(n.get_meta("land"),piece._land))
		check(match_.size()==1 and match_[0].has_meta("region_cache_geometry") and match_[0].has_meta("region_cache_scatter"),"actual registered exact geometry/scatter "+region)
	check(admitted.size()==pieces.size(),"only the six approved live Works roots admitted")
	var stats=BAKE.stats()
	var building_count:=0
	for path in gate._manifest.artifacts:
		if str(path).begins_with("buildings/"):building_count+=1
	print("SHIPPED_BUILDING_STATS ",JSON.stringify(stats)," expected_records=",building_count," actual_distinct_maker_keys=",MAKER._kept.size())
	check(building_count>0 and stats.hits==building_count and stats.misses==0 and stats.writes==0 and stats.source_ms==0.0,"all exact standard building packs admitted; no source scan or writes")
	var roads={
		"lantern":[Vector2(0,20),Vector2(0,30),Vector2(0,42)],
		"jade":[Vector2(-84.4,-65),Vector2(-84.4,-70),Vector2(-84.4,-74)],
		"bog":[Vector2(-150,-80),Vector2(-150,-95),Vector2(-153,-110)],
		"farm":[Vector2(47.4,27.4),Vector2(60.2,30.2),Vector2(62,39)],
		"dock":[Vector2(52.5,-45.8),Vector2(52.6,-49),Vector2(53.2,-52.6)],
		"stump":[Vector2(-258,-13),Vector2(-246,-24),Vector2(-239,-36)]}
	var space=level.get_world_3d().direct_space_state
	for region in roads:
		var piece=load(pieces[region])
		for at in roads[region]:
			var y:float=piece.ground_y(at.x,at.y)
			var ray=PhysicsRayQueryParameters3D.create(Vector3(at.x,y+2.5,at.y),Vector3(at.x,y-2.5,at.y),1)
			var hit=space.intersect_ray(ray)
			print("SHIPPED_ROUTE_RAY ",region," ",at," plan_y=",y," hit=",hit.get("position",Vector3.INF))
			check(not hit.is_empty() and absf(hit.position.y-y)<2.5,"registered native route "+region+" "+str(at))
	var lantern=load(pieces.lantern);var jade=load(pieces.jade);var bog=load(pieces.bog)
	check(is_finite(lantern.water_y(Vector2(31,5))) and lantern._land.rivers.size()==3 and jade._land.rivers.size()==1 and bog._land.lakes.size()==1,"live analytic river/lake topology")
	var honey=load("res://scripts/liquid/liquid.gd").under(Vector3(-193,bog.HONEY-0.1,-94))
	check(not honey.is_empty() and honey[0]=="honey" and is_equal_approx(float(honey[1]),bog.HONEY),"actual live honey registration")
	var net=level.passenger_network
	check(is_instance_valid(net) and net.ferries.size()==2 and net.saddles.size()==4 and net.landings.size()==4,"actual attached ferry registration")
	if is_instance_valid(net):
		for ferry in net.ferries:
			check(ferry.is_inside_tree() and ferry.main==main and ferry.is_physics_processing(),"actual attached ferry "+ferry.name)
			for i in 4:check(ferry.dock_saddle(i).is_finite() and ferry.dock_landing(i).is_finite(),"finite actual ferry landing "+str(i))
	print("SHIPPED_CACHE_SMOKE ",total-bad,"/",total)
	tree.quit(int(bad>0))
