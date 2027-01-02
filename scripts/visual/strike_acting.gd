extends SkeletonModifier3D
## Presentation for the player's own attack. Pose time comes from the
## playing clip, including on a resident puppet. Never advance the player
## here. Multiple skeleton reads in a tick must sample the same gesture.
const PROPS := preload("res://scripts/visual/strike_props.gd")
# Additional time near full extension, in seconds. Keep the wind-up,
# initial contact, clip length, cooldown and input buffer unchanged.
const HOLD := {
	"stiffles": .076, "larry": .086, "carl": .093, "alf": .104,
	"belton": .085, "casey": .112, "cheeks": .058, "walter": .078,
	"ram": .126, "ralph": .085, "gomez": .058, "cat_frantic": .051,
}
const SIGNATURES := [
	"headbutt", "larry_jab", "moves/double_buck", "moves/parting_hoof",
	"moves/rising_cross", "moves/farrier_stomp", "moves/wing_clap",
	"moves/belly_skid", "moves/cane_sweep", "moves/web_spring",
	"moves/sled_spin", "moves/honey_slap",
]
static var _editions := {}
var actor: CharacterBody3D
var key: String
var _bones := {}
var _axes: Array[Basis] = []
var props: PROPS
var _last := -INF
var _release := 0.


static func performance(source: AnimationLibrary, who: String, strike: String) -> AnimationLibrary:
	if not HOLD.has(who) or not source.has_animation(strike):return source
	if _editions.has(source):return _editions[source]
	var clip := source.get_animation(strike).duplicate() as Animation
	var peak := .39 if who in ["stiffles","larry"] else .43
	# Keep the keys on both sides of the authored peak exact. Stretch
	# the next few keys, then flow back to the original neutral endpoint.
	# Move in reverse order to avoid overwriting a later key. All joints
	# share a time curve, including the original planted support IK.
	for track in clip.get_track_count():
		if clip.track_get_type(track) not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D]:
			continue
		var fixed := 0
		while fixed < clip.track_get_key_count(track) and clip.track_get_key_time(track,fixed) < peak*clip.length:
			fixed += 1
		if fixed >= clip.track_get_key_count(track)-2:continue
		var pivot := clip.track_get_key_time(track,fixed)
		for k in range(clip.track_get_key_count(track)-2,fixed,-1):
			var at := clip.track_get_key_time(track,k)
			var u := inverse_lerp(pivot,clip.length,at)
			var extra := smoothstep(0.,.115,u)*(1.-smoothstep(.115,1.,u))
			clip.track_set_key_time(track,k,at+float(HOLD[who])*extra)
	var result := source.duplicate() as AnimationLibrary
	result.remove_animation(strike)
	result.add_animation(strike,clip)
	_editions[source] = result
	return result


static func attach(sk: Skeleton3D, body: CharacterBody3D, who: String) -> void:
	var roster := preload("res://scripts/visual/fighter_pose.gd").POSES
	if not roster.has(who) or sk.get_bone_count() != roster[who][0]:return
	var layer = load("res://scripts/visual/strike_acting.gd").new()
	layer.name = "StrikeActing"
	layer.actor = body
	layer.key = who
	for i in sk.get_bone_count():
		layer._bones[sk.get_bone_name(i)] = i
		layer._axes.append(sk.get_bone_global_rest(i).basis.orthonormalized())
	sk.add_child(layer)
	if who in ["gomez","cat_frantic"]:
		layer.props = PROPS.new(sk,who)


func _turn(sk: Skeleton3D, joint: StringName, degrees: Vector3) -> void:
	var i: int = _bones.get(joint,-1)
	if i < 0:return
	var axes := _axes[i]
	var offset := axes.transposed()*Basis.from_euler(degrees*(PI/180.))*axes
	sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*offset.get_rotation_quaternion()).normalized())


static func _beat(t: float, start: float, crest: float, end: float) -> float:
	return smoothstep(start,crest,t)*(1.-smoothstep(crest,end,t))


func _gesture(sk: Skeleton3D, load_up: float, hit: float, rebound: float, trail: float) -> void:
	# Separate anticipation, effort, overshoot and a delayed accessory.
	# Never edit the support limbs, attacking hand, cane grip or root.
	var swing := hit - .58*load_up - .68*rebound
	match key:
		"stiffles":
			_turn(sk,&"head",Vector3(10.*load_up-7.*hit+5.*rebound,0.,-6.*trail))
			_turn(sk,&"bell",Vector3(-25.*swing+9.*trail,0.,10.*rebound))
			_turn(sk,&"ear.L",Vector3(0.,-8.*hit,14.*trail))
			_turn(sk,&"ear.R",Vector3(0.,7.*hit,-11.*rebound))
		"larry":
			_turn(sk,&"head",Vector3(-5.*hit,14.*load_up+8.*rebound,-6.*trail))
			_turn(sk,&"ear_tip.L",Vector3(-17.*swing,0.,-12.*trail))
			_turn(sk,&"ear_tip.R",Vector3(-11.*trail,6.*hit,9.*swing))
			_turn(sk,&"mug",Vector3(12.*trail,0.,8.*swing))
		"carl":
			_turn(sk,&"head",Vector3(-6.*swing,0.,9.*rebound-7.*load_up))
			_turn(sk,&"carl_ear_tag_swing",Vector3(7.*trail,0.,18.*swing))
			_turn(sk,&"carl_bell_clapper_swing",Vector3(21.*trail,0.,8.*swing))
			_turn(sk,&"carl_ribbon_flutter",Vector3(-16.*swing,5.*trail,0.))
		"alf":
			_turn(sk,&"head",Vector3(5.*load_up-6.*trail,9.*rebound,8.*swing))
			_turn(sk,&"alf_ear.L",Vector3(-11.*trail,0.,-13.*swing))
			_turn(sk,&"alf_ear.R",Vector3(7.*swing,0.,8.*trail))
			_turn(sk,&"alf_tail_tuft",Vector3(11.*trail,16.*swing,0.))
		"belton":
			_turn(sk,&"head",Vector3(9.*load_up+5.*rebound,-11.*swing,5.*hit))
			_turn(sk,&"ear.L",Vector3(0.,0.,-16.*trail))
			_turn(sk,&"ear.R",Vector3(0.,0.,10.*rebound))
			_turn(sk,&"tail.tip",Vector3(0.,23.*swing,7.*trail))
		"casey":
			# The rope, swig and existing saddle jug keep their own driver.
			_turn(sk,&"head",Vector3(6.*swing,7.*rebound,-10.*rebound+7.*trail))
			_turn(sk,&"casey_hat",Vector3(-8.*swing,0.,10.*rebound-6.*trail))
			_turn(sk,&"casey_forelock",Vector3(14.*trail,8.*swing,0.))
			_turn(sk,&"casey_mane",Vector3(-5.*trail,0.,13.*swing))
		"cheeks":
			_turn(sk,&"head",Vector3(13.*load_up-9.*hit+8.*rebound,9.*trail,0.))
			_turn(sk,&"upperarm.L",Vector3(-16.*swing,0.,8.*trail))
			_turn(sk,&"forearm.L",Vector3(13.*rebound,0.,9.*swing))
			_turn(sk,&"tail",Vector3(19.*trail,0.,0.))
		"walter":
			_turn(sk,&"head",Vector3(-7.*swing,6.*hit,10.*trail))
			_turn(sk,&"walter_flipper_tip.L",Vector3(14.*rebound,0.,-17.*swing))
			_turn(sk,&"walter_scarf_tail",Vector3(12.*swing,9.*rebound,0.))
			_turn(sk,&"walter_scarf_tip",Vector3(16.*trail,-12.*swing,0.))
		"ram":
			_turn(sk,&"head",Vector3(10.*load_up-8.*hit,0.,6.*rebound-4.*trail))
			_turn(sk,&"chime.hang",Vector3(18.*swing-11.*trail,0.,8.*rebound))
			_turn(sk,&"ear.R",Vector3(0.,0.,-10.*trail))
		"ralph":
			_turn(sk,&"head",Vector3(-8.*hit+6.*trail,9.*rebound,10.*swing))
			_turn(sk,&"jaw",Vector3(11.*rebound+6.*hit,0.,0.))
			_turn(sk,&"tongue.base",Vector3(-8.*trail,6.*rebound,0.))
			_turn(sk,&"spectacles.prop",Vector3(0.,0.,4.*trail))
		"gomez":
			_turn(sk,&"head",Vector3(12.*load_up+4.*hit,-8.*swing,-6.*trail))
			_turn(sk,&"ear.L",Vector3(0.,-12.*swing,-8.*trail))
			_turn(sk,&"tail.mid",Vector3(0.,-18.*swing,8.*hit))
			_turn(sk,&"tail.tip",Vector3(7.*rebound,15.*trail,0.))
		"cat_frantic":
			_turn(sk,&"head",Vector3(-7.*swing,-6.*hit,8.*rebound))
			_turn(sk,&"chef_hat_crown",Vector3(5.*trail,0.,-8.*swing))
			_turn(sk,&"ear.L",Vector3(0.,0.,-14.*trail))
			_turn(sk,&"tail.tip",Vector3(10.*hit,-18.*trail,0.))
		"super_slug":
			_turn(sk,&"head",Vector3(-9.*swing,0.,6.*rebound))
			_turn(sk,&"stalk.L",Vector3(16.*trail-8.*hit,0.,7.*rebound))
			_turn(sk,&"stalk.R",Vector3(12.*rebound-7.*swing,0.,-9.*trail))
			_turn(sk,&"capeHem.L",Vector3(-21.*swing,7.*trail,0.))
			_turn(sk,&"capeHem.R",Vector3(-16.*swing,-10.*rebound,0.))


func _process_modification_with_delta(dt: float) -> void:
	if dt <= 0. or not is_instance_valid(actor):return
	var now: float = actor.power_t
	if not is_visible_in_tree() or actor.death_active or actor.fainted or actor.frozen or actor.pancake \
			or actor.dozing or actor.celebrating or actor.rig.ragdolling or actor.menu_input_blocked \
			or (actor.face_pose and actor.face_pose.action in ["chew","spicy"] and actor.face_pose.action_age < actor.face_pose.action_length):
		if props:props.clear()
		_last = -INF
		return
	var sk := get_skeleton()
	var a: AnimationPlayer = actor.anim
	var clip: String = a.current_animation if a else ""
	var direct := clip.begins_with("combat/")
	var slug: bool = key == "super_slug" and actor.snow_ram_kind == "slug_check" and actor._snow_slug_ram_until > now
	var dodge := key == "gomez" and clip.begins_with("moves/switchback")
	var hit_pose: bool = actor.squish_t > 0. and actor.squish_t <= .5
	if hit_pose:
		if props:props.clear()
		_last = -INF
		var hurt: float = .5-actor.squish_t
		_gesture(sk,0.,-.86*_beat(hurt,0.,.085,.29),-.63*_beat(hurt,.12,.28,.48),.7*_beat(hurt,.16,.34,.50))
		return
	if key=="gomez" and clip in ["sky/coat_glide","air"] and props and actor.air_move and actor.air_move.spread()>0.:
		_last = -INF
		props.glide(sk,actor.air_move.age,actor.air_move.spread(),actor.air_move.bank)
		return
	if slug or direct or dodge or clip in SIGNATURES:
		var t: float = 1.-(actor._snow_slug_ram_until-now)/.30 if slug else a.current_animation_position/maxf(.01,a.current_animation_length)
		var peak := .39 if key in ["stiffles","larry"] else .43
		if slug:peak = .5
		var hit := smoothstep(peak-.18,peak,t)*(1.-smoothstep(peak+.08,.79,t))
		var recoil := _beat(t,peak+.035,.73,1.)
		if direct or clip.begins_with("moves/"):
			var since: float = now-actor.moves.impact_at
			if since >= 0. and since < .19:
				recoil += .42*_beat(since,0.,.048,.19)
		var trail := _beat(t,.46,.68,.90) - .72*_beat(t,.73,.94,1.22)
		_gesture(sk,_beat(t,0.,.20,peak),hit,recoil,trail)
		if props:props.pose(sk,clip,t)
		_last = now
		_release = trail
		return
	if props:props.clear()
	# An accessory may finish settling over ordinary movement. Any
	# new authored action owns the skeleton immediately.
	var age := now-_last
	if age >= 0. and age < .16 and clip in ["","idle","walk","run"] and not actor.puppet \
			and not actor.moves.defense.braced(now) and actor.is_on_floor() and not actor.moves.evading:
		_gesture(sk,0.,0.,0.,_release*(1.-smoothstep(0.,.16,age)))
	else:
		_last = -INF
