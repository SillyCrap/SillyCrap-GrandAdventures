extends SceneTree
## Offline actual Godot Skeleton3D authoring. Preserve idle pose, original
## bone hierarchy, knee/elbow pole and support contacts. Alternate attacks
## derive from each specific native rig, not from copied hero transforms.
const DATA := {
    "walter":{"clip":"flipper_cross","duration":.56,"leg_sets":[["thigh.L","shin.L","foot.L","walter_web_toes.L"],["thigh.R","shin.R","foot.R","walter_web_toes.R"]],"arm":["upperarm.R","forearm.R","walter_flipper_tip.R"],"guard":["upperarm.L","forearm.L","walter_flipper_tip.L"],"reach":.25,"side":1.,"rise":.015,"twist":-20.,"sweep":-.08,"step":.09},
    "ram":{"clip":"cane_thrust","duration":.70,"leg_sets":[["thigh.L","shin.L","foot.L","hoof.L"],["thigh.R","shin.R","foot.R","hoof.R"]],"arm":["upperarm.R","forearm.R","hand_cane.R"],"guard":["upperarm.L","forearm.L","hand_chime.L"],"reach":.27,"side":1.,"rise":.01,"twist":-10.,"sweep":.025,"step":.07},
    "gomez":{"clip":"paw_cross","duration":.48,"leg_sets":[["thigh.L","shin.L","foot.L","toe_pad.L"],["thigh.R","shin.R","foot.R","toe_pad.R"]],"arm":["upperarm.R","forearm.R","wrist.R","paw_digits.R"],"guard":["upperarm.L","forearm.L","wrist.L","paw_digits.L"],"reach":.24,"side":1.,"rise":.065,"twist":-23.,"sweep":-.05,"step":.09},
    "cat_frantic":{"clip":"counter_paw","duration":.49,"leg_sets":[["thigh.L","shin.L","foot.L","toe_pad.L"],["thigh.R","shin.R","foot.R","toe_pad.R"]],"arm":["upperarm.L","forearm.L","wrist.L","paw_digits.L"],"guard":["upperarm.R","forearm.R","wrist.R","paw_digits.R"],"reach":.28,"side":-1.,"rise":.075,"twist":24.,"sweep":.08,"step":.09},
    "cheeks":{"clip":"webbed_snap","duration":.59,"leg_sets":[["thigh.L","shin.L","foot.L","toe_fan.L"],["thigh.R","shin.R","foot.R","toe_fan.R"]],"strike":1,"back":false,"lift":.17,"reach":.24},
    "ralph":{"clip":"frog_side_kick","duration":.63,"leg_sets":[["thigh.L","shin.L","foot.L","webbed_toes.L"],["thigh.R","shin.R","foot.R","webbed_toes.R"]],"strike":1,"back":false,"lift":.16,"reach":.27},
}
var sk:Skeleton3D
var loc_rot:Array[Quaternion]=[]
var loc_pos:Array[Vector3]=[]
var glob:Array[Transform3D]=[]
func _initialize():run.call_deferred()
func arc(t:float,a:float,b:float,c:float)->float:return smoothstep(a,b,t)*(1.-smoothstep(b,c,t))
func reset_pose():
	for i in sk.get_bone_count():
		sk.set_bone_pose_position(i,loc_pos[i]);sk.set_bone_pose_rotation(i,loc_rot[i])
func absolute(i:int,q:Quaternion):
	var parent:=sk.get_bone_parent(i)
	var rot:=sk.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion() if parent>=0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(i,(rot.inverse()*q).normalized())
func rotate_model(name_:String,euler:Vector3):
	var i:=sk.find_bone(name_)
	if i>=0:absolute(i,(Quaternion.from_euler(euler*PI/180.)*glob[i].basis.orthonormalized().get_rotation_quaternion()).normalized())
func solve(chain:Array,offset:Vector3,tip_euler:=Vector3.ZERO):
	# Three native joints solve a two-bone chain. Four-joint hooves have
	# a short distal carpus/hock/hoof segment held in native orientation,
	# so solve its contact endpoint with its exact measured distal offset.
	var a:=sk.find_bone(chain[0]);var b:=sk.find_bone(chain[1]);var c:=sk.find_bone(chain[2])
	assert(a>=0 and b>=0 and c>=0)
	var distal:=sk.find_bone(chain[3]) if chain.size()==4 else c
	assert(distal>=0)
	var qtip:=Quaternion.from_euler(tip_euler*PI/180.)
	var distal_offset:=qtip*(glob[distal].origin-glob[c].origin)
	var desired:=glob[distal].origin+offset-distal_offset
	var first:=glob[b].origin-glob[a].origin;var second:=glob[c].origin-glob[b].origin
	var initial:=glob[c].origin-glob[a].origin
	var line:=desired-sk.get_bone_global_pose(a).origin
	var axis:=line.normalized()
	var pole:=first.slide(initial.normalized()).slide(axis)
	if pole.length_squared()<.000001:pole=Vector3.BACK.slide(axis)
	pole=pole.normalized()
	var la:=first.length();var lb:=second.length()
	var reach:=clampf(line.length(),absf(la-lb)+.001,la+lb-.001)
	var along:float=(la*la-lb*lb+reach*reach)/(2.*reach)
	var knee:=axis*along+pole*sqrt(maxf(0.,la*la-along*along))
	var end:=axis*reach-knee
	absolute(a,(Quaternion(first.normalized(),knee.normalized())*glob[a].basis.orthonormalized().get_rotation_quaternion()).normalized())
	absolute(b,(Quaternion(second.normalized(),end.normalized())*glob[b].basis.orthonormalized().get_rotation_quaternion()).normalized())
	absolute(c,(qtip*glob[c].basis.orthonormalized().get_rotation_quaternion()).normalized())
	if distal!=c:absolute(distal,(qtip*glob[distal].basis.orthonormalized().get_rotation_quaternion()).normalized())
func sample(who:String,d:Dictionary,t:float):
	reset_pose()
	if t<=.00001 or t>=.99999:return
	var load_:=arc(t,0.,.22,.43);var hit:=arc(t,.16,.43,.79);var recover:=arc(t,.49,.75,1.)
	var root_id:=sk.find_bone("root")
	if d.has("arm"):
		var side:float=d.side
		sk.set_bone_pose_position(root_id,loc_pos[root_id]+Vector3(side*.025*hit,-.025*load_,d.step*hit))
		rotate_model("hips",Vector3(2.*load_,side*-5.*hit,side*3.*hit))
		rotate_model("spine",Vector3(5.*load_,side*7.*load_+d.twist*.6*hit,side*3.*hit))
		rotate_model("chest",Vector3(-4.*hit,d.twist*hit,side*4.*hit))
		rotate_model("head",Vector3(3.*hit,-d.twist*.42*hit,0))
		rotate_model("jaw",Vector3(8.*hit,0,0))
		for leg in d.leg_sets:solve(leg,Vector3.ZERO)
		solve(d.arm,Vector3(d.sweep*hit,float(d.rise)*hit,float(d.reach)*hit-.04*load_),Vector3(0,d.twist*.45*hit,side*7.*hit))
		solve(d.guard,Vector3(0,.025*load_,.025*load_))
		return
	var push:float=-1. if d.back else 1.
	sk.set_bone_pose_position(root_id,loc_pos[root_id]+Vector3(-.07*hit,-.028*load_-.02*hit,.055*hit*push))
	rotate_model("hips",Vector3(4.*load_*push-6.*hit*push,0,-3.*hit))
	rotate_model("chest",Vector3(-5.*load_*push+7.*hit*push,5.*hit*push,2.*hit))
	rotate_model("neck",Vector3(12.*load_-14.*hit,7.*hit*push,0))
	rotate_model("head",Vector3(3.*recover,-6.*hit*push,0))
	rotate_model("tail",Vector3(-15.*load_+21.*hit,-14.*hit,0))
	for i in d.leg_sets.size():
		if i==int(d.strike):
			solve(d.leg_sets[i],Vector3(0,.10*load_+float(d.lift)*hit,float(d.reach)*hit*push-.09*load_*push),Vector3(-17.*hit*push,0,0))
		else:solve(d.leg_sets[i],Vector3.ZERO)
func bake(p,who:String,d:Dictionary)->Animation:
	sk=p.rig.sk;p.anim.play("idle");p.anim.advance(0.)
	loc_rot.clear();loc_pos.clear();glob.clear()
	for i in sk.get_bone_count():
		loc_rot.append(sk.get_bone_pose_rotation(i));loc_pos.append(sk.get_bone_pose_position(i));glob.append(sk.get_bone_global_pose(i))
	var ids:Array[int]=[]
	for name_ in ["root","hips","spine","chest","neck","head","tail","jaw"]:
		var i:=sk.find_bone(name_)
		if i>=0:ids.append(i)
	var chains:Array=d.leg_sets.duplicate()
	if d.has("arm"):chains.append(d.arm);chains.append(d.guard)
	for chain in chains:
		for name_ in chain:
			var i:=sk.find_bone(name_);assert(i>=0)
			if not ids.has(i):ids.append(i)
	var support_ids:Array[int]=[]
	for i in d.leg_sets.size():
		if d.has("strike") and i==int(d.strike):continue
		support_ids.append(sk.find_bone(d.leg_sets[i].back()))
	var strike_id:=sk.find_bone(d.arm.back() if d.has("arm") else d.leg_sets[d.strike].back())
	var duration:float=d.duration
	var clip:=Animation.new();clip.length=duration
	var prefix:=str(p.anim.get_node(p.anim.root_node).get_path_to(sk))+":"
	var tracks:Dictionary={}
	for i in ids:
		var tr:=clip.add_track(Animation.TYPE_ROTATION_3D);clip.track_set_path(tr,NodePath(prefix+str(sk.get_bone_name(i))));tracks[i]=tr
	var rt:=clip.add_track(Animation.TYPE_POSITION_3D);clip.track_set_path(rt,NodePath(prefix+"root"))
	var count:=ceili(duration*60.);var peak:=0.;var error:=0.
	for i in count+1:
		var t:=float(i)/count
		sample(who,d,t)
		for id in ids:clip.rotation_track_insert_key(tracks[id],duration*t,sk.get_bone_pose_rotation(id).normalized())
		clip.position_track_insert_key(rt,duration*t,sk.get_bone_pose_position(sk.find_bone("root")))
		var delta:=sk.get_bone_global_pose(strike_id).origin-glob[strike_id].origin
		peak=maxf(peak,delta.z*(-1. if d.get("back",false) else 1.))
		for id in support_ids:error=maxf(error,sk.get_bone_global_pose(id).origin.distance_to(glob[id].origin))
	reset_pose()
	print("COMBAT ALT ",who," native strike travel=",peak," support error=",error," tracks=",clip.get_track_count())
	if peak<=.12 or error>=.11:return null
	return clip
func run():
	var PetScript=load("res://scripts/pet.gd")
	for spec in Characters.STARTERS:
		var who:String=spec.model
		if not DATA.has(who):continue
		var p=PetScript.new();p.setup(spec,"p1_");root.add_child(p);p.set_physics_process(false)
		var d:Dictionary=DATA[who];var lib:=AnimationLibrary.new()
		var authored:=bake(p,who,d)
		if authored==null:
			p.free()
			continue
		lib.add_animation(d.clip,authored)
		var err:=ResourceSaver.save(lib,"res://animations/combat/"+who+".res",ResourceSaver.FLAG_COMPRESS)
		if err!=OK:push_error(str(err));quit(1);return
		p.free()
	print("COMBAT BIPED AUTHORING COMPLETE")
	quit()
