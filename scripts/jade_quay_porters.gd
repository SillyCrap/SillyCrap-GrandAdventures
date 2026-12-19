extends RefCounted
## Local quay scene: sealed consignments come out of lower-town stock, then
## exposed jade is set beside the waterfront goods. No changes to the hauling
## route outside this yard, saves, dialogue, or world collision.

const LABELS := ["Quay Porter Fen", "Quay Porter Tam"]
const ROUTES := [
	[Vector2(-131.41,-47.62),Vector2(-131.59,-46.31),Vector2(-131.52,-44.88)],
	[Vector2(-129.57,-47.65),Vector2(-129.73,-46.48),Vector2(-130.09,-45.07)],
]
static var _case: ArrayMesh

class NearWorkers extends Node3D:
	var crew: Array[Npc] = []
	var scan := 0.0

	func _process(dt: float) -> void:
		scan -= dt
		if scan > 0.0:
			return
		scan = 0.55
		var nearby := false
		for pet in get_tree().get_nodes_in_group("pet"):
			if pet is Node3D and pet.visible and pet.global_position.distance_squared_to(Vector3(-136,-32,-45)) < 70.0*70.0:
				nearby = true
				break
		for worker in crew:
			if worker.is_physics_processing() != nearby:
				worker.set_physics_process(nearby)


static func build(folk: Node3D, terrain: Terrain) -> void:
	var yard := NearWorkers.new()
	yard.name = "JadeQuayCargoCrew"
	folk.add_child(yard)
	for i in ROUTES.size():
		var points: Array[Vector3] = []
		for p: Vector2 in ROUTES[i]:
			points.append(Vector3(p.x, terrain.ground_y(p.x,p.y), p.y))
		var actor := Npc.new().setup({"name": LABELS[i], "role": "dockhand", "model": "rat",
			"height": [0.95,0.87][i], "at": points[0], "voice": "rat",
			"pitch": [0.93,1.13][i], "roam": 0.0, "speed": [1.24,1.11][i]},folk)
		# This cosmetic crew is local to each game. Don't join the snapshot roster
		# (which would puppeteer the actors and skip their carry/lowering motions).
		actor.remove_from_group("folk")
		yard.add_child(actor)
		yard.crew.append(actor)
		actor.set_physics_process(false)
		actor.collision_layer = 0
		actor.extra["routine_reach"] = 0.22
		actor.routine = [
			[points[0], "dock_pickup", 1.44+i*1.8, atan2(points[1].x-points[0].x,points[1].z-points[0].z)],
			[points[1], "dock_carry", 0.10, atan2(points[2].x-points[1].x,points[2].z-points[1].z)],
			[points[2], "dock_drop", 1.44, atan2(points[2].x-points[1].x,points[2].z-points[1].z)],
			[points[1], "walk", 0.07, 0.0],
			[points[0], "idle", 2.1+i*1.9, -PI*0.64]
		]
		var grab := points[0] + (points[1]-points[0]).normalized()*0.40
		var berth := points[2] + (points[2]-points[1]).normalized()*0.10
		grab.y = terrain.ground_y(grab.x,grab.z)
		berth.y = terrain.ground_y(berth.x,berth.z)
		_place_case(yard, actor, grab, berth)


static func _place_case(folk: Node3D, actor: Npc, source: Vector3, berth: Vector3) -> void:
	if _case == null:
		_build_case()
	var handle := MeshInstance3D.new()
	handle.name = "JadeCargoInTransit"
	handle.mesh = _case
	handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	folk.add_child(handle)
	var waiting := _stack_box(folk, source, Color("#3d3026"))
	var dock := _stack_box(folk, berth, Color("#414030"))
	# Stationary delivered case persists while the rat goes back for the next one.
	var delivered := MeshInstance3D.new()
	delivered.name = "JadeCargoSetDown"
	delivered.mesh = _case
	delivered.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	folk.add_child(delivered)
	delivered.position = dock.position + Vector3.UP*0.092
	delivered.rotation.y = 0.40
	delivered.hide()
	actor.extra["dock_parcel"] = handle
	actor.extra["jade_delivery"] = delivered
	actor.extra["yard_case_tick"] = func(job: String, reached: bool) -> void:
		var stop: Array = actor.routine[actor.routine_i]
		var phase := float(stop[2])-float(actor.extra.get("stop_until",0.0))+actor.clock
		var hands := actor.model_root.to_global(Vector3(0, actor.height*0.51, actor.height*0.40))
		var held_yaw := actor.model_root.global_rotation.y
		var lift := waiting.global_position + Vector3.UP*0.092
		var load_at := delivered.global_position
		var opacity := false
		var at := hands
		var heading := held_yaw
		match job:
			"dock_pickup":
				opacity = true
				var f := smoothstep(float(stop[2])-0.63,float(stop[2])-0.08,phase) if reached else 0.0
				at = lift.lerp(hands,f)
				heading=lerp_angle(-0.28,held_yaw,f)
			"dock_carry":
				opacity = true
			"dock_drop":
				var f := smoothstep(0.20,0.88,phase) if reached else 0.0
				at = hands.lerp(load_at,f)
				heading = lerp_angle(held_yaw,0.40,f)
				opacity = f < 0.999
				if not opacity:
					delivered.show()
		handle.visible = opacity
		if opacity:
			handle.global_position = at
			handle.global_rotation = Vector3(0,heading,0)


static func _stack_box(parent: Node3D, at: Vector3, tint: Color) -> Node3D:
	var pallet := MeshInstance3D.new()
	pallet.name = "JadeCargoSkid"
	var box := BoxMesh.new()
	box.size = Vector3(0.61,0.10,0.49)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.93
	box.material = mat
	pallet.mesh = box
	pallet.position = at+Vector3.UP*0.05
	pallet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(pallet)
	return pallet


static func _build_case() -> void:
	_case = ArrayMesh.new()
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = Vector3(0.42,0.085,0.34)
	wood.append_from(box,0,Transform3D.IDENTITY)
	for j in [-1.0,1.0]:
		box.size = Vector3(0.42,0.128,0.042)
		wood.append_from(box,0,Transform3D(Basis.IDENTITY,Vector3(0,0.038,j*0.154)))
		box.size = Vector3(0.044,0.128,0.28)
		wood.append_from(box,0,Transform3D(Basis.IDENTITY,Vector3(j*0.188,0.038,0)))
	wood.set_material(Mats.wood())
	wood.commit(_case)
	var ore := SurfaceTool.new()
	ore.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crystal := PrismMesh.new()
	for i in 3:
		crystal.size = [Vector3(0.15,0.18,0.13),Vector3(0.14,0.20,0.12),Vector3(0.11,0.13,0.11)][i]
		var frame := Basis.from_euler(Vector3(0.31-i*0.15,i*1.73,0.27-i*0.18))
		ore.append_from(crystal,0,Transform3D(frame,Vector3((i-1.0)*0.11,0.10,0.038*(-1 if i==1 else 1))))
	ore.set_material(Mats.jadeite())
	ore.commit(_case)
