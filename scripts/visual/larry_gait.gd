extends RefCounted
## A playable llama's support pattern, baked onto Larry's original pad joints.
## The imported GLB stays untouched. Install the action set on the private library.
const LEGS := ["BL","FL","BR","FR"]
const KEYS := 96
static var _cache: Dictionary = {}


static func apply(player: AnimationPlayer, sk: Skeleton3D, figure: Node3D = null, floor_y: float = INF) -> void:
	if not player or not sk or not player.has_animation_library(&""):
		return
	var lib := player.get_animation_library(&"")
	if not _cache.has(lib):
		var next := lib.duplicate() as AnimationLibrary
		var ground_shift := _weighted_pad_datum(figure,sk,floor_y)
		for key in [&"walk",&"run"]:
			if not lib.has_animation(key):
				continue
			var clip := _bake(lib.get_animation(key),sk,key==&"run",ground_shift)
			if clip:
				next.remove_animation(key)
				next.add_animation(key,clip)
		if sk.get_bone_count() == 32 and sk.find_bone("mug") >= 0:
			var actions := preload("res://animations/basic/larry_actions.res") as AnimationLibrary
			for key in actions.get_animation_list():
				if next.has_animation(key):
					next.remove_animation(key)
				next.add_animation(key, actions.get_animation(key))
		_cache[lib]=next
	player.remove_animation_library(&"")
	player.add_animation_library(&"",_cache[lib])


## Pose coordinates are local to the Skeleton, not to the capsule. Preserve
## the fit/collider, but use the actual weighted pads for the visual datum;
## temporary equipment does not contribute to the actor's fit bounds.
static func _weighted_pad_datum(figure: Node3D, sk: Skeleton3D, floor_y: float) -> float:
	if not figure or not is_finite(floor_y):
		return 0.0
	var feet := [&"BL_hoof",&"FL_hoof",&"BR_hoof",&"FR_hoof"]
	var lows := [INF,INF,INF,INF]
	for part: MeshInstance3D in figure.find_children("*","MeshInstance3D",true,false):
		if not part.mesh or not part.skin:
			continue
		var pad_bind := {}
		for bind in part.skin.get_bind_count():
			var label:=part.skin.get_bind_name(bind)
			var index:=part.skin.get_bind_bone(bind) if label==&"" else sk.find_bone(label)
			if index<0:
				continue
			var foot:=feet.find(sk.get_bone_name(index))
			if foot>=0:
				pad_bind[bind]=[foot,sk.get_bone_global_rest(index)*part.skin.get_bind_pose(bind)]
		for surface in part.mesh.get_surface_count():
			var content:=part.mesh.surface_get_arrays(surface)
			if content[Mesh.ARRAY_BONES]==null:
				continue
			var verts:PackedVector3Array=content[Mesh.ARRAY_VERTEX]
			var joins:PackedInt32Array=content[Mesh.ARRAY_BONES]
			var weights:PackedFloat32Array=content[Mesh.ARRAY_WEIGHTS]
			if joins.is_empty() or verts.is_empty():
				continue
			@warning_ignore("integer_division")
			var stride:=joins.size()/verts.size()
			for j in joins.size():
				if weights[j]<.52 or not pad_bind.has(joins[j]):
					continue
				var pair: Array=pad_bind[joins[j]]
				@warning_ignore("integer_division")
				var p: Vector3=pair[1]*verts[j/stride]
				lows[pair[0]]=minf(lows[pair[0]],p.y)
	if not is_finite(lows.max()):
		return 0.0
	var datum: float = (lows[0]+lows[1]+lows[2]+lows[3])*.25
	return clampf(floor_y-datum,-.16,.12)


static func _bake(source: Animation, sk: Skeleton3D, run: bool, ground_shift: float) -> Animation:
	var sy := sk.find_bone("root")
	if sy<0:
		return null
	var legs: Array[PackedInt32Array] = []
	for label: String in LEGS:
		var part := PackedInt32Array()
		for end: String in ["_upper","_lower","_hoof"]:
			var joint := sk.find_bone(label+end)
			if joint<0:
				return null
			part.append(joint)
		legs.append(part)
	var root_path:=NodePath()
	for track in source.get_track_count():
		var at := source.track_get_path(track)
		if at.get_subname_count()==1 and at.get_subname(0)==&"root":
			root_path=NodePath(String(at).get_slice(":",0))
			break
	if root_path.is_empty():
		return null
	var probe := Skeleton3D.new()
	for id in sk.get_bone_count():
		probe.add_bone(sk.get_bone_name(id))
		probe.set_bone_parent(id,sk.get_bone_parent(id))
		probe.set_bone_rest(id,sk.get_bone_rest(id))
	probe.reset_bone_poses()
	var clip := source.duplicate() as Animation
	clip.loop_mode=Animation.LOOP_LINEAR
	var root_track := _empty_track(clip,root_path,&"root",Animation.TYPE_POSITION_3D)
	var body_tracks: Array[Vector3i] = []
	for bone in [&"root",&"hips",&"chest"]:
		var at := NodePath(String(root_path)+":"+String(bone))
		body_tracks.append(Vector3i(sk.find_bone(bone),source.find_track(at,Animation.TYPE_POSITION_3D),
			source.find_track(at,Animation.TYPE_ROTATION_3D)))
	var tracks: Array[PackedInt32Array] = []
	for chain in legs:
		for bone in chain:
			# Some source .res clips use absolute limb translations. Those
			# are from a different stance and can collapse the weighted calf.
			var pos_path := NodePath(String(root_path)+":"+String(sk.get_bone_name(bone)))
			var tr := clip.find_track(pos_path,Animation.TYPE_POSITION_3D)
			if tr>=0:
				clip.remove_track(tr)
	# Track indices stay stable from this point onward.
	root_track=clip.find_track(NodePath(String(root_path)+":root"),Animation.TYPE_POSITION_3D)
	for chain in legs:
		var entry := PackedInt32Array()
		for bone in chain:
			entry.append(_empty_track(clip,root_path,sk.get_bone_name(bone),Animation.TYPE_ROTATION_3D))
		tracks.append(entry)
	for tick in KEYS+1:
		var phi := float(tick%KEYS)/KEYS
		var at := phi*source.length
		var when := float(tick)/KEYS*source.length
		for item in body_tracks:
			if item.x<0:
				continue
			if item.y>=0 and item.x!=sy:
				probe.set_bone_pose_position(item.x,source.position_track_interpolate(item.y,at))
			if item.z>=0:
				probe.set_bone_pose_rotation(item.x,source.rotation_track_interpolate(item.z,at))
		# Match the rest-ground reference used by the shipped capsule. The
		# legacy walk's root sat ~.30 below rest, unlike idle or leap.
		var body := sk.get_bone_rest(sy).origin
		body.x += (.034 if run else .026)*sin(TAU*(phi-.19))
		body.y += ground_shift+(-.058 if run else -.025)+(.018 if run else .007)*cos(2.0*TAU*(phi-.07))
		probe.set_bone_pose_position(sy,body)
		clip.position_track_insert_key(root_track,when,body)
		for limb in legs.size():
			var chain := legs[limb]
			for bone in chain:
				probe.set_bone_pose_rotation(bone,sk.get_bone_rest(bone).basis.get_rotation_quaternion())
			var phase := fposmod(phi-(.50 if limb>=2 else 0.0)-((.06 if run else .10) if limb%2==1 else 0.0),1.0)
			_stride(probe,chain,phase,run,ground_shift)
			for j in 3:
				clip.rotation_track_insert_key(tracks[limb][j],when,probe.get_bone_pose_rotation(chain[j]))
	probe.free()
	return clip


static func _empty_track(clip: Animation, path: NodePath, bone: StringName, type: int) -> int:
	var key:=NodePath(String(path)+":"+String(bone))
	var slot:=clip.find_track(key,type)
	if slot<0:
		slot=clip.add_track(type)
		clip.track_set_path(slot,key)
	else:
		while clip.track_get_key_count(slot)>0:
			clip.track_remove_key(slot,clip.track_get_key_count(slot)-1)
	clip.track_set_interpolation_type(slot,Animation.INTERPOLATION_LINEAR)
	return slot


static func _global(sk: Skeleton3D, b: int) -> Transform3D:
	var out:=Transform3D.IDENTITY
	while b>=0:
		var t:=Transform3D(Basis(sk.get_bone_pose_rotation(b)).scaled_local(sk.get_bone_pose_scale(b)),
			sk.get_bone_pose_position(b))
		out=t*out
		b=sk.get_bone_parent(b)
	return out


static func _aim(sk: Skeleton3D, from: int, dest: int, desired: Vector3) -> void:
	var actual:=_global(sk,from)
	var a: Vector3 = actual.basis.orthonormalized().inverse()*(_global(sk,dest).origin-actual.origin)
	var b: Vector3 = actual.basis.orthonormalized().inverse()*desired
	if a.length_squared()<1e-8 or b.length_squared()<1e-8:
		return
	sk.set_bone_pose_rotation(from,(sk.get_bone_pose_rotation(from)*Quaternion(a.normalized(),b.normalized())).normalized())


static func _stride(sk: Skeleton3D, chain: PackedInt32Array, phase: float, run: bool, ground_shift: float) -> void:
	var support := .49 if run else .64
	var radius := .136 if run else .106
	var swing := clampf((phase-support)/(1.0-support),0.0,1.0)
	var lift := pow(sin(PI*swing),2.0)
	var stance_speed := -2.0*radius/support
	var u:=swing
	var tang:=stance_speed*(1.0-support)
	var arc:= -radius + (2.0*radius)*smoothstep(0.0,1.0,u) + tang*(2.0*u*u*u-3.0*u*u+u)
	var travel:=radius+stance_speed*phase if phase<support else arc
	var flat:=sk.get_bone_global_rest(chain[2])
	var wanted:=flat.origin+Vector3(0,ground_shift+lift*(.106 if run else .066),travel)
	var a:=_global(sk,chain[0]).origin
	var knee:=_global(sk,chain[1]).origin
	var end:=_global(sk,chain[2]).origin
	var l1 := a.distance_to(knee)
	var l2 := knee.distance_to(end)
	var ray := (wanted-a).normalized()
	var reach := clampf(a.distance_to(wanted),absf(l1-l2)+.002,l1+l2-.001)
	var along := (reach*reach+l1*l1-l2*l2)/(2.0*reach)
	var across := sqrt(maxf(0.0,l1*l1-along*along))
	# This three-joint game rig uses the same native forward elbow/nodal
	# bias on all four legs. Use that existing bend side, never a reverse knee.
	var pole := (Vector3.BACK-ray*ray.dot(Vector3.BACK)).normalized()
	var joint := a+ray*along+pole*across
	_aim(sk,chain[0],chain[1],joint-a)
	_aim(sk,chain[1],chain[2],a+ray*reach-joint)
	# A near-flat pad engages in support and follows through after the lower
	# limb during swing; no padded-foot articulation is added to non-gaits.
	var breakover:=.12*smoothstep(support-.13,support,phase)*(1.0-smoothstep(support,support+.12,phase))
	var toe:=breakover+(.31 if run else .23)*smoothstep(0.0,.38,u)*(1.0-smoothstep(.60,1.0,u))
	var absolute:=Basis(Vector3.RIGHT,toe)*flat.basis.orthonormalized()
	var parent:=_global(sk,chain[1]).basis.orthonormalized()
	sk.set_bone_pose_rotation(chain[2],(parent.inverse()*absolute).get_rotation_quaternion())
