extends SceneTree

const HONEY := preload("res://scripts/queen_honey_drip.gd")
const TICK := 1.0/60.0
class Seat extends Node3D:
	var controlled := true

func _initialize() -> void: call_deferred(&"run")

func sample(fx: Node3D, model: Node3D, dx: float, frames: int) -> void:
	for i in frames:
		model.position.x+=dx
		fx._process(TICK)

func check(ok: bool, detail: String) -> bool:
	if not ok:
		printerr("QUEEN MOTION FAIL: ",detail)
		quit(1)
	return ok

func run() -> void:
	var model := (load("res://assets/models/folk/queenbee.glb") as PackedScene).instantiate() as Node3D
	root.add_child(model)
	model.scale=Vector3.ONE*.38
	model.position.y=.90
	var viewer := Seat.new()
	root.add_child(viewer)
	viewer.add_to_group("pet")
	var fx := HONEY.add_to(model)
	fx.set_process(false)
	if not check(fx._spoon_index>=0 and fx._jar_index>=0,"actual held meshes were not imported"):return
	if not check(fx._leg_rig!=null and fx._leg_left>=0 and fx._leg_right>=0,"queen's two actual leg bones missing"):return
	var shell := fx._belly as MeshInstance3D
	if not check(shell.mesh.get_surface_count()==4,"missing independent cape or restored dorsal surface"):return
	var cape_bind_count:=0
	for surface in 4:
		var arrays := shell.mesh.surface_get_arrays(surface)
		var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var bones: PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var count:=0
		for vertex in indices:
			for j in 4:
				var i:=vertex*4+j
				if weights[i]>.001 and str(shell.skin.get_bind_name(bones[i])).begins_with("CapeCloth."): count+=1
		if surface!=2 and not check(count==0,"cloth bone influences the body, skirt lining, or dorsal shell"):return
		if surface==2: cape_bind_count=count
		if surface==3:
			var positions: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			if not check(positions.size()>700 and indices.size()>4800,"dorsal shell is not actual modeled geometry"):return
			for channel in shell.mesh.surface_get_blend_shape_arrays(surface):
				if not check(channel[Mesh.ARRAY_VERTEX].size()==positions.size(),"dorsal shape does not match baked geometry"):return
	if not check(cape_bind_count>500,"independent cape has no cloth influences"):return
	var skeleton := fx._leg_rig as Skeleton3D
	var cape = fx._cape_cloth
	if not check(cape.rig==skeleton and cape.bone_ids.size()==9,"actual cape grid not bound"):return
	sample(fx,model,0.0,30)
	if not check(fx._spill_count==0,"the stationary jar should not spill"):return
	sample(fx,model,.011,9)
	if not check(fx._spill_count>0 and fx._spill_direction.dot(Vector3.LEFT)>.97,
		"rightward acceleration should spill to the left"):return
	var asymmetric:=false
	var cape_shift:=0.0
	for i in 10:
		sample(fx,model,.011,1)
		var left:=skeleton.get_bone_pose_rotation(fx._leg_left)
		var right:=skeleton.get_bone_pose_rotation(fx._leg_right)
		asymmetric=asymmetric or (left.angle_to(right)>.035 and maxf(left.get_angle(),right.get_angle())>.10)
		for marked in [6,7,8]:
			cape_shift=maxf(cape_shift,cape.rest[marked].distance_to(skeleton.get_bone_pose_position(cape.bone_ids[marked])))
	if not check(asymmetric,"legs must swing independently during flight"):return
	if not check(cape_shift>.009,"hem must move under flight forces"):return
	for pin in 3:
		if not check(skeleton.get_bone_pose_position(cape.bone_ids[pin]).is_equal_approx(cape.rest[pin]),
			"cape dragged a pinned collar point"):return
	var smoke = fx._pot_smoke
	if not check(smoke!=null and smoke._cursor>0 and smoke._centers.size()==9 and smoke._volume.visible,
		"jar smoke pool did not emit"):return
	if not check(smoke._volume.global_transform.is_finite(),"vapor transform must stay finite"):return
	var active_index: int=(smoke._cursor-1)%smoke._centers.size()
	var smoke_before: Vector3=smoke._centers[active_index]
	var previous_model_x := model.position.x
	model.position.x+=.14
	smoke.step(.002,true)
	if not check(smoke._centers[active_index].distance_to(smoke_before)<.012,
		"already-emitted wisps followed the Queen"):return
	model.position.x=previous_model_x
	var start: Vector3=fx._overflow[0].birth
	var drop_mesh: MeshInstance3D=fx._overflow[0].mesh
	if not check(drop_mesh.visible and drop_mesh.global_position.x<start.x,
		"a detached bead should travel outward in world space"):return
	sample(fx,model,.011,29)
	var previous: int=fx._spill_count
	sample(fx,model,-.011,9)
	if not check(fx._spill_count>previous and fx._spill_direction.dot(Vector3.RIGHT)>.97,
		"the first splash after a hard left reversal should spill right"):return
	sample(fx,model,0.0,70)
	var stable: int=fx._spill_count
	sample(fx,model,0.0,40)
	if not check(fx._spill_count==stable,"idle jar kept throwing droplets"):return
	viewer.position.x=70.0
	sample(fx,model,0.0,17)
	sample(fx,model,-.011,35)
	if not check(fx._spill_count==stable,"effect should cull far from players"):return
	fx.set_seat_floor(model.position.y-.009)
	sample(fx,model,0.0,75)
	if not check(skeleton.get_bone_pose_rotation(fx._leg_left).get_angle()<.012
		and skeleton.get_bone_pose_rotation(fx._leg_right).get_angle()<.012,
		"leg springs should settle to the seated pose"):return
	viewer.position.x=model.position.x
	sample(fx,model,0.0,140)
	var seated_hem := PackedVector3Array()
	for marked in [6,7,8]:
		seated_hem.append(skeleton.get_bone_pose_position(cape.bone_ids[marked]))
	sample(fx,model,0.0,40)
	for i in seated_hem.size():
		if not check(seated_hem[i].distance_to(skeleton.get_bone_pose_position(cape.bone_ids[i+6]))<.012,
			"cape failed to settle into its nonpenetrating seated shape"):return
	if not check(smoke._volume.visible,"near player did not restore pooled wisps"):return
	viewer.position.x=70.0
	sample(fx,model,0.0,20)
	if not check(not smoke._volume.visible,"distant jar wisps should be culled"):return
	print("QUEEN MOTION PASS: jar vapor detached and culled; pinned cloth and moving/settling hem; independent airborne leg swing, seated relaxation, left and right spills, world-space drops, idle and distance cull")
	model.queue_free()
	viewer.queue_free()
	await process_frame
	quit()
