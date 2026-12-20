extends "res://tests/terrain_placement_rollout_qa.gd"
## Compatibility repro for the reported entrance layer: walk the visible bend
## both ways and use the actual rendered triangles along center and shoulder sightlines.

const VISUAL_BRANCHES := ["ContinuousBeeCaveTunnel", "HoneySeamHeadwall"]
const HEIGHT := 1.62

func run()->void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing():await process_frame
	game.start(0)
	game.join(2,0)
	for i in 10:await physics_frame
	var tunnel:=game.find_child(VISUAL_BRANCHES[0],true,false) as Node3D
	if not tunnel:
		quit(2)
		return
	var source=load("res://scripts/bee_cave_passage.gd")
	var route:PackedVector3Array=source.centerline()
	var heroes:=[game.player(1).pet,game.player(2).pet]
	var groups:Array[MeshInstance3D]=[]
	for label:String in VISUAL_BRANCHES:
		var branch:=game.find_child(label,true,false)
		if branch==null:continue
		for node:Node in branch.find_children("*","MeshInstance3D",true,false):
			var piece:=node as MeshInstance3D
			if piece.is_visible_in_tree() and piece.mesh!=null:
				groups.append(piece)
	if groups.is_empty():
		quit(3)
		return
	for i in 2:
		var hero:CharacterBody3D=heroes[i]
		place(heroes[1-i],Vector3(1,.15,8))
		place(hero,route[0]+Vector3(0,.08,.75))
		for k in 10:await physics_frame
		for station in range(1,5):
			var a:=route[station-1]
			var b:=route[station]
			if not await walk(hero,Vector2(b.x,b.z),"Hive first bend "+hero.get("char_name")):
				quit(4)
				return
			var cam:Camera3D=game.player(i+1).cam.cam
			var horizontal:Vector3=(b-a).slide(Vector3.UP).normalized()
			var across:=horizontal.cross(Vector3.UP)
			for offset:float in [-.58,0.0,.58]:
				if obstructed(groups,cam.cull_mask,a+Vector3.UP*HEIGHT+across*offset,b+Vector3.UP*HEIGHT+across*offset):
					quit(5)
					return
		for station in range(3,-1,-1):
			var b:=route[station]
			if not await walk(hero,Vector2(b.x,b.z),"Hive return "+hero.get("char_name")):
				quit(6)
				return
		print("BEE THRESHOLD PASS ",hero.get("char_name"),": walked both ways; 12 rendered-shell eye lines clear")
	game.queue_free()
	await process_frame
	quit(0)


func obstructed(groups:Array[MeshInstance3D],mask:int,start:Vector3,end:Vector3)->bool:
	for mesh:MeshInstance3D in groups:
		if (mesh.layers & mask)==0:continue
		# The intentional additive daylight volume has no opacity/depth block.
		# Keep its actual fissure rock in the test.
		if mesh.name==&"SoftDaylightShaft":
			var beam:=mesh.material_override as ShaderMaterial
			if beam and "blend_add" in beam.shader.code and "depth_draw_never" in beam.shader.code:
				continue
		var xf:=mesh.global_transform.affine_inverse()
		var a:=xf*start
		var b:=xf*end
		var faces:=mesh.mesh.get_faces()
		for i in range(0,faces.size(),3):
			if Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2])!=null:
				print("BEE THRESHOLD VISUAL INTERSECTION ",mesh.get_path()," between ",start," and ",end)
				return true
	return false
