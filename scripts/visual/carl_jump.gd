extends SkeletonModifier3D
## Carl's playable-only bovine jump pose; the shared NPC model stays unchanged.
const RECOVERY := .25
var phase := 0 # 1 kick, 2 backward rotation, 3 hind-foot plant/settle
var age := 0.0
var turn_time := .42
var pitch := 0.0
var pose_weight := 0.0
var body: Node3D
var body_home: Vector3
var _limbs: Array[PackedInt32Array] = []
# The original upper/lower weights are kept above each new articulation.
const HOCK_Y := .145
const FETLOCK_Y := .059
# Model-space joint centers surveyed from the four actual welded hoof shells.
# The scanned stance is asymmetric; mirror-copying generic axes puts pivots
# outside the feet and makes the toes describe oversized arcs.
const DISTAL_PIVOTS := [
	[Vector3(-.056,HOCK_Y,.153),Vector3(-.065,FETLOCK_Y,.114)],
	[Vector3(.147,HOCK_Y,.068),Vector3(.143,FETLOCK_Y,.065)],
	[Vector3(-.20,HOCK_Y,-.36),Vector3(-.187,FETLOCK_Y,-.348)],
	[Vector3(.037,HOCK_Y,-.415),Vector3(.032,FETLOCK_Y,-.429)],
]
const SOLE_CENTERS := [Vector2(-.056,.146),Vector2(.149,.093),Vector2(-.195,-.325),Vector2(.044,-.408)]
const PIVOT := Vector3(0,.48,-.055)
const HIND_PIVOT := Vector3(0,.012,-.296)


static var _gait_library: AnimationLibrary


func install_gaits(player: AnimationPlayer) -> void:
	if _limbs.size()!=4 or player==null or not player.has_animation_library(&""):
		return
	if _gait_library==null:
		_gait_library=player.get_animation_library(&"").duplicate() as AnimationLibrary
		_gait_library.remove_animation(&"walk")
		_gait_library.remove_animation(&"run")
		_gait_library.add_animation(&"walk",preload("res://animations/walk/carl_playable_walk.res"))
		_gait_library.add_animation(&"run",preload("res://animations/walk/carl_playable_run.res"))
	player.remove_animation_library(&"")
	player.add_animation_library(&"",_gait_library)


func setup(mesh_root: Node3D, sk: Skeleton3D) -> void:
	body = mesh_root
	body_home = body.position
	for prefix: String in ["front", "back"]:
		for side: String in [".L",".R"]:
			var upper := sk.find_bone(prefix+"upper"+side)
			var lower := sk.find_bone(prefix+"lower"+side)
			if upper < 0 or lower < 0:
				return
			var measured: Array = DISTAL_PIVOTS[_limbs.size()]
			var distal := _add_joint(sk, lower, prefix+("carpus" if prefix=="front" else "hock")+side,measured[0])
			var fetlock := _add_joint(sk, distal, prefix+"fetlock"+side,measured[1])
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
	var planted_binds: Array[int] = []
	for chain in _limbs:
		for old_bind in skin.get_bind_count():
			if skin.get_bind_name(old_bind) != sk.get_bone_name(chain[1]) and skin.get_bind_bone(old_bind) != chain[1]:
				continue
			var first_new := skin.get_bind_count()
			for joint_i in [chain[2],chain[3]]:
				skin.add_named_bind(sk.get_bone_name(joint_i),sk.get_bone_global_rest(joint_i).affine_inverse())
			lookup[old_bind] = first_new
			planted_binds.append(first_new+1)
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
				# The scan distributed some rigid sole vertices to root, tail or
				# the other hoof. Restore their own fetlock, fading into the
				# pre-existing skin around the ankle. Rest vertices do not move.
				var q := pos[i]
				if planted_binds.size()==4:
					var foot := 0
					var gap := INF
					for j in SOLE_CENTERS.size():
						var d: float = Vector2(q.x,q.z).distance_to(SOLE_CENTERS[j])
						if d<gap:
							gap=d
							foot=j
					var amount := (1.0-smoothstep(.060,.108,gap))*(1.0-smoothstep(.024,.097,q.y))
					if amount>.0:
						for key in candidates:
							candidates[key] *= 1.0-amount
						_acc(candidates,planted_binds[foot],amount)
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
	phase = 1 if first else 2
	age = 0.0
	if not first:
		turn_time = clampf(launch/30.0,.25,.44)


func cancel() -> void:
	if phase != 0:
		phase = 0
		pose_weight = 0.0
		pitch = 0.0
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
	if phase == 1:
		var impulse := smoothstep(0.0,.06,age)*(1.0-smoothstep(.145,.31,age))
		pitch = -.06 + .25*impulse
		pose_weight = impulse
	elif phase == 2:
		var progress := smoothstep(0.0,turn_time,age)
		pivot = PIVOT.lerp(HIND_PIVOT,smoothstep(.72,1.0,progress))
		# Front of the imported cow is +Z: negative pitch starts nose-up.
		pitch = -TAU*progress-.56*smoothstep(0.0,.09,age)*smoothstep(.72,1.0,progress)
		pose_weight = smoothstep(0.0,.08,age)
	else:
		pitch = -.56*(1.0-smoothstep(.035,RECOVERY,age))
		pose_weight = 1.0-smoothstep(.035,RECOVERY,age)
		# A pitch that pivots about the planted hind-hoof line, not the chest.
		pivot = HIND_PIVOT
	var scaled_pivot := pivot*body.scale
	body.rotation.x = wrapf(pitch,-PI,PI)
	body.position = body_home + scaled_pivot-Basis(Vector3.RIGHT,body.rotation.x)*scaled_pivot


func _process_modification_with_delta(_delta: float) -> void:
	if pose_weight <= 0.0:
		return
	var sk := get_skeleton()
	var tuck := sin(PI*clampf(age/turn_time,0.0,1.0)) if phase==2 else 0.0
	for i in _limbs.size():
		var hind := i>=2
		var angles := Vector4.ZERO
		if phase == 1:
			if hind:
				var high := 1.0 if i==2 else .82
				angles = Vector4(.91,-.39,.45,-.27)*high
			else:
				angles = Vector4(.24,-.28,.36,-.10)
		elif phase == 2:
			angles = Vector4(.53,-.63,.85,-.28)*tuck if hind else Vector4(-.35,.68,-1.03,.36)*tuck
			# Open the hind legs before contact; keep forelegs folded.
			if not hind:
				angles += Vector4(-.26,.52,-.67,.23)*smoothstep(.74,1.0,age/turn_time)
		elif not hind:
			angles = Vector4(-.26,.52,-.67,.23)
		var chain := _limbs[i]
		for j in chain.size():
			var bone := chain[j]
			var rest := sk.get_bone_rest(bone).basis.get_rotation_quaternion()
			var local_axis := sk.get_bone_global_rest(bone).basis.orthonormalized().transposed()*Vector3.RIGHT
			var target := rest * Quaternion(local_axis.normalized(),angles[j])
			var old := sk.get_bone_pose_rotation(bone)
			sk.set_bone_pose_rotation(bone,old.slerp(target,pose_weight))
