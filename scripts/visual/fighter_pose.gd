extends SkeletonModifier3D
## Bind-space defensive poses. Never move the support chain, retarget a
## planted hoof or change the reach of an active strike. Per-rig rotations
## in degrees. Final column controls the lateral dodge follow-through.
const POSES := {
	"stiffles":[31,["neck",14,0,-4,6],["head",11,5,3,-8],["ear.L",0,0,-12,8],["ear.R",0,0,9,6]],
	"larry":[32,["neck",12,-14,-8,9],["head",-8,9,7,-6],["ear_tip.L",9,-8,0,-8],["ear_tip.R",15,0,0,-6]],
	"carl":[45,["neck",9,12,5,-6],["head",9,-8,-5,5],["carl_ear.L",0,0,-15,10],["carl_ear.R",0,0,10,8]],
	"alf":[22,["neck",10,-11,3,6],["head",4,8,8,-9],["alf_ear.L",-6,0,-8,7],["alf_ear.R",-8,0,13,9]],
	"casey":[78,["neck",6,6,-5,6],["casey_upper_neck",8,7,-4,4],["head",-6,-10,7,-7],["casey_ear.L",10,0,-8,9]],
	"belton":[26,["chest",6,14,-6,-6],["head",8,-12,3,5],["upperarm.L",-18,12,9,0],["upperarm.R",-13,-14,-8,0],["forearm.L",-16,0,-5,0],["forearm.R",-21,0,6,0]],
	"walter":[24,["chest",8,-9,0,5],["head",8,8,0,-7],["upperarm.L",-22,13,12,0],["upperarm.R",-19,-13,-15,0],["walter_flipper_tip.L",0,-11,7,0]],
	"cheeks":[18,["chest",10,2,5,-6],["head",7,-5,-4,9],["upperarm.L",-21,10,14,0],["upperarm.R",-21,-10,-14,0]],
	"ram":[25,["head",7,-7,6,-5],["upperarm.L",-12,7,4,0],["forearm.L",-15,4,5,0],["ear.L",0,4,-10,6]],
	"ralph":[25,["chest",6,13,7,6],["head",10,-10,-8,-8],["jaw",-5,0,0,0]],
	"gomez":[27,["chest",7,-11,4,5],["head",9,8,-3,-8],["upperarm.L",-19,14,10,0],["forearm.L",-17,0,5,0],["upperarm.R",-12,-11,-6,0],["ear.R",-6,0,12,6]],
	"cat_frantic":[29,["chest",5,9,-4,-5],["head",9,-5,3,7],["upperarm.R",-14,-12,-9,0],["forearm.R",-13,-5,0,0],["upperarm.L",-11,15,7,0],["chef_hat_crown",0,0,6,8]],
	"super_slug":[42,["neck",11,0,-6,5],["head",9,7,0,-6],["stalk.L",18,0,-13,9],["stalk.R",18,0,13,9],["upperarm.R",-12,-7,-8,0]],
}
var fighter:CharacterBody3D
var rows:Array = []

func bind(sk:Skeleton3D,body:CharacterBody3D,who:String) -> bool:
	if not POSES.has(who) or sk.get_bone_count()!=POSES[who][0]:return false
	fighter = body
	for row in POSES[who].slice(1):
		var i := sk.find_bone(row[0])
		if i<0:return false
		var basis := sk.get_bone_global_rest(i).basis.orthonormalized()
		rows.append([i,basis,Vector3(row[1],row[2],row[3])*PI/180.,deg_to_rad(row[4])])
	name = "FighterPose"
	return true

func _process_modification_with_delta(dt:float) -> void:
	if dt<=0. or not is_instance_valid(fighter) or not fighter.is_visible_in_tree():return
	var pose:Vector2 = fighter.fighter_pose()
	if pose.is_zero_approx():return
	var sk := get_skeleton()
	for row in rows:
		var i:int = row[0]
		var axes:Basis = row[1]
		var angle:Vector3 = row[2]*pose.x + Vector3.BACK*row[3]*pose.y
		var turn := axes.transposed()*Basis.from_euler(angle)*axes
		sk.set_bone_pose_rotation(i,(sk.get_bone_pose_rotation(i)*turn.get_rotation_quaternion()).normalized())
