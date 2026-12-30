extends RefCounted
## Points in the original skin's rest space. From the front of each mesh:
## lip, both eye surfaces, vents, eye radius, bite count, shuffle Hz.
## Use the ears where present, the sides of the head on birds and Slug.
# Original sculpt coordinates are in authoring units. The two lead rigs
# bake nodes/root_scale into their skeleton, skin and animation at import.
const GOAT_SCALE := .612211
const LLAMA_SCALE := .762361
const IMPORT_SCALE := {"stiffles": GOAT_SCALE, "larry": LLAMA_SCALE}
const PROFILES := {
	"stiffles": [Vector3(-.028,.044,.892)*GOAT_SCALE,Vector3(-.194,.362,.673)*GOAT_SCALE,Vector3(.058,.372,.759)*GOAT_SCALE,Vector3(-.285,.42,.36)*GOAT_SCALE,Vector3(.276,.424,.464)*GOAT_SCALE,.085*GOAT_SCALE,2,4.4],
	"larry": [Vector3(-.128,.385,.729)*LLAMA_SCALE,Vector3(-.217,.622,.685)*LLAMA_SCALE,Vector3(.058,.628,.72)*LLAMA_SCALE,Vector3(-.228,.794,.464)*LLAMA_SCALE,Vector3(.108,.794,.509)*LLAMA_SCALE,.071*LLAMA_SCALE,5,6.1],
	"carl": [Vector3(.042,.601,.609),Vector3(-.047,.77,.514),Vector3(.125,.778,.527),Vector3(-.127,.806,.41),Vector3(.258,.817,.401),.032,3,5.1],
	"belton": [Vector3(.066,.681,.474),Vector3(-.003,.811,.426),Vector3(.125,.82,.422),Vector3(-.097,.822,.317),Vector3(.194,.834,.292),.034,2,3.9],
	"alf": [Vector3(.029,.72,.37),Vector3(-.028,.795,.323),Vector3(.094,.795,.317),Vector3(-.078,.911,.185),Vector3(.116,.911,.18),.038,3,4.3],
	"casey": [Vector3(-.05,.614,.59),Vector3(-.091,.8,.487),Vector3(.011,.8,.514),Vector3(-.116,.928,.315),Vector3(.095,.923,.32),.028,3,5.2],
	"cheeks": [Vector3(-.087,.703,.247),Vector3(-.213,.784,.16),Vector3(.019,.789,.16),Vector3(-.291,.798,.143),Vector3(.15,.78,.10),.063,5,6.4],
	"walter": [Vector3(-.017,.707,.328),Vector3(-.094,.803,.229),Vector3(.064,.803,.237),Vector3(-.197,.778,.121),Vector3(.177,.789,.141),.04,4,5.9],
	"ram": [Vector3(-.036,.695,.309),Vector3(-.097,.847,.222),Vector3(.039,.847,.259),Vector3(-.15,.853,.10),Vector3(.188,.853,.183),.027,2,3.6],
	"ralph": [Vector3(.016,.789,.204),Vector3(-.078,.928,.169),Vector3(.172,.928,.151),Vector3(-.152,.858,.095),Vector3(.208,.858,.091),.04,4,5.4],
	"gomez": [Vector3(.097,.648,.236),Vector3(.044,.767,.222),Vector3(.169,.764,.209),Vector3(-.025,.881,.144),Vector3(.233,.883,.112),.033,4,4.9],
	"cat_frantic": [Vector3(.106,.557,.258),Vector3(.025,.676,.303),Vector3(.197,.676,.276),Vector3(-.061,.786,.236),Vector3(.252,.789,.112),.042,5,6.2],
	"super_slug": [Vector3(-.066,.778,.218),Vector3(-.161,.966,.168),Vector3(.025,.975,.18),Vector3(-.133,.81,.14),Vector3(.012,.814,.168),.021,3,4.8],
}
const BITE := .31
const SWALLOW := 1.13
const END := 1.42
const AIM := .73
const FIRE := 2.43
const RECOVER := .38

static func acting_height(key: String) -> float:
	return 1.76*float(IMPORT_SCALE[key]) if IMPORT_SCALE.has(key) else 1.0


static func beat(t: float, start: float, peak: float, finish: float) -> float:
	return smoothstep(start,peak,t)*(1.-smoothstep(peak,finish,t))


# Rotate about the actual socket. Bend the two links toward the lifted
# ankle with their original lengths. No change to the root or collider.
static func _stamp(sk: Skeleton3D, leg: Vector3i, amount: float, height: float, shift: Vector3, plant: float) -> void:
	if amount<.001 and shift.is_zero_approx():return
	var hip := sk.get_bone_global_pose(leg.x)
	var knee := sk.get_bone_global_pose(leg.y)
	var ankle: Vector3
	var foot: Transform3D
	if leg.z>=0:
		foot=sk.get_bone_global_pose(leg.z)
		ankle=foot.origin
	else:
		# The printed Casey and Alf variants may end at the lower leg.
		ankle = knee.origin+Vector3.DOWN*height*.17
	var a := knee.origin-hip.origin
	var b := ankle-knee.origin
	var end := ankle-hip.origin
	if end.y>=-.03 or minf(a.length(),b.length())<.01:return
	var bend := a.slide(end.normalized())
	if bend.length_squared()<.000025:
		bend = Vector3.BACK.slide(end.normalized())
	# The tipsy sway, hip dip and heel roll are useful above the legs.
	# Blend the supporting hoof into its own square stance in rig space.
	# This still follows the character when the player turns the camera.
	var base := ankle-shift
	if plant>0. and leg.z>=0:
		var rest := sk.get_bone_global_rest(leg.z)
		base = base.lerp(rest.origin,plant)
		foot.basis = foot.basis.slerp(rest.basis,plant)
	var goal := base-hip.origin+Vector3(0.,.061,.022)*height*amount
	var d := clampf(goal.length(),absf(a.length()-b.length())+.001,a.length()+b.length()-.0001)
	var axis := goal.normalized()
	var along := (d*d+a.length_squared()-b.length_squared())/(2.*d)
	var first := axis*along+bend.slide(axis).normalized()*sqrt(maxf(0.,a.length_squared()-along*along))
	var second := axis*d-first
	hip.basis = Basis(Quaternion(a.normalized(),first.normalized()))*hip.basis
	knee.basis = Basis(Quaternion(b.normalized(),second.normalized()))*knee.basis
	knee.origin = hip.origin+first
	sk.set_bone_global_pose(leg.x,hip)
	sk.set_bone_global_pose(leg.y,knee)
	if leg.z>=0:
		# Keep the support foot planted, toes pointing forward on contact.
		foot.origin=hip.origin+axis*d
		foot.basis=Basis(Vector3.RIGHT,-amount*.15)*foot.basis
		sk.set_bone_global_pose(leg.z,foot)


static func legs_for(sk: Skeleton3D) -> Array[Vector3i]:
	var legs: Array[Vector3i] = []
	for side in ["L","R"]:
		for names in [["thigh."+side,"shin."+side,"foot."+side],["F"+side+"_upper","F"+side+"_lower","F"+side+"_hoof"],["frontupper."+side,"frontlower."+side,"frontfetlock."+side]]:
			var a := sk.find_bone(names[0])
			var b := sk.find_bone(names[1])
			if a<0 or b<0:continue
			var c := sk.find_bone(names[2])
			if c<0:c=sk.find_bone("forefetlock."+side)
			# Granny's skinned hoof is a sibling of the unweighted foot.
			var hoof := sk.find_bone("hoof."+side)
			if hoof>=0 and sk.get_bone_parent(hoof)==b:c=hoof
			legs.append(Vector3i(a,b,c))
			break
	for side in ["R","L"]:
		for names in [["B"+side+"_upper","B"+side+"_lower","B"+side+"_hoof"],["backupper."+side,"backlower."+side,"backfetlock."+side]]:
			var a := sk.find_bone(names[0])
			var b := sk.find_bone(names[1])
			if a<0 or b<0:continue
			var c := sk.find_bone(names[2])
			if c<0:c=sk.find_bone("hindfetlock."+side)
			legs.append(Vector3i(a,b,c))
			break
	return legs


static func shuffle(sk: Skeleton3D, legs: Array[Vector3i], key: String, age: float, strength: float) -> float:
	var height := acting_height(key)
	var hz: float = PROFILES[key][7]
	var t := maxf(0.,age-AIM)
	var pulse := sin(TAU*(hz*t+.29*t*t))
	# Sink at each impact and pass the weight over the supporting leg.
	# Compensate that same displacement in the leg solve below.
	var shift:=Vector3.ZERO
	var plant:=strength if key in ["ram","casey","alf","larry"] else 0.
	var pelvis:=sk.find_bone("pelvis" if key=="super_slug" else "hips")
	if pelvis>=0 and legs.size()>=2:
		var body:=sk.get_bone_global_pose(pelvis)
		var support:=sk.get_bone_global_pose(legs[1].x).origin-sk.get_bone_global_pose(legs[0].x).origin
		shift=Vector3(signf(support.x)*.012*pulse,-.015*(1.-absf(pulse)),0.)*height*strength
		# Keep a little bend in the nearly straight hocks even at full reach.
		if key in ["casey","larry"]:shift.y-=.011*plant
		body.origin+=shift
		sk.set_bone_global_pose(pelvis,body)
	# The fast downstroke has a short flat contact before the other foot
	# pops. The hind pair answers the opposite forelegs a fraction later.
	for i in legs.size():
		var offset := pulse if i<2 else sin(TAU*(hz*t+.29*t*t)-.34)
		var lift := maxf(0.,(offset if i%2==0 else -offset)-.06)
		_stamp(sk,legs[i],lift*strength,height,shift,plant)
	return pulse*strength
