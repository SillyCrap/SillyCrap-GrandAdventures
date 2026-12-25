extends SceneTree
## Native scope fixture, uses real production SKIN.show via the candidate.
## Synthetic geometry, NOT the assembled game or authored hut route.

const STREAM := preload("res://scripts/land/cell_stream.gd")
const SKIN := preload("res://scripts/land/skin.gd")
var checks := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error("FAIL " + label)
	else:
		print("PASS " + label)

func plane(x0: float, x1: float, y0: float, y1: float, refined: bool) -> ArrayMesh:
	var v := PackedVector3Array()
	var indices := PackedInt32Array()
	var n := 4 if refined else 1
	for i in range(n + 1):
		var t := float(i) / n
		v.append(Vector3(lerpf(x0,x1,t), lerpf(y0,y1,t),0.0))
		v.append(Vector3(lerpf(x0,x1,t), lerpf(y0,y1,t),10.0))
		if i == n: break
		var k := i * 2
		indices.append_array([k,k+2,k+1,k+2,k+3,k+1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func pair(x0: float, x1: float, y0: float, y1: float) -> Array:
	return [plane(x0,x1,y0,y1,true),plane(x0,x1,y0,y1,false)]

func probes(x: float) -> Array:
	return [[Vector3(x,15,5),Vector3(x,-10,5)]]

func hit_at(node: Node3D, x: float) -> Dictionary:
	return node.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,15,5),Vector3(x,-10,5)))

func _run() -> void:
	var pairs := [pair(0,10,0,2),pair(10,20,2,4),pair(100,110,7,9)]
	var skin := StandardMaterial3D.new()
	var stream := STREAM.new()
	root.add_child(stream)
	if not STREAM.OPT_IN in OS.get_cmdline_user_args():
		check(not stream.configure("fixture",pairs,skin,10.0), "default OFF")
		check(stream.get_child_count() == 0, "no cells without opt-in")
		stream.queue_free()
		quit(failed)
		return
	check(stream.configure("fixture",pairs,skin,10.0), "opt-in manifest")
	check(stream.get_child_count() == 0, "manifest creates no visual or physics nodes")
	var same := STREAM.new()
	check(same.configure("fixture",pairs,skin,10.0) and same.ids() == stream.ids(),"stable original bake spatial IDs")
	same.free()
	var invalid := STREAM.new()
	check(not invalid.configure("fixture",pairs,skin,10.0,PackedStringArray(["a","a","b"])), "duplicate explicit keys rejected")
	check(invalid.configure("fixture",pairs,skin,10.0,PackedStringArray(["0,0","1,0","10,0"])), "explicit stable grid keys accepted")
	invalid.free()
	var ids_ := stream.ids()
	check(ids_.size() == 3,"three compact pairs")
	check(stream.interested(Vector3(10,2,5),0).size() == 2,"inclusive shared seam")
	check(stream.interested(Vector3(5,1,5),2) == PackedStringArray([ids_[0]]),"near interest only")
	check(not stream.publish("absent"),"unmapped ID rejected")
	check(stream.publish(ids_[0]),"attach real first cell")
	check(not stream.publish(ids_[0]) and stream.get_child_count() == 1,"no duplicate build")
	check(stream.state(ids_[0]) == STREAM.CellState.ATTACHED and not stream.can_arrive(Vector3(5,1,5)),"attach not ready")
	check(not stream.certify(ids_[0],probes(5)),"same-frame certification rejected")
	await physics_frame
	await physics_frame
	await physics_frame
	var hit := hit_at(stream,5)
	check(not hit.is_empty() and absf(float(hit.position.y)-1.0) < 0.001,"actual first-cell shape collision")
	check(hit_at(stream,15).is_empty() and hit_at(stream,105).is_empty(),"unrequested ground physically absent")
	check(not stream.certify(ids_[0],[]) and not stream.certify(ids_[0],probes(50)),"empty or wrong ray certification rejected")
	check(stream.certify(ids_[0],probes(5)) and stream.can_arrive(Vector3(5,1,5)),"actual collision-ready entry")
	check(not stream.can_arrive(Vector3(10,2,5)) and not stream.can_arrive(Vector3(105,8,5)),"unready seam and far arrival denied")
	# The original full-build path is exact SKIN.show() on a detached root.
	var ref_root := Node3D.new()
	var ref_body := StaticBody3D.new()
	ref_root.add_child(ref_body)
	SKIN.show(ref_root,ref_body,pairs[0],skin,10.0)
	var first := stream.get_child(0)
	var actual_body := first.get_child(0)
	check(first.get_child(1).mesh == ref_root.get_child(1).mesh and first.get_child(2).mesh == ref_root.get_child(2).mesh, "original near/plain mesh references retained")
	check(actual_body.get_child(0).shape.get_faces() == ref_body.get_child(0).shape.get_faces(),"exact original concave face array")
	check(first.get_child(1).material_override == skin and first.get_child(2).material_override == skin,"material references preserved")
	check(first.get_child(1).visibility_range_end == ref_root.get_child(1).visibility_range_end and first.get_child(2).visibility_range_begin == ref_root.get_child(2).visibility_range_begin,"original LOD threshold retained")
	ref_root.free()
	check(stream.publish(ids_[1]),"prefetch adjacent cell")
	check(not stream.can_arrive(Vector3(15,3,5)),"prefetch not yet ready")
	await physics_frame
	await physics_frame
	await physics_frame
	check(stream.certify(ids_[1],probes(15)) and stream.can_arrive(Vector3(10,2,5)),"both seam providers now certified")
	var walk_ok := true
	for i in range(1,40):
		var x := i * 0.5
		var across := hit_at(stream,x)
		if across.is_empty() or absf(float(across.position.y)-x*0.2) > 0.001 or not stream.can_arrive(Vector3(x,x*0.2,5)):
			walk_ok = false
	check(walk_ok,"39 actual ray-checked continuous route samples across both cells")
	# Drive a real CharacterBody3D capsule across the cell seam. This covers
	# native movement/ground collision, not only a sequence of ray queries.
	var walker := CharacterBody3D.new()
	walker.collision_layer = 2
	walker.collision_mask = 1
	walker.floor_snap_length = 0.4
	var foot := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.22
	capsule.height = 0.8
	foot.shape = capsule
	walker.add_child(foot)
	walker.position = Vector3(1,0.66,5)
	root.add_child(walker)
	var grounded := 0
	for step in 180:
		await physics_frame
		walker.velocity.x = 6.0
		walker.velocity.y -= 0.25
		walker.move_and_slide()
		if walker.is_on_floor():
			grounded += 1
		if walker.position.x > 18.0:
			break
	check(walker.position.x > 18.0 and walker.position.x < 20.0 and grounded > 150 and absf(walker.position.y - (walker.position.x*0.2+0.4)) < 0.12,"real capsule walks across streamed seam without falling")
	walker.queue_free()
	check(stream.get_child_count() == 2 and hit_at(stream,105).is_empty(),"far world still not constructed")
	check(stream.publish(ids_[2]),"publish future far destination")
	await physics_frame
	await physics_frame
	await physics_frame
	check(stream.certify(ids_[2],probes(105)) and stream.can_arrive(Vector3(105,8,5)),"far actual collision-certified")
	check(not hit_at(stream,105).is_empty() and absf(float(hit_at(stream,105).position.y)-8.0) < 0.001,"far surface exact height")
	check(stream.can_arrive(Vector3(5,1,5)) and stream.can_arrive(Vector3(105,8,5)),"old and new providers stay resident")
	check(not stream.can_arrive(Vector3(50,0,5)) and not stream.can_arrive(Vector3(5,1,5),PackedStringArray(["missing"])),"unknown route or dependency denied")
	stream.get_child(2).get_node("Ground").queue_free()
	check(not stream.can_arrive(Vector3(105,8,5)), "invalidating a certified body blocks arrival")
	print("CELL STREAM SCOPE: %d/%d passed" % [checks-failed,checks])
	stream.queue_free()
	quit(failed)
