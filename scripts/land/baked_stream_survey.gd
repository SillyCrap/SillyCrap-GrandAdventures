extends RefCounted
## Read-only survey of the ordinary full BakedLand build.
## Draft generation is not certification. Never writes approved sidecars.
const FACE_SAMPLES := 48
const PROBES_PER_CELL := 2

static func _error(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason,"plan":{}}


# required_by_bucket must contain actual current authored world positions
# supplied by the route/checkpoint/transport owner, not atlas approximations.
# Only points owned by this bake are assigned; others remain unassigned.
# Do this after the ordinary assembled world has joined physics.
static func survey(bake: Resource, live_land: Node3D, source: String,
		required_by_bucket: Dictionary) -> Dictionary:
	var start := Time.get_ticks_usec()
	if OS.get_thread_caller_id()!=OS.get_main_thread_id():
		return _error("main_thread_required")
	if not is_instance_valid(bake) or bake.resource_path!=source or not FileAccess.file_exists(source):
		return _error("wrong_or_missing_source")
	if not is_instance_valid(live_land) or not live_land.is_inside_tree() or not live_land.global_transform.is_equal_approx(Transform3D.IDENTITY):
		return _error("real_world_identity_land_required")
	var body := live_land.get_node_or_null("Ground") as StaticBody3D
	if not is_instance_valid(body) or not body.is_inside_tree():
		return _error("ordinary_full_ground_required")
	var pairs: Array = bake.cells
	if pairs.is_empty() or PhysicsServer3D.body_get_shape_count(body.get_rid())!=pairs.size():
		return _error("ground_shape_order_mismatch")
	var sha := FileAccess.get_sha256(source)
	if sha.is_empty():return _error("source_hash_failed")
	var keys := PackedStringArray()
	var rows := []
	var probes := {}
	var missing := PackedStringArray()
	var worst := 0
	var space := live_land.get_world_3d().direct_space_state
	for i in pairs.size():
		var tick:=Time.get_ticks_usec()
		var pair: Array = pairs[i]
		if pair.size()!=2 or not pair[0] is ArrayMesh or not pair[1] is ArrayMesh:
			return _error("invalid_original_mesh_pair")
		var near: ArrayMesh = pair[0]
		var plain: ArrayMesh = pair[1]
		var box: AABB = near.get_aabb().merge(plain.get_aabb())
		# Legacy bakes omit empty cells. Source hash + ordinal + exact
		# published bounds identify this immutable bake; never guess grid IDs.
		var key := "compact_%d@%.3f,%.3f,%.3f,%.3f" % [i,box.position.x,box.position.z,box.end.x,box.end.z]
		keys.append(key)
		var faces := near.get_faces()
		var info := _cell_probes(space,body,i,faces)
		rows.append({"key":key,"shape_index":i,"bounds":box,"matches":info.matches,"triangles":faces.size()/3})
		if info.rays.is_empty():missing.append(key)
		else:probes[key]=info.rays
		worst=maxi(worst,Time.get_ticks_usec()-tick)
	var assigned := {}
	var unassigned := {}
	for bucket in ["spawn","continue","transport","route","camera"]:
		assigned[bucket]=[]
		unassigned[bucket]=[]
		for point: Variant in required_by_bucket.get(bucket,[]):
			if not point is Vector3 or not point.is_finite():
				continue
			var at: Vector3 = point
			if bucket=="camera":
				# Camera interest may be in air: XZ visual coverage only.
				# Preserve actual camera coordinate, never pretend it is ground.
				if rows.any(func(row):return _bounds_contains_xz(row.bounds,at)):
					assigned[bucket].append(at)
				else:unassigned[bucket].append(at)
				continue
			var hit := _ray(space,body,at+Vector3.UP*3.0,at-Vector3.UP*3.0)
			if not hit.is_empty() and int(hit.shape)>=0 and int(hit.shape)<rows.size() \
					and absf(float(hit.position.y)-at.y)<=2.5:
				assigned[bucket].append(hit.position)
			else:unassigned[bucket].append(at)
	var plan := {"schema":1,"generation":source.get_file()+":"+sha,"source_sha":sha,
		"grid_keys":keys,"required":assigned,"probes":probes,"lead_radius":96.0,"auto_interest":true,
		# NEVER automatically grant the runtime any authority.
		"native_route_certificate":false,"admission_owner_verified":false}
	var mutated := bool(bake.get("_stream_geometry_changed")) if "_stream_geometry_changed" in bake else false
	return {"ok":true,"reason":"uncertified_draft","plan":plan,"rows":rows,
		"missing_probes":missing,"unassigned":unassigned,"runtime_geometry_mutated":mutated,
		"elapsed_usec":Time.get_ticks_usec()-start,"max_cell_usec":worst}


static func _bounds_contains_xz(box:AABB,at:Vector3)->bool:
	return at.x>=box.position.x and at.x<=box.end.x and at.z>=box.position.z and at.z<=box.end.z


static func _ray(space: PhysicsDirectSpaceState3D, body: StaticBody3D, from: Vector3, to: Vector3) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(from,to,body.collision_layer)
	var hit:=space.intersect_ray(q)
	return hit if hit.get("collider") == body else {}


static func _cell_probes(space: PhysicsDirectSpaceState3D, body: StaticBody3D, shape_index: int, faces: PackedVector3Array) -> Dictionary:
	var rays := []
	var matches := []
	var seen := {}
	var triangles:=int(faces.size()/3)
	var count:=mini(FACE_SAMPLES,triangles)
	for i in count:
		# Deterministic spread across original exact face ordering.
		var k:=mini(triangles-1,floori((i+.5)*float(triangles)/float(count)))*3
		if seen.has(k):continue
		seen[k]=true
		var a:=faces[k];var b:=faces[k+1];var c:=faces[k+2]
		var cross: Vector3=(b-a).cross(c-a)
		if cross.length_squared()<.000001:continue
		var mid:Vector3=(a+b+c)/3.
		var normal:=cross.normalized()
		for direction in [normal,-normal,Vector3.UP]:
			var from:Vector3=mid+direction*.45
			var to:Vector3=mid-direction*.45
			var hit:=_ray(space,body,from,to)
			if hit.is_empty() or int(hit.shape)!=shape_index or hit.position.distance_to(mid)>.06:continue
			rays.append([from,to])
			matches.append({"triangle_sample":k/3,"shape_index":int(hit.shape),"face_index":int(hit.get("face_index",-1)),"at":hit.position})
			break
		if rays.size()>=PROBES_PER_CELL:break
	return {"rays":rays,"matches":matches}


# Optional explicit export. User data only, .draft suffix mandatory and
# both authority flags forced false even if caller mutates its report.
static func save_draft(report: Dictionary, path: String) -> Error:
	if not report.get("ok",false) or not path.begins_with("user://") or not path.ends_with(".draft.res") or ".." in path:
		return ERR_INVALID_PARAMETER
	var plan: Dictionary = report.plan.duplicate(true)
	plan.native_route_certificate=false
	plan.admission_owner_verified=false
	var output:=Resource.new()
	output.set_meta("plan",plan)
	output.set_meta("survey",{"rows":report.rows,"missing_probes":report.missing_probes,
		"unassigned":report.unassigned,"runtime_geometry_mutated":report.runtime_geometry_mutated,
		"elapsed_usec":report.elapsed_usec,"max_cell_usec":report.max_cell_usec})
	return ResourceSaver.save(output,path)


## Collect from the one existing assembled Main. This is a partial draft
## inventory, not proof that every script-owned route has been captured.
## Caller waits for actual world/checkpoint registration before collecting.
static func collect_world_requirements(main: Node3D) -> Dictionary:
	if not is_instance_valid(main) or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd":
		return {}
	var level = main.level
	if not is_instance_valid(level) or not level.is_inside_tree():return {}
	var points := {"spawn":[],"continue":[],"transport":[],"route":[],"camera":[]}
	var pending := []
	if is_instance_valid(level.home):
		for i in 5:_append(points.spawn,level.home.bunk(i))
		_append(points.route,level.home.doorway())
	else:pending.append("home")
	for fire in level.campfires:
		if not is_instance_valid(fire) or not fire.is_inside_tree():continue
		_append(points.continue,fire.checkpoint_position())
		if fire.seat_pads.size()!=5:pending.append("checkpoint:"+String(fire.name))
		for p in fire.seat_pads:_append(points.continue,p)
	for seat in main.players:
		if is_instance_valid(seat.pet) and main.is_playing():_append(points.spawn,seat.pet.global_position)
		if is_instance_valid(seat.cam) and seat.cam.is_inside_tree():_append(points.camera,seat.cam.global_position)
	var camera := main.get_viewport().get_camera_3d()
	if is_instance_valid(camera):_append(points.camera,camera.global_position)
	# Use actual passenger route endpoints, not stationary cargo/scenery.
	if is_instance_valid(level.passenger_network):
		for ferry in level.passenger_network.ferries:
			if not is_instance_valid(ferry):continue
			for i in ferry.stops.size():
				_append(points.transport,ferry.dock_saddle(i))
				_append(points.transport,ferry.dock_landing(i))
		for port in level.passenger_network.ports:
			if is_instance_valid(port) and port.has_method("path_anchor"):_append(points.route,port.path_anchor())
	else:pending.append("passenger_network")
	if is_instance_valid(level.mine) and is_instance_valid(level.mine.line_hub):
		var hub=level.mine.line_hub
		if is_instance_valid(hub.cliff):_append(points.transport,hub.cliff.lower_board)
		if is_instance_valid(hub.lower):_append(points.transport,hub.lower.entry)
		if is_instance_valid(hub.ash):_route(points.route,Array(hub.ash.track),false)
	else:pending.append("mine_hub")
	# These authored source vectors are x,z,y; opening escort is world x,y,z.
	var valley: Script=load("res://scripts/valley.gd")
	var high: Script=load("res://scripts/high_mountain.gd")
	var opening: Script=load("res://scripts/opening_chapter_route.gd")
	_route(points.route,Array(valley.public_trail()),true)
	_route(points.route,Array(high.TRAIL),true)
	_route(points.route,Array(high.MINE_SPUR),true)
	_route(points.route,Array(opening.ESCORT_TO_CAVE),false)
	# Live NPC routines carry stable actor-specific stop coordinates.
	# Include their actual endpoints; native route tests must certify connections.
	if is_instance_valid(main.folk):
		for actor in main.folk.all:
			if not is_instance_valid(actor):continue
			for stop in actor.routine:
				if stop is Array and not stop.is_empty():_append(points.route,stop[0])
	else:pending.append("folk")
	# Dynamic story/cutscene tracks, every branch of custom authored routes,
	# alternate-dimension return sites and complete ferry/cart motion paths
	# still need the explicit system owners. Do not fabricate or auto-certify.
	pending.append_array(["cinematic_motion_probes","all_authored_branch_walks","alternate_dimension_returns","complete_transport_sweeps"])
	return {"required":points,"pending":pending}


static func _append(points: Array, p: Variant) -> void:
	if p is Vector3 and p.is_finite() and not points.has(p):points.append(p)


static func _route(points: Array, samples: Array, xzy: bool) -> void:
	var last := Vector3.INF
	for entry: Variant in samples:
		if not entry is Vector3 or not entry.is_finite():continue
		var at: Vector3 = Vector3(entry.x,entry.z,entry.y) if xzy else entry
		if last.is_finite():
			# Actual authored segment interpolation, not invented shortcuts.
			var count:=maxi(1,ceili(last.distance_to(at)/5.0))
			for i in range(1,count):_append(points,last.lerp(at,float(i)/count))
		_append(points,at)
		last=at
