extends Node3D
## 42 coarse sewn-cloth particles (two 3x7 ribbons). The original detached
## triangles, UVs, indices and material stay intact. A per-instance transport
## skin carries the sewn lattice to the render mesh on the GPU.
## attach(source_mesh, owner_body, skeleton) after Larry's real rig is installed.
const COLS := 3
const ROWS := 7
const STRIDE := COLS * ROWS
const COUNT := 2 * STRIDE
const FIRST_Y := -.059
const LAST_Y := -.405
const FIXED_HZ := 60.0
const STRETCH_PASSES := 8
const TELEPORT := 1.65
const RAW_HOOF_LINK := .20962125

class Surface:
	var verts: PackedVector3Array

var source: MeshInstance3D
var actor: Node3D
var rig: Skeleton3D
var _asset_scale := 1.0
var _neck := -1
var _chest := -1
var _mesh: ArrayMesh
var _transport: Skeleton3D
var _surfaces: Array[Surface] = []
var _cage_rest := PackedVector3Array()
var _current := PackedVector3Array()
var _previous := PackedVector3Array()
var _targets := PackedVector3Array()
var _deltas := PackedVector3Array()
var _weight := PackedFloat32Array()
var _edges := PackedInt32Array() # packed A, B indices
var _lengths := PackedFloat32Array()
var _stretch := PackedFloat32Array()
var _rest_frames: Array[Basis] = []
var _frames: Array[Basis] = []
var _prev_transform := Transform3D.IDENTITY
var _primed := false
var _steps := 0
var _clock := 0.0
var _seed := 0.0
var _neck_rest_inv := Transform3D.IDENTITY
var _chest_rest_inv := Transform3D.IDENTITY
var _pose_n := Transform3D.IDENTITY
var _pose_c := Transform3D.IDENTITY
var _pose_ci := Transform3D.IDENTITY
var _wind: Node
var _spare := 0.0
var _point_count := 0
var reset_count := 0


static func attach(source_mesh: MeshInstance3D, owner_body: Node3D, skeleton: Skeleton3D) -> Node3D:
	if not is_instance_valid(source_mesh) or not is_instance_valid(owner_body) or not is_instance_valid(skeleton):
		return null
	if source_mesh.has_node("LarryClothSolver"):
		return source_mesh.get_node("LarryClothSolver") as Node3D
	if not source_mesh.mesh is ArrayMesh or source_mesh.skin:
		return null # Work never moves onto Larry's original baked/rigged body.
	var sim := new()
	sim.name = "LarryClothSolver"
	sim.source = source_mesh
	sim.actor = owner_body
	sim.rig = skeleton
	sim.process_physics_priority = 90
	source_mesh.add_child(sim)
	return sim


func _ready() -> void:
	_neck = rig.find_bone("neck")
	_chest = rig.find_bone("chest")
	if _neck < 0 or _chest < 0:
		set_physics_process(false)
		return
	# Production imports bake their root scale into skin positions.
	# Solve in the authored chart and scale only at the mesh boundary.
	var hoof := rig.find_bone("FL_hoof")
	if hoof>=0:
		_asset_scale = maxf(.001,rig.get_bone_rest(hoof).origin.length()/RAW_HOOF_LINK)
	_neck_rest_inv = rig.get_bone_global_rest(_neck).affine_inverse()
	_chest_rest_inv = rig.get_bone_global_rest(_chest).affine_inverse()
	_seed = float(get_instance_id() % 71) * .113
	_wind = get_node_or_null("/root/Wind")
	var imported := source.mesh as ArrayMesh
	for si in imported.get_surface_count():
		var raw := imported.surface_get_arrays(si)
		var part := Surface.new()
		part.verts = raw[Mesh.ARRAY_VERTEX]
		_surfaces.append(part)
		_point_count += part.verts.size()
	_make_seams()
	if not _make_transport_skin(imported):
		set_physics_process(false)
		return
	_update_anchors()
	reset_cloth()


func _make_transport_skin(input: ArrayMesh) -> bool:
	if input.get_blend_shape_count() != 0:
		return false
	_transport = Skeleton3D.new()
	_transport.name = "LarryClothTransport"
	source.add_child(_transport)
	var binds := Skin.new()
	for i in COUNT+2:
		var origin := _cage_rest[i]*_asset_scale if i < COUNT else Vector3.ZERO
		var rest := Transform3D(Basis.IDENTITY,origin)
		_transport.add_bone("Ribbon%d"%i)
		_transport.set_bone_rest(i,rest)
		_transport.set_bone_pose_position(i,origin)
		binds.add_bind(i,rest.affine_inverse())
	var new_mesh := ArrayMesh.new()
	for si in input.get_surface_count():
		var a := input.surface_get_arrays(si)
		var verts := _surfaces[si].verts
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(verts.size()*8)
		weights.resize(verts.size()*8)
		for i in verts.size():
			var p := verts[i]/_asset_scale
			var start := 8*i
			var row := clampf((FIRST_Y-p.y)/(FIRST_Y-LAST_Y),0.,1.)*(ROWS-1)
			var width := lerpf(.065,.092,row/(ROWS-1))
			var left := clampf((p.x+.079)/width+.5,0.,1.)*(COLS-1)
			var right := clampf((p.x-.075)/width+.5,0.,1.)*(COLS-1)
			var side := smoothstep(-.038,.038,p.x)
			var loose := (1.0-smoothstep(-.130,-.051,p.y))*smoothstep(.445,.545,p.z)
			var high := smoothstep(-.065,.105,p.y)
			bones[start] = COUNT
			bones[start+1] = COUNT+1
			weights[start] = (1.-loose)*(1.-high)
			weights[start+1] = (1.-loose)*high
			_chart_into(bones,weights,start+2,0,row,left,loose*(1.-side))
			_chart_into(bones,weights,start+5,1,row,right,loose*side)
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		var material := source.get_surface_override_material(si)
		if material == null: material = input.surface_get_material(si)
		new_mesh.add_surface_from_arrays(input.surface_get_primitive_type(si),a,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		new_mesh.surface_set_material(si,material)
		new_mesh.surface_set_name(si,input.surface_get_name(si))
	source.skeleton = NodePath("LarryClothTransport")
	source.skin = binds
	source.mesh = new_mesh
	source.custom_aabb = input.get_aabb().grow(.39)
	_mesh = new_mesh
	return not _surfaces.is_empty()


func _chart_into(bones:PackedInt32Array, weights:PackedFloat32Array, at:int,
		side:int,row:float,col:float,weight:float) -> void:
	var y := mini(int(row),ROWS-2)
	var x := mini(int(col),COLS-2)
	var t := row-y
	var s := col-x
	var base := side*STRIDE+y*COLS+x
	if s+t<=1.0:
		bones[at] = base
		bones[at+1] = base+1
		bones[at+2] = base+COLS
		weights[at] = (1.0-s-t)*weight
		weights[at+1] = s*weight
		weights[at+2] = t*weight
	else:
		bones[at] = base+COLS+1
		bones[at+1] = base+1
		bones[at+2] = base+COLS
		weights[at] = (s+t-1.0)*weight
		weights[at+1] = (1.0-t)*weight
		weights[at+2] = (1.0-s)*weight


func _make_seams() -> void:
	_cage_rest.resize(COUNT)
	_current.resize(COUNT)
	_previous.resize(COUNT)
	_targets.resize(COUNT)
	_deltas.resize(COUNT)
	_weight.resize(COUNT)
	_rest_frames.resize(COUNT)
	_frames.resize(COUNT)
	for side in 2:
		for y in ROWS:
			var t := float(y)/(ROWS-1)
			var mid := lerpf(-.079,-.104,t) if side == 0 else lerpf(.075,.103,t)
			var width := lerpf(.065,.092,t)
			for x in COLS:
				var index := side*STRIDE+y*COLS+x
				var s := float(x)/(COLS-1) - .5
				var p := Vector3(mid+s*width,lerpf(FIRST_Y,LAST_Y,t),_estimate_surface_z(mid+s*width,lerpf(FIRST_Y,LAST_Y,t)))
				# Match the seam rest lengths to the contact surface. A resting
				# collider cannot force the pinned lattice to start stretched.
				p.z = maxf(p.z,_proxy_front(p,Vector3(0,-.22,.358),Vector3(.229,.314,.209))+.014)
				p.z = maxf(p.z,_proxy_front(p,Vector3(0,-.015,.387),Vector3(.149,.196,.161))+.014)
				_cage_rest[index] = p
				_weight[index] = 0.0 if y == 0 else (.48 if y == 1 else 1.0)
	for side in 2:
		for y in ROWS:
			for x in COLS:
				var a := side*STRIDE+y*COLS+x
				if x+1<COLS: _sew(a,a+1,.90) # width
				if y+1<ROWS: _sew(a,a+COLS,.94) # length
				if y+1<ROWS and x+1<COLS:
					_sew(a,a+COLS+1,.62)
					_sew(a+1,a+COLS,.62) # shear
				if y+2<ROWS: _sew(a,a+2*COLS,.14) # soft fold memory
				_rest_frames[a] = _frame_at(_cage_rest,a)


func _proxy_front(p:Vector3,c:Vector3,r:Vector3) -> float:
	var x := (p.x-c.x)/r.x
	var y := (p.y-c.y)/r.y
	return c.z+r.z*sqrt(maxf(0.0,1.0-x*x-y*y))


func _estimate_surface_z(x:float,y:float) -> float:
	var sum := 0.0
	var total := 0.0
	for surface in _surfaces:
		for vtx in surface.verts:
			var p := vtx/_asset_scale
			if p.z < .485 or absf(p.y-y) > .08 or absf(p.x-x) > .12:
				continue
			var v := 1.0 / (.0028 + (p.x-x)*(p.x-x) + (p.y-y)*(p.y-y))
			sum += v*p.z
			total += v
	return clampf(sum/total,.539,.660) if total>0.001 else .602


func _sew(a:int,b:int,stiffness:float) -> void:
	_edges.append(a)
	_edges.append(b)
	_lengths.append(_cage_rest[a].distance_to(_cage_rest[b]))
	_stretch.append(stiffness)


func _update_anchors() -> void:
	var from_skeleton := source.global_transform.affine_inverse()*rig.global_transform
	var to_skeleton := from_skeleton.affine_inverse()
	var collapse = actor.get("death_rig")
	var neck_pose: Transform3D = collapse.attachment_pose(_neck) if is_instance_valid(collapse) else rig.get_bone_global_pose(_neck)
	var chest_pose: Transform3D = collapse.attachment_pose(_chest) if is_instance_valid(collapse) else rig.get_bone_global_pose(_chest)
	_pose_n = from_skeleton*neck_pose*_neck_rest_inv*to_skeleton
	_pose_c = from_skeleton*chest_pose*_chest_rest_inv*to_skeleton
	_pose_c.origin /= _asset_scale
	_pose_n.origin /= _asset_scale
	_pose_ci = _pose_c.affine_inverse()
	for i in COUNT:
		var p := _cage_rest[i]
		var w := smoothstep(-.065,.105,p.y)
		_targets[i] = (_pose_c*p).lerp(_pose_n*p,w)


func reset_cloth() -> void:
	if _mesh == null:
		return
	_update_anchors()
	for i in COUNT:
		_current[i] = _targets[i]
		_previous[i] = _targets[i]
	_prev_transform = source.global_transform
	_primed = true
	_spare = 0.0
	reset_count += 1
	_write_mesh()


func _physics_process(dt: float) -> void:
	if _mesh == null or not is_instance_valid(actor) or not is_instance_valid(rig):
		return
	_update_anchors()
	var frame := source.global_transform
	var displacement := frame.origin.distance_to(_prev_transform.origin)
	var facing_dot := frame.basis.z.normalized().dot(_prev_transform.basis.z.normalized())
	if not _primed or displacement > TELEPORT or facing_dot < .29 or dt > .12:
		reset_cloth()
		return
	var carry := frame.affine_inverse() * _prev_transform
	carry.origin /= _asset_scale
	_prev_transform = frame
	for i in COUNT:
		_current[i] = carry*_current[i]
		_previous[i] = carry*_previous[i]
	# Fixed, bounded solver. Matching seat avatars never share arrays or history.
	_spare = minf(_spare+dt,.05)
	while _spare >= (1.0/FIXED_HZ)-.0000001:
		_solve(1.0/FIXED_HZ,frame)
		_spare -= 1.0/FIXED_HZ
	_steps += 1
	# Only the simulated transport transforms are uploaded; geometry remains static.
	_write_mesh()


func _solve(dt:float,frame:Transform3D) -> void:
	_clock += dt
	var breeze := Vector3.ZERO
	if is_instance_valid(_wind) and _wind.has_method("at"):
		breeze = _wind.at(actor.global_position)
	var inv := frame.basis.inverse()
	var gravity := (inv*Vector3(0,-6.2,0))/_asset_scale
	var air := (inv*breeze/_asset_scale).limit_length(14.0)
	for i in COUNT:
		var y := (i % STRIDE) / COLS
		if _weight[i] <= 0.0:
			_current[i] = _targets[i]
			_previous[i] = _targets[i]
			continue
		var old := _current[i]
		var side := float(i/STRIDE)
		var hem := float(y)/(ROWS-1)
		var flutter := Vector3(sin(_clock*9.0+side*2.5+_seed)*.43,0,
			sin(_clock*11.0+side*2.9+_seed+hem*1.5)*.72)*(.55+air.length()*.16)*hem
		var force := gravity+air*.36+flutter
		# Mild weave shape memory keeps the original drape when settled rather
		# than forcing both tails to the same artificial bend.
		force += (_targets[i]-old)*(7.0+_weight[i]*2.0)
		var vel := (old-_previous[i]).limit_length(.057)*.901
		_current[i] = old+vel+force*dt*dt
		_previous[i] = old
	for _pass in STRETCH_PASSES:
		for k in _lengths.size():
			var a := _edges[2*k]
			var b := _edges[2*k+1]
			var wa := _weight[a]
			var wb := _weight[b]
			var d := _current[b]-_current[a]
			var l := d.length()
			if wa+wb<.01 or l<.000001:
				continue
			var stiffness := 1.0 if _stretch[k]>.8 and l>_lengths[k] else _stretch[k]
			var corr := d*((l-_lengths[k])/l*stiffness/(wa+wb))
			_current[a] += corr*wa
			_current[b] -= corr*wb
		for i in COUNT:
			if _weight[i] <= 0.0:
				_current[i] = _targets[i]
				continue
			if (i%STRIDE)/COLS == 1:
				_current[i] = _current[i].lerp(_targets[i],.15)
			_current[i] = _targets[i]+(_current[i]-_targets[i]).limit_length(.30)
			_current[i] = _outside_ellipsoid(_current[i],Vector3(0,-.22,.358),Vector3(.229,.314,.209))
			_current[i] = _outside_ellipsoid(_current[i],Vector3(0,-.015,.387),Vector3(.149,.196,.161))

	_limit_maximum_strain()


func _limit_maximum_strain() -> void:
	# A seam anchored while its adjacent cloth hits a proxy can need one
	# final strain pass. Blend toward the *animated*, already clear rest
	# drape instead of allowing a squeezed link to grow like rubber.
	for side in 2:
		for _repair in 3:
			var worst := 1.0
			for k in _lengths.size():
				var a := _edges[2*k]
				if a/STRIDE != side or _stretch[k] < .81:
					continue
				var b := _edges[2*k+1]
				worst = maxf(worst,_current[a].distance_to(_current[b])/_lengths[k])
			if worst < 1.235:
				break
			var amount := clampf(.198/(worst-1.0),.18,.87)
			for i in range(side*STRIDE,(side+1)*STRIDE):
				if _weight[i] <= 0.0:
					continue
				var old := _current[i]
				var p := _targets[i].lerp(old,amount)
				p = _outside_ellipsoid(p,Vector3(0,-.22,.358),Vector3(.229,.314,.209))
				p = _outside_ellipsoid(p,Vector3(0,-.015,.387),Vector3(.149,.196,.161))
				_current[i] = p
				_previous[i] += (p-old)*.7


func _outside_ellipsoid(p:Vector3, center:Vector3,radii:Vector3) -> Vector3:
	var local := _pose_ci*p
	var direction := (local-center)/radii
	var l := direction.length()
	if l>=1.0:
		return p
	# Front fabric never jumps across the chest axis even after a fast turn.
	direction.z = maxf(direction.z,.25)
	return _pose_c*(center+direction.normalized()*radii)


func _frame_at(points:PackedVector3Array,i:int) -> Basis:
	var base := (i/STRIDE)*STRIDE
	var y := ((i-base)/COLS)
	var row := base+y*COLS
	var col := i-row
	var x := (points[row+COLS-1]-points[row]).normalized()
	var down := points[base+mini(y+1,ROWS-1)*COLS+col]-points[base+maxi(y-1,0)*COLS+col]
	var up := (-down).slide(x).normalized()
	var z := x.cross(up).normalized()
	if x.length_squared()<.5 or up.length_squared()<.5 or z.length_squared()<.5:
		return Basis.IDENTITY
	return Basis(x,up,z)


func _write_mesh() -> void:
	# GPU skinning is only how the real constraint result reaches the original
	# triangles. It does not replace the independently simulated ribbons.
	for i in COUNT:
		_frames[i] = _frame_at(_current,i)*_rest_frames[i].transposed()
		_transport.set_bone_pose(i,Transform3D(_frames[i],_current[i]*_asset_scale))
	_transport.set_bone_pose(COUNT,Transform3D(_pose_c.basis,_pose_c.origin*_asset_scale))
	_transport.set_bone_pose(COUNT+1,Transform3D(_pose_n.basis,_pose_n.origin*_asset_scale))
