extends SkeletonModifier3D
## Carl's playable-only bovine jump pose; the shared NPC model stays unchanged.
const RECOVERY := .31
const REAR_CUSHION_ANGLES := Vector4(-.17,.37,-.56,.19)
var phase := 0 # 1 kick, 2 forward rotation, 3 hind-foot plant/settle
var age := 0.0
var turn_time := .42
var pitch := 0.0
var pose_weight := 0.0
var body: Node3D
var body_home: Vector3
var _takeoff_y := 0.0
var front_plant_offset := 0.0
var _lift_carry := 0.0
var _kick_carry := 0.0
var _spin_from := 0.0
var push_bend := 0.0
var _limbs: Array[PackedInt32Array] = []
var _chest := -1
var _neck := -1
var _head := -1
var _tail := -1
var softness := Vector3.ZERO
var spine_flex := 0.0
var four_leg_extension := 0.0
var hind_cushion := 0.0
# The original upper/lower weights are kept above each new articulation.
const HOCK_Y := .145
const FETLOCK_Y := .059
const PIVOT := Vector3(0,.48,-.055)
const FRONT_PIVOT := Vector3(0,.012,.238)
const HIND_PIVOT := Vector3(0,.012,-.296)


func setup(mesh_root: Node3D, sk: Skeleton3D) -> void:
	body = mesh_root
	body_home = body.position
	_chest = sk.find_bone("chest")
	_neck = sk.find_bone("neck")
	_head = sk.find_bone("head")
	_tail = sk.find_bone("tail")
	for prefix: String in ["front", "back"]:
		for side: String in [".L",".R"]:
			var upper := sk.find_bone(prefix+"upper"+side)
			var lower := sk.find_bone(prefix+"lower"+side)
			if upper < 0 or lower < 0:
				return
			var at := sk.get_bone_global_rest(lower).origin
			var distal := _add_joint(sk, lower, prefix+("carpus" if prefix=="front" else "hock")+side,
					Vector3(at.x, HOCK_Y, at.z+(.015 if prefix=="front" else -.018)))
			var fetlock := _add_joint(sk, distal, prefix+"fetlock"+side, Vector3(at.x,FETLOCK_Y,at.z+.009))
			_limbs.append(PackedInt32Array([upper,lower,distal,fetlock]))
	for child in body.find_children("*","MeshInstance3D",true,false):
		var mesh := child as MeshInstance3D
		if mesh.mesh is ArrayMesh and mesh.skin != null and mesh.get_node_or_null(mesh.skeleton) == sk:
			_split_lower_weights(sk, mesh)


func _add_joint(sk: Skeleton3D, parent: int, joint: String, at: Vector3) -> int:
	var parent_rest := sk.get_bone_global_rest(parent)
	var idx := sk.add_bone(joint)
	sk.set_bone_parent(idx,parent)
	sk.set_bone_rest(idx,parent_rest.affine_inverse()*Transform3D(parent_rest.basis,at))
	sk.reset_bone_pose(idx)
	return idx


func _split_lower_weights(sk: Skeleton3D, part: MeshInstance3D) -> void:
	var skin := part.skin.duplicate() as Skin
	var lookup := {}
	for chain in _limbs:
		for old_bind in skin.get_bind_count():
			if skin.get_bind_name(old_bind) != sk.get_bone_name(chain[1]) and skin.get_bind_bone(old_bind) != chain[1]:
				continue
			var first_new := skin.get_bind_count()
			for joint_i in [chain[2],chain[3]]:
				skin.add_named_bind(sk.get_bone_name(joint_i),sk.get_bone_global_rest(joint_i).affine_inverse())
			lookup[old_bind] = first_new
			break
	if lookup.is_empty():
		return
	var orig := part.mesh as ArrayMesh
	var replacement := ArrayMesh.new()
	replacement.blend_shape_mode = orig.blend_shape_mode
	for shape in orig.get_blend_shape_count():
		replacement.add_blend_shape(orig.get_blend_shape_name(shape))
	# GLB skin matrices use the mesh and skeleton's common model space.
	for surface in orig.get_surface_count():
		var arrays := orig.surface_get_arrays(surface)
		var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if arrays[Mesh.ARRAY_BONES] != null and not pos.is_empty():
			var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			@warning_ignore("integer_division")
			var width := binds.size()/pos.size()
			for i in pos.size():
				if pos[i].y>=HOCK_Y+.019:
					continue
				var candidates := {}
				for j in width:
					var k := i*width+j
					var old := binds[k]
					var w := weights[k]
					if w<=0.00001:
						continue
					if lookup.has(old):
						var low := 1.0-smoothstep(HOCK_Y-.019,HOCK_Y+.019,pos[i].y)
						var hoof := 1.0-smoothstep(FETLOCK_Y-.019,FETLOCK_Y+.019,pos[i].y)
						_acc(candidates,old,w*(1.0-low))
						_acc(candidates,lookup[old],w*low*(1.0-hoof))
						_acc(candidates,lookup[old]+1,w*low*hoof)
					else:
						_acc(candidates,old,w)
				var by_weight := candidates.keys()
				by_weight.sort_custom(func(a,b):return candidates[a]>candidates[b])
				var count := mini(width,by_weight.size())
				var total := 0.0
				for j in count:
					total += candidates[by_weight[j]]
				if total <= 0.00001:
					continue
				for j in width:
					binds[i*width+j] = by_weight[j] if j<count else 0
					weights[i*width+j] = candidates[by_weight[j]]/total if j<count else 0.0
			arrays[Mesh.ARRAY_BONES] = binds
			arrays[Mesh.ARRAY_WEIGHTS] = weights
		replacement.add_surface_from_arrays(orig.surface_get_primitive_type(surface),arrays,
			orig.surface_get_blend_shape_arrays(surface),_surface_lods(orig,surface,pos.size()),orig.surface_get_format(surface))
		replacement.surface_set_material(surface,orig.surface_get_material(surface))
	part.mesh = replacement
	part.skin = skin


# ArrayMesh serializes its imported LOD index buffers in "_surfaces"; keep those
# exact index lists, since our vertex order and positions are unchanged.
func _surface_lods(mesh: ArrayMesh, surface: int, vertex_count: int) -> Dictionary:
	var raw: Variant = mesh.get("_surfaces")
	if not raw is Array or raw.size() <= surface:
		return {}
	var packed: Array = raw[surface].get("lods", [])
	var out := {}
	var bytes_per_index := 2 if vertex_count<=65536 else 4
	for i in range(0,packed.size()-1,2):
		var data: PackedByteArray = packed[i+1]
		var indices := PackedInt32Array()
		for j in range(0,data.size(),bytes_per_index):
			indices.append(data.decode_u16(j) if bytes_per_index==2 else data.decode_u32(j))
		out[float(packed[i])] = indices
	return out


func _acc(entries: Dictionary, index: int, value: float) -> void:
	if value>0.00001:
		entries[index] = float(entries.get(index,0.0))+value


func begin(first: bool, launch: float) -> void:
	# Keep the pose that was on screen when the second press arrived.
	_kick_carry = pose_weight if phase==1 and not first else 0.0
	_spin_from = pitch if phase==1 and not first else 0.0
	phase = 1 if first else 2
	age = 0.0
	if first:
		_takeoff_y = body.get_parent_node_3d().global_position.y
		front_plant_offset = 0.0
	else:
		_lift_carry = front_plant_offset
		turn_time = clampf(launch/30.0,.25,.44)


func cancel() -> void:
	if phase != 0:
		phase = 0
		pose_weight = 0.0
		pitch = 0.0
		front_plant_offset = 0.0
		push_bend = 0.0
		softness = Vector3.ZERO
		spine_flex = 0.0
		four_leg_extension = 0.0
		hind_cushion = 0.0
		body.rotation.x = 0.0
		body.position = body_home


func step(dt: float, floor: bool) -> void:
	if phase == 0:
		return
	age += dt
	if phase == 1 and floor:
		cancel()
		return
	if phase == 2 and floor:
		phase = 3
		age = 0.0
	if phase == 3 and age>=RECOVERY:
		cancel()
		return
	var pivot := PIVOT
	var visual_root := body.get_parent_node_3d()
	spine_flex = 0.0
	four_leg_extension = 0.0
	hind_cushion = 0.0
	if phase == 1:
		# Let the straightened hind legs hang behind for a beat.
		# The animation does not buffer, slow, or delay a follow-up jump.
		var recovery := 1.0-smoothstep(.255,.435,age)
		var impulse := smoothstep(0.0,.062,age)*recovery
		pitch = .31*impulse
		pose_weight = impulse
		pivot = FRONT_PIVOT
		softness = Vector3(.08,-.10,.17)*impulse
		# Leave the visual forefeet on the ground during a flat-ground first press.
		# Sample the actual approach when a higher ledge rises under his hooves.
		# This never moves the collider; it can still clear the same ledges.
		var ground_y := _fore_ground_y(visual_root)
		front_plant_offset = clampf(visual_root.global_position.y-ground_y,0.0,.98)
	elif phase == 2:
		var push_release := smoothstep(.018,.083,age)
		front_plant_offset = _lift_carry*(1.0-push_release)
		push_bend = smoothstep(0.0,.037,age)*(1.0-smoothstep(.045,.093,age))
		var progress := smoothstep(0.0,turn_time,age)
		var arc := clampf(age/turn_time,0.0,1.0)
		four_leg_extension = smoothstep(.22,.41,arc)*(1.0-smoothstep(.58,.79,arc))
		# The stock chest-weighted middle curls into rotation, then opens
		# as the four hooves fan out. Hips stay independent of this flex.
		spine_flex = .51*smoothstep(.07,.27,arc)*(1.0-smoothstep(.34,.59,arc)) \
			-.32*smoothstep(.39,.62,arc)*(1.0-smoothstep(.75,.95,arc))
		pivot = FRONT_PIVOT.lerp(PIVOT,smoothstep(0.0,.118,age))
		pivot = pivot.lerp(HIND_PIVOT,smoothstep(.72,1.0,progress))
		# Front is +Z. Positive pitch tips the nose forward; finish just
		# short of neutral in that same direction, nose up for the hind-hoof catch.
		pitch = lerpf(_spin_from,TAU-.56,progress)
		# Limbs lead; the neck flexes next and the head/tail lag slightly.
		var unload := smoothstep(.015,.095,age)*(1.0-smoothstep(.23,.36,age))
		softness = Vector3(.08,-.10,.17)*_kick_carry*(1.0-smoothstep(0.0,.11,age))
		softness += Vector3(-.25*unload,.23*sin(TAU*clampf((age-.028)/turn_time,0.0,1.0)),-.36*unload)
		softness *= 1.0-smoothstep(.81,1.0,progress)
		pose_weight = lerpf(_kick_carry,1.0,smoothstep(0.0,.08,age))
	else:
		front_plant_offset = 0.0
		push_bend = 0.0
		# Catch on both hind hooves and absorb the impact before his chest
		# tumbles forward. The forefeet come down after the hind-leg cushion.
		hind_cushion = smoothstep(0.0,.079,age)*(1.0-smoothstep(.101,.229,age))
		var roll_down := smoothstep(.079,RECOVERY,age)
		pitch = -.56*(1.0-roll_down)
		pose_weight = 1.0-smoothstep(.074,RECOVERY,age)
		pivot = HIND_PIVOT
		var settle := clampf(age/RECOVERY,0.0,1.0)
		var rebound := sin(TAU*settle)*(1.0-settle)*(1.0-settle)
		var fore_catch := smoothstep(.109,.205,age)*(1.0-smoothstep(.233,RECOVERY,age))
		spine_flex = -.11*hind_cushion+.31*fore_catch
		softness = Vector3(.26,-.34,.48)*rebound+Vector3(0,-.18,.12)*fore_catch
	var scaled_pivot := pivot*body.scale
	body.rotation.x = wrapf(pitch,-PI,PI)
	var facing_basis := Basis(Vector3.RIGHT,body.rotation.x)
	body.position = body_home + scaled_pivot-facing_basis*scaled_pivot \
		+ visual_root.global_basis.inverse()*(Vector3.DOWN*front_plant_offset)
	if hind_cushion>0.0:
		# Compensate the hind leg's compression around its hoof marker in
		# model space only, so the knee bend doesn't slide its floor contact.
		body.position -= facing_basis*(_rear_hoof_delta()*body.scale)


func _rear_hoof_delta() -> Vector3:
	var sk := get_skeleton()
	var chain := _limbs[2]
	var intended := REAR_CUSHION_ANGLES*hind_cushion*pose_weight
	var fk := sk.get_bone_global_rest(sk.get_bone_parent(chain[0]))
	for i in chain.size():
		var bone := chain[i]
		var rest := sk.get_bone_rest(bone)
		var local_x := sk.get_bone_global_rest(bone).basis.orthonormalized().transposed()*Vector3.RIGHT
		fk *= Transform3D(rest.basis*Basis(local_x.normalized(),intended[i]),rest.origin)
	var sole := Vector3(0,-.043,.017)
	return fk*sole-sk.get_bone_global_rest(chain[3])*sole


func _fore_ground_y(visual_root: Node3D) -> float:
	var actor := visual_root.get_parent() as CollisionObject3D
	if not actor:
		return _takeoff_y
	var front := visual_root.global_position + visual_root.global_basis.z.normalized()*.30
	var query := PhysicsRayQueryParameters3D.create(front+Vector3.UP*.06,front-Vector3.UP*1.25,actor.collision_mask,[actor.get_rid()])
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and (hit.normal as Vector3).y>.65:
		return (hit.position as Vector3).y
	return _takeoff_y


func _process_modification_with_delta(_delta: float) -> void:
	if pose_weight <= 0.0:
		return
	var sk := get_skeleton()
	for data: Vector2 in [Vector2(_chest,spine_flex),Vector2(_neck,softness.x),Vector2(_head,softness.y),Vector2(_tail,softness.z)]:
		var joint := int(data.x)
		if joint>=0:
			var current := sk.get_bone_pose_rotation(joint)
			var local_x := sk.get_bone_global_pose(joint).basis.orthonormalized().transposed()*Vector3.RIGHT
			sk.set_bone_pose_rotation(joint,current*Quaternion(local_x.normalized(),data.y))
	for i in _limbs.size():
		# Same silhouette, slightly offset cartilage/hoof recovery per side.
		var stagger := 0.0 if i%2==0 else .018
		var tuck := sin(PI*clampf((age-.058-stagger)/(turn_time-.058-stagger),0.0,1.0)) if phase==2 else 0.0
		var hind := i>=2
		var angles := Vector4.ZERO
		var kick_pose := Vector4(.91,-.39,.45,-.27)*(1.0 if i==2 else .82)
		if phase == 1:
			if hind:
				angles = kick_pose
		elif phase == 2:
			if hind:
				# The kick leads the spin. Fold only after the suspended hooves
				# have been carried upward by the initial nose-over rotation.
				var tuck_in := smoothstep(.048+stagger,.164+stagger,age)
				var carry := kick_pose if _kick_carry>.001 else Vector4.ZERO
				angles = carry.lerp(Vector4(.53,-.63,.85,-.28)*tuck,tuck_in)
				var hoof_lag := sin(TAU*clampf((age-.08-stagger)/(turn_time-.08),0.0,1.0))*tuck
				angles.w += .24*hoof_lag
			else:
				# Shoulder/elbow/carpus absorb the plant, then push long before
				# the forelegs tuck for clearance and remain up at the catch.
				angles = Vector4(.20,-.42,.39,-.14)*push_bend
				angles += Vector4(-.35,.68,-1.03,.36)*tuck*smoothstep(.085,.148,age)
				angles += Vector4(-.26,.52,-.67,.23)*smoothstep(.74,1.0,age/turn_time)
			var extension := Vector4(.70,-.16,.18,-.13) if hind else Vector4(-.62,.15,-.18,.12)
			angles = angles.lerp(extension,four_leg_extension)
		elif hind:
			angles = REAR_CUSHION_ANGLES*hind_cushion
		else:
			angles = Vector4(-.26,.52,-.67,.23)
			# The free forehooves ease down one beat apart; planted rear legs
			# intentionally do not take this offset.
			var touch := sin(PI*clampf(age/RECOVERY,0.0,1.0))*(1.0 if i==0 else -.40)
			angles += Vector4(.10,-.17,.14,.17)*touch
		var chain := _limbs[i]
		for j in chain.size():
			var bone := chain[j]
			var rest := sk.get_bone_rest(bone).basis.get_rotation_quaternion()
			var local_axis := sk.get_bone_global_rest(bone).basis.orthonormalized().transposed()*Vector3.RIGHT
			var target := rest * Quaternion(local_axis.normalized(),angles[j])
			if j==0 and four_leg_extension>0.0:
				var lateral_axis := sk.get_bone_global_rest(bone).basis.orthonormalized().transposed()*Vector3.BACK
				target *= Quaternion(lateral_axis.normalized(),four_leg_extension*(.20 if i%2==1 else -.20))
			var old := sk.get_bone_pose_rotation(bone)
			sk.set_bone_pose_rotation(bone,old.slerp(target,pose_weight))
