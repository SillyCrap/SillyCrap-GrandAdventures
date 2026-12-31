extends Node
const WheelMotion = preload("res://scripts/visual/honey_wagon_wheels.gd")
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func check(ok:bool, label:String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func _run() -> void:
	var test := Node3D.new()
	get_tree().root.add_child(test)
	var kit := Kit.place(test,"honey_wagon",Vector3.ZERO,0.,4.,"box")
	check(kit!=null,"original Kit.place entry point")
	if not kit:
		get_tree().quit(1)
		return
	var original := kit.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var source := original.mesh
	var tex := original.get_active_material(0)
	print("SOURCE arrays ",source.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()," / ",source.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()," AABB ",source.get_aabb()," basis ",original.global_basis)
	var wheels := WheelMotion.configure(kit)
	check(wheels!=null,"four native separated wheel pivots configured")
	if not wheels:
		test.free()
		get_tree().quit(1)
		return
	check(WheelMotion.configure(kit)==wheels,"configure idempotent")
	var total_indices: int = original.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()
	var pivot_nodes: Array[Node3D] = wheels._pivots
	check(pivot_nodes.size()==4,"4 independent original wheels")
	for i in pivot_nodes.size():
		var m := pivot_nodes[i].get_child(0) as MeshInstance3D
		total_indices += m.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()
		check(m.get_active_material(0)==tex,"wheel %d material identical" % i)
		check(m.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV].size()>0,"wheel %d UV preserved" % i)
	check(total_indices==source.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size(),"all original triangles retained exactly")
	check(wheels.global_basis.x.normalized().dot(Vector3.LEFT)>.99,"actual source tow shaft faces wrapper forward")
	wheels.update_roll()
	kit.position.x -= .30
	wheels.update_roll()
	var angles: Array[float] = []
	for i in 4:
		var expected: float = -.30/(WheelMotion.ROLL_RADIUS[i]*wheels.global_basis.x.length())
		var actual := pivot_nodes[i].rotation.z
		angles.append(actual)
		check(absf(wrapf(actual-expected,-PI,PI))<.002,"wheel %d rolls signed travel / radius" % i)
	wheels.update_roll()
	for i in 4:
		check(is_equal_approx(pivot_nodes[i].rotation.z,angles[i]),"wheel %d parked no spin" % i)
	kit.position.x += 25.
	wheels.update_roll()
	for i in 4:
		check(is_equal_approx(pivot_nodes[i].rotation.z,angles[i]),"wheel %d warp no spin" % i)
	wheels.reset_motion()
	kit.position = Vector3.ZERO
	kit.rotation.z = -.20
	wheels.update_roll()
	var dir := -kit.global_basis.x.normalized()
	kit.position += dir*.25
	wheels.update_roll()
	for i in 4:
		var expected: float=angles[i]-.25/(WheelMotion.ROLL_RADIUS[i]*wheels.global_basis.x.length())
		check(absf(wrapf(pivot_nodes[i].rotation.z-expected,-PI,PI))<.002,"wheel %d slope travel rolls" % i)
	for i in 4:
		var pivot:Node3D=pivot_nodes[i]
		var wm:=pivot.get_child(0) as MeshInstance3D
		var points:PackedVector3Array=wm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for deg in [0.,45.,90.,135.,180.,225.,270.,315.]:
			pivot.rotation.z=deg_to_rad(deg)
			wheels._support(i)
			var low:=INF
			for pt in points:low=minf(low,(pivot.transform*(wm.transform*pt)).y)
			check(absf(low)<.0001,"wheel %d angle %d genuine rim tangent"%[i,int(deg)])
			check(absf(pivot.position.y-WheelMotion.CENTERS[i].y)<.035,"wheel %d bounded axle suspension"%i)
	var hub:=HoneyPatrol.new()
	test.add_child(hub)
	hub.set_physics_process(false)
	hub.build(null,null,null)
	check(is_instance_valid(hub._wheel_motion),"actual HoneyPatrol build attaches")
	if is_instance_valid(hub._wheel_motion):
		var old:float=hub._wheel_motion._pivots[0].rotation.z
		hub.s+=.24;hub._place()
		check(absf(hub._wheel_motion._pivots[0].rotation.z-old)>.03,"actual HoneyPatrol _place rolls")
	var ridge=load("res://scripts/ridge_patrol_lane.gd").new()
	test.add_child(ridge)
	ridge.set_physics_process(false)
	ridge.deck_y=0.0;ridge._wake()
	check(is_instance_valid(ridge._wheel_motion),"actual ridge patrol _wake attaches")
	if is_instance_valid(ridge._wheel_motion):
		var old:float=ridge._wheel_motion._pivots[0].rotation.z
		ridge.s+=.24;ridge._place()
		check(absf(ridge._wheel_motion._pivots[0].rotation.z-old)>.03,"actual ridge patrol _place rolls")
	# _wake() runs without building the street in this fixture. Its
	# detached art helper would otherwise survive the entire wagon.
	if is_instance_valid(ridge._art) and not ridge._art.get_parent():
		ridge._art.free()
	test.free()
	get_tree().quit(0 if failures==0 else 1)
