extends SkeletonModifier3D
## Belton's low pendulum and tail are independent. Only the refitted group
## below the hips may swing. No rigid bodies, gameplay impulses or network state.
const PIVOT := Vector3(-.067,.211,-.139)
const ARM := .065
const SIDE_LIMIT := .47
const FORE_LIMIT := .86
var driver: CharacterBody3D
var detail := -1
var tail := -1
var _hips := -1
var _shoulder := -1
var _hip_inverse: Transform3D
var _rest: Transform3D
var swing := Vector2.ZERO
var _angular := Vector2.ZERO
var offset := Vector3.ZERO
var tail_angle := Vector3.ZERO
var _tail_speed := Vector3.ZERO
var _stretch := 0.
var _stretch_speed := 0.
var _last_velocity := Vector3.ZERO
var _last_pos := Vector3.ZERO
var _last_anchor := Vector3.ZERO
var _grounded := false
var _primed := false


static func attach(model: Node3D, actor: CharacterBody3D) -> void:
	var rigs := model.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():return
	var sk := rigs[0] as Skeleton3D
	if sk.find_bone("jiggle")<0 or sk.find_bone("tail")<0 or sk.has_node("BeltonSecondarySpring"):return
	var spring=(load("res://scripts/visual/belton_secondary_spring.gd") as GDScript).new()
	spring.name="BeltonSecondarySpring"
	spring.driver=actor
	sk.add_child(spring)


func _ready() -> void:
	var sk := get_skeleton()
	detail=sk.find_bone("jiggle")
	tail=sk.find_bone("tail")
	_hips=sk.get_bone_parent(detail)
	_shoulder=sk.find_bone("forearm.R")
	_hip_inverse=sk.get_bone_global_rest(_hips).affine_inverse()
	_rest=sk.get_bone_global_rest(detail)


func _clear() -> void:
	_primed=false
	swing=Vector2.ZERO
	_angular=Vector2.ZERO
	_stretch=0.
	_stretch_speed=0.
	offset=Vector3.ZERO
	tail_angle=Vector3.ZERO
	_tail_speed=Vector3.ZERO


# Each component is a swing angle in the moving pelvis frame. A shorter
# crosswise arc keeps the weight between the thighs. Dampen at the stops.
func step(dt:float, dv:Vector3, down:Vector3, landing:float) -> void:
	_angular -= Vector2(dv.x,dv.z).limit_length(8.)*1.34
	_stretch_speed -= clampf(dv.y,-9.,9.)*.036+landing*.027
	_angular.y += landing*.45
	var limits := Vector2(SIDE_LIMIT,FORE_LIMIT)
	var slices := maxi(1,ceili(dt*180.))
	var h := dt/slices
	var gravity := Vector2(down.x,down.z)
	for i in slices:
		# A pendulum with a small restoring torque at its joint, so it
		# recovers even during knockdowns. Semi-implicit, at most 1/180 s.
		var arc := swing.length()
		var torque := gravity*cos(arc)-swing.normalized()*sin(arc)*maxf(.25,-down.y)
		_angular += (torque*(9.8/ARM)-swing*9.-_angular*5.7)*h
		swing += _angular*h
		if (swing/limits).length_squared()>1.:
			swing = (swing/limits).normalized()*limits
			var normal := (swing/(limits*limits)).normalized()
			_angular -= normal*maxf(0.,_angular.dot(normal))*1.18
		_stretch_speed -= (_stretch*415.+_stretch_speed*12.)*h
		_stretch = clampf(_stretch+_stretch_speed*h,-.018,.012)
	var rotation := _bend()
	offset = rotation*Vector3.DOWN*ARM-Vector3.DOWN*ARM+Vector3.UP*_stretch


func _bend() -> Basis:
	if swing.length_squared()<1.e-10:return Basis.IDENTITY
	return Basis(Vector3(-swing.y,0.,swing.x).normalized(),swing.length())


func _process_modification_with_delta(delta: float) -> void:
	if not is_instance_valid(driver) or mini(detail,tail)<0 or delta<=0.:return
	var sk:=get_skeleton()
	if delta>.12 or not driver.is_visible_in_tree():
		_clear()
		return
	var carrier:=sk.get_bone_global_pose(_hips)*_hip_inverse
	var anchor:=sk.to_global(carrier*PIVOT)-driver.global_position
	# A little weight transfer from the lead arm also reaches the hips
	# on a stationary punch. The attachment itself stays on the pelvis.
	if _shoulder>=0:
		var elbow:=sk.get_bone_global_pose(_shoulder).origin
		anchor+=sk.global_basis*(elbow-carrier*PIVOT)*.17
	var axes:=sk.global_basis.orthonormalized()
	var ground:=driver.is_on_floor()
	var moved:=driver.global_position-_last_pos
	var reset:=not _primed or moved.length_squared()>5.0625 or anchor.distance_squared_to(_last_anchor)>.25
	var v:=driver.velocity
	if reset:
		_clear()
		_primed=true
	else:
		# Include animated hip travel and turns. Guest interpolation can
		# move the whole actor without setting its CharacterBody velocity.
		if v.is_zero_approx() and "role" in driver:v=(moved/delta).limit_length(8.)
		v+=((anchor-_last_anchor)/delta).limit_length(5.)
		var change:=axes.transposed()*(v-_last_velocity)
		var local_v:=axes.transposed()*v
		var impact:=minf(9.,-_last_velocity.y) if ground and not _grounded and _last_velocity.y< -1.8 else 0.
		var to_hips:=carrier.basis.orthonormalized().transposed()
		step(delta,to_hips*change,to_hips*axes.transposed()*Vector3.DOWN,impact)
		var accel:=change/maxf(.008,delta)
		var drag:=Vector3(clampf(local_v.z*.026+accel.z*.006,-.24,.24),
			clampf(-local_v.x*.042-accel.x*.008,-.29,.29),clampf(-accel.x*.004,-.14,.14))
		_tail_speed.x+=impact*.16
		var slices:=maxi(1,ceili(delta*120.))
		var h:=delta/slices
		for i in slices:
			_tail_speed+=(92.*(drag-tail_angle)-9.*_tail_speed)*h
			tail_angle=(tail_angle+_tail_speed*h).limit_length(.34)
	_last_velocity=v
	_last_pos=driver.global_position
	_last_anchor=anchor
	_grounded=ground
	# The imported jiggle channels turn around an old pivot near the belt.
	# Use the actual suspension point and the current animated parent instead.
	if sk.has_node("CastMaterials"):
		var turn:=_bend()
		var hinge:=Transform3D(turn,PIVOT-turn*PIVOT+Vector3.UP*_stretch)
		sk.set_bone_global_pose(detail,carrier*hinge*_rest)
	var local:=sk.get_bone_global_pose(tail).basis.orthonormalized()
	var twist:=local.transposed()*Basis.from_euler(tail_angle)*local
	sk.set_bone_pose_rotation(tail,(sk.get_bone_pose_rotation(tail)*twist.get_rotation_quaternion()).normalized())
