extends SceneTree
## Inspect the watercourse in the shipped mountain heightfield, not a flat scene.
func _initialize()->void:call_deferred("run")

func require(ok: bool, detail: String)->bool:
	if not ok:
		printerr("CARL MELTWATER FAIL: ",detail)
		quit(1)
	return ok

func run()->void:
	var game=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	for i in 500:
		if game.pause!=null and game.is_processing():break
		await process_frame
	var terrace:=game.find_child("CarlQuietTerrace",true,false) as Node3D
	if not require(terrace!=null,"real Wind-Bell terrace missing"):return
	var race=terrace.get_node_or_null("CarlMeltwater")
	if not require(race!=null and race.samples.size()==26,"source to outlet route rejected by grade check"):return
	var guards:=0
	for node in get_nodes_in_group("quiet_terrace_guard"):
		if terrace.is_ancestor_of(node):guards+=1
	if not require(guards==7 and race.find_children("*","CollisionObject3D",true,false).is_empty(),"path or rail collisions changed"):return
	var high=terrace.get("_high")
	var water: PackedVector3Array = race.samples
	var lowest_edge:=INF
	for i in water.size():
		var p:=water[i]
		var floor_y:float=high.land_face_y(p.x,p.z)
		lowest_edge=minf(lowest_edge,p.y-floor_y)
		if i>0 and not require(p.y<=water[i-1].y+.006,"reverse grade at %d"%i):return
		if not require(p.y-floor_y<.19,"floating water at %d"%i):return
	if not require(lowest_edge>-.005 and water[0].y-water[-1].y>.30,"no measurable water fall"):return
	var flowing := race.get_node("FlowingRace") as MeshInstance3D
	var verts: PackedVector3Array=flowing.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in verts:
		if not require(absf(p.z+454.35)>=.91,"visible water on old planked board"):return
	print("CARL MELTWATER PASS: ",water.size()," grade samples, fall ",water[0].y-water[-1].y," m, ",guards," old guards intact; no new collision")
	quit()
