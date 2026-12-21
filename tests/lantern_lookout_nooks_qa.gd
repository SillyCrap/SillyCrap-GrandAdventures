extends SceneTree
## Focused solid layout and asset check. The normal player walk remains in
## tests/run_tests.gd:test_the_lower_street_and_the_valley_city.
func _initialize()->void:run.call_deferred()

func run()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	var town=load("res://scripts/town_ext.gd").new()
	stage.add_child(town)
	town._lookout()
	var n:Node3D=load("res://scripts/props/lantern_lookout_nooks.gd").install(town)
	await physics_frame
	await physics_frame
	var space:=stage.get_world_3d().direct_space_state
	for x in [-2.,0.,2.]:
		var probe:=PhysicsRayQueryParameters3D.create(Vector3(x,.6,56.0),Vector3(x,.6,61.18))
		if not space.intersect_ray(probe).is_empty():
			printerr("Lantern Town lookout approach narrowed at x=",x)
			quit(1)
			return
		var guard:=PhysicsRayQueryParameters3D.create(Vector3(x,.6,61.1),Vector3(x,.6,62.2))
		if space.intersect_ray(guard).is_empty():
			printerr("Lantern Town lookout rail missing at x=",x)
			quit(1)
			return
	for i in 2:
		var bench:=n.get_node("LookoutBench"+str(i+1)) as StaticBody3D
		var flag:=n.get_node("PinnedWoolFlag"+str(i+1)) as MeshInstance3D
		var shape:BoxShape3D=bench.get_child(0).shape
		if absf(bench.position.y-shape.size.y*.5)>.025 or flag.mesh==null:
			printerr("Unseated bench or missing woven flag ",i)
			quit(1)
			return
		var packed:=flag.mesh.surface_get_arrays(0)
		var uvs:PackedVector2Array=packed[Mesh.ARRAY_TEX_UV]
		if not uvs.has(Vector2.ZERO) or not uvs.has(Vector2(1,1)):
			printerr("Lookout flag is missing its pinned weave mesh")
			quit(1)
			return
		var from:=bench.position+Vector3.UP*1.8
		var ray:=PhysicsRayQueryParameters3D.create(from,bench.position)
		if (space.intersect_ray(ray)).get("collider")!=bench:
			printerr("Lookout bench has no seat collision ",i)
			quit(1)
			return
	print("LANTERN LOOKOUT NOOKS PASS: two seated benches, pinned wool, three open approaches, three intact guard rays")
	stage.queue_free()
	await process_frame
	quit()
