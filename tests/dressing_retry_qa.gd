extends SceneTree
const FIXTURE = preload("res://tests/dressing_retry_fixture.gd")
var passed := 0
var failed := 0
var scene: PackedScene
const ASSET := "res://assets/models/kit/stairs_stone2.glb"
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, label: String):
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ",label)

func _body(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	b.add_child(cs)
	root.add_child(b)
	b.position = at
	return b

func trial(cached: bool, at: Vector3, solid: String, forced := false) -> Dictionary:
	var f := FIXTURE.new()
	f.scene = scene
	f.force_fail = forced
	root.add_child(f)
	var n: Node3D = f.put_cached("stairs_stone2",at,.25, .82,solid,.02) if cached else f.put_baseline("stairs_stone2",at,.25,.82,solid,.02)
	var state := {"placed": f.placed.duplicate(), "skipped":f.skipped.duplicate(), "ground":f.ground_samples.duplicate(), "positions":f.checked_positions.duplicate(), "created":f.created, "child_count":f.get_child_count(),"transform":Transform3D.IDENTITY,"shapes":[],"visuals":[],"rays":[]}
	if n != null:
		state.transform = n.global_transform
		for mi in n.find_children("*","MeshInstance3D",true,false):
			state.visuals.append([mi.global_transform, mi.mesh, mi.mesh.get_aabb(), mi.get_active_material(0)])
		# Same physical contacts from above the final accepted piece (or ground).
		var space := root.get_world_3d().direct_space_state
		for dz in [-.2,0.,.2]:
			var a := n.global_position + Vector3(0,4,dz)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a,a-Vector3.UP*8))
			state.rays.append([hit.position,hit.normal] if hit else [])
		for cs in n.find_children("*","CollisionShape3D",true,false):
			var s = cs.shape
			state.shapes.append([cs.global_transform,s.size if s is BoxShape3D else s.get_faces()])
	f.free()
	return state

func compare(at: Vector3, solid: String, forced: bool, expect_success: bool) -> void:
	var a := trial(false,at,solid,forced)
	var b := trial(true,at,solid,forced)
	check(a.placed == b.placed and a.skipped == b.skipped, "same placed/skipped counters")
	check(a.ground == b.ground, "same ground rays before every trial")
	check(a.positions == b.positions, "same candidate offset order and fit attempts")
	check(a.transform.is_equal_approx(b.transform), "same actual chosen transform")
	check(a.shapes == b.shapes, "same exact collision shapes and transforms")
	check(a.visuals == b.visuals, "same exact imported mesh/material references and transforms")
	check(a.rays == b.rays, "same physical contact ray results")
	check(a.child_count == b.child_count and b.child_count == (1 if expect_success else 0), "same final children; no orphan rejected object")
	check(b.created <= 1 and a.created >= b.created, "one creation maximum, no extra allocations")
	print("TRIAL ",solid," ",at," attempts ",a.created," -> ",b.created," placed ",b.placed," ground ",b.ground," offsets ",b.positions)
	if forced:
		check(a.created == 9 and b.created == 1, "full nine retry case")

func timed(cached: bool, solid: String) -> int:
	var start := Time.get_ticks_usec()
	for i in 50:
		trial(cached,Vector3(0,0,12),solid,true)
	return Time.get_ticks_usec() - start
func _run() -> void:
	var production := FileAccess.get_file_as_string("res://scripts/dressing.gd")
	var fixture_source := FileAccess.get_file_as_string("res://tests/dressing_retry_fixture.gd")
	var pa := production.find("func put(")
	var pb := production.find("\n\n## The ground under",pa)
	var fa := fixture_source.find("func put_cached(")
	var fb := fixture_source.find("\nfunc _ground(",fa)
	var from_production := production.substr(pa,pb-pa).strip_edges()
	var tested := fixture_source.substr(fa,fb-fa).strip_edges().replace("func put_cached(","func put(").replace("_fixture_place(","Kit.place(self, ")
	check(pa >= 0 and pb > pa and fa >= 0 and fb > fa and tested == from_production,"exact production retry body is the tested fixture")
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	check(doc.append_from_file(ASSET,state) == OK, "exact kit asset native GLTF")
	var instance := doc.generate_scene(state)
	scene = PackedScene.new()
	check(scene.pack(instance) == OK,"native kit PackedScene")
	instance.free()
	_body(Vector3(0,-.1,0),Vector3(40,.2,40))
	_body(Vector3(0,.45,0),Vector3(.25,.9,.25))
	_body(Vector3(1.5,.45,0),Vector3(.25,.9,.25))
	await physics_frame
	await process_frame
	for kind in ["box","mesh",""]:
		compare(Vector3(0,0,0),kind,false,true)
		compare(Vector3(0,0,8),kind,false,true)
		compare(Vector3(0,0,12),kind,true,false)
		compare(Vector3(100,0,100),kind,false,false)
	for kind in ["box","mesh"]:
		var a: Array[int]=[]
		var b: Array[int]=[]
		for i in 4:
			a.append(timed(false,kind))
			b.append(timed(true,kind))
		a.sort()
		b.sort()
		print("MEDIAN ",kind," baseline ",(a[1]+a[2])/2,"us reuse ",(b[1]+b[2])/2,"us; series ",a," vs ",b)
	print("DRESSING RETRY QA ",passed,"/",passed+failed)
	quit(1 if failed else 0)
