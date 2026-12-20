extends SceneTree

func _initialize() -> void: run.call_deferred()
func run() -> void:
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	game.set("force_mobile_budget",true)
	root.add_child(game);current_scene=game
	while game.pause==null or not game.is_processing(): await process_frame
	game.start(0,0)
	for i in 6: await physics_frame
	var level:Node3D=game.get("level")
	var terrain:Node3D=level.get("terrain")
	var patch:Node=level.get_node_or_null("SummitShoulderPowder")
	if patch==null:
		printerr("Summit shoulder never bound");quit(1);return
	var tex: Image=patch.powder.image
	if tex.get_size()!=Vector2i(136,192) or patch.painted_cells.is_empty() or patch.painted_cells.size()>4:
		printerr("Unexpected terrain scope ",patch.painted_cells.size()," ",tex.get_size());quit(2);return
	if not patch.find_children("*","CollisionObject3D",true,false).is_empty() or not patch.find_children("*","MeshInstance3D",true,false).is_empty():
		printerr("Powder added geometry or collision");quit(3);return
	if game.player(2)==null: game.join(2,101)
	for i in 4: await physics_frame
	for slot in [1,2]:
		var p:CharacterBody3D=game.player(slot).pet
		var other:CharacterBody3D=game.player(3-slot).pet
		other.frozen=true;other.global_position=Vector3(-6,13.17,-182)
		var offset:=1.92 if slot==1 else -1.92
		var start:=lane(-205.0,offset)
		p.global_position=Vector3(start.x,terrain.ground_y(start.x,start.y)+.12,start.y)
		p.velocity=Vector3.ZERO;p.frozen=false
		for i in 8: await physics_frame
		for z in [-207.,-210.,-214.,-217.,-219.]:
			if not await walk(p,lane(z,offset)):
				printerr("Shoulder walking failed, seat ",slot," ",p.global_position," at z ",z);quit(4);return
		var pressed:=west_east_mass(patch,offset>0)
		if pressed<8.:
			printerr("Real hoof input never made tracks on seat ",slot," ",pressed);quit(5);return
		print("UPHILL SHOULDER P",slot," PASS ordinary walking, weight ",pressed)
	var clean_before:=mid_mass(patch)
	if clean_before>.025:
		printerr("Track atlas reached swept center ",clean_before);quit(6);return
	var host:CharacterBody3D=game.player(1).pet
	var friend_:CharacterBody3D=game.player(2).pet
	friend_.frozen=true
	var lead:=lane(-203.8,0.)
	host.global_position=Vector3(lead.x,terrain.ground_y(lead.x,lead.y)+.12,lead.y);host.velocity=Vector3.ZERO;host.frozen=false
	for i in 8: await physics_frame
	if not await walk(host,lane(-219.,0.)) or not await walk(host,lane(-205.,0.)) or mid_mass(patch)>.025:
		printerr("Swept center imprinted or through-route not clear");quit(7);return
	print("UPHILL SWEPT CENTRE PASS no tracks, walked both directions, ",patch.painted_cells.size()," existing opaque terrain cell(s)")
	var output:=OS.get_environment("SUMMIT_QA_PROOF")
	if not output.is_empty() and DirAccess.dir_exists_absolute(output):
		tex.save_png(output.path_join("verified-tracks.png"))
		save_scene_slice(terrain,output)
	var before:=west_east_mass(patch,true)+west_east_mass(patch,false)
	host.frozen=true
	for i in 90:
		level.snow_ground.fill=.56
		await process_frame
	var after:=west_east_mass(patch,true)+west_east_mass(patch,false)
	if after>=before*.4:
		printerr("Tracks did not refill ",before," → ",after);quit(8);return
	print("UPHILL RE-FILL PASS ",before," → ",after," via existing weather/atlas")
	quit()

func lane(z:float,off:float)->Vector2:
	return Vector2((-z-191.)*(14./41.)+off,z)

func west_east_mass(patch:Node,east:bool)->float:
	var result := 0.
	var tex: Image=patch.powder.image
	for y in tex.get_height():
		var z:float=patch.powder.bounds.position.y+y*.125
		var c:=lane(z,0.).x
		for x in tex.get_width():
			var w:float=patch.powder.bounds.position.x+x*.125-c
			if (east and w>1.15) or (not east and w< -1.15): result += tex.get_pixel(x,y).r
	return result

func mid_mass(patch:Node)->float:
	var result := 0.
	var tex: Image=patch.powder.image
	for y in tex.get_height():
		var z:float=patch.powder.bounds.position.y+y*.125
		var c:=lane(z,0.).x
		for x in tex.get_width():
			var w:float=patch.powder.bounds.position.x+x*.125-c
			if absf(w)<.61: result += tex.get_pixel(x,y).r
	return result

func save_scene_slice(terrain:Node3D,output:String)->void:
	# Optional evidence only. The store path never ships in project code.
	var stage:=Node3D.new()
	var local:=Node3D.new();local.name="TerrainSurfaceCells";stage.add_child(local);local.owner=stage
	for m in terrain.get_node("TerrainSurfaceCells").get_children():
		if not AABB(Vector3(-6,-10,-243),Vector3(25,59,51)).intersects(m.transform*m.get_aabb()): continue
		var n:=MeshInstance3D.new()
		n.mesh=m.mesh
		n.material_override=terrain.call("land_material")
		n.transform=m.transform
		local.add_child(n);n.owner=stage
	var bundle:=PackedScene.new();bundle.pack(stage)
	ResourceSaver.save(bundle,output.path_join("summit_powder_stage_tmp.scn"))
	stage.free()

func walk(p:CharacterBody3D,dest:Vector2)->bool:
	for i in 360:
		await physics_frame
		var v:=dest-Vector2(p.position.x,p.position.z)
		if v.length()<.21:
			p.set("forced",{"move":Vector3.ZERO})
			return p.is_on_floor()
		var aim:=v.normalized()*clampf(v.length()*.58,.31,.77)
		p.set("forced",{"move":Vector3(aim.x,0.,aim.y)})
	p.set("forced",{"move":Vector3.ZERO})
	return false
