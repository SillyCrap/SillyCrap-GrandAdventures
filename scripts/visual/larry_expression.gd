extends SkeletonModifier3D
## Move the painted irises and their matching brows along the two eye planes.
## LarryBlink copies the same weights, keeping his eyelids glued to the face.
const LOOKS := [Vector2(.8,.16), Vector2(.1,-.3), Vector2(-.92,.36), Vector2(-.28,-.2)]
const ACROSS := [Vector3(.866,0,-.5), Vector3(.66,0,.75)]
var actor: Node3D
var head: int
var bind: Basis
var eyes := PackedInt32Array()
var gaze := Vector2.ZERO
var clock := 0.0
var glance := 0


static func attach(sk: Skeleton3D, pet: Node3D) -> void:
	if sk.has_node("LarryExpression") or sk.find_bone("mug") < 0:
		return
	var ids := PackedInt32Array([sk.find_bone("brow_L"),sk.find_bone("brow_R")])
	if -1 in ids or sk.find_bone("head") < 0:
		return
	var face = load("res://scripts/visual/larry_expression.gd").new()
	face.name = "LarryExpression"
	face.head = sk.find_bone("head")
	face.bind = sk.get_bone_global_rest(face.head).basis
	face.eyes = ids
	face.actor = pet
	face.clock = float(pet.get_instance_id() % 83)*.01
	sk.add_child(face)


func _process_modification_with_delta(delta: float) -> void:
	if delta <= 0 or not is_instance_valid(actor) or not actor.is_visible_in_tree():
		return
	var sk := get_skeleton()
	var rig = actor.rig
	if actor.dozing or actor.fainted or (rig and rig.ragdolling):
		gaze = Vector2.ZERO
		return
	clock -= delta
	if clock <= 0:
		glance = (glance+1) % LOOKS.size()
		clock = [.51,1.16,.68,.97][glance]
	var goal: Vector2 = LOOKS[glance]
	if actor.cur_anim == "larry_jab":
		goal = Vector2(0,-.38)
	elif actor.cur_anim in ["larry_dodge_l","larry_dodge_r"]:
		goal = Vector2(.95 if actor.cur_anim=="larry_dodge_l" else -.95,.14)
	elif actor.cur_anim == "leap":
		goal = Vector2(goal.x*.48,.54)
	elif rig and rig.look and rig.look.influence > .08 and rig.look_target:
		var local := sk.to_local(rig.look_target.global_position)
		var direction := bind * (sk.get_bone_global_pose(head).affine_inverse() * local)
		if direction.z > 0:
			goal = (Vector2(direction.x,direction.y)/maxf(.08,direction.z)*2.6 + goal*.16).limit_length()
	gaze = gaze.lerp(goal,1.0-exp(-delta*22.0))
	var inverse := bind.inverse()
	for i in 2:
		var lift := .0037*gaze.y + .0018*maxf(0,gaze.x if i==0 else -gaze.x)
		var offset: Vector3 = ACROSS[i]*(.007*gaze.x) + Vector3.UP*lift
		sk.set_bone_pose_position(eyes[i],sk.get_bone_rest(eyes[i]).origin + inverse*offset)
