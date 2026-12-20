extends SkeletonModifier3D
## Small visual-only follow-through on Belton's existing pelvis detail and tail.
## Independent of movement/collision, with no changes to the boxer reference pose.
var driver: CharacterBody3D
var detail := -1
var tail := -1
var offset := Vector3.ZERO
var tail_angle := Vector3.ZERO
var _detail_speed := Vector3.ZERO
var _tail_speed := Vector3.ZERO
var _last_velocity := Vector3.ZERO
var _last_pos := Vector3.ZERO
var _grounded := false
var _primed := false

static func attach(model: Node3D, actor: CharacterBody3D) -> void:
	var rigs := model.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():return
	var sk := rigs[0] as Skeleton3D
	if sk.find_bone("jiggle")<0 or sk.find_bone("tail")<0:return
	var spring=(load("res://scripts/visual/belton_secondary_spring.gd") as GDScript).new()
	spring.name="BeltonSecondarySpring"
	spring.driver=actor
	sk.add_child(spring)

func _ready() -> void:
	var sk := get_skeleton()
	detail=sk.find_bone("jiggle")
	tail=sk.find_bone("tail")

func _reset(v: Vector3, pos: Vector3, grounded: bool) -> void:
	_primed=true
	_last_velocity=v
	_last_pos=pos
	_grounded=grounded
	offset=Vector3.ZERO
	tail_angle=Vector3.ZERO
	_detail_speed=Vector3.ZERO
	_tail_speed=Vector3.ZERO

func _process_modification_with_delta(delta: float) -> void:
	if not is_instance_valid(driver) or mini(detail,tail)<0 or delta<=0.0:
		return
	var sk:=get_skeleton()
	var v:=driver.velocity
	var grounded:=driver.is_on_floor()
	if not _primed or _last_pos.distance_to(driver.global_position)>2.25 or not driver.is_visible_in_tree():
		_reset(v,driver.global_position,grounded)
		return
	var dt:=minf(delta,.033)
	var world_to_rig:=sk.global_basis.orthonormalized().inverse()
	var acceleration:=world_to_rig*((v-_last_velocity)/maxf(.008,delta))
	var local_v:=world_to_rig*v
	if grounded and not _grounded and _last_velocity.y<-1.8:
		var impact:=clampf(-_last_velocity.y*.039,.0,.41)
		_detail_speed.y-=impact
		_tail_speed.x+=impact*4.1
	_last_velocity=v
	_last_pos=driver.global_position
	_grounded=grounded
	# Two damped followers give a short overshoot and settle; no perpetual idle wobble.
	var pull:=Vector3(-acceleration.x*.0012,-acceleration.y*.00065,-acceleration.z*.0022).limit_length(.022)
	var drag:=Vector3(clampf(local_v.z*.026+acceleration.z*.006,-.24,.24),
		clampf(-local_v.x*.042-acceleration.x*.008,-.29,.29),
		clampf(-acceleration.x*.004,-.14,.14))
	var slices:=maxi(1,ceili(dt/.00835))
	var step:=dt/float(slices)
	for i in slices:
		_detail_speed+=(185.0*(pull-offset)-13.0*_detail_speed)*step
		offset=(offset+_detail_speed*step).limit_length(.035)
		_tail_speed+=(92.0*(drag-tail_angle)-9.0*_tail_speed)*step
		tail_angle=(tail_angle+_tail_speed*step).limit_length(.34)
	var parent:=sk.get_bone_parent(detail)
	var to_parent:=sk.get_bone_global_pose(parent).basis.orthonormalized().inverse()
	sk.set_bone_pose_position(detail,sk.get_bone_pose_position(detail)+to_parent*offset)
	_rotate(sk,detail,Vector3.RIGHT,offset.z*5.8)
	_rotate(sk,tail,Vector3.RIGHT,tail_angle.x)
	_rotate(sk,tail,Vector3.UP,tail_angle.y)
	_rotate(sk,tail,Vector3.BACK,tail_angle.z)

func _rotate(sk: Skeleton3D, bone: int, axis: Vector3, radians: float) -> void:
	var local:=sk.get_bone_global_pose(bone).basis.orthonormalized().inverse()*axis
	sk.set_bone_pose_rotation(bone,(sk.get_bone_pose_rotation(bone)*Quaternion(local,radians)).normalized())
