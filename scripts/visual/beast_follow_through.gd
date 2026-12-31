extends SkeletonModifier3D
## Cosmetic response to existing native contact, recoil, bow and breath
## markers. Sampling clip time keeps repeated seeks stable when the collision
## sweep samples an attack multiple times in one frame. No simulation state,
## extra hurt volumes or changes to source tracks, roles or hit timings.
var clock:AnimationPlayer
var cues:Dictionary={}
var parts:Array[Dictionary]=[]

static func _mount(sk:Skeleton3D, player:AnimationPlayer, species:String):
	if sk.has_node("BeastFollowThrough"):return sk.get_node("BeastFollowThrough")
	var motion=new()
	motion.name="BeastFollowThrough"
	motion.clock=player
	motion._fit(sk,species)
	if motion.parts.is_empty():
		motion.free()
		return null
	sk.add_child(motion)
	return motion

static func attach(sk:Skeleton3D, player:AnimationPlayer, species:String, roles:Dictionary) -> SkeletonModifier3D:
	var motion=_mount(sk,player,species)
	if not motion:return null
	for role in roles:
		var row:Dictionary=roles[role]
		if not row.has("markers") or row.markers.is_empty():continue
		var markers:Dictionary={}
		for pair in row.markers:markers[pair[0]]=float(pair[1])
		var beat:=-1.
		var amount:=1.
		if markers.has("contact_peak"):beat=markers.contact_peak
		elif markers.has("contact_on") and markers.has("contact_off"):
			beat=.5*(markers.contact_on+markers.contact_off)
		elif role=="recoil":
			beat=markers.get("impact_recoil",markers.get("recoil_peak",-1.))
			amount=-1.18
		elif role=="yield":
			beat=float(row.markers[0][1])+.18
			amount=.60
		elif role=="stabilize":
			beat=markers.get("breath_peak",row.markers[0][1])
			amount=-.32
		if beat>=0.:motion.cues[StringName(row.clip)]=Vector2(beat,amount)
	return motion

# Isolated preview actors play their original actions. They never acquire
# campaign contact metadata, even for a clip shared by both views.
static func preview(sk:Skeleton3D, player:AnimationPlayer, row:Dictionary, events:Dictionary) -> void:
	var motion=_mount(sk,player,row.id)
	if not motion:return
	motion.cues.clear()
	for role in ["action","attack","hit","yield"]:
		if not row.has(role) or not player.has_animation(row[role]):continue
		var key:=StringName(row[role])
		var beat:=player.get_animation(key).length*.45
		if row.id=="thunderhorn_bellwraith" and events.has(role):
			var index:=2 if role=="action" else (1 if role=="attack" else 0)
			beat=events[role][index][0]
		motion.cues[key]=Vector2(beat,-1. if role=="hit" else .80)

func _part(sk:Skeleton3D, key:String, axis:Vector3, amount:float, delay:float, rate:float) -> void:
	var id:=sk.find_bone(key)
	if id<0:return
	var local:=sk.get_bone_global_rest(id).basis.inverse()*axis
	parts.append({"id":id,"axis":local.normalized(),"angle":amount,"delay":delay,"rate":rate})

func _fit(sk:Skeleton3D, species:String) -> void:
	match species:
		"niu_hu_crushing_chasm":
			_part(sk,"ear.L",Vector3.BACK,.34,0.,28.)
			_part(sk,"ear.R",Vector3.BACK,-.29,.028,26.)
			var tail:=["tail_base","tail_mid_01","tail_mid_02","tail_mid_03","tail_tip"]
			for i in tail.size():_part(sk,tail[i],Vector3.UP,.15+.024*i,.045+i*.032,14.)
		"phantom_blizzard_fox":
			# Keep the lethal right plume, low plumes and bite chain intact.
			for i in 4:
				_part(sk,"tail_outer_high_0"+str(i+1),Vector3.UP,.13,.032*i,13.)
				_part(sk,"tail_inner_high_0"+str(i+1),Vector3.RIGHT,-.097,.04+.032*i,16.)
			_part(sk,"ear.L",Vector3.RIGHT,.22,.015,25.)
			_part(sk,"ear.R",Vector3.RIGHT,.22,.033,25.)
		"shadow_wing_crane_xianhe":
			# The primary feathers and both beaks define the strike surfaces.
			_part(sk,"crest_base",Vector3.RIGHT,.19,.02,21.)
			_part(sk,"crest_tip",Vector3.RIGHT,.29,.058,21.)
			for side in [".L",".R"]:
				_part(sk,"secondary_feather"+side,Vector3.RIGHT,.24,0.,25.)
				_part(sk,"chest_strap"+side,Vector3.RIGHT,-.12,.045,18.)
			_part(sk,"tail_tip",Vector3.UP,.24,.086,16.)
		"thunderhorn_bellwraith":
			_part(sk,"tail_base",Vector3.UP,.45,.015,17.)
			_part(sk,"tail_tip",Vector3.RIGHT,.41,.068,21.)
		"tusker_boar_demon_fengxi":
			for side in [".L",".R"]:
				var sign_:=1. if side==".L" else -1.
				_part(sk,"ear"+side,Vector3.BACK,.39*sign_,.012,23.)
				_part(sk,"harness_chain"+side,Vector3.BACK,.34*sign_,.054,15.)
				_part(sk,"shoulder_armor"+side,Vector3.RIGHT,.095,.018,19.)
			_part(sk,"mane_front",Vector3.RIGHT,.18,.03,23.)
			_part(sk,"mane_mid",Vector3.RIGHT,.15,.07,23.)
			_part(sk,"mane_rear",Vector3.RIGHT,.13,.11,23.)

func _process_modification_with_delta(_dt:float) -> void:
	if not is_instance_valid(clock) or not cues.has(clock.assigned_animation):return
	var cue:Vector2=cues[clock.assigned_animation]
	var t:=clock.current_animation_position
	var remaining:=clock.current_animation_length-t
	var sk:=get_skeleton()
	var amount:=cue.y*smoothstep(0.,.18,remaining)
	for p in parts:
		var u:float=t-cue.x-p.delay
		if u<=0. or u>=.76:continue
		var pulse:=sin(u*p.rate)*exp(-5.6*u)*(1.-smoothstep(.56,.76,u))
		var q:=Quaternion(p.axis,p.angle*amount*pulse)
		sk.set_bone_pose_rotation(p.id,(sk.get_bone_pose_rotation(p.id)*q).normalized())
