extends SkeletonModifier3D
## The flippers trail the waddle, then settle after he stops.
## Only the grounded walk drives them. Flight owns its original wings outright.
var walker: CharacterBody3D
var animator: AnimationPlayer
var _chains: Array[Vector2i]=[]
var angles: Array[Vector3]=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var rates: Array[Vector3]=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var _last_velocity:=Vector3.ZERO

func _ready() -> void:
	var sk:=get_skeleton()
	for side: String in ["L","R"]:
		var root_bone:=sk.find_bone("upperarm."+side)
		var tip_bone:=sk.find_bone("forearm."+side)
		if mini(root_bone,tip_bone)>=0:
			_chains.append(Vector2i(root_bone,tip_bone))

func _process_modification_with_delta(delta: float) -> void:
	if not is_instance_valid(walker) or not is_instance_valid(animator) or _chains.size()!=2 or delta<=0.0:
		return
	var sk:=get_skeleton()
	var velocity:=walker.velocity
	var grounding:=walker.is_on_floor()
	var clip:=animator.current_animation
	if not grounding or clip=="flap" or walker.get("puppet"):
		# Never blend the walk spring into the authored flippers on lift-off.
		angles.fill(Vector3.ZERO)
		rates.fill(Vector3.ZERO)
		_last_velocity=velocity
		return
	var walking:=clip=="walk"
	var anim_phase:=TAU*animator.current_animation_position/maxf(.01,animator.current_animation_length)
	var local_accel:=sk.global_basis.orthonormalized().inverse()*((velocity-_last_velocity)/maxf(.01,delta))
	var forward_inertia:=clampf(-local_accel.z*.032,-.24,.24) if walking else 0.0
	var wiggle:=smoothstep(.32,2.2,Vector2(velocity.x,velocity.z).length()) if walking else 0.0
	_last_velocity=velocity
	var dt:=minf(delta,.033)
	var slices:=maxi(1,ceili(dt/.00835))
	var step:=dt/float(slices)
	for side in 2:
		var sign_:= -1.0 if side==0 else 1.0
		var p:=anim_phase+side*PI
		var upper_goal:=Vector3(.05*cos(p)*wiggle,
			sign_*(.25*cos(p-.28)*wiggle+forward_inertia),
			sign_*(-.055-.39*sin(p-.22))*wiggle) if walking else Vector3.ZERO
		var tip_goal:=Vector3(.09*cos(p-1.05)*wiggle,
			sign_*.23*cos(p-1.10)*wiggle,
			sign_*(-.07-.34*sin(p-1.20))*wiggle) if walking else Vector3.ZERO
		# Two stages so the softer tip trails the shoulder instead of hinging as a plank.
		follow(side*2,upper_goal,165.0,13.4,step,slices,.35)
		follow(side*2+1,tip_goal,108.0,10.0,step,slices,.28)
		apply(sk,_chains[side].x,angles[side*2])
		apply(sk,_chains[side].y,angles[side*2+1])
		var feather_tip := sk.find_bone("walter_flipper_tip."+("L" if side==0 else "R"))
		if feather_tip >= 0:
			apply(sk,feather_tip,angles[side*2+1]*.25)

func follow(i: int, target: Vector3, stiffness: float, drag: float, dt: float, steps: int, limit: float) -> void:
	for j in steps:
		rates[i]+=(stiffness*(target-angles[i])-drag*rates[i])*dt
		angles[i]=(angles[i]+rates[i]*dt).limit_length(limit)

func apply(sk: Skeleton3D, bone: int, euler: Vector3) -> void:
	if euler.length_squared()<.00000001:return
	var space:=sk.get_bone_global_pose(bone).basis.orthonormalized()
	var local:=space.inverse()*Basis.from_euler(euler)*space
	sk.set_bone_pose_rotation(bone,(sk.get_bone_pose_rotation(bone)*local.get_rotation_quaternion()).normalized())
