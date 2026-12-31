extends SkeletonModifier3D
## Additive facial acting; leaves locomotion, collision, and shared clips alone.

const Acting := preload("res://scripts/visual/jui_acting.gd")
const Bite := preload("res://scripts/visual/jui_bite.gd")
var snack: Bite
var materials: SkeletonModifier3D
var cheeks: MeshInstance3D
var dancing_feet: Array[Vector3i] = []
var bill: MeshInstance3D
var heat_clock := 0.
var spit_at := INF
var aim_pitch := 0.
var aim_yaw := 0.
var foot_beat := 0.

const MUZZLES = preload("res://scripts/muzzle_shapes.gd")
var head := -1
var jaw := -1
var jaw_rest := Quaternion.IDENTITY
var character := ""
var owner_actor: Node3D
var muzzle: MeshInstance3D
var muzzle_mesh: Mesh
var carl_bouquet_muzzle: MeshInstance3D
var carl_bouquet_mesh: Mesh
var mouth_amount := 0.0
var phase_offset := 0.0
var clock := 0.0
var dolphin := false
var attentive := false
var speech_age := 10.0
var speech_length := 0.0
var spoken := ""
var attitude := 0.0
var vowel := 0.0
var voice_age := 1.0
var voice_length := 0.0
var action := ""
var action_age := 0.0
var action_length := 0.0
var lids: MeshInstance3D
var lid_material: ShaderMaterial
var lid_amount := 0.0
var _lid_visible := false


static func on_model(model: Node3D, offset: float, key := "", actor: Node3D = null) -> SkeletonModifier3D:
	var sk := _skeleton(model)
	if sk == null or sk.find_bone("head") < 0:
		return null
	var pose := (load("res://scripts/face_pose.gd") as Script).new() as SkeletonModifier3D
	pose.name = "FacePose"
	pose.head = sk.find_bone("head")
	pose.materials = sk.get_node_or_null("CastMaterials")
	if pose.materials and pose.materials.cheeks:
		pose.cheeks = pose.materials.body
	pose.jaw = sk.find_bone("jaw")
	if key=="cheeks":
		for part: MeshInstance3D in model.find_children("Meshy_AI_Cheeks*","MeshInstance3D",true,false):
			if part.find_blend_shape_by_name(&"CheeksShout")>=0:
				pose.bill=part
				break
	if key == "casey":
		# The town sculpt has a different bind skeleton but the same X
		# hinge. Don't build a second lower-lip morph over its weighted jaw.
		if sk.find_bone("casey_playable_jaw") >= 0:
			pose.jaw = sk.find_bone("casey_playable_jaw")
		elif sk.find_bone("casey_npc_jaw") >= 0:
			pose.jaw = sk.find_bone("casey_npc_jaw")
	if key == "alf" and sk.has_node("CastMaterials"):
		pose.jaw = sk.find_bone("alf_jaw")
	if key == "carl" and sk.find_bone("carl_wing.L") >= 0:
		# The stems already share his lower jaw. Use the actual rig for
		# speech instead of rebuilding his body and bouquet as morphs.
		pose.jaw = sk.find_bone("carl_jaw")
	var walter_articulated := key == "walter" and sk.find_bone("walter_jaw") >= 0 and sk.find_bone("walter_tongue") >= 0
	if pose.jaw >= 0:
		pose.jaw_rest = sk.get_bone_rest(pose.jaw).basis.orthonormalized().get_rotation_quaternion()
	elif not walter_articulated:
		var m := MUZZLES.attach(model, sk, key)
		if m:
			pose.muzzle = m
			pose.muzzle_mesh = m.mesh
			# His separated stems must follow the same old lower-mouth morph
			# as the body, otherwise the split opens a gap at the grip.
			if key == "carl":
				pose.carl_bouquet_muzzle = MUZZLES.attach_carl_bouquet(model, sk)
				if pose.carl_bouquet_muzzle:
					pose.carl_bouquet_mesh = pose.carl_bouquet_muzzle.mesh
	pose.phase_offset = offset
	pose.character = key
	pose.owner_actor = actor
	pose.active = false
	sk.add_child(pose)
	if key=="alf" and actor is CharacterBody3D:
		preload("res://scripts/visual/alf_motion.gd").attach(sk,actor,offset)
	if key in ["gomez","belton"] and actor is CharacterBody3D:
		preload("res://scripts/visual/traveller_motion.gd").attach(sk,actor,key)
	if key=="ram" and actor is CharacterBody3D:
		preload("res://scripts/visual/granny_motion.gd").attach(sk,actor)
	if key=="cat_frantic" and actor is CharacterBody3D:
		preload("res://scripts/visual/chef_motion.gd").attach(sk,actor)
	if key == "ralph" and actor is CharacterBody3D:
		preload("res://scripts/visual/ralph_motion.gd").attach(sk,actor,offset)
	if key == "carl" and actor is CharacterBody3D:
		preload("res://scripts/visual/carl_motion.gd").attach(sk, actor, offset)
	if walter_articulated:
		preload("res://scripts/visual/walter_beak_motion.gd").attach(sk,actor,pose)
	if key in ["stiffles","larry"] and actor:
		preload("res://scripts/visual/hero_ear_motion.gd").attach(sk,actor,key,offset)
	if key == "larry" and actor:
		preload("res://scripts/visual/larry_blink.gd").attach(model,actor,offset)
	return pose


static func _skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var result := _skeleton(child)
		if result:
			return result
	return null


func speaking(line: String) -> void:
	if line.is_empty():
		return
	active = true
	spoken = line
	attitude = -0.9 if line.ends_with("?") else (1.0 if line.ends_with("!") else 0.15)
	speech_age = 0.0
	voice_age = 1.0
	voice_length = 0.0
	speech_length = clampf(float(line.length()) * 0.045, 0.48, 2.7)


func voice_beat(duration: float, whole_line: bool) -> void:
	active = true
	voice_age = 0.0
	voice_length = clampf(duration, 0.075, 2.7)
	if whole_line:
		speech_length = voice_length
	else:
		speech_length = maxf(speech_length, minf(speech_age + voice_length, 2.7))


func chew(fruit := false, spicy := false) -> void:
	if action=="spicy":return
	_action("spicy" if spicy else "chew",Acting.END)
	if not fruit or not Acting.PROFILES.has(character):return
	if snack==null:
		snack=Bite.new()
		snack.prepare(get_skeleton(),character,self)
	if spicy and dancing_feet.is_empty():
		dancing_feet=Acting.legs_for(get_skeleton())
	snack.begin(spicy)
	heat_clock=0.
	spit_at=INF
	aim_pitch=0.
	if spicy:aim_yaw=atan2(owner_actor.facing.x,owner_actor.facing.z)


func stop_spicy() -> void:
	if action!="spicy":return
	_apply_mouth(0.,0.,0.)
	_reset_food()
	action=""
	action_length=0.
	foot_beat=0.
	if snack:snack.finish()


# Fast catch, staggered chews with the weight alternating from cheek
# to cheek, then a gulp. Hold the pit in the cheek throughout aiming.
func _taste(a: float) -> Vector4:
	var profile: Array=Acting.PROFILES.get(character,[])
	var count: int=profile[6] if not profile.is_empty() else 3
	var cycle := clampf((a-Acting.BITE)/.74,0.,1.)*count
	var bite := Acting.beat(a,.015,.226,.36)
	var munch := sin(PI*cycle)
	var cheek := sin(PI*cycle-.3)*smoothstep(.23,.36,a)*(1.-smoothstep(.96,1.15,a))
	# Hold the pit through the aim and recoil. An early shot must never
	# restart the plain chewing loop or trigger a second swallow.
	var gulp := 0. if action=="spicy" else Acting.beat(a,1.01,Acting.SWALLOW,1.32)
	if action=="spicy":
		var close := 1.-smoothstep(.49,Acting.AIM,a)
		munch*=close
		cheek*=close
	var pitch := .117*Acting.beat(a,0.,.12,.25)-.15*bite+.059*munch*munch-.125*gulp
	var roll := .064*cheek+.044*gulp
	var amount := .08+.87*bite+.64*munch*munch
	if action=="spicy":
		var release := a-spit_at
		var aim := smoothstep(.49,Acting.AIM,a)*(1.-smoothstep(-.12,0.,release))
		var heat := Acting.beat(a,.28,.47,.74)
		var blast := Acting.beat(release,-.055,.038,.18)
		var kick := Acting.beat(release,0.,.077,.32)
		var strength := smoothstep(Acting.AIM,Acting.AIM+.1,a)*(1.-smoothstep(-.1,.015,release))
		foot_beat=0.
		if strength>0. and owner_actor is CharacterBody3D and owner_actor.is_on_floor():
			foot_beat=Acting.shuffle(get_skeleton(),dancing_feet,character,a,strength)
		amount=lerpf(amount,.13+.026*sin(a*22.),aim)+.79*blast+.26*heat
		var track:=smoothstep(.49,Acting.AIM,a)*(1.-smoothstep(.045,.26,release))
		pitch=lerpf(pitch,-aim_pitch+.052*absf(foot_beat),track)-.205*heat-.22*kick+.08*blast
		roll=roll*(1.-aim)+.075*foot_beat+.09*heat
		cheek=lerpf(cheek,.52,aim)*(1.-smoothstep(-.02,.07,release))
		if snack:
			snack.release=release
			snack.age=a
	elif snack:
		snack.age=a
	var pressure := 0.
	if action=="spicy":
		pressure = smoothstep(.42,.66,a)*(1.-smoothstep(-.01,.065,a-spit_at))
		if materials:
			materials.heat = maxf(Acting.beat(a,.29,.46,.81),.64*pressure+.15*absf(foot_beat))
	if cheeks:
		# These are relative shapes on the original skin. No widening of
		# horns, glasses, tongue, eyes, or their attachment positions.
		var load_up := .22*bite+.14*munch*munch
		cheeks.set_blend_shape_value(0,clampf(load_up+.68*maxf(0.,-cheek)+.77*pressure,0.,1.))
		cheeks.set_blend_shape_value(1,clampf(load_up+.68*maxf(0.,cheek)+.63*pressure,0.,1.))
		return Vector4(clampf(amount,0.,1.),pitch,roll,cheek*.067)
	var puff := .044*absf(cheek)+.025*gulp
	puff+=.071*pressure
	var sk := get_skeleton()
	sk.set_bone_pose_scale(head,sk.get_bone_pose_scale(head)*Vector3(1.+puff,1.-puff*.39,1.+puff*.21))
	return Vector4(clampf(amount,0.,1.),pitch,roll,cheek*.067)


func _reset_food() -> void:
	if cheeks:
		cheeks.set_blend_shape_value(0,0.)
		cheeks.set_blend_shape_value(1,0.)
	if materials:materials.heat=0.
	foot_beat=0.


func puff() -> void:
	_action("puff", 1.56)


func _action(kind: String, duration: float) -> void:
	if action=="spicy":return
	if action=="chew":_reset_food()
	if snack and snack.visible:snack.finish()
	active = true
	action = kind
	action_age = 0.0
	action_length = duration


func _process_modification_with_delta(dt: float) -> void:
	if dt <= 0.0:
		return
	clock += dt
	var pitch := 0.0
	var roll := 0.0
	var yaw := 0.0
	if dolphin:
		var t := clock + phase_offset
		var b := fposmod(t, 5.7 + fposmod(phase_offset, 1.7))
		lid_amount = smoothstep(0.0, 0.105, b) * (1.0 - smoothstep(0.14, 0.32, b))
		if lids:
			var show_lid := lid_amount > 0.015
			if show_lid != _lid_visible:
				lids.visible = show_lid
				_lid_visible = show_lid
			if show_lid:
				lid_material.set_shader_parameter("close_amount", lid_amount)
		var peek := pow(0.5 + 0.5 * sin(t * 0.79), 3.0)
		pitch = -(0.042 if attentive else 0.024) * peek
		roll = 0.032 * peek * sin(t * 0.52)
		yaw = (0.058 if attentive else 0.024) * peek * sin(t * 0.49)
	else:
		speech_age += dt
		voice_age += dt
		action_age = heat_clock if action=="spicy" else action_age+dt
		if action=="spicy":action_length=minf(spit_at,Acting.FIRE)+Acting.RECOVER
		if action_age>=action_length:
			if snack and snack.visible:snack.finish()
			if action=="chew":
				_reset_food()
				if bill and not _protected():bill.set_blend_shape_value(0,0.)
				action=""
		var t := speech_age
		var requested := 0.0
		var weight := 0.0
		var side := 0.0
		if action_age < action_length:
			var a := action_age
			weight = smoothstep(0.0, 0.13, a) * (1.0 - smoothstep(action_length - 0.33, action_length, a))
			if action=="chew" or action=="spicy":
				if not _protected():
					var acting := _taste(a)
					requested=acting.x
					pitch=acting.y*weight
					roll=acting.z*weight
					side=acting.w
				else:
					_reset_food()
					if snack and snack.visible:snack.finish()
			else:
				var draw := smoothstep(0.06, 0.43, a) * (1.0 - smoothstep(0.67, 0.96, a))
				var exhale := smoothstep(0.64, 0.81, a) * (1.0 - smoothstep(0.99, 1.25, a))
				requested = 0.055 + 0.58 * exhale
				pitch = (draw * -0.079 + exhale * -0.047) * weight
				roll = 0.033 * draw
		elif t < speech_length:
			weight = smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(maxf(0.12, speech_length - 0.18), speech_length, t))
			var index := clampi(int(t / maxf(speech_length, 0.01) * spoken.length()), 0, maxi(0, spoken.length() - 1))
			var letter := spoken.substr(index, 1).to_lower()
			vowel = move_toward(vowel, 1.0 if letter in ["a", "e", "i", "o", "u"] else (0.0 if letter in [" ", ".", "m", "b", "p"] else 0.43), dt * 11.0)
			var cadence := (7.2 if character == "larry" else 4.6) if jaw >= 0 else 5.45
			var pulse := pow(0.5 + 0.5 * sin(t * TAU * cadence + phase_offset), 1.15)
			var audible := smoothstep(0.0, 0.048, voice_age) * (1.0 - smoothstep(voice_length * 0.64, maxf(0.08, voice_length), voice_age))
			requested = (0.12 + 0.7 * pulse) * (0.36 + 0.64 * vowel) * (0.62 + 0.38 * audible)
			pitch = (0.020 + 0.037 * sin(t * 8.0) + 0.032 * attitude * sin(PI * clampf(t / maxf(0.1, speech_length), 0.0, 1.0))) * weight
			roll = (0.038 * sin(phase_offset) - 0.030 * minf(attitude, 0.0)) * weight
			yaw = 0.039 * cos(phase_offset) * weight
		if not _protected():
			_apply_mouth(requested, weight, side)
		else:
			_apply_mouth(0.0, 0.0, 0.0)
			pitch = 0.0
			roll = 0.0
			yaw = 0.0
		if t >= speech_length and action_age >= action_length:
			_sleep_if_done.call_deferred()
			return
	var sk := get_skeleton()
	var inv := sk.get_bone_global_pose(head).basis.orthonormalized().inverse()
	var offset := Basis.from_euler(Vector3(pitch, yaw, roll)).get_rotation_quaternion()
	var space := inv.get_rotation_quaternion()
	var q := sk.get_bone_pose_rotation(head)
	sk.set_bone_pose_rotation(head, (q * space * offset * space.inverse()).normalized())


func _apply_mouth(amount: float, weight: float, side: float) -> void:
	mouth_amount = amount * weight
	if bill and action in ["chew","spicy"] and not _protected():
		bill.set_blend_shape_value(0,mouth_amount)
	if muzzle and muzzle.mesh == muzzle_mesh:
		muzzle.set_blend_shape_value(0, mouth_amount)
	if carl_bouquet_muzzle and carl_bouquet_muzzle.mesh == carl_bouquet_mesh:
		carl_bouquet_muzzle.set_blend_shape_value(0, mouth_amount)
	if jaw < 0 or weight < 0.001:
		return
	var sk := get_skeleton()
	var opening := .009 + amount * .131 if character == "carl" else .028 + amount * .27
	# The two heroes and Chef were sculpted mid-grin. Close toward
	# the upper teeth on contact and let the tongue follow the hinge.
	if action in ["chew","spicy"]:
		match character:
			"stiffles":opening=lerpf(-.46,.19,amount)
			"larry":opening=lerpf(-.16,.21,amount)
			"cat_frantic":opening=lerpf(-.15,.33,amount)
	var target := jaw_rest * Quaternion(Vector3.RIGHT, opening) * Quaternion(Vector3.FORWARD, side)
	if character=="casey":
		target = jaw_rest * Quaternion(Vector3.RIGHT,.095*amount)
	if character == "alf":
		# Alf's hinge is in the head bind frame. Leave the glasses
		# where they are and turn just the lower lip away from the roll.
		var axes := sk.get_bone_global_rest(jaw).basis.orthonormalized().transposed()
		target = jaw_rest * Quaternion(axes*Vector3.RIGHT,.012+amount*.15) * Quaternion(axes*Vector3.FORWARD,side*.55)
	sk.set_bone_pose_rotation(jaw, sk.get_bone_pose_rotation(jaw).slerp(target, weight * 0.87).normalized())


func _protected() -> bool:
	if not is_instance_valid(owner_actor):
		return false
	if not owner_actor.is_visible_in_tree():
		return true
	if "fainted" in owner_actor:
		var rig = owner_actor.get("rig")
		if owner_actor.get("fainted") or (rig and rig.ragdolling):
			return true
		var a: AnimationPlayer = owner_actor.get("anim")
		if a and a.current_animation in ["sleep", "yawn", "eat", "headbutt", "spit", "shout", "sneeze"]:
			return true
	if character=="super_slug" and "model" in owner_actor and is_instance_valid(owner_actor.model) and owner_actor.model.get("swig")!=null and owner_actor.model.swig>0.:return true
	if character=="cheeks" and owner_actor.get("anim") and owner_actor.anim.current_animation in ["moves/wing_clap","act","special","chick_rally"]:return true
	if character == "alf" and owner_actor.get("guitar_visual") and owner_actor.get("guitar_visual").play_weight > 0.001:
		return true
	if character == "casey":
		var jug: Node = owner_actor.get("extra").get("booze") if "extra" in owner_actor else owner_actor.get_node_or_null("Booze")
		if is_instance_valid(jug) and jug.get("trick") != "":
			return true
	return false


func _sleep_if_done() -> void:
	if not dolphin and speech_age >= speech_length and action_age >= action_length:
		active = false


## A rigid head-relative point at the upper lip; deformation stays below it.
func smoke_socket() -> Node3D:
	if character not in ["alf", "casey", "ralph"]:
		return null
	# Eager residents can mount before the modifier enters the scene.
	var sk := get_parent() as Skeleton3D
	if not sk: return null
	var existing := sk.get_node_or_null("SmokeLip") as Node3D
	if existing:
		return existing.get_child(0) as Node3D
	var mount := sk.find_bone("rolled_honey_weed") if character=="ralph" else head
	if mount<0:return null
	var anchor := BoneAttachment3D.new()
	anchor.name = "SmokeLip"
	anchor.bone_name = sk.get_bone_name(mount)
	sk.add_child(anchor)
	var lip := Node3D.new()
	anchor.add_child(lip)
	var offset := Vector3(0.042, 0.726, 0.360) if character == "alf" else Vector3(0.041, 0.641, 0.548)
	if character=="ralph":offset = Vector3(.216,.762,.275)
	var bind := sk.get_bone_global_rest(mount).affine_inverse()
	lip.transform = bind * Transform3D(Basis.IDENTITY, offset)
	return lip


