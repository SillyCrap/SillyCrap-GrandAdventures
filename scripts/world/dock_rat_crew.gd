extends Node3D
## Scenic adult rat crews at the four actual passenger berths. Read-only
## consumers of the published timetable, never ferry authority or new NPC
## collisions. A crew only mounts on verified, supported dock-side boards.
const RAT_PATH := "res://assets/models/folk/rat.glb"
const COIL_PATH := "res://assets/building_parts/yard/g3d_coiled_rope.glb"
const ROPE_ART := "res://scripts/dock_harbor_art.gd"
const WAKE := 88.0
const SLEEP := 112.0
const WAIT := 0
const APPROACH := 1
const BERTHED := 2
const DEPART := 3
const SEARCH_POLL := .55
const BOARD_MASK := 1

var network: Node3D
var site := -1
var crew: Array[DockHand] = []
var phase := WAIT
var _poll := 0.0
var _mount_wait := 0.0
var _clock := 0.0

func setup(owner: Node3D, index: int) -> Node3D:
	network = owner
	site = index
	name = "RatDockCrew%d" % index
	process_physics_priority = 20 # after moving harbour (-45) and ferry
	return self

## Real site indices and flying progress, with actual proximity as well. A
## distant passing freight animal or a departing passenger cannot wave the
## arrival signal. Never register these actors as boats or boarding markers.
static func event_for(boats: Array, index: int, origin: Vector3) -> Dictionary:
	var best: Dictionary = {"phase": WAIT, "boat": null}
	var dist := INF
	for boat in boats:
		if not is_instance_valid(boat) or not boat is Node3D:
			continue
		var at = boat.get("at_stop")
		var flight = boat.get("flying")
		if at == null or flight == null or int(at) < 0 or int(at) > 3:
			continue
		var d: float = boat.global_position.distance_to(origin)
		if int(at) == index and float(flight) < 0.0 and d < 12.0:
			return {"phase": BERTHED, "boat": boat}
		var next := (int(at) + 1) % 4
		if next == index and float(flight) >= .64 and float(flight) <= 1.0 and d < 145.0 and d < dist:
			best = {"phase": APPROACH, "boat": boat}
			dist = d
		elif int(at) == index and float(flight) >= 0.0 and float(flight) < .24 and d < 90.0 and d < dist:
			best = {"phase": DEPART, "boat": boat}
			dist = d
	return best

func _origin() -> Vector3:
	return network.saddles[site] + network._motion_offset(site)

func _local_near(origin: Vector3, reach: float) -> bool:
	var host = network.get("_main")
	if not is_instance_valid(host) or not host.is_playing():
		return false
	for pl in host.players:
		if pl.remote or pl.leaving:
			continue
		var pet = pl.pet
		if is_instance_valid(pet) and pet.visible and not pet.roster_dormant and not pet.bubble_visit and pet.global_position.distance_squared_to(origin) <= reach * reach:
			return true
	return false

## Cloud has a narrow six-metre gangway; its actual wide wharf is further
## landward. The Gloom annex shoulder is smaller than the two broad quays.
## These are candidate search regions, never assumed stand coordinates.
static func candidates(index: int, side: float) -> Array[Vector3]:
	var zs: Array = [-7.0, -9.0, -5.0, -11.0, -13.0, -15.0]
	var xs: Array = [4.7, 5.7, 6.7, 7.6]
	if index == 0:
		zs = [-21.5, -24.0, -26.5, -29.0, -19.6]
		xs = [4.6, 5.7, 6.7]
	elif index == 2:
		zs = [-6.5, -8.2, -5.0, -9.8]
		xs = [4.35, 4.75, 5.15]
	var out: Array[Vector3] = []
	for z in zs:
		for x in xs:
			out.append(Vector3(side * float(x), 0.0, float(z)))
	return out

## Supported boards under both paws *and* the actual coil, not a single
## centre ray. Admit only bodies built beneath this transport network and
## close to its authored deck height; do not stand on a roof, crate or ferry.
static func probe(space: PhysicsDirectSpaceState3D, frame: Transform3D, base: Vector3, owner: Node3D, boats: Array, with_rope: bool) -> Vector3:
	var samples: Array[Vector3] = [Vector3.ZERO, Vector3(-.30,0,-.35), Vector3(.30,0,-.35), Vector3(-.30,0,.28), Vector3(.30,0,.28)]
	if with_rope:
		samples.append_array([Vector3(-.30,0,.42), Vector3(.30,0,.42), Vector3(-.30,0,.85), Vector3(.30,0,.85)])
	var foot := INF
	var base_world := frame * base
	for offset in samples:
		var p := frame * (base + offset)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP*.48, p - Vector3.UP*.42, BOARD_MASK))
		if hit.is_empty() or hit.normal.y < .93 or not is_instance_valid(hit.collider) or not owner.is_ancestor_of(hit.collider):
			return Vector3.INF
		for boat in boats:
			if is_instance_valid(boat) and (boat == hit.collider or boat.is_ancestor_of(hit.collider)):
				return Vector3.INF
		if absf(hit.position.y - base_world.y) > .25:
			return Vector3.INF
		if is_inf(foot):
			foot = hit.position.y
		elif absf(hit.position.y - foot) > .075:
			return Vector3.INF
	var box := BoxShape3D.new()
	box.size = Vector3(1.05,1.20,1.55 if with_rope else 1.02)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = BOARD_MASK
	query.transform = Transform3D(frame.basis, Vector3(base_world.x,foot+.72,base_world.z) + frame.basis.z*(.225 if with_rope else 0.0))
	if not space.intersect_shape(query,1).is_empty():
		return Vector3.INF
	return Vector3(base.x, foot - frame.origin.y, base.z)

func _try_mount(origin: Vector3) -> void:
	if not ResourceLoader.exists(RAT_PATH) or not ResourceLoader.exists(COIL_PATH):
		return # no toy or unrelated species stand-in
	var frame := Transform3D(Basis(Vector3.UP, network.yaws[site]), origin)
	var space := get_world_3d().direct_space_state
	for mode in [0,1]:
		if crew.any(func(a): return a.job == mode):
			continue
		var side := -1.0 if mode == 0 else 1.0
		# Try the opposite shoulder only if its already selected coworker is
		# far enough. No race with an upstream layout edit: clearance again.
		var found := Vector3.INF
		for s in [side,-side]:
			for point in candidates(site,s):
				if crew.any(func(a): return Vector2(a.stand.x,a.stand.z).distance_to(Vector2(point.x,point.z)) < 2.7):
					continue
				found = probe(space,frame,point,network,network.ferries,mode == 0)
				if found.is_finite():
					break
			if found.is_finite():
				break
		if not found.is_finite():
			continue
		var actor := DockHand.new()
		actor.name = "RopeWorker" if mode == 0 else "ApproachSignalWorker"
		actor.job = mode
		actor.stand = found
		actor.base_yaw = float(network.yaws[site])
		actor.rotation.y = actor.base_yaw
		if not actor.mount():
			actor.free()
			continue
		add_child(actor)
		actor.global_position = frame * found
		crew.append(actor)

func _clear() -> void:
	for actor in crew:
		actor.queue_free()
	crew.clear()
	_mount_wait = 0.0
	phase = WAIT

func _physics_process(delta: float) -> void:
	if not is_instance_valid(network) or site < 0 or site >= network.saddles.size():
		return
	_clock += delta
	var origin := _origin()
	_poll -= delta
	_mount_wait -= delta
	if _poll <= 0.0:
		_poll = SEARCH_POLL
		if not network.is_port_ready(site) or not _local_near(origin,SLEEP if not crew.is_empty() else WAKE):
			_clear()
			return
		if crew.size() < 2 and _mount_wait <= 0.0:
			_mount_wait = 3.0
			_try_mount(origin)
	if crew.is_empty():
		return
	var e := event_for(network.ferries,site,origin)
	phase = e.phase
	var frame := Transform3D(Basis(Vector3.UP,network.yaws[site]),origin)
	for actor in crew:
		actor.global_position = frame * actor.stand
		actor.pose(delta,phase,e.boat,_clock)

class DockHand extends Node3D:
	var job := 0
	var stand := Vector3.ZERO
	var base_yaw := 0.0
	var rig: Skeleton3D
	var anim: AnimationPlayer
	var model: Node3D
	var coil: Node3D
	var rope: MeshInstance3D
	var hemp: Material
	var _idle_time := 0.0
	var _mesh_due := 0.0
	var _signal := 0.0
	var signal_amount: float:
		get: return _signal
	var _grip_source := {}
	var last_grips := PackedVector3Array()
	var rope_points := PackedVector3Array()

	func _arm_name(base: String, side: String) -> int:
		var idx := rig.find_bone(base + "." + side)
		return idx if idx >= 0 else rig.find_bone(base + "_" + side.to_lower())

	func mount() -> bool:
		var packed := load(RAT_PATH) as PackedScene
		if packed == null:
			return false
		model = packed.instantiate() as Node3D
		if model == null:
			return false
		add_child(model) # original one-metre adult rat, source front is +Z
		var rigs := model.find_children("*","Skeleton3D",true,false)
		var animations := model.find_children("*","AnimationPlayer",true,false)
		if rigs.is_empty() or animations.is_empty():
			return false
		rig = rigs[0]
		anim = animations[0]
		for s in ["L","R"]:
			for bone in ["upperarm","forearm","wrist","paw_digits"]:
				if _arm_name(bone,s) < 0:
					return false
		if not anim.has_animation("idle"):
			return false
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		anim.play("idle")
		anim.advance(0.0)
		_idle_time = .32 + job * .48
		# This is visual-only. Original GLBs have no collision bodies; reject
		# unexpected future changed assets, don't silently block the walkway.
		if not model.find_children("*","CollisionObject3D",true,false).is_empty():
			return false
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			mesh.visibility_range_end = 78.0
			mesh.visibility_range_end_margin = 5.0
		if job == 0:
			if not _prepare_grips():
				return false
			coil = (load(COIL_PATH) as PackedScene).instantiate() as Node3D
			add_child(coil)
			coil.position = Vector3(0,0,.57)
			for mesh in coil.find_children("*","MeshInstance3D",true,false):
				mesh.visibility_range_end = 78.0
				mesh.visibility_range_end_margin = 5.0
				# Preserve the baked coil PBR maps, weather only this
				# instance to the darker working hemp of the existing
				# pier rather than a conspicuously new cream rope.
				for k in mesh.mesh.get_surface_count():
					var source = mesh.get_active_material(k)
					if source is StandardMaterial3D:
						var worn := source.duplicate() as StandardMaterial3D
						worn.albedo_color *= Color(.58,.49,.37)
						mesh.set_surface_override_material(k,worn)
			if not coil.find_children("*","CollisionObject3D",true,false).is_empty():
				return false
			rope = MeshInstance3D.new()
			rope.name = "HeldMooringLead"
			rope.visibility_range_end = 78.0
			rope.visibility_range_end_margin = 5.0
			add_child(rope)
			var art = load(ROPE_ART)
			hemp = art.laid_rope_finish() # existing three-strand dock finish
		return true

	## Authored idle supplies the head/tail/ears/facial detail. Preserve the
	## source's exact planted lower bones and solve hands, never scale limb
	## lengths to fake a wave. All targets are in this actual skeleton's
	## model space.
	func pose(dt: float, state: int, boat, age: float) -> void:
		var length := anim.get_animation("idle").length
		_idle_time = fposmod(_idle_time + dt*.72,maxf(.01,length))
		# A subset of immutable source tracks is absent after import.
		# Reset them before each fresh idle sample, otherwise a manual
		# pose can accumulate on an unkeyed bone across repeated frames.
		rig.reset_bone_poses()
		anim.seek(_idle_time,true)
		for b in rig.get_bone_count():
			var n := rig.get_bone_name(b)
			if n in ["root","hips"] or n.begins_with("thigh") or n.begins_with("shin") or n.begins_with("foot") or n.begins_with("toe_pad"):
				rig.reset_bone_pose(b)
		rig.force_update_all_bone_transforms()
		if job == 1:
			var target_yaw := base_yaw
			if state == APPROACH and is_instance_valid(boat):
				var d: Vector3 = boat.global_position - global_position
				if Vector2(d.x,d.z).length() > 2.0:
					target_yaw = atan2(d.x,d.z)
			rotation.y = lerp_angle(rotation.y,target_yaw,1.0-exp(-dt*3.0))
			_signal = move_toward(_signal,1.0 if state == APPROACH else 0.0,dt*2.1)
			if _signal > .001:
				var shoulder := rig.get_bone_global_pose(_arm_name("upperarm","R")).origin
				var natural := rig.get_bone_global_pose(_arm_name("wrist","R")).origin
				var reach := shoulder + Vector3(.115 + .027*sin(age*5.3),.006 + .020*sin(age*5.3+.6),.105)
				_solve_arm("R",natural.lerp(reach,_signal),Vector3(.85,-.8,.20))
			return
		# Gathering the free lead in alternating hands. On approach/at
		# berth the rope is held apart ready; it is never tied to an actual
		# moving ferry (that would imply new custody/physics authority).
		var ready := 1.0 if state in [APPROACH,BERTHED] else 0.0
		var pull := sin(age*3.0)*(.018 if ready > .5 else .040)
		for s in ["L","R"]:
			var sign_ := -1.0 if s == "L" else 1.0
			var shoulder := rig.get_bone_global_pose(_arm_name("upperarm",s)).origin
			var reach := shoulder + Vector3(sign_*(.045 + ready*.020),-.145 + sign_*pull,.108 + sign_*.013*cos(age*3.0))
			_solve_arm(s,reach,Vector3(sign_,-.15,.06))
		_mesh_due -= dt
		if _mesh_due <= 0.0:
			_mesh_due = .05
			_update_rope()

	func _point_bone(index: int,child: int,to: Vector3) -> void:
		rig.force_update_all_bone_transforms()
		var current := rig.get_bone_global_pose(index)
		var v := rig.get_bone_global_pose(child).origin - current.origin
		var target := to - current.origin
		if v.length_squared() <= .00001 or target.length_squared() <= .00001:
			return
		var q := Quaternion(v.normalized(),target.normalized())
		rig.set_bone_global_pose(index,Transform3D(Basis(q)*current.basis,current.origin))
		rig.force_update_all_bone_transforms()

	func _solve_arm(s: String,to: Vector3,pole_hint: Vector3) -> void:
		var upper := _arm_name("upperarm",s)
		var elbow := _arm_name("forearm",s)
		var wrist := _arm_name("wrist",s)
		var start := rig.get_bone_global_pose(upper).origin
		var old_e := rig.get_bone_global_pose(elbow).origin
		var old_w := rig.get_bone_global_pose(wrist).origin
		var l1 := old_e.distance_to(start)
		var l2 := old_w.distance_to(old_e)
		var along := to - start
		if along.length_squared() < .00001 or minf(l1,l2) < .025:
			return
		var dist := clampf(along.length(),absf(l1-l2)+.012,(l1+l2)*.965)
		along = along.normalized()
		var pole := pole_hint - along*pole_hint.dot(along)
		if pole.length_squared() < .0001:
			pole = along.cross(Vector3.FORWARD)
		pole = pole.normalized()
		var x := (dist*dist+l1*l1-l2*l2)/(2.0*dist)
		var bend := sqrt(maxf(0.0,l1*l1-x*x))
		_point_bone(upper,elbow,start+along*x+pole*bend)
		_point_bone(elbow,wrist,start+along*dist)

	## Select an actual weighted palm point from each real imported skin,
	## not an arbitrary offset from a wrist. The lead follows the deformed
	## source sample even when the hand rolls.
	func _prepare_grips() -> bool:
		var body: MeshInstance3D
		for m in model.find_children("*","MeshInstance3D",true,false):
			if m.skin != null:
				body = m
				break
		if body == null:
			return false
		var arrays := body.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		if vertices.is_empty() or joints.is_empty() or weights.size() != joints.size():
			return false
		var stride := int(joints.size()/vertices.size())
		var ids: Array[int] = []
		var binds: Array[Transform3D] = []
		for i in body.skin.get_bind_count():
			var bi := rig.find_bone(body.skin.get_bind_name(i))
			if bi < 0:
				bi = body.skin.get_bind_bone(i)
			if bi < 0:
				return false
			ids.append(bi)
			binds.append(body.skin.get_bind_pose(i))
		for side in ["L","R"]:
			var wrist := _arm_name("wrist",side)
			var digits := _arm_name("paw_digits",side)
			var target := rig.get_bone_global_rest(wrist).origin.lerp(rig.get_bone_global_rest(digits).origin,.34)
			var best := INF
			var found := -1
			for vertex in vertices.size():
				var weight := 0.0
				for k in stride:
					var j := joints[vertex*stride+k]
					if ids[j] == wrist or ids[j] == digits:
						weight += weights[vertex*stride+k]
				if weight < .5:
					continue
				var gap := vertices[vertex].distance_squared_to(target)
				if gap < best:
					best = gap
					found = vertex
			if found < 0 or best > .012:
				return false
			var parts: Array = []
			for k in stride:
				var w := weights[found*stride+k]
				if w > .0001:
					var j := joints[found*stride+k]
					parts.append([ids[j],binds[j],w])
			_grip_source[side] = {"point":vertices[found],"parts":parts}
		return true

	func grip(s: String) -> Vector3:
		var w := rig.get_bone_global_pose(_arm_name("wrist",s)).origin
		var d := rig.get_bone_global_pose(_arm_name("paw_digits",s)).origin
		var center := w.lerp(d,.34)
		var sample: Dictionary = _grip_source.get(s,{})
		if sample.is_empty():
			return to_local(rig.to_global(center))
		var skinned := Vector3.ZERO
		for p in sample.parts:
			skinned += (rig.get_bone_global_pose(p[0])*p[1]*sample.point)*float(p[2])
		return to_local(rig.to_global(skinned.lerp(center,.12)))

	## The source coil is the grounded original mesh, with one dynamic
	## slack lead through the two actual wrist/digit spans. The 22-ring
	## small tube uses the same hemp finish as existing dock ropes.
	func _update_rope() -> void:
		last_grips = PackedVector3Array([grip("L"),grip("R")])
		var a := Vector3(-.19727,.06909,.63433)
		var b := last_grips[0]
		var c := last_grips[1]
		var d := Vector3(.07749,.08604,.57664)
		rope_points = PackedVector3Array()
		for section in [[a,b,8,.044],[b,c,6,.035],[c,d,8,.042]]:
			for i in int(section[2])+1:
				if i == 0 and not rope_points.is_empty():
					continue
				var u := float(i)/float(section[2])
				var p: Vector3 = section[0].lerp(section[1],u)-Vector3.UP*4.0*float(section[3])*u*(1.0-u)
				rope_points.append(p)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(hemp)
		const SIDES := 9
		var along := 0.0
		for i in rope_points.size():
			if i > 0:
				along += rope_points[i].distance_to(rope_points[i-1])
			var tangent := (rope_points[mini(i+1,rope_points.size()-1)]-rope_points[maxi(i-1,0)]).normalized()
			if tangent.length_squared() < .001:
				tangent = Vector3.UP
			var flank := tangent.cross(Vector3.FORWARD if absf(tangent.z) < .90 else Vector3.UP).normalized()
			var cross := tangent.cross(flank)
			for j in SIDES+1:
				var a_ := TAU*float(j)/SIDES
				var ang := a_ + TAU*along/.16
				var dir := flank*cos(ang)+cross*sin(ang)
				var radius := .014*(.88+.12*cos(a_*3.0))
				st.set_normal(dir)
				st.set_uv(Vector2(float(j)/SIDES,along/.16))
				st.add_vertex(rope_points[i]+dir*radius)
		for i in rope_points.size()-1:
			for j in SIDES:
				var k := i*(SIDES+1)+j
				var n := k+SIDES+1
				for index in [k,n,k+1,k+1,n,n+1]:
					st.add_index(index)
		rope.mesh = st.commit()
