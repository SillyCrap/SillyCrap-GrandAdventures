extends Node3D
## Owner-supplied model meshes with explicit anatomical skeletons. Geometry,
## UVs and color remain the actual originals. The cave form uses a muscular
## snail foot and arms; the grown form has its own biped limbs and baked milk.
const SMALL_PATH := "res://assets/models/folk/mountain_snail.glb"
const SUPER_PATH := "res://assets/models/folk/super_slug.glb"
var actual: Node3D
var rig: Skeleton3D
var elbows: Array[Node3D] = []
var bone_ids := {}
var swig := 0.
var age := 0.
var grown := false

func build(super_form: bool) -> Node3D:
	if is_instance_valid(actual):return self
	grown=super_form
	var pack:PackedScene=load(SUPER_PATH if grown else SMALL_PATH)
	actual=pack.instantiate()
	actual.name="OriginalGoldenRingSlug" if grown else "OriginalMountainSnail"
	add_child(actual)
	for shape: MeshInstance3D in actual.find_children("*","MeshInstance3D",true,false):
		shape.extra_cull_margin=.27
		# The imported original color/roughness and UV layout remain intact.
	var found:=actual.find_children("*","Skeleton3D",true,false)
	if found.is_empty():
		push_error("Original slug model is missing its authored skeleton")
		return self
	rig=found[0] as Skeleton3D
	for i in rig.get_bone_count():
		bone_ids[rig.get_bone_name(i)]=i
	if grown:
		for hand in ["hand.L","hand.R"]:
			var attached:=BoneAttachment3D.new()
			attached.name="RealSlugHand_"+hand
			rig.add_child(attached)
			attached.bone_name=hand
			var mount:=Node3D.new()
			attached.add_child(mount)
			# Gloves have an existing 0.337-m local shaft offset in Powers.
			mount.position=Vector3(0,-.337,0)
			elbows.append(mount)
	return self

## The planted body stays upright. Tuck the eyestalks, bank the shell
## and let the cape hem trail the turn. pose() resets these joints each tick.
func shell_bank(side: float, t: float) -> void:
	if not grown or rig == null or swig > 0.0: return
	var bank := side * sin(PI*t)
	var drag := side * sin(PI*smoothstep(.14,1.,t))
	_rotate("spine",Vector3.BACK,-.38*bank)
	_rotate("shell",Vector3.UP,.41*bank)
	_rotate("neck",Vector3.BACK,.23*bank)
	_rotate("tailMid",Vector3.UP,-.48*drag)
	for suffix in [".L",".R"]:
		_rotate("cape"+suffix,Vector3.UP,-.34*drag)
		_rotate("capeHem"+suffix,Vector3.BACK,.51*drag)
		_rotate("stalkMid"+suffix,Vector3.RIGHT,-.51*absf(bank))


## Ring encounter may drop the visual far away without touching its state.
## The playable form keeps its ordinary lifecycle; no rig data is edited.
func unload_visual()->void:
	if is_instance_valid(actual):actual.queue_free()
	actual=null
	rig=null
	elbows.clear()
	bone_ids.clear()


func _rotate(bone: String, axis: Vector3, angle:float)->void:
	if bone_ids.has(bone):
		rig.set_bone_pose_rotation(bone_ids[bone],Quaternion(axis,angle))

# A measured local-space compensation keeps the authentic milk rim near the
# mouth while bringing the bottle clear of its own shoulder. The bottle bone
# and original hand/prop geometry remain untouched; zero strength is exact rest.
func _sip_joint_offset(bone: String, local_rotation_vector: Vector3, strength: float) -> void:
	if strength<=0.0 or not bone_ids.has(bone):return
	var angle:=local_rotation_vector.length()
	if angle<=0.00001:return
	var id:int=bone_ids[bone]
	var delta:=Quaternion(local_rotation_vector/angle,angle*strength)
	rig.set_bone_pose_rotation(id,rig.get_bone_pose_rotation(id)*delta)

func pose(dt: float,speed: float,flex := 0.,flying := false) -> void:
	if rig==null:return
	age+=dt
	swig=maxf(0.,swig-dt)
	var sip:=smoothstep(0.,.43,minf(swig,2.35-swig))
	var stride:=clampf(speed,0.,1.)
	var cycle:=age*(7.2 if grown else 4.3)
	actual.rotation.x=-.12*float(flying)-.025*sip
	actual.rotation.z=.022*sin(age*2.)*(.5+stride)
	if grown:
		_rotate("spine",Vector3.RIGHT,.012*sin(age*3.)-.29*flex)
		_rotate("chest",Vector3.RIGHT,.015*sin(age*3.)-.12*flex)
		_rotate("neck",Vector3.RIGHT,.04*sip)
		_rotate("head",Vector3.UP,-.065*sip+.022*sin(age*1.4))
		_rotate("jaw",Vector3.RIGHT,.09*sip+.014*sin(age*3.5))
		# The drinking arm yields from the competing flex/stride gesture as the
		# bottle rises. The other arm, torso, cape and legs keep their motion.
		var free_left:=1.-sip
		_rotate("shoulder.L",Vector3.BACK,.39*flex*free_left)
		_rotate("upperarm.L",Vector3.BACK,.12*sip+.032*sin(cycle)*stride*free_left)
		_rotate("forearm.L",Vector3.BACK,-.87*sip+.25*flex*free_left)
		_rotate("hand.L",Vector3.BACK,-.13*sip)
		_sip_joint_offset("shoulder.L",Vector3(0.030739801,-0.098579170,-0.019208701),sip)
		_sip_joint_offset("upperarm.L",Vector3(0.163589788,-0.123750541,0.138894752),sip)
		_sip_joint_offset("forearm.L",Vector3(0.500000000,0.153392691,0.250000000),sip)
		_sip_joint_offset("hand.L",Vector3(-0.328618069,0.198822019,-0.313660603),sip)
		_rotate("shoulder.R",Vector3.BACK,.09*flex-.04*float(flying))
		_rotate("forearm.R",Vector3.BACK,-.70*flex+.015*sin(cycle)*stride)
		_rotate("hand.R",Vector3.RIGHT,.05*flex)
		for i in 2:
			var suffix: String=[".L",".R"][i]
			var side:=1. if i==0 else -1.
			var swing:=sin(cycle+PI*i)*stride*(1. if not flying else .24)
			_rotate("thigh"+suffix,Vector3.RIGHT,.15*swing+.12*float(flying))
			_rotate("shin"+suffix,Vector3.RIGHT,-.17*maxf(0.,swing)-.19*float(flying))
			_rotate("foot"+suffix,Vector3.RIGHT,.09*swing)
			_rotate("toe"+suffix,Vector3.RIGHT,-.045*maxf(0.,swing))
			_rotate("stalk"+suffix,Vector3.BACK,.035*sin(age*1.9+side))
			_rotate("stalkMid"+suffix,Vector3.RIGHT,.025*sin(age*2.6+side))
			_rotate("eye"+suffix,Vector3.UP,.032*sin(age*1.5+side))
			_rotate("cape"+suffix,Vector3.RIGHT,.035*sin(age*2.6+side)+.07*float(flying))
			_rotate("capeHem"+suffix,Vector3.RIGHT,.07*sin(age*3.8+side)+.12*float(flying))
		_rotate("tailBase",Vector3.UP,.065*sin(age*3.0)*(.4+stride))
		_rotate("tailMid",Vector3.UP,.09*sin(age*3.0-.8)*(.3+stride))
		_rotate("tailTip",Vector3.UP,.13*sin(age*3.0-1.4)*(.3+stride))
		_rotate("shell",Vector3.RIGHT,.012*sin(age*2.2))
	else:
		# Grounded crawl: undulate the long ventral foot and move the
		# forelimbs independently; the stone shell stays on the mantle.
		_rotate("footFront",Vector3.RIGHT,.017*sin(cycle)*stride)
		_rotate("footRear",Vector3.UP,.07*sin(cycle)*stride)
		_rotate("footTip",Vector3.UP,-.13*sin(cycle-.65)*stride)
		_rotate("mantle",Vector3.RIGHT,.025*sin(cycle)*stride)
		_rotate("head",Vector3.RIGHT,.025*sin(age*2.1)-.017*stride)
		_rotate("jaw",Vector3.RIGHT,.028*sin(age*1.9))
		_rotate("shell",Vector3.RIGHT,.011*sin(age*2.6))
		for i in 2:
			var suffix: String=[".L",".R"][i]
			var wave:=sin(cycle+i*PI)*stride
			_rotate("stalk"+suffix,Vector3.BACK,.045*sin(age*2.3+i))
			_rotate("stalkMid"+suffix,Vector3.RIGHT,.04*sin(age*2.4+i))
			_rotate("eye"+suffix,Vector3.UP,.045*sin(age*1.6+i))
			_rotate("shoulder"+suffix,Vector3.RIGHT,.05*wave)
			_rotate("forearm"+suffix,Vector3.RIGHT,.13*wave)
			_rotate("hand"+suffix,Vector3.RIGHT,-.055*wave)
			_rotate("digits"+suffix,Vector3.RIGHT,.02*wave)
	rig.force_update_all_bone_transforms()
