extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var p := preload("./honey_patrol_station.gd").new()
	p.patrol_loop_preview=true
	root.add_child(p)
	var loop = p.get_node("SnowPatrolLoop")
	var board := p.get_node("TwoSpoonsPosterBoard")
	var art: Texture2D = board.get_node("OriginalArtwork").material_override.albedo_texture
	print("POSTER ",art.get_size()," lamps=",board.find_children("*","SpotLight3D",true,false).size())
	var hidden := p.get_node("KarlsonWantedNotice")
	var rip: MeshInstance3D = hidden.get_node("KarlsonPhotoTornCorner")
	var paper:Texture2D = rip.material_override.albedo_texture
	print("KARLSON rear=",hidden.position.z," tear triangles=",rip.mesh.surface_get_array_len(0)/3," image=",paper.get_size())
	var events: Array[String] = []
	loop.beat_changed.connect(func(v:String): events.append(v))
	var flattened := false
	for i in 2460:
		await process_frame
		if loop.beat=="snowman_flat":
			flattened = flattened or p.snowman.scale.y < 0.15
	var expected: Array[String]=["approach","snowman_flat","honey_stop","look_around","kids_rebuild","approach","snowman_flat","honey_stop","look_around","kids_rebuild","approach"]
	var safe := true
	for kid in loop.kids:
		safe = safe and absf(kid.position.x-loop.PASS_X)>1.0
	print("PATROL LOOP events=",events," staged_cast=",loop.kids.size()," mule=",is_instance_valid(loop.mule)," cop=",is_instance_valid(loop.officer)," safe=",safe," crushed=",flattened)
	quit(0 if hidden.position.z < -1.5 and rip.mesh.surface_get_array_len(0)>6 and art.get_size() == Vector2(900,1200) and board.find_children("*","SpotLight3D",true,false).size()==2 and events.slice(0,expected.size())==expected and loop.kids.size()==2 and safe and flattened else 3)
