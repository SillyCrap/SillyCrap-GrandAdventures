extends RefCounted
## Bake a constrained, gravity-driven ragdoll into the local AnimationLibrary.
## The native collapse drives the hips and planted legs. Free joints integrate
## in model space, including acceleration from moving parents and the lift.
## Both sides of a network fight can seek the same fall without spawning
## gameplay physics bodies or streaming every joint.
const STEP := 1.0/40.0
const LIFT := 1.12
const CLOUD := 2.48
const DURATION := 3.20
const HEIGHT := 3.35

class Link:
	var parent: int
	var rest: Transform3D
	var lever := Vector3.ZERO
	var limit := 0.
	var clearance := .052
	var release_at := 0.
	var lift_rotation := Quaternion.IDENTITY
	var lift_delay := 0.
	var guided := false
	var tip := Vector3.ZERO
	var prior := Vector3.ZERO
	var previous_swing := Quaternion.IDENTITY
	var world: Transform3D
	var rotation := -1
	var translation := -1
	var out_rot := -1
	var out_pos := -1

	func solve(pose:Transform3D, t:float) -> Transform3D:
		var aim := pose.basis*lever
		var length := aim.length()
		var anchor := pose.origin
		if t==0.:
			tip=anchor+aim
			# Final impact throws the far side back harder than the near side.
			prior=tip-Vector3(tip.x*.75,1.55+.4*tip.x,-1.25)*STEP
			return pose
		var v := (tip-prior)*.945
		var predicted := tip+v+Vector3.DOWN*9.81*STEP*STEP
		var dir := anchor.direction_to(predicted)
		var from := aim/length
		if dir.is_zero_approx():dir=from
		# Keep the joint length fixed at floor contact, with a small bounce
		# and friction along the floor. Clamp flexion to the anatomical cone.
		var floor_y := clampf((clearance-anchor.y)/length,-1.,1.)
		var grounded := dir.y<floor_y
		if grounded:
			var side := dir.slide(Vector3.UP).normalized()
			if side.is_zero_approx():side=Vector3.BACK
			dir=side*sqrt(maxf(0.,1.-floor_y*floor_y))+Vector3.UP*floor_y
		var swing := Quaternion(from,dir)
		var angle := swing.get_angle()
		var cone := limit*smoothstep(release_at,release_at+.15,t)
		# The rising column catches the torso and fans. The loose hands,
		# feet, tail and wing tips still trail their moving parents.
		if guided:cone*=1.-.78*smoothstep(1.42,1.93,t)
		var weight := minf(.98,cone/maxf(.00001,angle))
		var delta := Quaternion.IDENTITY.slerp(swing,weight)
		# Bound angular speed on short levers when their parent changes direction.
		var turn:=previous_swing.angle_to(delta)
		if turn>.26:delta=previous_swing.slerp(delta,.26/turn)
		previous_swing=delta
		pose.basis=Basis(delta)*pose.basis
		prior=tip
		tip=anchor+pose.basis*lever
		if grounded:
			prior=tip-(tip-prior).slide(Vector3.UP)*.46+Vector3.UP*minf(0.,v.y)*.19
		return pose

static func _limit(bone:String) -> float:
	if "Arm." in bone or "Forearm." in bone:return .84
	if "Hand." in bone:return 1.14
	if bone in ["Head","Neck"]:return .31
	if bone in ["Spine","Abdomen","Thorax"]:return .32
	if bone.begins_with("Wing"):return .50 if "Root" in bone else .28
	if bone.begins_with("Serpent") and not bone.ends_with("Jaw"):return .43
	if bone.begins_with("Antenna") or bone.begins_with("Ear"):return .52
	if bone.begins_with("Tail") or bone.begins_with("Abdomen"):return .24
	if bone.begins_with("Foot."):return .38
	if bone=="SporePack":return .29
	if bone.begins_with("CrownCurl"):return .32
	if bone=="Tongue":return .38
	return 0.

static func _track(clip:Animation, path:NodePath, type:Animation.TrackType) -> int:
	var i:=clip.add_track(type)
	clip.track_set_path(i,path)
	return i

# Fitted mass points in the source rest space. The wing controls finish
# halfway along the membrane. Treating the final joint as the wingtip
# lets the outer half cut straight through the floor during the barrel roll.
const WING_END := {
	"Wing1": Vector3(.821,1.886,-.341),
	"Wing2": Vector3(.701,1.66,-.263),
	"Wing3": Vector3(.666,.937,-.181)
}

static func _fit_link(sk:Skeleton3D, i:int, link:Link, bone:String) -> void:
	var rest:=sk.get_bone_global_rest(i)
	if WING_END.has(bone.left(5)):
		var point:Vector3=WING_END[bone.left(5)]
		if bone.ends_with(".R"):point.x=-point.x
		if "Root" in bone:
			# Let the inner wing yield before its outer hinge bottoms out.
			link.clearance=rest.origin.distance_to(point)*.615
		else:
			link.lever=rest.affine_inverse()*point
			link.clearance=.043
	elif bone.begins_with("Foot."):
		# Only release the feet when the lift actually takes the weight.
		# The Wasp has toe controls, Moldfang ends at the ankle.
		link.release_at=LIFT+(.04 if bone.ends_with(".L") else .12)
		if sk.find_bone("SporePack")>=0:
			link.lever=rest.basis.inverse()*Vector3(0.,-.07,.25)
	elif bone.begins_with("UpperHand."):
		link.clearance=.113
	elif bone=="Hand.R" and sk.find_bone("SporePack")>=0:
		link.lever=rest.affine_inverse()*Vector3(.11,.71,.91)
		link.clearance=.08

# As the weight comes off, change the support pose underneath the free
# joints. Keep the original slump and ground contact intact. Offsets are
# specified in model space and converted to the actual bind axes once.
static func _lift_pose(sk:Skeleton3D, i:int, link:Link, bone:String, rig:int) -> void:
	link.guided=bone in ["Spine","Thorax","Abdomen","Neck","Head"] or "Arm." in bone or "Root." in bone or bone.begins_with("Serpent")
	var side:=1. if bone.ends_with(".L") else -1.
	var offset:=Vector3.ZERO
	match rig:
		1: # Chest first, pack and tail trailing behind the shoulders.
			if bone=="Spine":offset=Vector3(-.21,0.,0.)
			elif bone=="Chest":offset=Vector3(-.38,.13,0.)
			elif bone.begins_with("Shoulder."):
				offset=Vector3(-.22,0.,side*.69)
				link.lift_delay=.10+.05*side
			elif bone=="SporePack":
				offset=Vector3(.21,0.,-.16)
				link.lift_delay=.19
			elif bone.begins_with("Tail"):
				var joint:=["TailBase","TailMid1","TailMid2","TailMid3","TailTip"].find(bone)
				offset=Vector3(.07,.16,0.)
				link.lift_delay=.11+.052*joint
		2: # Unwind against the spin, then fan out from the centre.
			if bone=="Waist":offset=Vector3(-.26,.42,0.)
			elif bone=="Chest":offset=Vector3(-.21,.16,0.)
			elif bone.begins_with("Shoulder."):
				offset=Vector3(-.08,0.,0.)
				link.lift_delay=.15
			elif bone.begins_with("CrownCurl"):
				offset=Vector3(-.28,0.,-side*.30)
				link.lift_delay=.055
			elif bone.begins_with("Serpent") and (bone.ends_with(".L") or bone.ends_with(".R")):
				var strand:=int(bone[7])
				offset=Vector3(-.23,side*.16,-side*.38)
				link.lift_delay=.056*strand+.024*side
		3: # The six membranes open in pairs above the hanging abdomen.
			if bone=="Collar":offset=Vector3(-.25,0.,0.)
			elif bone.begins_with("UpperShoulder."):offset=Vector3(-.10,0.,side*.48)
			elif bone.begins_with("LowerShoulder."):
				offset=Vector3(.13,0.,-side*.28)
				link.lift_delay=.18
			elif bone.begins_with("Wing"):
				var pair:=int(bone[4])
				var tip:="Tip" in bone
				offset=Vector3(0.,side*.14,side*(-.22 if tip else .55-.14*pair))
				link.lift_delay=.073*pair+(.08 if tip else 0.)
			elif bone.begins_with("Abdomen"):
				offset=Vector3(-.15,0.,0.)
				link.lift_delay=.24
	if offset.is_zero_approx():return
	var axes:=sk.get_bone_global_rest(i).basis.orthonormalized()
	link.lift_rotation=Quaternion(axes.transposed()*offset.normalized(),offset.length())

static func bake(sk:Skeleton3D, path:NodePath, source:Animation) -> Animation:
	var clip:=Animation.new()
	clip.resource_name="Ascension"
	clip.length=DURATION
	var links:Array[Link]=[]
	# Skeleton IDs need not be topologically ordered.
	var order:=sk.get_parentless_bones()
	var rig:=1 if sk.find_bone("SporePack")>=0 else (2 if sk.find_bone("CoiledBody")>=0 else 3)
	var turn:=.77 if rig==1 else (-1.47 if rig==2 else -.80)
	var pivot:=sk.find_bone("Pelvis")
	if pivot<0:pivot=sk.find_bone("CoiledBody")
	links.resize(sk.get_bone_count())
	for n in sk.get_bone_count():
		var i:=order[n]
		var children:=sk.get_bone_children(i)
		order.append_array(children)
		var link:=Link.new()
		links[i]=link
		link.parent=sk.get_bone_parent(i)
		link.rest=sk.get_bone_rest(i)
		var bone:=String(sk.get_bone_name(i))
		var track:=NodePath(str(path)+":"+bone)
		link.rotation=source.find_track(track,Animation.TYPE_ROTATION_3D)
		link.translation=source.find_track(track,Animation.TYPE_POSITION_3D)
		link.limit=_limit(bone)
		# The Queen's claws are joined in the source skin. Separate free
		# wrists tear the clasp across her face. Carry it with the chest.
		if rig==2 and ("Arm." in bone or "Forearm." in bone or "Hand." in bone):
			link.limit=0.
		if rig==2 and bone in ["Head","Neck"]:link.limit=.13
		_lift_pose(sk,i,link,bone,rig)
		if "Forearm." in bone:link.clearance=.108
		if link.limit>0.:
			if not children.is_empty():link.lever=sk.get_bone_rest(children[0]).origin
			if link.lever.length()<.035:
				# A leaf still has mass past the last joint.
				var outward:=sk.get_bone_global_rest(i).origin-sk.get_bone_global_rest(link.parent).origin
				link.lever=sk.get_bone_global_rest(i).basis.inverse()*outward.normalized()*.13
			_fit_link(sk,i,link,bone)
			if link.lever.is_zero_approx():link.limit=0.
		if link.rotation>=0 or link.limit>0. or link.parent<0 or link.lift_rotation!=Quaternion.IDENTITY:
			link.out_rot=_track(clip,track,Animation.TYPE_ROTATION_3D)
		if link.translation>=0 or link.parent<0:
			link.out_pos=_track(clip,track,Animation.TYPE_POSITION_3D)
	for frame in roundi(DURATION/STEP)+1:
		var t:=frame*STEP
		var lift:=smoothstep(LIFT,CLOUD,t)
		# Release the bent knees gradually as the light carries the body.
		var phase:=minf(1.,t/1.05)
		var release:=.72*smoothstep(LIFT,2.34,t)
		var spin:=Basis(Vector3.UP,lift*turn)
		var at:=phase*source.length
		for i in order:
			var link:=links[i]
			var local:=link.rest
			if link.rotation>=0:local.basis=Basis(source.rotation_track_interpolate(link.rotation,at))
			if link.translation>=0:local.origin=source.position_track_interpolate(link.translation,at)
			if release>0.:local=local.interpolate_with(link.rest,release)
			if t>1.35 and link.lift_rotation!=Quaternion.IDENTITY:
				var unfold:=smoothstep(1.35,1.91,t-link.lift_delay)
				var settle:=1.-.28*smoothstep(2.04,2.46,t-link.lift_delay*.4)
				local.basis*=Basis(Quaternion.IDENTITY.slerp(link.lift_rotation,unfold*settle))
			if link.parent<0:
				var arc:=sin(PI*lift)
				local.origin+=Vector3(.12*arc,lift*HEIGHT,.06*arc)
				# Rotate about the body, not the offset root of the Wasp's
				# tumbling clip. Ease the hips back under the centre of the light.
				if pivot>=0 and links[pivot].parent==i:
					var offset:=local.basis*links[pivot].rest.origin
					local.origin+=offset-spin*offset
					local.origin-=lift*(local.origin+spin*offset).slide(Vector3.UP)
				local.basis=spin*local.basis
			var parent:=links[link.parent].world if link.parent>=0 else Transform3D.IDENTITY
			link.world=parent*local
			if link.limit>0.:
				link.world=link.solve(link.world,t)
				local.basis=parent.basis.inverse()*link.world.basis
			if link.out_rot>=0:clip.rotation_track_insert_key(link.out_rot,t,local.basis.get_rotation_quaternion())
			if link.out_pos>=0:clip.position_track_insert_key(link.out_pos,t,local.origin)
	return clip
