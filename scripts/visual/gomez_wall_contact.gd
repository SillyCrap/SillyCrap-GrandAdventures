extends SkeletonModifier3D
## Gomez's asymmetric imported paws: actual weighted skin samples from the
## original mesh, not a generic palm/character controller. Presentation only.
const ARM:=preload("res://scripts/visual/motion_arm_contact.gd")
const SAMPLE_IDS:=[[2680,4985,5396,6193],[14403,14222]]
# The current production coat installer deduplicates/reorders original vertices.
const HIDE_IDS:=[[2648,4916,5321,6090],[14169,13996]]
const SAMPLE_REST:=[
	[Vector3(-.125842,.449406,.211374),Vector3(-.047246,.478070,.282868),Vector3(-.035796,.494500,.276413),Vector3(-.001081,.498629,.287447)],
	[Vector3(.349300,.527120,.209134),Vector3(.309338,.559246,.209081)]]
var _arms:Array=[]
var _samples:Array=[]
var _chains:Array[Vector3i]=[]
var _selected:=[-1,-1]
var _fresh_frame:=-1
var _permit:=false
var _wall_id:=0
var applied:=[false,false]

func setup(sk:Skeleton3D)->bool:
	if sk.get_bone_count()!=27:return false
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.mesh.get_surface_count()==1 and node.mesh.surface_get_array_len(0) in [14497,14263]:
			mesh=node
			break
	if not mesh:return false
	var arrays:=mesh.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	if vertices.size() not in [14497,14263] or bones.size()!=weights.size() or bones.size()!=vertices.size()*8:return false
	var ids:Array=HIDE_IDS if vertices.size()==14263 else SAMPLE_IDS
	for side in 2:
		var suffix:String=["L","R"][side]
		var chain:=Vector3i(sk.find_bone("upperarm."+suffix),sk.find_bone("forearm."+suffix),sk.find_bone("wrist."+suffix))
		var points:Array=[]
		for i in ids[side].size():
			var index:int=ids[side][i]
			if vertices[index].distance_to(SAMPLE_REST[side][i])>.00002:return false
			var row:Array=[]
			for j in 8:
				var weight:=weights[index*8+j]
				if weight<.00001:continue
				var bind_index:=bones[index*8+j]
				var bone:=mesh.skin.get_bind_bone(bind_index)
				if bone<0:bone=sk.find_bone(mesh.skin.get_bind_name(bind_index))
				if bone<0:return false
				row.append([bone,mesh.skin.get_bind_pose(bind_index)*vertices[index],weight])
			points.append(row)
		var arm=ARM.new()
		if not arm.bind(sk,chain,Vector3.ZERO,deg_to_rad(118)):return false
		_arms.append(arm)
		_samples.append(points)
		_chains.append(chain)
	return true

func _skin_point(sk:Skeleton3D,side:int,index:int)->Vector3:
	var point:=Vector3.ZERO
	for part in _samples[side][index]:
		point+=(sk.get_bone_global_pose(part[0])*part[1])*part[2]
	return point

func _set_marker(sk:Skeleton3D,side:int,index:int)->void:
	var wrist:=sk.get_bone_global_pose(_chains[side].z)
	_arms[side].set_pad(wrist.affine_inverse()*_skin_point(sk,side,index))

## A skipped actor tick, KO, menu, teleport, attack, prop or special must
## invalidate the pose immediately. A normally released wall fades only
## after a new valid physics sample.
func begin_tick()->void:
	_permit=false
	_fresh_frame=-1

func clear()->void:
	begin_tick()
	for arm in _arms:arm.clear()
	_selected=[-1,-1]
	_wall_id=0

func physics_sample(body:CharacterBody3D,direction:Vector3,dt:float,permit:bool,free_right:bool=true)->void:
	if not permit or not body.is_on_floor() or _arms.size()!=2:
		clear();return
	var sk:=get_skeleton()
	var fwd:=direction.slide(body.up_direction).normalized()
	if fwd.dot(sk.global_basis.z.normalized())<.5:fwd=Vector3.ZERO
	_permit=true
	_fresh_frame=Engine.get_physics_frames()
	# The player must physically meet this wall. Don't make the character
	# reach toward an arbitrary nearby decoration or a passing body.
	var wall_id:=0
	for i in body.get_slide_collision_count():
		var hit:=body.get_slide_collision(i)
		var wall:=hit.get_collider()
		if wall is StaticBody3D and not wall is AnimatableBody3D and absf(hit.get_normal().dot(body.up_direction))<.35 and hit.get_normal().dot(-fwd)>.6:
			wall_id=wall.get_instance_id()
			break
	# Godot's safe-margin recovery can report is_on_wall and the current
	# wall normal without retaining the wall in the final slide array.
	# Retain only the exact previously witnessed static collider, and the
	# hand's current fresh ray must still hit that same object.
	if wall_id==0 and body.is_on_wall() and body.get_wall_normal().dot(-fwd)>.6:
		wall_id=_wall_id
	_wall_id=wall_id
	for side in 2:
		if side==1 and not free_right:
			_arms[side].clear();_selected[side]=-1;continue
		if wall_id==0 or direction.length_squared()<.01:
			_arms[side].sample(body,sk,Vector3.ZERO,dt,true)
			continue
		var best:=-INF
		var index:=-1
		for i in _samples[side].size():
			var p:=sk.to_global(_skin_point(sk,side,i))
			var along:=p.dot(fwd)
			if along>best:best=along;index=i
		if index<0:continue
		_selected[side]=index
		_set_marker(sk,side,index)
		_arms[side].sample(body,sk,fwd,dt,true,wall_id)

func _process_modification_with_delta(_delta:float)->void:
	applied=[false,false]
	if not _permit or _fresh_frame<Engine.get_physics_frames()-1:
		for arm in _arms:arm.clear()
		_wall_id=0
		return
	var sk:=get_skeleton()
	for side in _arms.size():
		if _selected[side]>=0:
			if _arms[side]._has_live_target:_set_marker(sk,side,_selected[side])
			applied[side]=_arms[side].pose(sk)
