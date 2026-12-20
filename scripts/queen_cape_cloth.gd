extends RefCounted
## A small position-based cloth grid on the real cape surface. The first row
## follows QueenBody rigidly; six lower points simulate stretch and flutter.
## No simulated collision bodies, gameplay forces, or per-vertex CPU writes.

const PINS := 3
const ROW := 3
const POINT_COUNT := 9
var rig: Skeleton3D
var bone_ids: Array[int] = []
var rest := PackedVector3Array()
var pos := PackedVector3Array()
var old := PackedVector3Array()
var links := PackedInt32Array()
var lengths := PackedFloat32Array()
var clock := 0.0
var active := false

func setup(model: Node3D) -> bool:
	for candidate: Skeleton3D in model.find_children("*","Skeleton3D",true,false):
		if candidate.find_bone(&"CapeCloth.0")>=0:
			rig=candidate
			break
	if rig==null:
		return false
	for i in POINT_COUNT:
		var bone := rig.find_bone(StringName("CapeCloth.%d"%i))
		if bone<0:
			rig=null
			return false
		bone_ids.append(bone)
		rest.append(rig.get_bone_rest(bone).origin)
	pos=rest.duplicate()
	old=rest.duplicate()
	for row in ROW:
		for col in ROW:
			var i := row*ROW+col
			if col<ROW-1:
				_link(i,i+1)
			if row<ROW-1:
				_link(i,i+ROW)
				if col>0: _link(i,i+ROW-1)
				if col<ROW-1: _link(i,i+ROW+1)
	return true

func _link(a: int,b: int) -> void:
	if a<PINS and b<PINS: return
	links.append(a)
	links.append(b)
	lengths.append(rest[a].distance_to(rest[b]))

func step(delta: float, world_speed: Vector3, world_force: Vector3, seated: float, near: bool) -> void:
	if not is_instance_valid(rig):
		return
	if not near:
		if active:
			pos=rest.duplicate()
			old=rest.duplicate()
			_pose()
		active=false
		return
	active=true
	var dt := clampf(delta,0.0,.0334)
	var steps := maxi(1,ceili(dt*120.0))
	var h := dt / float(steps)
	var local := rig.global_basis.orthonormalized().inverse()
	var velocity := local*world_speed
	var inertia := (local*world_force).limit_length(4.0)
	var air := 1.0-smoothstep(.12,.92,seated)
	for _i in steps:
		clock+=h
		_integrate(h,velocity,inertia,air)
	_pose()

func _integrate(dt: float, velocity: Vector3, inertia: Vector3, air: float) -> void:
	var travel := clampf(Vector2(velocity.x,velocity.z).length()/.50,0.0,1.0)
	var drag := exp(-(5.6+4.0*(1.0-air))*dt)
	for i in range(PINS,POINT_COUNT):
		var r := rest[i]
		var p := pos[i]
		var row := floorf(float(i)/float(ROW))*.50
		var col := float(i%ROW)-1.0
		var gust := sin(clock*(5.4+travel*.8)+row*1.3+col*.94)
		var lag := -velocity.x*.132-inertia.x*.029
		var sweep := maxf(0.0,velocity.z)*.12+travel*.038+inertia.z*.012
		var bias := Vector3(clampf(lag,-.125,.125)+gust*.030,
			.032*travel+gust*.016,
			-.092*travel-clampf(sweep,-.018,.086)+gust*.050)*air*row
		var acceleration := (r+bias-p)*65.0
		var previous := old[i]
		old[i]=p
		pos[i]=p+(p-previous)*drag+acceleration*dt*dt
	for _pass in 4:
		for k in lengths.size():
			var a := links[k*2]
			var b := links[k*2+1]
			var v := pos[b]-pos[a]
			var d := v.length()
			if d<.001: continue
			var shift := v*((d-lengths[k])/d)*.62
			if a<PINS:
				pos[b]-=shift
			else:
				pos[a]+=shift*.5
				pos[b]-=shift*.5
		for i in range(PINS,POINT_COUNT):
			var r := rest[i]
			var p := pos[i]
			# Backstop keeps the cloth outside the torso, and the hem
			# cannot drop through the seated floor.
			p.x=clampf(p.x,r.x-.12,r.x+.12)
			p.y=clampf(p.y,r.y-(.005+.048*air),r.y+.08)
			p.z=clampf(p.z,r.z-.19,r.z+.014)
			pos[i]=p

func _pose() -> void:
	for i in POINT_COUNT:
		rig.set_bone_pose_position(bone_ids[i],pos[i])
