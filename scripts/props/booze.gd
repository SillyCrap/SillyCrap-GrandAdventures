extends Node3D
class_name Booze
## Casey's beer bottle, on a rope from his mouth. It drags along behind him over the snow; every so often he
## yanks the rope, swings the jug just past his cheek, and catches its rim for the drink.

const RIM := Vector3(0, 0.4, 0)
const TIE := Vector3(0.028, 0.36, 0)
const HEAD_LIP := Vector3(0.022, 0.086, 0.080)
# Actual original playable Casey source landmarks, not the generic bottle
# proxy: four planar cap top vertices, normal of their fitted source plane,
# and the visible central upper incisor front surface + 5mm forward.
const NATIVE_CAP_BIND := Vector3(-.128027,.751469,-.144545)
const NATIVE_CAP_NORMAL := Vector3(.13829249,.9864932,.08778587)
# The actual most-visible pinned upper incisor source triangle (2996).
# Original exact head/neck blend on its three source corners: these are
# not rigid head-only markers, and the new jaw transfers zero on them.
const NATIVE_LIP_TRI := [Vector3(-.03859852254,.62079602480,.57113778591),Vector3(-.05863713846,.61657583714,.56940788031),Vector3(-.04236678407,.60238683224,.56536948681)]
const NATIVE_LIP_NECK := [.04579925165,.05656440556,.05740408227]
const PULL_TIME := 1.10
const SIP_TIME := 1.60
const DROP_TIME := 0.53

class DrinkPose extends SkeletonModifier3D:
	var head_bone := -1
	var neck_bone := -1
	var chest_bone := -1
	var pitch := 0.0
	var neck_lift := 0.0
	var sway := 0.0

	func _process_modification_with_delta(_dt: float) -> void:
		var sk := get_skeleton()
		# Rotate the chest, not the movement root: the saddle sways
		# while his hind feet, collision and path stay under him.
		_bend(sk, chest_bone, Vector3.FORWARD, sway)
		_bend(sk, chest_bone, Vector3.UP, sway * 0.30)
		_bend(sk, neck_bone, Vector3.LEFT, neck_lift)
		_bend(sk, head_bone, Vector3.LEFT, pitch)

	func _bend(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
		if bone < 0 or absf(angle) < 0.00001:
			return
		# Casey's imported bones don't share the model's axes. A turn
		# around model-left reliably raises the muzzle rather than twisting it.
		var local_axis := sk.get_bone_global_pose(bone).basis.orthonormalized().transposed() * axis
		sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone) * Quaternion(local_axis.normalized(), angle))


var owner_npc: Node3D
var bottle: Node3D
var rope: ImmediateMesh
var rope_mat: StandardMaterial3D
var trick := ""                     # "", "flip" (tug/swing), "drink", "drop"
var trick_t := 0.0
var from := Vector3.ZERO
var next_trick := 8.0
var t := 0.0
var drinks := 0
var vel := Vector3.ZERO
var skel: Skeleton3D
var head := -1
var tug: DrinkPose
var release_pose := Transform3D.IDENTITY
var handoff := Transform3D.IDENTITY
var anchor_local := Vector3.ZERO
var scripted := false
var actor_height := 1.75
var head_rigid := false
var keep_after_drink := false
var strike_progress := -1.0
var strike_heading := Vector3.FORWARD
var strike_origin_local := Vector3.ZERO
# Casey overdrive is a visual override only while no strike/swig owns the jug.
var overdrive := 0.0
var saddle_mount := false
var native_saddle_shell := false
var _tether_offset := Vector3.ZERO
var _tether_v := Vector3.ZERO
var _rope_reel := 0.0
var _saddle_bone := -1
var _saddle_local := Vector3.ZERO
var _tether_local := Vector3.ZERO
const SADDLE_BIND_TIE := Vector3(-.133,.735,-.150)
const SADDLE_ROPE_ORIGIN := Vector3(-.183,.607,-.166)


func begin_strike(heading: Vector3) -> void:
	strike_heading = heading.normalized()
	strike_origin_local = owner_npc.to_local(bottle.global_position + bottle.global_basis * Vector3.UP * .17)
	strike_progress = 0.0


## Common strike path: the rendered bottle belly and the physics probe use the same point.
func strike_point(k: float) -> Vector3:
	if saddle_mount:
		return _saddle_strike_point(k)
	var angle := lerpf(-1.47,1.47,smoothstep(.12,.82,k))
	var radial := strike_heading.rotated(Vector3.UP,angle)
	var arc := owner_npc.global_position + radial*1.63 + Vector3.UP*(.60+.17*sin(k*PI))
	var start := owner_npc.to_global(strike_origin_local)
	return start.lerp(arc,smoothstep(0.0,.17,k)).lerp(_ground_spot()+Vector3.UP*.18,smoothstep(.82,1.0,k))



func _saddle_strike_point(progress: float) -> Vector3:
	var k := clampf(progress,0.0,1.0)
	var root := owner_npc.global_position
	var pickup := owner_npc.to_global(strike_origin_local)
	var seat := _rest_spot()+Vector3.UP*.17
	var release := smoothstep(.02,.23,k)
	var sweep := smoothstep(.15,.64,k)
	var recovery := smoothstep(.638,.980,k)
	# Uncoil from his left saddle, sweep across the nose, then return along
	# the same outside shoulder. Never lerp the attack through his torso.
	var angle := lerpf(-1.72,.38,sweep)
	angle = lerpf(angle,-1.72,recovery)
	var radius := lerpf(.74,1.68,smoothstep(.12,.38,k))
	radius = lerpf(radius,.76,smoothstep(.642,.970,k))
	var radial := strike_heading.rotated(Vector3.UP,angle)
	var contact_y := root.y+.65+.07*sin(PI*sweep)
	var sweep_point := Vector3(root.x,contact_y,root.z)+radial*radius
	var point := pickup.lerp(sweep_point,release)
	return point.lerp(seat,smoothstep(.85,1.0,k))


func build(npc: Node3D) -> Booze:
	owner_npc = npc
	if npc.get("height") is float:
		actor_height = npc.get("height")
	top_level = true
	name = "Booze"
	bottle = Node3D.new()
	add_child(bottle)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.35, 0.18, 0.05, 0.85); glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.1; glass.metallic_specular = 0.9
	var body := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.07; bm.bottom_radius = 0.075; bm.height = 0.26
	bm.material = glass; body.mesh = bm; body.position.y = 0.13
	bottle.add_child(body)
	var neck := MeshInstance3D.new(); var nm := CylinderMesh.new(); nm.top_radius = 0.025; nm.bottom_radius = 0.065; nm.height = 0.14
	nm.material = glass; neck.mesh = nm; neck.position.y = 0.33
	bottle.add_child(neck)
	var label := MeshInstance3D.new(); var lm := CylinderMesh.new(); lm.top_radius = 0.077; lm.bottom_radius = 0.077; lm.height = 0.1
	var lmat := StandardMaterial3D.new(); lmat.albedo_color = Color(0.95, 0.85, 0.4); lm.material = lmat
	label.mesh = lm; label.position.y = 0.12
	bottle.add_child(label)
	rope = ImmediateMesh.new()
	rope_mat = StandardMaterial3D.new(); rope_mat.albedo_color = Color(0.55, 0.42, 0.25)
	rope_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rmi := MeshInstance3D.new(); rmi.mesh = rope
	rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rmi)
	if npc.get("model") is Node3D:
		var skeletons := (npc.get("model") as Node3D).find_children("*", "Skeleton3D", true, false)
		if not skeletons.is_empty():
			skel = skeletons[0]
			head = skel.find_bone("head")
			_saddle_bone = skel.find_bone("hips")
			if _saddle_bone>=0:
				var mount_inv := skel.get_bone_global_rest(_saddle_bone).affine_inverse()
				_saddle_local = mount_inv*SADDLE_BIND_TIE
				_tether_local = mount_inv*SADDLE_ROPE_ORIGIN
			if head >= 0:
				tug = DrinkPose.new()
				tug.active = false
				tug.head_bone = head
				tug.neck_bone = skel.find_bone("neck")
				tug.chest_bone = skel.find_bone("chest")
				skel.add_child(tug)
				tug.modification_processed.connect(_after_head_pose)
	return self


func _ready() -> void:
	bottle.global_basis = _axis(Vector3.UP if saddle_mount else _facing(),_side())
	bottle.global_position = _rest_spot()
	bottle.visible = not saddle_mount
	if native_saddle_shell:
		for child in bottle.get_children():
			if child is MeshInstance3D:
				child.hide()


func _exit_tree() -> void:
	if is_instance_valid(tug) and not tug.is_queued_for_deletion():
		tug.queue_free()


func _facing() -> Vector3:
	return (owner_npc.get("model_root") as Node3D).global_basis.z.normalized()


func _side() -> Vector3:
	var f := _facing()
	return Vector3.UP.cross(f).normalized()


## Contact on the animated Casey head, not on the root or a static estimate.
func mouth() -> Vector3:
	if is_instance_valid(skel) and head >= 0:
		var marker := HEAD_LIP
		if native_saddle_shell and saddle_mount and not trick.is_empty() and strike_progress<0.0:
			return _native_lip_face().origin
		return skel.global_transform * skel.get_bone_global_pose(head) * marker
	var n = owner_npc
	return n.model_root.global_transform * Vector3(0, actor_height * 0.76, actor_height * 0.64)


## Actual posed original upper-tooth triangle and its surface normal.
## Evaluate exact original source skin rows (head/neck only), then use a
## small source-space outward clearance for the original closed cap face.
func _native_lip_face() -> Transform3D:
	var neck := skel.find_bone("neck")
	if neck<0:
		return Transform3D(Basis.IDENTITY,skel.global_transform*skel.get_bone_global_pose(head)*HEAD_LIP)
	var hs := skel.get_bone_global_pose(head)*skel.get_bone_global_rest(head).affine_inverse()
	var ns := skel.get_bone_global_pose(neck)*skel.get_bone_global_rest(neck).affine_inverse()
	var v: Array[Vector3] = []
	for i in 3:
		v.append((hs*NATIVE_LIP_TRI[i])*(1.0-NATIVE_LIP_NECK[i])+(ns*NATIVE_LIP_TRI[i])*NATIVE_LIP_NECK[i])
	var normal := (v[1]-v[0]).cross(v[2]-v[0]).normalized()
	var center := (v[0]+v[1]+v[2])/3.0 + normal*.005
	var world_normal := (skel.global_basis.inverse().transposed()*normal).normalized()
	return Transform3D(_axis(world_normal,_side()),skel.global_transform*center)


func saddle_anchor() -> Vector3:
	if is_instance_valid(skel) and _saddle_bone>=0:
		return skel.global_transform * skel.get_bone_global_pose(_saddle_bone) * _saddle_local
	return owner_npc.to_global(Vector3(.23,.71,-.33))


func saddle_tether() -> Vector3:
	if is_instance_valid(skel) and _saddle_bone>=0:
		return skel.global_transform * skel.get_bone_global_pose(_saddle_bone) * _tether_local
	return saddle_anchor()-Vector3.UP*.12


func _rest_spot() -> Vector3:
	return saddle_anchor()-_axis(Vector3.UP,_side())*TIE if saddle_mount else _ground_spot()


func _ground_spot() -> Vector3:
	# Keep the dragged jug on his rope side, clear of the rear hoof path.
	var f := _facing()
	f.y = 0.0
	return owner_npc.global_position - f.normalized() * (actor_height * 0.75 + 0.47) + _side() * 0.53 + Vector3.UP * 0.07


func flip() -> void:
	if not trick.is_empty():
		return
	trick = "flip"
	trick_t = 0.0
	from = bottle.global_position
	handoff = bottle.global_transform
	anchor_local = owner_npc.to_local(from)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("whoosh", from, -8.0, 1.5)


func _axis(up: Vector3, right: Vector3) -> Basis:
	var y := up.normalized()
	var z := right.cross(y).normalized()
	return Basis(y.cross(z).normalized(), y, z)


## Align the genuine closed source cap face only while the original
## drink flip is latching, in the swig, and on the return. Strike and
## resting/sprint tether trajectories keep their exact previous transform.
func native_sip_projection_deferred() -> bool:
	# The real final DrinkPose callback owns the one native projection.
	# Ordinary rest, sprint, strike or hidden/legacy actors never defer.
	return native_saddle_shell and saddle_mount and strike_progress<0.0 and head_rigid and visible and is_instance_valid(tug) and tug.active


func native_sip_weight() -> float:
	if not native_saddle_shell or not saddle_mount or strike_progress>=0.0:
		return 0.0
	match trick:
		"flip": return smoothstep(.56,1.0,clampf(trick_t/PULL_TIME,0.0,1.0))
		"drink": return 1.0
		"drop": return 1.0-smoothstep(0.0,DROP_TIME,trick_t)
	return 0.0


func native_sip_alignment() -> Basis:
	var correction := Quaternion(NATIVE_CAP_NORMAL.normalized(),Vector3.UP)
	return Basis(Quaternion.IDENTITY.slerp(correction,native_sip_weight()))


func _at_rim(rim: Vector3, basis_: Basis) -> Transform3D:
	var at := RIM
	var native_weight := native_sip_weight()
	if native_weight>0.0 and is_instance_valid(skel):
		# The rendered native jug rotates about its existing physical rope
		# tie. The proxy's coordinate origin must compensate for its real
		# cap offset, including the uniform source-model scale.
		var actual_cap := TIE + native_sip_alignment()*(NATIVE_CAP_BIND-SADDLE_BIND_TIE)*skel.global_basis.x.length()
		at = RIM.lerp(actual_cap,native_weight)
	return Transform3D(basis_, rim - basis_ * at)


func _sip_pose(m: Vector3, k: float) -> Transform3D:
	var forward := _facing()
	forward.y = 0.0
	forward = forward.normalized()
	var right := _side()
	var tilt := lerpf(0.24, 1.42, smoothstep(0.04, 0.46, k)) + sin(k * TAU * 3.0) * 0.038
	var bottom := (forward * 0.98 + Vector3.UP * tilt + right * 0.20).normalized()
	if native_saddle_shell and saddle_mount and strike_progress<0.0:
		# Source cap plane faces the actual animated incisor surface;
		# the original head drink tilt still supplies the swig motion.
		# Tiny source-normal gulp rocking, not a bottle-through-nose turn.
		bottom = _native_lip_face().basis.y.rotated(right.normalized(),.045*sin(k*TAU*3.0)).normalized()
	return _at_rim(m, _axis(-bottom, right))


func _process(dt: float) -> void:
	t += dt
	if not is_instance_valid(owner_npc) or not owner_npc.is_visible_in_tree() or owner_npc.get("hidden_for_player") == true:
		hide()
		if is_instance_valid(tug):
			tug.active = false
		return
	show()
	if strike_progress >= 0.0:
		head_rigid = false
		if is_instance_valid(tug):
			tug.active = false
		var point := strike_point(strike_progress)
		var radial := (point-owner_npc.global_position).slide(Vector3.UP).normalized()
		if radial.length_squared() < .1:
			radial = strike_heading
		var reach := smoothstep(.07,.29,strike_progress)*(1.0-smoothstep(.79,.99,strike_progress))
		if saddle_mount:
			var tether := saddle_tether()
			var along := (tether-point).slide(Vector3.UP).normalized()
			if along.length_squared()<.01:
				along = -radial
			var upright := Vector3.UP.lerp(along*.97+Vector3.UP*.24,reach).normalized()
			var across := _side().lerp(Vector3.UP.cross(along).normalized(),reach)
			if across.length_squared()<.08:
				across = Vector3.UP.cross(radial)
			bottle.global_basis = _axis(upright,across)
		else:
			bottle.global_basis = _axis(Vector3.UP*.6-radial*.8,Vector3.UP.cross(radial))
		bottle.global_position = point - bottle.global_basis * Vector3.UP * .17
		bottle.show()
		_draw_rope(saddle_tether() if saddle_mount else mouth(),bottle.global_transform*TIE,
			lerpf(.16,.025,reach) if saddle_mount else .045)
		return
	trick_t += dt
	if not trick.is_empty():
		bottle.show()
	var m := mouth()
	var pull_pitch := 0.0
	var neck_lift := 0.0
	var weight_shift := 0.0
	match trick:
		"":
			if saddle_mount:
				_sample_saddle_trail(dt)
			else:
				var spot := _ground_spot()
				if bottle.global_position.distance_squared_to(spot) > 64.0:
					bottle.global_position = spot
					vel = Vector3.ZERO
				vel = vel.lerp((spot - bottle.global_position) * 4.0, minf(1.0, dt * 6.0))
				bottle.global_position += vel * dt
				bottle.global_position.y = spot.y + absf(sin(t * 7.0)) * minf(vel.length() * 0.02, 0.05)
				var d := m - bottle.global_position
				d.y = 0.0
				if d.length_squared() > 0.001:
					bottle.global_basis = _axis(d, Vector3.UP.cross(d).normalized())
				if not scripted and t > next_trick and owner_npc.get("state") in ["sit", "walk", "idle"]:
					next_trick = t + randf_range(12.0, 22.0)
					flip()
		"flip":
			var k := clampf(trick_t / PULL_TIME, 0.0, 1.0)
			pull_pitch = -0.12 * sin(smoothstep(0.0, 0.27, k) * PI) + 0.19 * smoothstep(0.29, 0.82, k)
			neck_lift = 0.09 * smoothstep(0.40, 0.91, k)
			weight_shift = 0.08 * smoothstep(0.08, 0.30, k) * (1.0 - smoothstep(0.48, 0.98, k))
			if k >= 1.0:
				trick = "drink"
				trick_t = 0.0
				drinks += 1
				var snd = get_node_or_null("/root/Sfx")
				if snd:
					snd.play("pop", m, -6.0, 1.4)
				if not scripted and owner_npc.has_method("say"):
					owner_npc.say("*glug glug glug*")
				if not scripted and randf() < 0.4:
					Specials.use(owner_npc, get_tree().root.get_node_or_null("Main"), "drink")
		"drink":
			var tip := smoothstep(0.04, 0.37, trick_t)
			pull_pitch = 0.19 + tip * 0.32 + sin(trick_t * 16.0) * 0.018
			neck_lift = 0.09 + tip * 0.23
			weight_shift = _sip_sway(trick_t)
			if fmod(trick_t, 0.45) < dt:
				var snd2 = get_node_or_null("/root/Sfx")
				if snd2:
					snd2.play_stream(Folk.voice("glug"), m, -8.0, randf_range(0.8, 1.0))
			if trick_t > SIP_TIME:
				trick = "drop"
				trick_t = 0.0
				release_pose = bottle.global_transform
				if owner_npc.has_method("say") and not scripted:
					owner_npc.say(Folk.pick(["Ahhhh.", "*BUUURP*", "That's the stuff.", "Hic! ...Ahh."]))
		"drop":
			var settling := 1.0 - smoothstep(0.0, DROP_TIME, trick_t)
			pull_pitch = 0.51 * settling
			neck_lift = 0.32 * settling
			weight_shift = (_sip_sway(SIP_TIME) + 0.115 * sin(trick_t / DROP_TIME * TAU)) * settling
			if trick_t > DROP_TIME:
				trick = ""
				vel = Vector3.ZERO
				if scripted and not keep_after_drink:
					hide()
					queue_free()
					return
	head_rigid = not trick.is_empty()
	if is_instance_valid(tug):
		tug.active = head_rigid
		tug.pitch = pull_pitch
		tug.neck_lift = neck_lift
		tug.sway = weight_shift
	if not head_rigid or not is_instance_valid(tug):
		_place_and_rope(m)


## Low, spring-damped tether. The takeoff has a brief lift to clear the
## pouch lip; the extended rope pulls almost horizontally behind him.
func _sample_saddle_trail(dt: float) -> void:
	var level := smoothstep(0.0,1.0,overdrive)
	var f := _facing().slide(Vector3.UP).normalized()
	var side := Vector3.UP.cross(f).normalized()
	var launch := sin(PI*level)
	var bob := sin(t*10.7)*.029 + sin(t*18.3+.6)*.012
	var yaw := sin(t*6.4)*.051
	var target := Vector3(-1.14*level,.055*level + .125*launch + bob*level,-.15*level+yaw*level)
	# Critical damping advances analytically, so the spring is stable at low FPS.
	var w := 16.0 if target.x<_tether_offset.x else 23.0
	var step := clampf(dt,0.0,.10)
	var offset := _tether_offset-target
	var slope := _tether_v+w*offset
	var e := exp(-w*step)
	_tether_offset = target+(offset+slope*step)*e
	_tether_v = (_tether_v-w*slope*step)*e
	_tether_offset.y = clampf(_tether_offset.y,-.066,.215)
	_rope_reel = smoothstep(.07,1.13,-_tether_offset.x)
	var anchor := saddle_anchor()
	var tie := anchor+f*_tether_offset.x+Vector3.UP*_tether_offset.y+side*_tether_offset.z
	var toward := (anchor-tie).slide(Vector3.UP).normalized()
	if toward.length_squared()<.01:
		toward = f
	var up := Vector3.UP.lerp(toward*.94+Vector3.UP*(.21+.18*launch),_rope_reel).normalized()
	up = up.rotated(f,sin(t*7.1)*.12*_rope_reel)
	bottle.global_basis = _axis(up,side)
	bottle.global_position = tie-bottle.global_basis*TIE
	bottle.visible = overdrive>.045 or _tether_offset.length_squared()>.005
	if not bottle.visible:
		_tether_offset = Vector3.ZERO
		_tether_v = Vector3.ZERO
	vel = Vector3.ZERO


func _sip_sway(time: float) -> float:
	# Uneven side-to-side wobble, easing in once the jug reaches his lip.
	return (0.143 * sin(time * 6.6) + 0.046 * sin(time * 10.9 + 0.3)) * smoothstep(0.0, 0.33, time)


func _after_head_pose() -> void:
	if head_rigid and is_inside_tree() and visible:
		_place_and_rope(mouth())
		# CaseyOverdrive runs earlier in the actual modifier chain. Reproject
		# the genuine source jug after this final head pose, not one rendered
		# frame later when its proxy has moved to the actual new tooth.
		if native_sip_projection_deferred() and is_instance_valid(skel):
			var native := skel.get_node_or_null("CaseyOverdrive")
			if is_instance_valid(native) and native.has_method("_update_bottle"):
				native.call("_update_bottle",skel)


func _place_and_rope(m: Vector3) -> void:
	var side := _side()
	var forward := _facing()
	forward.y = 0.0
	forward = forward.normalized()
	var slack := 0.24
	if trick.is_empty() and saddle_mount:
		slack = lerpf(.21,.046,_rope_reel)
	elif trick.is_empty() and overdrive>0.0:
		slack = lerpf(.24,.04,overdrive)
	match trick:
		"flip":
			var k := clampf(trick_t / PULL_TIME, 0.0, 1.0)
			var pull := smoothstep(0.09, 0.81, k)
			var latch := smoothstep(0.56, 1.0, k)
			# Start at the actual resting jug, pull around the shoulder (not
			# through the body), then ease the rim onto the moving lip.
			var start := owner_npc.to_global(anchor_local) + handoff.basis * RIM
			var rim := start.lerp(m, pull)
			var swing_side := -side if saddle_mount else side
			rim += (swing_side * (.45 if saddle_mount else .86) + Vector3.UP * (.38 if saddle_mount else .76)) * sin(PI * pull)
			rim = rim.lerp(m + swing_side*.24*sin(PI*latch), latch)
			if native_saddle_shell and saddle_mount:
				# The actual source bottle body needs a little more late
				# shoulder clearance before the physical cap latches.
				var clearance := smoothstep(.43,.58,k)*(1.0-smoothstep(.74,.93,k))
				rim += swing_side * .075 * clearance
			var swing := _axis(Vector3.UP * 0.85 - forward * 0.50, side)
			var sip := _sip_pose(m, 0.0)
			var launch := handoff.basis.slerp(swing, smoothstep(0.12, 0.51, k))
			bottle.global_transform = _at_rim(rim, launch.slerp(sip.basis, latch))
			slack = lerpf(0.24, 0.035, smoothstep(0.0, 0.25, k))
		"drink":
			bottle.global_transform = _sip_pose(m, trick_t)
			slack = 0.037
		"drop":
			var k2 := clampf(trick_t / DROP_TIME, 0.0, 1.0)
			var f := smoothstep(0.0, 1.0, k2)
			var d := -forward
			var y := _axis(Vector3.UP if saddle_mount else -d,side)
			bottle.global_position = release_pose.origin.lerp(_rest_spot(), f) + side * (-.46 if saddle_mount else .82) * sin(PI * f)
			if native_saddle_shell and saddle_mount:
				# Leave the lip forward for a moment before curling the
				# original bottle body back around Casey's cheek.
				var depart := smoothstep(0.0,.12,k2)*(1.0-smoothstep(.26,.55,k2))
				bottle.global_position += forward * .085 * depart
			bottle.global_basis = release_pose.basis.slerp(y, f)
			slack = lerpf(0.037, 0.24, f)
	if saddle_mount and not bottle.visible:
		rope.clear_surfaces()
	else:
		var tether := saddle_tether() if saddle_mount else m+side*.043
		_draw_rope(tether,bottle.global_transform * TIE,slack)


func _draw_rope(a: Vector3, b: Vector3, slack: float) -> void:
	if saddle_mount:
		_draw_saddle_rope(a,b,slack)
		return
	# One no-shadow mesh. The rope's length and sag communicate the pull at
	# gameplay distance, unlike the old one-screen-pixel line.
	var dist := a.distance_to(b)
	var sag := minf(slack, dist * 0.35)
	var prev := a
	rope.clear_surfaces()
	if dist < 0.012:
		return
	rope.surface_begin(Mesh.PRIMITIVE_TRIANGLES, rope_mat)
	for i in range(1, 9):
		var k := float(i) / 8.0
		var next := a.lerp(b, k) - Vector3.UP * sin(k * PI) * sag
		var d := (next - prev).normalized()
		var u := d.cross(Vector3.UP)
		if u.length_squared() < 0.01:
			u = d.cross(Vector3.RIGHT)
		u = u.normalized() * 0.0105
		var v := d.cross(u)
		var shell := [u, v, -u, -v]
		for j in 4:
			var s0: Vector3 = shell[j]
			var s1: Vector3 = shell[(j + 1) % 4]
			for p in [prev + s0, prev + s1, next + s0, next + s0, prev + s1, next + s1]:
				rope.surface_add_vertex(to_local(p))
		prev = next
	rope.surface_end()


## One light, continuous tube. A short outward guide protects the shoulder
## on the X swing; sag stretches out under load and comes back as it reels in.
func _draw_saddle_rope(a: Vector3,b: Vector3,slack: float) -> void:
	rope.clear_surfaces()
	var span := a.distance_to(b)
	if span<.012:
		return
	var side := -_side()
	var control := side*(.105+minf(.10,span*.10))
	var sag := minf(slack,span*.28)
	const STEPS := 14
	const SIDES := 5
	var centers: Array[Vector3] = []
	for n in range(STEPS+1):
		var u := float(n)/STEPS
		var envelope := sin(PI*u)
		var wave := .016*sin(7.8*u-t*10.0)*envelope*(1.0-_rope_reel)
		centers.append(a.lerp(b,u)+control*(envelope*(1.0-u))+
			Vector3.UP*(-sag*envelope+wave))
	var rings: Array = []
	for n in range(STEPS+1):
		var flow := (centers[mini(n+1,STEPS)]-centers[maxi(n-1,0)]).normalized()
		var right := flow.cross(Vector3.UP)
		if right.length_squared()<.035:
			right = flow.cross(Vector3.RIGHT)
		right = right.normalized()
		var up := flow.cross(right)
		var r: Array[Vector3] = []
		var u := float(n)/STEPS
		var radius := .0083 + .004*(smoothstep(.87,1,u)+1.0-smoothstep(0,.09,u))
		for k in SIDES:
			var phase := TAU*float(k)/SIDES
			r.append(to_local(centers[n]+radius*(right*cos(phase)+up*sin(phase))))
		rings.append(r)
	rope.surface_begin(Mesh.PRIMITIVE_TRIANGLES,rope_mat)
	for n in STEPS:
		var r0: Array = rings[n]
		var r1: Array = rings[n+1]
		for j in SIDES:
			var k := (j+1)%SIDES
			for v: Vector3 in [r0[j],r0[k],r1[j],r1[j],r0[k],r1[k]]:
				rope.surface_add_vertex(v)
	rope.surface_end()
