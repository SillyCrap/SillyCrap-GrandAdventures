extends SkeletonModifier3D
## Local visual overlay for Casey's grounded overdrive sprint.
## The caller owns the input, ground check, movement, and jug state.
@export_range(0.0,1.0) var drive := 0.0
const REAR_HZ := 6.4
const CATCH_START := .86
const CATCH_SPACING := .085
const STEP_TIME := .155
var supported := false
var footing := preload("res://scripts/visual/casey_footing.gd").new()
var catch_age := -1.0
var _lead := 0
var _depth := 1.0
var _hat_wave := 0.0
var _rear_weight := 0.0
var _base_feet: Array[Transform3D] = []
var _base_shins: Array[Vector2] = []
var phase := 0.0
var stumble_phase := 0.0
var _chest := -1
var _head := -1
var _neck := -1
var _jaw := -1
var _jaw_clock := 0.0
var _jaw_angle := 0.0
var muzzle_marker := Vector3.ZERO
var chin_marker := Vector3.ZERO
var face_time := 0.0
var face_plant := 0.0
var blend := 0.0
var tail_stream := 0.0
var tail_lag := 0.0
var tail_phase := 0.0
var bottle_trail := 0.0
var surface_y := 0.0
var _tail := Vector3i(-1,-1,-1)
var _groom := Vector3i(-1,-1,-1)
var _hat := -1
var _native_bottle := -1
var attached_bottle: Node3D
var bottle_anchor := Vector3.ZERO
var _groom_phase := 0.0
var _crown_tips := Vector2i(-1,-1)
var _crown_angle := [Vector3.ZERO,Vector3.ZERO]
var _crown_speed := [Vector3.ZERO,Vector3.ZERO]
var _groom_head_forward := Vector3.ZERO
var _groom_head_turn := 0.0
var _locks: Array[Vector3i] = []
var _lock_pos: Array[PackedVector3Array] = []
var _lock_previous: Array[PackedVector3Array] = []
var _lock_primed: Array[bool] = []
var _groom_euler := [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var _groom_velocity := [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var _ears := Vector2i(-1,-1)
var _spine := Vector3i(-1,-1,-1)
var hat_trail := 0.0
var legs: Array[Vector4i] = []
var ankles: Array[int] = []
var elbows: Array[int] = []
var blades: Array[int] = []
var toe_markers: Array[Vector3] = []
var hind: Array[Vector3i] = []
var rear_toes: Array[Vector3] = []
var _front_digits: Array[Vector2i] = []
var _rear_digits: Array[Vector2i] = []
var _front_mesh_toes: Array[Vector3] = []
var _rear_mesh_toes: Array[Vector3] = []

func _ready() -> void:
	var sk := get_skeleton()
	footing.bind(sk)
	_hat = sk.find_bone("casey_hat")
	_native_bottle = sk.find_bone("casey_saddle_bottle")
	_ears = Vector2i(sk.find_bone("casey_ear.L"),sk.find_bone("casey_ear.R"))
	_tail = Vector3i(sk.find_bone("tail"),sk.find_bone("casey_tail_mid"),sk.find_bone("casey_tail_tip"))
	_groom = Vector3i(sk.find_bone("casey_forelock"),sk.find_bone("casey_mane"),sk.find_bone("casey_mane_back"))
	_crown_tips = Vector2i(sk.find_bone("casey_crown_fore_tips"),sk.find_bone("casey_crown_nape_tips"))
	_chest = sk.find_bone("chest")
	_spine = Vector3i(sk.find_bone("casey_lumbar"),sk.find_bone("casey_withers"),sk.find_bone("casey_upper_neck"))
	_head = sk.find_bone("head")
	_neck = sk.find_bone("neck")
	_jaw = sk.find_bone("casey_playable_jaw")
	_jaw_clock = float(get_instance_id() % 83) / 83.0 * 5.8
	var head_rest := sk.get_bone_global_rest(_head).affine_inverse()
	muzzle_marker = head_rest*Vector3(-.038,.542,.523)
	chin_marker = head_rest*Vector3(-.038,.536,.486)
	for side: String in ["L", "R"]:
		var chain := Vector4i(sk.find_bone("frontupper."+side), sk.find_bone("frontlower."+side),
			sk.find_bone("backupper."+side), sk.find_bone("backlower."+side))
		if mini(mini(chain.x,chain.y),mini(chain.z,chain.w))>=0:
			legs.append(chain)
			ankles.append(sk.find_bone("forefetlock."+side))
			_base_feet.append(Transform3D.IDENTITY)
			_base_shins.append(Vector2.ZERO)
			elbows.append(sk.find_bone("foreelbow."+side))
			blades.append(sk.find_bone("forescapula."+side))
			var links := Vector3i(sk.find_bone("hindstifle."+side),sk.find_bone("hindhock."+side),sk.find_bone("hindfetlock."+side))
			hind.append(links)
			if links.z>=0:
				var rear_toe_in_bind := Vector3(-.092,.007,-.236) if side=="L" else Vector3(.092,.007,-.236)
				rear_toes.append(sk.get_bone_global_rest(links.z).affine_inverse()*rear_toe_in_bind)
			else:
				rear_toes.append(Vector3.ZERO)
			var toe_in_bind := Vector3(-.084,.012,.229) if side=="L" else Vector3(.084,.012,.229)
			toe_markers.append(sk.get_bone_global_rest(ankles.back()).affine_inverse()*toe_in_bind)
			var fd := Vector2i(sk.find_bone("forepastern."+side),sk.find_bone("forecoffin."+side))
			var rd := Vector2i(sk.find_bone("hindpastern."+side),sk.find_bone("hindcoffin."+side))
			_front_digits.append(fd)
			_rear_digits.append(rd)
			_front_mesh_toes.append(sk.get_bone_global_rest(fd.y).affine_inverse()*toe_in_bind if fd.y>=0 else Vector3.ZERO)
			var rear_tip := Vector3(-.092,.007,-.236) if side=="L" else Vector3(.092,.007,-.236)
			_rear_mesh_toes.append(sk.get_bone_global_rest(rd.y).affine_inverse()*rear_tip if rd.y>=0 else Vector3.ZERO)

	for i in 9:
		var prefix := "casey_lock_%d_" % i
		var chain := Vector3i(sk.find_bone(prefix+"0"),sk.find_bone(prefix+"1"),sk.find_bone(prefix+"2"))
		if chain.z<0:
			break
		_locks.append(chain)
		_lock_pos.append(PackedVector3Array([Vector3.ZERO,Vector3.ZERO]))
		_lock_previous.append(PackedVector3Array([Vector3.ZERO,Vector3.ZERO]))
		_lock_primed.append(false)

func _advance_sprint(delta: float) -> void:
	var releasing := drive<=0.0
	var was := face_time
	if releasing and not supported:
		# A jump, action, ragdoll or lost support owns the whole pose.
		blend = 0.0
		catch_age = -1.0
	elif not releasing or blend>0.0:
		face_time = fmod(face_time+delta,1.60)
		# Releasing mid-skid takes the same exit as a held sprint. Carry
		# the actual dip into it, including when the chin is only halfway down.
		if releasing and was<CATCH_START and face_plant>.12:
			face_time = CATCH_START+delta
		if was<CATCH_START and face_time>=CATCH_START:
			_depth = face_plant if releasing else 1.0
			_lead = 1-_lead
		catch_age = face_time-CATCH_START if face_time>=CATCH_START and face_time<CATCH_START+.54 else -1.0
		if not releasing:
			blend = move_toward(blend,drive,delta*9.0)
		elif catch_age>=0.0:
			blend = minf(blend,1.0-smoothstep(.28,.49,catch_age))
		else:
			blend = move_toward(blend,0.0,delta*7.0)
		if catch_age>=0.0:
			face_plant = _depth*(1.0-smoothstep(.02,.365,catch_age))
		elif not releasing:
			face_plant = smoothstep(.34,.57,face_time) if face_time<CATCH_START else 0.0
	if blend<=0.0:
		face_time = 0.0
		face_plant = 0.0
		catch_age = -1.0
	_rear_weight = move_toward(_rear_weight,drive,delta*6.0) if blend>0.0 else 0.0
	# The jug pulls taut before the brim comes down. The hat's flutter
	# clock stays continuous across a skipped skid or a looping sprint.
	var catching := catch_age>=0.0
	if not catching or not releasing or catch_age>.29:
		hat_trail = move_toward(hat_trail,drive,delta*(2.8 if not releasing else 3.8))
	if not catching or not releasing or catch_age>.17:
		bottle_trail = move_toward(bottle_trail,drive,delta*(3.6 if not releasing else 4.5))
	_hat_wave = fmod(_hat_wave+delta*TAU,TAU*20.0) if hat_trail>0.0 else 0.0


func _process_modification_with_delta(delta: float) -> void:
	_advance_sprint(delta)
	tail_stream = move_toward(tail_stream,drive,delta*(4.8 if drive>tail_stream else 3.5))
	tail_lag = move_toward(tail_lag,tail_stream,delta*(2.7 if tail_stream>tail_lag else 2.1))
	tail_phase = fmod(tail_phase+delta*TAU*4.4,TAU)
	var sk := get_skeleton()
	var defer_sip := is_instance_valid(attached_bottle) and attached_bottle.has_method("native_sip_projection_deferred") and bool(attached_bottle.native_sip_projection_deferred())
	if not defer_sip:
		_update_bottle(sk)
	if blend<=0.0:
		phase = 0.0
		stumble_phase = 0.0
		footing.pose(sk)
		_update_secondary(sk)
		_update_groom(sk,delta)
		_update_casey_jaw(sk,delta)
		return
	phase = fmod(phase+delta*REAR_HZ*TAU*_rear_weight,TAU)
	stumble_phase = fmod(stumble_phase+delta*2.05,1.0)
	var brace := smoothstep(.0,.08,catch_age)*(1.0-smoothstep(.33,.51,catch_age))
	var compress := _load_at(catch_age)+.72*_load_at(catch_age-CATCH_SPACING)
	var rebound := sin(PI*smoothstep(.23,.49,catch_age))
	if blend<1.0:
		for i in legs.size():
			if ankles[i]<0: continue
			_base_feet[i] = sk.get_bone_global_pose(ankles[i])
			var shin := _base_feet[i].origin-sk.get_bone_global_pose(legs[i].y).origin
			_base_shins[i] = Vector2(shin.z,shin.y).normalized()
	if _chest>=0:
		var left := _buckle(stumble_phase)
		var right := _buckle(fmod(stumble_phase+.46,1.0))
		var segmented := _spine.x>=0 and _spine.y>=0 and _spine.z>=0
		var recoil := maxf(left,right)*(1.0-face_plant)*(1.0-brace)
		if segmented:
			_pose(sk,_spine.x,.105*face_plant+.044*recoil)
			_pose(sk,_spine.y,.115*face_plant+.038*recoil+.06*compress-.08*rebound)
			_pose(sk,_spine.z,-.12*face_plant+.035*sin(phase)*recoil)
		_pose(sk,_chest,.015+.08*recoil+(.56 if segmented else .69)*face_plant)
		var parent := sk.get_bone_parent(_chest)
		var down := sk.get_bone_global_pose(parent).basis.orthonormalized().transposed()*Vector3.DOWN
		var sink := .028+.015*maxf(left,right)*(1.0-brace)+.069*face_plant+.018*compress
		sk.set_bone_pose_position(_chest,sk.get_bone_pose_position(_chest)+down*sink*blend)
		if _neck>=0 and _head>=0:
			_rotate_x(sk,_neck,(.16*face_plant-.081*rebound)*blend)
			_rotate_x(sk,_head,(-.30*face_plant+.11*compress+.045*rebound)*blend)
			# Limit the muzzle skid against the flat stage, not by shifting the head off the neck.
			if face_plant>.60:
				var flat_weight := smoothstep(.60,.96,face_plant)*blend
				for correction in 4:
					var head_pose := sk.get_bone_global_pose(_head)
					var fore := head_pose*muzzle_marker
					var aft := head_pose*chin_marker
					var chord := fore-aft
					var flat := clampf(atan2(chord.y,chord.z),-.80,.80)*flat_weight
					_rotate_x(sk,_head,flat)
					head_pose = sk.get_bone_global_pose(_head)
					var mid := head_pose*((muzzle_marker+chin_marker)*.5)
					var chest := sk.get_bone_global_pose(_chest).origin
					var slope := maxf(.16,mid.z-chest.z)
					_rotate_x(sk,_chest,clampf((mid.y-surface_y-.024)/slope,-.24,.24)*flat_weight)
				var final := sk.get_bone_global_pose(_head)
				var last := final*(muzzle_marker-chin_marker)-final.origin
				_rotate_x(sk,_head,clampf(atan2(last.y,last.z),-.45,.45)*flat_weight)

	for i in legs.size():
		var chain := legs[i]
		var t := phase + i*PI
		# The front end can't keep up. Load, fold quickly, drag, then catch.
		# Slower than the hind-leg cycle, so it reads as a stumble, not another gait.
		var stumble := fmod(stumble_phase+i*.46,1.0)
		var fold := maxf(_buckle(stumble),face_plant*.9)
		var catch_step := smoothstep(.76,.88,stumble)*(1.0-smoothstep(.88,1.0,stumble))*(1.0-face_plant)
		if blades[i]>=0 and elbows[i]>=0 and ankles[i]>=0:
			var time := catch_age-(0.0 if i==_lead else CATCH_SPACING)
			var shoulder_load := _buckle(fmod(stumble+.09,1.0))
			# Release the baked running scapula glide before aiming the hoof.
			var blade := blades[i]
			var glide := sk.get_bone_pose_position(blade).lerp(sk.get_bone_rest(blade).origin,blend)
			# Let the folded leg pass beside the low chest as it swings through.
			var lift := sin(PI*smoothstep(.0,STEP_TIME,time))
			if lift>0.0:
				var out := Vector3.LEFT if i==0 else Vector3.RIGHT
				var parent := sk.get_bone_global_pose(sk.get_bone_parent(blade))
				glide += parent.basis.orthonormalized().transposed()*out*(.032*lift*blend)
			sk.set_bone_pose_position(blade,glide)
			_pose(sk,blade,lerpf(.12*shoulder_load-.12*catch_step,.14*_load_at(time)-.10*lift,brace))
			_place_front_toe(sk,i,fold,catch_step,brace,time)
		else:
			_pose(sk,chain.x,.22+.36*fold-.22*catch_step+.02*sin(t))
			_pose(sk,chain.y,-.13+.98*fold-.12*catch_step)
		var links := hind[i]
		if min(links.x,links.y,links.z)>=0:
			_pose_hind_stride(sk,chain,links,i,fposmod(t/TAU,1.0))
		else:
			_pose(sk,chain.z,.51*sin(t))
			_pose(sk,chain.w,-.63*maxf(0.0,sin(t-.70)))
	# The brace can begin while the skid is still releasing.
	footing.pose(sk,blend)
	# Apply once across the rig, not a second time for the other hind leg.
	_update_secondary(sk)
	_update_groom(sk,delta)
	_update_casey_jaw(sk,delta)

## Genuine source lower jaw only. The authored crooked open grin is the
## zero angle; this optional visual joint does not alter motion or attack
## authority, mouth marker, hat/harness, or legacy models. Hiccups use an
## individual slow clock, not the short walk cycle.
func _update_casey_jaw(sk: Skeleton3D, delta: float) -> void:
	if _jaw < 0 or delta <= 0.0:
		return
	_jaw_clock = fmod(_jaw_clock + delta, 5.8)
	var t := _jaw_clock
	var hiccup := smoothstep(.84,.96,t) * (1.0-smoothstep(1.00,1.18,t))
	var settle := smoothstep(1.12,1.22,t) * (1.0-smoothstep(1.25,1.42,t))
	var wanted := deg_to_rad(6.0*hiccup-3.0*settle)
	if blend > .05:
		# The extended sprint breath subsides as the muzzle actually skids.
		wanted = lerpf(wanted,deg_to_rad(2.8*sin(phase)* (1.0-face_plant)-7.0*face_plant),blend)
	if is_instance_valid(attached_bottle):
		var trick := str(attached_bottle.get("trick"))
		var sip_time := float(attached_bottle.get("trick_t"))
		var strike := float(attached_bottle.get("strike_progress"))
		if trick=="flip":
			wanted=deg_to_rad(-2.5*smoothstep(.40,1.0,sip_time))
		elif trick=="drink":
			# Modest swallow, not exaggerated tooth motion through the rim.
			var gulp := pow(.5+.5*sin(sip_time*TAU*2.2),4.0)
			wanted=deg_to_rad(-1.5-2.5*gulp)
		elif trick=="drop":
			wanted=deg_to_rad(-2.0*(1.0-smoothstep(0.0,.53,sip_time)))
		elif strike>=0.0:
			wanted=deg_to_rad(3.0*smoothstep(.12,.28,strike)*(1.0-smoothstep(.6,.85,strike)))
	_jaw_angle = clampf(lerpf(_jaw_angle,wanted,1.0-exp(-20.0*minf(delta,.1))),deg_to_rad(-8.0),deg_to_rad(6.0))
	if absf(_jaw_angle)<.0001 and absf(wanted)<.0001:
		_jaw_angle=0.0
	# The source-matched child uses its original NPC jaw head-local lateral
	# axis, so the hinge follows existing head and neck pose without twist.
	sk.set_bone_pose_rotation(_jaw,sk.get_bone_rest(_jaw).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,_jaw_angle))

## Hip protracts/retracts the leg. The stifle and hock flex together on recovery.
## The fetlock takes weight separately and releases after thrust.
func _pose_hind_stride(sk: Skeleton3D, chain: Vector4i, joints: Vector3i, i: int, t: float) -> void:
	var weight := minf(blend,_rear_weight)
	if weight<=0.0:
		return
	var recovery := smoothstep(.47,.67,t)*(1.0-smoothstep(.77,1.0,t))
	var push := smoothstep(.07,.48,t)*(1.0-smoothstep(.48,.68,t))
	var load := smoothstep(0.0,.08,t)*(1.0-smoothstep(.14,.32,t))
	var hip_swing := -.39*cos(t*TAU)
	_pose(sk,chain.z,hip_swing,weight)
	_pose(sk,joints.x,.10+.66*recovery+.08*load-.12*push,weight)
	_pose(sk,chain.w,-.12*push,weight)
	_pose(sk,joints.y,-.18-.94*recovery-.14*load+.14*push,weight)
	_pose(sk,joints.z,.05+.42*load-.26*recovery-.16*push,weight)
	var digits := _rear_digits[i]
	var rebound := smoothstep(.49,.66,t)*(1.0-smoothstep(.70,.98,t))
	if digits.x>=0 and digits.y>=0:
		# The pastern yields on load; the hoof tip follows on a later beat.
		_pose(sk,digits.x,.13*load-.17*recovery+.045*push,weight)
		_pose(sk,digits.y,.09*rebound-.065*push,weight)
	# A small stance correction prevents slipping below the level test plane.
	# Actual gameplay must supply the dynamic floor target.
	if t<.48:
		var toe := sk.get_bone_global_pose(digits.y)*_rear_mesh_toes[i] if digits.y>=0 else sk.get_bone_global_pose(joints.z)*rear_toes[i]
		var pivot := sk.get_bone_global_pose(joints.y).origin
		var forward := toe.z-pivot.z
		if toe.y<surface_y and forward>.03:
			_rotate_x(sk,joints.y,clampf((toe.y-surface_y-.008)/forward,-.30,.0)*weight)

func _update_bottle(sk: Skeleton3D) -> void:
	if _native_bottle<0 or not is_instance_valid(attached_bottle):
		return
	var proxy := attached_bottle.get("bottle") as Node3D
	if not is_instance_valid(proxy) or not proxy.visible:
		return
	var action_pose := proxy.global_transform
	var marker := sk.to_local(action_pose*bottle_anchor)
	var orientation := sk.global_basis.orthonormalized().inverse()*action_pose.basis.orthonormalized()
	if attached_bottle.has_method("native_sip_weight") and float(attached_bottle.native_sip_weight())>0.0:
		orientation *= attached_bottle.native_sip_alignment() as Basis
	var bind := sk.get_bone_global_rest(_native_bottle).basis.orthonormalized()
	sk.set_bone_global_pose(_native_bottle,Transform3D(orientation*bind,marker))

func _update_secondary(sk: Skeleton3D) -> void:
	var ears_out := smoothstep(.10,.69,hat_trail)
	for i in range(2):
		var ear := _ears[i]
		if ear<0: continue
		var side := -1.0 if i==0 else 1.0
		# Fold outward under the brim, flick up when it clears and lean back in the sprint.
		_rotate_axis(sk,ear,Vector3.FORWARD,-side*.89*(1.0-ears_out))
		var flick := sin(PI*smoothstep(.20,.42,catch_age-i*.045))
		_rotate_x(sk,ear,(-.17-.14*face_plant-.045*sin(tail_phase-i*.29)+.32*flick)*ears_out)
	if _hat>=0 and hat_trail>0.0:
		# A loose hat drifts above the saddle in body space. Following the
		# tumbling head here would pull the brim down through Casey's back.
		var loose := sk.get_bone_global_rest(_hat)
		var w := smoothstep(0.0,1.0,hat_trail)
		var flutter := .055*sin(_hat_wave*2.1)
		var lift := .215+.092*face_plant+.06*sin(PI*smoothstep(.18,.48,catch_age))
		loose.origin += Vector3(.12*sin(_hat_wave*1.7)+.15*face_plant,lift+flutter,-.62)
		loose.basis = Basis(Vector3.RIGHT,.42+.31*sin(_hat_wave*1.45))*loose.basis
		loose.basis = Basis(Vector3.BACK,.18*sin(_hat_wave*1.20))*loose.basis
		var hat := sk.get_bone_global_pose(_hat).interpolate_with(loose,w)
		hat.origin.y += .085*sin(PI*w)
		sk.set_bone_global_pose(_hat,hat)
	if _tail.z<0 or maxf(tail_stream,tail_lag)<=0.0:
		return
	# Speed lifts the dock. The two softer sections trail with progressively
	# delayed ripples, then uncurl after the dock returns.
	_rotate_x(sk,_tail.x,(1.20+.080*sin(tail_phase))*tail_stream)
	_rotate_x(sk,_tail.y,(.28+.19*sin(tail_phase-.86))*tail_lag)
	_rotate_x(sk,_tail.z,(.08+.28*sin(tail_phase-1.74))*tail_lag)
	_rotate_axis(sk,_tail.y,Vector3.UP,.10*sin(tail_phase-.52)*tail_lag)
	_rotate_axis(sk,_tail.z,Vector3.UP,.20*sin(tail_phase-1.25)*tail_lag)

## Three differently damped sections keep their own rhythm. Weights stay
## on the hair tips; none of these turns touches Casey's face or hat.
func _update_groom(sk: Skeleton3D,delta: float) -> void:
	var dt := clampf(delta,0.0,.10)
	_groom_phase += dt*(TAU*2.65+drive*TAU*1.35)
	for i in range(3):
		var bone := _groom[i]
		if bone<0:
			continue
		var openness := smoothstep(.15,.80,hat_trail) if i==0 else 1.0
		var q := _groom_phase-float(i)*.93
		var gust := sin(q)+.35*sin(q*1.73-.52)+.13*cos(q*2.45)
		var energy := (.11+.89*maxf(tail_stream,hat_trail*.8))*openness
		var load := face_plant*energy
		var goal := Vector3(
			(lerpf(.18,.32,float(i)*.5)+.34*gust)*energy + .13*load,
			(.25*sin(q-.75)+.095*cos(q*1.87))*energy,
			(.19*sin(q-1.6)+.07*cos(q*1.34))*energy)
		goal.x += .42*openness*sin(TAU*smoothstep(.13,.48,catch_age-i*.026))
		# Spring response has different natural rates down the mane; it
		# continues to move briefly after the body stops instead of resetting.
		var w := [27.0,21.0,16.5][i] as float
		var diff: Vector3 = _groom_euler[i]-goal
		var slope: Vector3 = _groom_velocity[i]+w*diff
		var e := exp(-w*dt)
		var angles: Vector3 = goal+(diff+slope*dt)*e
		_groom_velocity[i] = (_groom_velocity[i]-w*slope*dt)*e
		_groom_euler[i] = angles
		_rotate_x(sk,bone,angles.x)
		_rotate_axis(sk,bone,Vector3.UP,angles.y)
		_rotate_axis(sk,bone,Vector3.FORWARD,angles.z)
	_spring_crown_tips(sk,dt)
	_step_free_locks(sk,dt)


func _spring_crown_tips(sk: Skeleton3D,dt: float) -> void:
	if _head<0 or dt<=0.0:
		return
	var look := sk.get_bone_global_pose(_head).basis.z.normalized()
	var pitch_delta := (look.y-_groom_head_forward.y)/dt if _groom_head_forward.length_squared()>.2 else 0.0
	_groom_head_forward = look
	_groom_head_turn = lerpf(_groom_head_turn,clampf(pitch_delta,-3.0,3.0),1.0-exp(-12.0*dt))
	var uncovered := smoothstep(.16,.72,hat_trail)
	for i in range(2):
		var bone := _crown_tips[i]
		if bone<0:
			continue
		var phases := _groom_phase-float(i)*1.23
		var force := Vector3(
			.16*tail_stream+.23*sin(phases)*tail_lag-.075*_groom_head_turn,
			.17*sin(phases-.59)*tail_lag,
			.11*sin(phases-1.02)*tail_lag)*uncovered
		var w := 18.0 if i==0 else 12.5
		var dx: Vector3 = _crown_angle[i]-force
		var slope: Vector3 = _crown_speed[i]+w*dx
		var damping := exp(-w*dt)
		var pose_: Vector3 = force+(dx+slope*dt)*damping
		_crown_speed[i] = (_crown_speed[i]-w*slope*dt)*damping
		_crown_angle[i] = pose_
		_rotate_x(sk,bone,pose_.x)
		_rotate_axis(sk,bone,Vector3.UP,pose_.y)
		_rotate_axis(sk,bone,Vector3.FORWARD,pose_.z)


## Integrate the strand joints in world space. Leaving the previous position
## behind gives the free ends inertia when the body dips, turns, or stops.
## Roots are exactly attached; the two projected segment lengths cannot stretch.
func _step_free_locks(sk: Skeleton3D,dt: float) -> void:
	if _locks.is_empty() or _head<0 or dt<=0.0:
		return
	var world := sk.global_transform
	var head_pose := sk.get_bone_global_pose(_head)
	var head_rest := sk.get_bone_global_rest(_head)
	var local_up := (head_pose.basis * head_rest.basis.inverse() * Vector3.UP).normalized()
	var lift := (world.basis * local_up).normalized()
	var rear := -world.basis.z.normalized()
	var exposure := smoothstep(.10,.56,hat_trail)
	for i in _locks.size():
		var j := _locks[i]
		var a := world*sk.get_bone_global_pose(j.x).origin
		var b := world*sk.get_bone_global_pose(j.y).origin
		var c := world*sk.get_bone_global_pose(j.z).origin
		if not _lock_primed[i] or exposure<=.0:
			_lock_pos[i] = PackedVector3Array([b,c])
			_lock_previous[i] = PackedVector3Array([b,c])
			_lock_primed[i] = true
			continue
		var pos := _lock_pos[i]
		var prev := _lock_previous[i]
		if pos[0].distance_squared_to(a)>.40:
			pos = PackedVector3Array([b,c])
			prev = pos.duplicate()
		var step := minf(dt,1.0/30.0)
		var fade := pow(.86,step*60.0)
		var t := _groom_phase-float(i)*.76
		var wind := (rear*(2.5+1.3*sin(t))+lift*(8.3+5.4*sin(t+.62)))*drive
		var rest := PackedVector3Array([b,c])
		var next := PackedVector3Array()
		var span := [a.distance_to(b),b.distance_to(c)]
		for k in 2:
			var inertia := (pos[k]-prev[k])*fade
			var force := (rest[k]-pos[k])*(86.0 if k==0 else 61.0) + wind*(.65 if k==0 else 1.0) + Vector3.DOWN*.7
			next.append(pos[k]+inertia+force*step*step)
		next[0] = a+(next[0]-a).normalized()*span[0]
		next[1] = next[0]+(next[1]-next[0]).normalized()*span[1]
		_lock_previous[i] = pos
		_lock_pos[i] = next
		_aim_lock(sk,j.x,j.y,sk.to_local(b.lerp(next[0],exposure)))
		_aim_lock(sk,j.y,j.z,sk.to_local(c.lerp(next[1],exposure)))


func _aim_lock(sk: Skeleton3D,bone: int,child: int,to: Vector3) -> void:
	var pose := sk.get_bone_global_pose(bone)
	var original := (sk.get_bone_global_pose(child).origin-pose.origin).normalized()
	var goal := (to-pose.origin).normalized()
	if original.length_squared()<.5 or goal.length_squared()<.5:
		return
	var rotation := Quaternion(original,goal)
	# Bound extreme jolts so the hair cannot fold back through Casey's eye.
	rotation = Quaternion.IDENTITY.slerp(rotation,minf(1.0,1.16/maxf(.001,rotation.get_angle())))
	sk.set_bone_global_pose(bone,Transform3D(Basis(rotation)*pose.basis,pose.origin))


func _load_at(t: float) -> float:
	return smoothstep(STEP_TIME-.022,STEP_TIME+.024,t)*(1.0-smoothstep(STEP_TIME+.024,STEP_TIME+.12,t))


## Swing forward from the drag, take weight on the sole, then push back.
## +Z is forward. Use the two different toe rolls of the repaired mesh.
func _place_front_toe(sk: Skeleton3D, i: int, drag: float, catch_step: float, brace: float, time: float) -> void:
	var chain := legs[i]
	var shoulder := chain.x
	var elbow := elbows[i]
	var carpus := chain.y
	var fetlock := ankles[i]
	var rest_toe := sk.get_bone_global_rest(fetlock) * toe_markers[i]
	var reach := smoothstep(.0,STEP_TIME,time)
	var lift := sin(PI*reach)
	var press := _load_at(time)
	var fold := lerpf(drag,1.0-reach,brace)
	var swing := lerpf(catch_step,lift,brace)
	var tilt := lerpf(.12+.53*drag-.22*catch_step,.62*(1.0-reach)+.03+.045*press,brace)
	var rest_foot := sk.get_bone_global_rest(fetlock).basis.orthonormalized()
	var desired_foot := Basis(Vector3.RIGHT,tilt)*rest_foot
	var ground_target := Vector3(rest_toe.x,surface_y+.017+.065*catch_step,rest_toe.z-.055-.14*drag+.055*catch_step-.14*face_plant)
	var extension := .215+(.016 if i==_lead else -.016)
	extension -= .105*_rear_weight*smoothstep(STEP_TIME,STEP_TIME+.115,time)
	ground_target.z = lerpf(ground_target.z,lerpf(-.095,extension,reach),brace)
	var sole := .011+.017*maxf(0.0,tilt)*(1.0 if i==0 else 1.35)
	ground_target.y = lerpf(maxf(ground_target.y,surface_y+sole),surface_y+sole+.065*lift,brace)
	var toes := _front_digits[i]
	var local_tip := toe_markers[i]
	if toes.x>=0 and toes.y>=0:
		# A little roll follows the ankle through the buckle and recovery,
		# but the toe target below is recalculated from the actual hoof.
		_pose(sk,toes.x,.16*fold-.13*swing+.09*press)
		_pose(sk,toes.y,-.12*fold+.09*swing-.07*press)
		var ankle_pose := sk.get_bone_global_pose(fetlock)
		local_tip = ankle_pose.affine_inverse()*(sk.get_bone_global_pose(toes.y)*_front_mesh_toes[i])
	var desired_fetlock := ground_target-desired_foot*local_tip
	var distal := sk.get_bone_global_pose(fetlock).origin-sk.get_bone_global_pose(carpus).origin
	var lower_pitch := lerpf(.12+.57*drag-.18*catch_step,.68*(1.0-reach)-.09*reach+.25*press,brace)
	var lower_dir := Vector2(-sin(lower_pitch),-cos(lower_pitch))
	# Blend the end targets once. Fading every joint separately multiplies
	# the error down the chain and used to push both hooves through the ground.
	if blend<1.0:
		var base := _base_feet[i]
		desired_foot = base.basis.orthonormalized().slerp(desired_foot,blend)
		desired_fetlock = base.origin.lerp(desired_fetlock,blend)
		lower_dir = _base_shins[i].slerp(lower_dir,blend)
	var origin := sk.get_bone_global_pose(shoulder).origin
	var elbow_pos := sk.get_bone_global_pose(elbow).origin
	var carpus_pos := sk.get_bone_global_pose(carpus).origin
	var a := Vector2(elbow_pos.z-origin.z,elbow_pos.y-origin.y).length()
	var b := Vector2(carpus_pos.z-elbow_pos.z,carpus_pos.y-elbow_pos.y).length()
	var c := Vector2(distal.z,distal.y).length()
	var span := Vector2(desired_fetlock.z-origin.z,desired_fetlock.y-origin.y)
	# Allow the lower leg to straighten on a long reach before the upper
	# links run out of travel. The knee stays on the forward side.
	# Keep a small fold radius as the carpus passes the shoulder. Otherwise
	# the elbow reverses and the lifted hoof dips back to the floor mid-swing.
	var divisor := maxf(.00001,2.0*c*span.length())
	var offset := span.length_squared()+c*c
	var cone := acos(clampf((offset-(a+b-.002)**2)/divisor,-1.0,1.0))
	var flex := acos(clampf((offset-.10**2)/divisor,-1.0,1.0))
	var angle := clampf(span.angle_to(lower_dir),-cone,cone)
	lower_dir = span.normalized().rotated(lerpf(angle,minf(angle,-flex),smoothstep(.0,.55,blend)))
	var delta := span-lower_dir*c
	var d := clampf(delta.length(),maxf(absf(a-b)+.001,(a+b)*.26),a+b-.002)
	var axis := delta.normalized()
	var along := (a*a-b*b+d*d)/(2.0*d)
	var away := sqrt(maxf(0.0,a*a-along*along))
	# The elbow stays rearward of the shoulder-to-carpus line.
	var joint := axis*along+Vector2(axis.y,-axis.x)*away
	var end := axis*d
	_aim_segment(sk,shoulder,elbow,joint)
	_aim_segment(sk,elbow,carpus,end-joint)
	_aim_segment(sk,carpus,fetlock,lower_dir)
	var current_toe := sk.get_bone_global_pose(fetlock).basis * local_tip
	var wanted_toe := desired_foot*local_tip
	_rotate_x(sk,fetlock,wrapf(atan2(current_toe.y,current_toe.z)-atan2(wanted_toe.y,wanted_toe.z),-PI,PI))

func _aim_segment(sk: Skeleton3D, parent: int, child: int, desired: Vector2) -> void:
	var current := sk.get_bone_global_pose(child).origin-sk.get_bone_global_pose(parent).origin
	_rotate_x(sk,parent,wrapf(atan2(current.y,current.z)-desired.angle(),-PI,PI))

func _rotate_x(sk: Skeleton3D, bone: int, angle: float) -> void:
	_rotate_axis(sk,bone,Vector3.RIGHT,angle)

func _rotate_axis(sk: Skeleton3D,bone: int,direction: Vector3,angle: float) -> void:
	var axis := sk.get_bone_global_pose(bone).basis.orthonormalized().transposed()*direction
	sk.set_bone_pose_rotation(bone,sk.get_bone_pose_rotation(bone)*Quaternion(axis,angle))

func _buckle(t: float) -> float:
	return smoothstep(.12,.29,t)*(1.0-smoothstep(.47,.77,t))

func _pose(sk: Skeleton3D, index: int, angle: float, weight := 1.0) -> void:
	var rest := sk.get_bone_rest(index).basis.get_rotation_quaternion()
	var parent := sk.get_bone_parent(index)
	var rest_axis := sk.get_bone_global_rest(parent).basis.orthonormalized().transposed()*Vector3.RIGHT
	var target := Quaternion(rest_axis.normalized(),angle)*rest
	var source := sk.get_bone_pose_rotation(index)
	sk.set_bone_pose_rotation(index,source.slerp(target,minf(blend,weight)))
