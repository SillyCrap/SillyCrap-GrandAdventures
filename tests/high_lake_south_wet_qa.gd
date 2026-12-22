extends SceneTree
## Actual Main probes: real mountain roof, lining collision, side shoulders,
## preserved paving, and wet atmosphere. Full walk uses market_south_link QA.
const PLAN:=preload("res://scripts/high_lake_south_wet_plan.gd")
var pass_count:=0
var fail_count:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	print("PASS " if ok else "FAIL ",label)
	if ok:pass_count+=1
	else:fail_count+=1

func run()->void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1)
	for i in 10:await physics_frame
	var shops=game.level.high.get_node("HighLakeAdventure/HighLakeSnowJungleShops")
	var passage=shops.get_node("HighLakeSouthWetPassage")
	var world:PhysicsDirectSpaceState3D=game.level.get_world_3d().direct_space_state
	var bore=load("res://scripts/jade_bores.gd")
	var line:PackedVector3Array=bore.line(PLAN.KNOTS)
	var roofs:=0;var air:=0;var walls:=0;var crowns:=0;var shores:=0;var floor:=0;var sampled:=0
	for i in range(2,line.size()-2):
		var p:Vector3=line[i]
		var dir:Vector3=(line[i+1]-line[i-1]).slide(Vector3.UP).normalized()
		var side:Vector3=dir.cross(Vector3.UP)
		var overhead:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*24.,p+Vector3.UP*4.15,1))
		if not overhead.is_empty() and String(overhead.collider.name) in ["Ground","RockAroundMine"]:roofs+=1
		if bore.contains(p+Vector3.UP*1.5,false) and not bore.contains(p+Vector3.UP*4.5,false):air+=1
		for s:float in [-1.,1.]:
			var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.25,p+Vector3.UP*1.25+side*s*3.4,1))
			if not hit.is_empty() and String(hit.collider.name)=="VaultWallAndCeiling" and hit.position.distance_to(p+Vector3.UP*1.25)>1.65:walls+=1
			var edge:=p+side*s*1.8
			var foot:=world.intersect_ray(PhysicsRayQueryParameters3D.create(edge+Vector3.UP*.85,edge-Vector3.UP*.6,1))
			if not foot.is_empty() and absf(foot.position.y-edge.y)<.45:shores+=1
		var top:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.4,p+Vector3.UP*4.05,1))
		if not top.is_empty() and String(top.collider.name)=="VaultWallAndCeiling" and top.position.y-p.y>3.1:crowns+=1
		var down:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.9,p-Vector3.UP*.6,1))
		if not down.is_empty() and absf(down.position.y-p.y)<.43:floor+=1
		sampled+=1
	check(roofs==sampled and air==sampled,"solid real mountain overhead along every interior sample; sheltered cave weather stays inside")
	check(walls==sampled*2 and crowns==sampled,"both visible rock walls and vault crown have real collision")
	check(shores==sampled*2 and floor==sampled,"wet rock shoulders are grounded and central paving remains walkable")
	check(passage.get_meta("drip_count",0)>=2 and passage.get_meta("route_length_m",0)>18.0 and passage.has_node("WetTunnelPaving") and shops.get_meta("priced_counter_count",0)==12,"wet paving, drips and all twelve working shop counters remain present")
	print("WET ENTRANCE ",pass_count,"/",pass_count+fail_count," roof ",roofs,"/",sampled," walls ",walls,"/",sampled*2," crowns ",crowns," shoulders ",shores,"/",sampled*2," central floor ",floor)
	quit(0 if fail_count==0 else 1)
