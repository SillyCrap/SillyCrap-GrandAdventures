extends RefCounted
## Shared baked overrides, for specific gait and joint improvements.
## No filters or extra skeleton updates during gameplay.

const CLIPS := {
	"cheeks": preload("res://animations/walk/cheeks.res"),
	"walter": preload("res://animations/walk/walter.res"),
	"cat_frantic": preload("res://animations/walk/cat_frantic.res"),
	"cat_honey": preload("res://animations/walk/cat_honey.res"),
	"alf": preload("res://animations/walk/alf.res"),
	"medusa": preload("res://animations/walk/medusa.res"),
	"stiffles": preload("res://animations/walk/stiffles.res"),
	"larry": preload("res://animations/walk/larry.res"),
	"carl": preload("res://animations/walk/carl.res"),
	"casey": preload("res://animations/walk/casey.res"),
	"ratkid": preload("res://animations/walk/ratkid.res"),
}
static var _libraries: Dictionary = {}


static func apply(player: AnimationPlayer, model_key: String, upgraded: Skeleton3D = null) -> void:
	if player == null or not CLIPS.has(model_key) or not player.has_animation(&"walk") \
			or not player.has_animation_library(&""):
		return
	var lib := player.get_animation_library(&"")
	if not _libraries.has(lib):
		var replacement := lib.duplicate() as AnimationLibrary
		replacement.remove_animation(&"walk")
		var walk := CLIPS[model_key] as Animation
		if model_key=="casey" and upgraded!=null and upgraded.find_bone("foreelbow.L")>=0:
			walk = _rebase_casey_walk(walk,upgraded)
			_complete_casey_tracks(replacement,walk,upgraded)
			if replacement.has_animation(&"run"):
				# The old generic run snaps to a different set of roots. Bake
				# the faster gait on Casey's own hoof phases and body rig.
				var jog := _rebase_casey_walk(CLIPS[model_key],upgraded,true,true)
				replacement.remove_animation(&"run")
				replacement.add_animation(&"run",jog)
		if model_key=="cat_frantic":
			walk = preload("res://scripts/visual/chef_elbow_rebase.gd").rebased(player,walk)
		replacement.add_animation(&"walk",walk)
		_libraries[lib] = replacement
	player.remove_animation_library(&"")
	player.add_animation_library(&"", _libraries[lib])


## The embedded clips predate the added joints. Without destination keys
## an elbow or fetlock holds its last walk sample indefinitely after stopping.
## Fill only missing gait tracks, once in the playable library, never on NPCs.
static func _complete_casey_tracks(lib: AnimationLibrary, walk: Animation, sk: Skeleton3D) -> void:
	for label in lib.get_animation_list():
		if label==&"run": continue
		var clip := lib.get_animation(label).duplicate() as Animation
		for i in walk.get_track_count():
			var path := walk.track_get_path(i)
			var type := walk.track_get_type(i)
			if type!=Animation.TYPE_ROTATION_3D and type!=Animation.TYPE_POSITION_3D: continue
			if path.get_subname_count()!=1 or clip.find_track(path,type)>=0: continue
			var joint := sk.find_bone(path.get_subname(0))
			if joint<0: continue
			var rest := sk.get_bone_rest(joint)
			var t := clip.add_track(type)
			clip.track_set_path(t,path)
			if type==Animation.TYPE_ROTATION_3D:
				clip.rotation_track_insert_key(t,0.0,rest.basis.get_rotation_quaternion())
			else:
				clip.position_track_insert_key(t,0.0,rest.origin)
		lib.remove_animation(label)
		lib.add_animation(label,clip)


## Casey's old baked walk has absolute local translations on the original
## limb parents. The upgraded import inserted shoulders, elbows and stifles.
## The embedded GLB clips were rebased during mesh authoring; do the same
## for this separately authored .res, not for the unchanged NPC's clip.
static func _rebase_casey_walk(source: Animation, upgraded: Skeleton3D, articulate: bool = true, jog: bool = false) -> Animation:
	var original := (load("res://assets/models/folk/casey.glb") as PackedScene).instantiate()
	var found := original.find_children("*","Skeleton3D",true,false)
	if found.is_empty():
		original.free()
		return source
	var stock := found[0] as Skeleton3D
	var result := source.duplicate() as Animation
	var skeleton_path := NodePath()
	for track in result.get_track_count():
		var target := result.track_get_path(track)
		if target.get_subname_count()!=1:
			continue
		var bone: StringName = target.get_subname(0)
		if bone == &"frontlower.L":
			skeleton_path = NodePath(String(target).get_slice(":",0))
		if result.track_get_type(track)!=Animation.TYPE_POSITION_3D:
			continue
		var old := stock.find_bone(bone)
		var new := upgraded.find_bone(bone)
		if old<0 or new<0:
			continue
		var rest_delta := upgraded.get_bone_rest(new).origin-stock.get_bone_rest(old).origin
		if rest_delta.length_squared()<.00000001:
			continue
		for key in result.track_get_key_count(track):
			var at: Vector3 = result.track_get_key_value(track,key)
			result.track_set_key_value(track,key,at+rest_delta)
	original.free()
	if articulate and not skeleton_path.is_empty() and upgraded.find_bone("forecoffin.L")>=0:
		_key_casey_articulation(result,upgraded,skeleton_path,jog)
	return result


## A four-beat walk baked once onto the playable rig. Instead of stacking
## rotations onto the old leg swing, solve the planar chain toward the hoof
## with opposite bend poles for the fore carpus and the hind hock.
static func _key_casey_articulation(clip: Animation, sk: Skeleton3D, path: NodePath, jog: bool = false) -> void:
	var probe := Skeleton3D.new()
	for bone in sk.get_bone_count():
		probe.add_bone(sk.get_bone_name(bone))
		probe.set_bone_parent(bone,sk.get_bone_parent(bone))
		probe.set_bone_rest(bone,sk.get_bone_rest(bone))
	probe.reset_bone_poses()
	var torso: Array[int] = []
	var torso_tracks: Array[int] = []
	for label in ["casey_lumbar","casey_withers","casey_upper_neck"]:
		var joint := sk.find_bone(label)
		if joint<0:
			break
		torso.append(joint)
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath(String(path)+":"+label))
		torso_tracks.append(track)
	if torso.size()==3:
		for step in 65:
			var time := float(step)/64.0
			_casey_walk_body(probe,torso,time,jog)
			for i in 3:
				clip.rotation_track_insert_key(torso_tracks[i],time*clip.length,probe.get_bone_pose_rotation(torso[i]))
	for side in ["L","R"]:
		for fore in [true,false]:
			var stems: Array = ["forescapula","frontupper","foreelbow","frontlower","forefetlock","forepastern","forecoffin"] if fore else ["backupper","hindstifle","backlower","hindhock","hindfetlock","hindpastern","hindcoffin"]
			var chain: Array[int] = []
			var tracks: Array[int] = []
			for stem in stems:
				var bone := sk.find_bone(stem+"."+side)
				chain.append(bone)
				var track_path := NodePath(String(path)+":"+stem+"."+side)
				var track := clip.find_track(track_path,Animation.TYPE_ROTATION_3D)
				if track<0:
					track = clip.add_track(Animation.TYPE_ROTATION_3D)
					clip.track_set_path(track,track_path)
				else:
					while clip.track_get_key_count(track)>0:
						clip.track_remove_key(track,clip.track_get_key_count(track)-1)
				clip.track_set_interpolation_type(track,Animation.INTERPOLATION_LINEAR)
				tracks.append(track)
			var contact: float = (.25 if fore else 0.0)+(.50 if side=="R" else 0.0)
			var shoulder := chain[0]
			var shoulder_position_path := NodePath(String(path)+":"+stems[0]+"."+side)
			var shoulder_position_track := clip.find_track(shoulder_position_path,Animation.TYPE_POSITION_3D)
			if shoulder_position_track<0:
				shoulder_position_track = clip.add_track(Animation.TYPE_POSITION_3D)
				clip.track_set_path(shoulder_position_track,shoulder_position_path)
			else:
				while clip.track_get_key_count(shoulder_position_track)>0:
					clip.track_remove_key(shoulder_position_track,clip.track_get_key_count(shoulder_position_track)-1)
			for step in 65:
				for bone in chain:
					probe.set_bone_pose_rotation(bone,probe.get_bone_rest(bone).basis.get_rotation_quaternion())
				var phase := fposmod(float(step)/64.0-contact,1.0)
				if torso.size()==3:
					_casey_walk_body(probe,torso,float(step)/64.0,jog)
				probe.set_bone_pose_position(shoulder,probe.get_bone_rest(shoulder).origin)
				_pose_casey_stride(probe,chain,fore,phase,jog)
				clip.position_track_insert_key(shoulder_position_track,float(step)/64.0*clip.length,probe.get_bone_pose_position(shoulder))
				for i in chain.size():
					clip.rotation_track_insert_key(tracks[i],float(step)/64.0*clip.length,probe.get_bone_pose_rotation(chain[i]))
	probe.free()


static func _casey_walk_body(sk: Skeleton3D, joints: Array[int], time: float, jog: bool) -> void:
	var sweep := TAU*time
	for joint in joints:
		sk.set_bone_pose_rotation(joint,sk.get_bone_rest(joint).basis.get_rotation_quaternion())
	var lift := 1.20 if jog else 1.0
	_casey_pitch(sk,joints[0],.032*sin(2.0*sweep+.14)*lift)
	_casey_pitch(sk,joints[1],-.044*sin(2.0*sweep-.45)*lift)
	_casey_pitch(sk,joints[2],.071*sin(2.0*sweep-1.12)*lift)
	# The trunk transfers weight across the loaded side; the withers and
	# neck follow at different phases instead of rolling in lockstep.
	_casey_axis(sk,joints[0],Vector3.BACK,.024*sin(sweep+.15))
	_casey_axis(sk,joints[1],Vector3.BACK,-.031*sin(sweep-.62))
	_casey_axis(sk,joints[2],Vector3.UP,.022*sin(sweep-1.1))


static func _casey_yz(p: Vector3) -> Vector2:
	return Vector2(p.z,p.y)


static func _casey_global(sk: Skeleton3D, bone: int) -> Transform3D:
	var at := Transform3D.IDENTITY
	while bone>=0:
		at = Transform3D(Basis(sk.get_bone_pose_rotation(bone)).scaled_local(sk.get_bone_pose_scale(bone)),sk.get_bone_pose_position(bone))*at
		bone = sk.get_bone_parent(bone)
	return at


static func _casey_aim(sk: Skeleton3D, from: int, to: int, wanted: Vector2) -> void:
	var current := _casey_yz(_casey_global(sk,to).origin-_casey_global(sk,from).origin)
	var angle := wrapf(current.angle()-wanted.angle(),-PI,PI)
	var axis := _casey_global(sk,from).basis.orthonormalized().inverse()*Vector3.RIGHT
	sk.set_bone_pose_rotation(from,(sk.get_bone_pose_rotation(from)*Quaternion(axis,angle)).normalized())


static func _casey_pitch(sk: Skeleton3D, bone: int, radians: float) -> void:
	_casey_axis(sk,bone,Vector3.RIGHT,radians)


static func _casey_axis(sk: Skeleton3D, bone: int, direction: Vector3, radians: float) -> void:
	var rotation := sk.get_bone_pose_rotation(bone)
	var axis := _casey_global(sk,bone).basis.orthonormalized().inverse()*direction
	sk.set_bone_pose_rotation(bone,(rotation*Quaternion(axis,radians)).normalized())


static func _pose_casey_stride(sk: Skeleton3D, c: Array[int], fore: bool, phase: float, jog: bool) -> void:
	var stance := .50 if jog else .58
	var u := clampf((phase-stance)/(1.0-stance),0.0,1.0)
	var lift := pow(sin(PI*u),2.0)
	var front := (.204 if fore else .198)*(1.34 if jog else 1.0)
	# Keep the planted sweep linear; carry its actual slope into and out
	# of swing instead of stopping the hoof abruptly at both joins.
	var ground_velocity := -2.0*front/stance
	var swing_tangent := ground_velocity*(1.0-stance)
	var u2 := u*u
	var smoother := u2*u*(10.0+u*(-15.0+6.0*u))
	var z := front+ground_velocity*phase if phase<stance else -front+swing_tangent*u+(2.0*front-swing_tangent)*smoother
	var late_recovery := _casey_swing_wave(u,.60)
	var early_recovery := _casey_swing_wave(u,.40)
	var rest := _casey_yz(sk.get_bone_global_rest(c[4]).origin)
	var roll := .15*smoothstep(stance-.11,stance,phase)*(1.0-smoothstep(stance,stance+.12,phase))
	# Both soles were flattened to the same height in the rebaked rig.
	# This small allowance avoids sampling a heel slightly above the floor.
	var plant_correction := .001
	var target := rest+Vector2(z,.118*lift+.016*roll-plant_correction*(1.0-lift))
	# A horse's scapula glides on its ribcage; a small offset also keeps
	# the thigh connected to the shifting hips instead of stretching a hoof.
	var upper := c[0]
	var parent := _casey_global(sk,sk.get_bone_parent(upper)).basis
	var glide := (0.39 if fore else .29)*z
	# The shoulder sinks at the ends of its reach, not under the
	# vertically loaded hoof. That keeps the mid-stance knee extended.
	var load := .010+.038*smoothstep(.035,.185,absf(z))-(.036 if jog else .021)*lift if fore \
		else .035*(1.0-.72*lift)+.016*absf(z)-.022*lift
	sk.set_bone_pose_position(upper,sk.get_bone_rest(upper).origin+parent.inverse()*Vector3(0,-load,glide))
	# Elevate the forearm from the scapula and retract the upper arm early
	# in swing. The hind femur stays ahead of the hip throughout its cycle.
	if fore:
		# The scapula leads the forearm; it starts to release while the
		# lower leg is still carrying the hoof forward.
		_casey_pitch(sk,c[0],-.27*early_recovery)
		var elbow_base := _casey_yz(sk.get_bone_global_rest(c[2]).origin-sk.get_bone_global_rest(c[1]).origin)
		_casey_aim(sk,c[1],c[2],elbow_base+Vector2(z*.47+.056*late_recovery,-.006+.042*late_recovery))
	else:
		var stifle_base := _casey_yz(sk.get_bone_global_rest(c[1]).origin-sk.get_bone_global_rest(c[0]).origin)
		_casey_aim(sk,c[0],c[1],stifle_base+Vector2(z*.33+.085*early_recovery*smoothstep(.0,.32,u),.039*late_recovery))
	# On the fore leg the wrist travels forward of the elbow-to-fetlock
	# chord. On the hind leg the hock points back and its cannon swings forward.
	var proximal := c[2] if fore else c[1]
	var hinge := c[3]
	var a := _casey_yz(_casey_global(sk,proximal).origin)
	var b := _casey_yz(_casey_global(sk,hinge).origin)
	var d := _casey_yz(_casey_global(sk,c[4]).origin)
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(d)
	var ray := (target-a).normalized()
	var reach := clampf(target.distance_to(a),absf(l1-l2)+.001,l1+l2-.0004)
	var along := (reach*reach+l1*l1-l2*l2)/(2.0*reach)
	var across := sqrt(maxf(0.0,l1*l1-along*along))
	var bend := Vector2(-ray.y,ray.x)*(1.0 if fore else -1.0)
	var knee := a+ray*along+bend*across
	_casey_aim(sk,proximal,hinge,knee-a)
	_casey_aim(sk,hinge,c[4],a+ray*reach-knee)
	# Preserve a near-flat hoof in stance; unload and point the hoof down
	# at breakover, then extend near the end of swing before it touches.
	var compliance := .10*smoothstep(.10,.30,phase)*(1.0-smoothstep(.32,.55,phase))
	var toe_phase := u-.18*u*(1.0-u)
	var toe_drop := roll+.34*smoothstep(0.0,.35,toe_phase)*(1.0-smoothstep(.57,1.0,toe_phase))
	if u>0.0:
		# Measured silhouettes from Muybridge plate 574, indexed in swing:
		# breakover, tuck, forward knee, then extension before contact.
		# Angles are sagittal segment directions from vertical; + is forward.
		var timing := PackedFloat32Array([0.0,.20,.42,.65,.86,1.0])
		var above := PackedFloat32Array([0.0,-5.0,17.0,30.0,28.0,17.0]) if fore else PackedFloat32Array([-19.0,-32.0,-39.0,-36.0,-25.0,-12.0])
		var below := PackedFloat32Array([-24.0,-35.0,-31.0,-20.0,8.0,12.0]) if fore else PackedFloat32Array([3.0,28.0,55.0,47.0,24.0,8.0])
		var toe := PackedFloat32Array([0.0,19.0,35.0,27.0,13.0,0.0]) if fore else PackedFloat32Array([0.0,31.0,65.0,52.0,17.0,0.0])
		var carry := smoothstep(0.0,.30,u)*(1.0-smoothstep(.82,1.0,u))
		# Blend into the geometric stance solution at both boundaries so
		# the toe remains grounded and there is no snap at touchdown.
		var upper_ray := _casey_yz(_casey_global(sk,hinge).origin-_casey_global(sk,proximal).origin)
		var lower_ray := _casey_yz(_casey_global(sk,c[4]).origin-_casey_global(sk,hinge).origin)
		var upper_goal := upper_ray.normalized().lerp(_casey_from_vertical(_casey_trace(timing,above,u)),carry)
		var lower_goal := lower_ray.normalized().lerp(_casey_from_vertical(_casey_trace(timing,below,u)),carry)
		if fore:
			# The little lift is a walk, not the deliberate sprint buckle.
			# Limit the carpal tuck on both sides, including blends at toe-off.
			var angle := wrapf(lower_goal.angle()-upper_goal.angle(),-PI,PI)
			# Soft knee stop avoids hitting a hard limit mid-swing.
			var limit := .89
			var soft := absf(angle)
			if soft>.65:
				soft=.65+(limit-.65)*(1.0-exp(-(soft-.65)/(limit-.65)))
			lower_goal=upper_goal.normalized().rotated(signf(angle)*soft)
		_casey_aim(sk,proximal,hinge,upper_goal)
		_casey_aim(sk,hinge,c[4],lower_goal)
		toe_drop = lerpf(toe_drop,deg_to_rad(_casey_trace(timing,toe,toe_phase)),carry)
	var absolute_hoof := Basis(Vector3.RIGHT,toe_drop)*sk.get_bone_global_rest(c[4]).basis.orthonormalized()
	var parent_frame := _casey_global(sk,sk.get_bone_parent(c[4])).basis.orthonormalized()
	sk.set_bone_pose_rotation(c[4],(parent_frame.inverse()*absolute_hoof).get_rotation_quaternion())
	_casey_pitch(sk,c[5],compliance-.19*_casey_swing_wave(u,.56))
	_casey_pitch(sk,c[6],-.70*compliance+.22*_casey_swing_wave(u,.65)+.25*roll)



static func _casey_trace(times: PackedFloat32Array, degrees: PackedFloat32Array, t: float) -> float:
	for i in range(1,times.size()):
		if t<=times[i]:
			var span := times[i]-times[i-1]
			var u := clampf((t-times[i-1])/span,0.0,1.0)
			return _casey_hermite(degrees[i-1],degrees[i],
				_casey_trace_slope(times,degrees,i-1)*span,
				_casey_trace_slope(times,degrees,i)*span,u)
	return degrees[-1]


# Let the measured silhouette landmarks flow through one another, except
# at genuine reversals. A monotone tangent avoids extra folds/overshoot.
static func _casey_trace_slope(times: PackedFloat32Array, values: PackedFloat32Array, i: int) -> float:
	if i<=0 or i==times.size()-1:
		return 0.0
	var a := (values[i]-values[i-1])/(times[i]-times[i-1])
	var b := (values[i+1]-values[i])/(times[i+1]-times[i])
	return 2.0*a*b/(a+b) if a*b>0.0 else 0.0


static func _casey_hermite(a: float, b: float, da: float, db: float, u: float) -> float:
	var uu := u*u
	var uuu := uu*u
	return (2.0*uuu-3.0*uu+1.0)*a+(uuu-2.0*uu+u)*da+(-2.0*uuu+3.0*uu)*b+(uuu-uu)*db


# The curve reaches the same amplitude but shifts its peak without moving the
# toe-off/touchdown boundaries or adding velocity to either endpoint.
static func _casey_swing_wave(u: float, peak: float) -> float:
	var v := .50*u/peak if u<peak else .50+.50*(u-peak)/(1.0-peak)
	return pow(sin(PI*v),2.0)


static func _casey_from_vertical(degrees: float) -> Vector2:
	var at := deg_to_rad(degrees)
	return Vector2(sin(at),-cos(at))
