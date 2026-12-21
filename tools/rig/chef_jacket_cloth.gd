extends RefCounted
## Sewn jacket preview: only the lower bodice has simulated guides.
## All simulated vertices are GPU skinned. The body and sleeves keep their
## original pose and do not participate in the collision solver.

const ROWS := 4
const COLS := 15
const COUNT := ROWS * COLS
const DT := 1.0 / 60.0
const MAX_TRAVEL := .080

var rig: Skeleton3D
var bones := PackedInt32Array()
var rest := PackedVector3Array()
var points := PackedVector3Array()
var prior := PackedVector3Array()
var edges := PackedInt32Array()
var lengths := PackedFloat32Array()
var stiffness := PackedFloat32Array()
var chest: int
var rest_to_body: Transform3D
var last_frame: Transform3D
var age := 0.0
var time_carry := 0.0
var resets := 0

func setup(skeleton: Skeleton3D) -> bool:
	rig = skeleton
	chest = rig.find_bone("chest")
	if chest < 0:
		return false
	rest_to_body = rig.get_bone_global_rest(chest)
	for row in ROWS:
		for col in COLS:
			var idx := rig.find_bone("chef_coat_%02d_%02d" % [row,col])
			if idx < 0 or rig.get_bone_parent(idx) != chest:
				return false
			bones.append(idx)
			rest.append(rig.get_bone_rest(idx).origin)
	for row in ROWS:
		for col in COLS:
			var a := row * COLS + col
			if col+1<COLS: _link(a,a+1,.91)
			if row+1<ROWS: _link(a,a+COLS,.94)
			if col+1<COLS and row+1<ROWS:
				_link(a,a+COLS+1,.62)
				_link(a+1,a+COLS,.62)
			if col+2<COLS: _link(a,a+2,.17)
			if row+2<ROWS: _link(a,a+COLS*2,.16)
	_reset(_chest_frame())
	return true

func _link(a: int,b: int,k: float) -> void:
	edges.append(a)
	edges.append(b)
	lengths.append(rest[a].distance_to(rest[b]))
	stiffness.append(k)

func _chest_frame() -> Transform3D:
	return rig.global_transform * rig.get_bone_global_pose(chest)

func _reset(frame: Transform3D) -> void:
	points=rest.duplicate()
	prior=rest.duplicate()
	last_frame=frame
	time_carry=0.0
	resets+=1
	_publish()

func step(frame_delta: float, wind_world: Vector3) -> void:
	if bones.size()!=COUNT or frame_delta<=0.0:
		return
	var now := _chest_frame()
	if now.origin.distance_to(last_frame.origin)>.42 or frame_delta>.20:
		_reset(now)
		return
	time_carry=minf(time_carry+frame_delta,DT*4)
	if time_carry<DT:
		return
	var n := int(time_carry/DT)
	time_carry-=float(n)*DT
	var rebase := now.affine_inverse()*last_frame
	last_frame=now
	var wind := now.basis.inverse()*wind_world.limit_length(12.0)
	var down := now.basis.inverse()*Vector3.DOWN
	for i in COUNT-COLS:
		points[i]=rebase*points[i]
		prior[i]=rebase*prior[i]
	for s in n:
		_simulate(wind,down)
	_publish()

func _simulate(wind: Vector3,down: Vector3) -> void:
	age+=DT
	for i in COUNT-COLS:
		var fabric_mass := _free(i)
		var p := points[i]
		var ruffle := 1.0 + .20 * sin(age*8.0-float(i%COLS)*.32)
		var push := wind*2.45*ruffle + down*3.1 + (rest[i]-p)*(85.0+45.0*(1.0-fabric_mass))
		points[i]=p+((p-prior[i])*.91).limit_length(.038)+push*(DT*DT*fabric_mass)
		prior[i]=p
	for iteration in 6:
		for edge in lengths.size():
			var a := edges[edge*2]
			var b := edges[edge*2+1]
			var av := _free(a)
			var bv := _free(b)
			if av+bv<=0.0: continue
			var d := points[b]-points[a]
			var length := d.length()
			if length<.00001: continue
			var correction := d * ((length-lengths[edge])/length) * stiffness[edge] / (av+bv)
			points[a]+=correction*av
			points[b]-=correction*bv
		for i in COUNT-COLS:
			points[i]=_collide(i,rest[i]+(points[i]-rest[i]).limit_length(MAX_TRAVEL))
	for i in range(COUNT-COLS,COUNT):
		points[i]=rest[i]
		prior[i]=rest[i]

func _free(i: int) -> float:
	var row := floori(float(i)/COLS)
	return float([1.0,.86,.44,0.0][row])

func _collide(i: int,p: Vector3) -> Vector3:
	# A chest-space tapered elliptical collider; stay outside the fur without
	# collision nodes or affecting any gameplay collision.
	var body := rest_to_body*p
	var bind := rest_to_body*rest[i]
	var center := Vector2(.066,.07)
	var rest_xz := Vector2(bind.x,bind.z)-center
	var xz := Vector2(body.x,body.z)-center
	var wide := Vector2(.163,.180)
	var rest_radius := (rest_xz/wide).length()
	var radius := minf(1.0,rest_radius-.068)
	var rho := (xz/wide).length()
	if rho<radius:
		xz=(xz/rho if rho>.00001 else rest_xz/rest_radius)*radius
		body.x=center.x+xz.x
		body.z=center.y+xz.y
		return rest_to_body.affine_inverse()*body
	return p

func _publish() -> void:
	for i in COUNT:
		rig.set_bone_pose_position(bones[i],points[i])

func max_edge_ratio() -> float:
	var worst := 1.0
	for e in lengths.size():
		if stiffness[e]>.85:
			worst=maxf(worst,points[edges[e*2]].distance_to(points[edges[e*2+1]])/lengths[e])
	return worst

func peak_offset() -> float:
	var largest := 0.0
	for i in COUNT-COLS:
		largest=maxf(largest,points[i].distance_to(rest[i]))
	return largest
