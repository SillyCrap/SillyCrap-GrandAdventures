extends SceneTree
const CLOTH := preload("res://scripts/props/larry_scarf_cloth.gd")
var issues:Array[String] = []
var actors:Array[Node3D] = []
var cloths:Array[Node3D] = []
var rigs:Array[Skeleton3D] = []
var stage:Node3D

func _initialize()->void:
	run.call_deferred()

func require(ok:bool,what:String)->void:
	if not ok: issues.append(what)

func run()->void:
	stage=Node3D.new()
	root.add_child(stage)
	current_scene=stage
	var scene := load("res://assets/models/larry.glb") as PackedScene
	if scene == null:
		printerr("Larry model does not load")
		quit(1)
		return
	var imported := scene.instantiate() as Node3D
	for seat in 5:
		var host := Node3D.new()
		host.name="ActorSeat%d"%(seat+1)
		host.position=Vector3(seat*3.,0,0)
		var model := imported.duplicate() as Node3D
		host.add_child(model)
		stage.add_child(host)
		var rig := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var scarf := model.find_child("LarryDetachedScarf",true,false) as MeshInstance3D
		if scarf == null or not scarf.mesh is ArrayMesh:
			printerr("Detached scarf mesh missing")
			quit(1)
			return
		var before := scarf.mesh as ArrayMesh
		var sim := CLOTH.attach(scarf,host,rig)
		if not sim:
			push_error("Detached scarf rig missing")
			quit(1)
			return
		sim.set_physics_process(false)
		require(sim._point_count==before.surface_get_array_len(0),"all authored vertices are still present")
		require(sim._mesh != before,"independent render surface")
		var before_a:=before.surface_get_arrays(0)
		var after_a: Array = sim._mesh.surface_get_arrays(0)
		require(before_a[Mesh.ARRAY_TEX_UV]==after_a[Mesh.ARRAY_TEX_UV],"texture coordinates unchanged")
		require(before_a[Mesh.ARRAY_COLOR]==after_a[Mesh.ARRAY_COLOR],"lining vertex color unchanged")
		var tangent_before: PackedFloat32Array = before_a[Mesh.ARRAY_TANGENT]
		var tangent_after: PackedFloat32Array = after_a[Mesh.ARRAY_TANGENT]
		require(tangent_before.size()==tangent_after.size(),"all imported tangents retained")
		var tangent_worst := 0.0
		for i in range(0,mini(tangent_before.size(),tangent_after.size()),4):
			var t0 := Vector3(tangent_before[i],tangent_before[i+1],tangent_before[i+2])
			var t1 := Vector3(tangent_after[i],tangent_after[i+1],tangent_after[i+2])
			tangent_worst=maxf(tangent_worst,t0.distance_to(t1))
			require(t0.dot(t1)>.99985 and tangent_before[i+3]*tangent_after[i+3]>.99,"tangent direction/handedness retained")
		if seat==0: print("SCARF tangent quantization max component vector error: ",tangent_worst)
		require(before_a[Mesh.ARRAY_INDEX]==after_a[Mesh.ARRAY_INDEX],"detached triangle topology unchanged")
		require(before.surface_get_material(0)==sim._mesh.surface_get_material(0),"imported shader remains assigned")
		var weights: PackedFloat32Array = after_a[Mesh.ARRAY_WEIGHTS]
		var vertices: PackedVector3Array = before_a[Mesh.ARRAY_VERTEX]
		var _ids: PackedInt32Array = after_a[Mesh.ARRAY_BONES]
		var free_hem := 0
		for i in range(0,weights.size(),8):
			var total := 0.0
			for k in 8: total+=weights[i+k]
			require(absf(total-1.0)<.0002,"all transported vertices are normalized")
			@warning_ignore("integer_division")
			var unit: Vector3 = vertices[i/8]/sim._asset_scale
			if unit.y<-.265 and unit.z>.552:
				var mobile := 0.0
				for k in 8:
					if _ids[i+k]<sim.COUNT:
						mobile+=weights[i+k]
				if mobile>.8:free_hem+=1
		require(free_hem>30,"authored hanging folds are mobile after the imported model scale")
		for earlier in cloths:
			require(earlier._mesh != sim._mesh,"different seat mesh resource")
		if seat>0: host.hide()
		actors.append(host)
		rigs.append(rig)
		cloths.append(sim)
	imported.free()
	var values:Array[float]=[]
	var peak := 0.0
	var strain := 0.0
	var a_side_motion := 0.0
	var contact_min := 1.0
	var reset5: int = cloths[4].reset_count
	var reset1: int = cloths[0].reset_count
	for tick in 180:
		var time := float(tick)/60.0
		for seat in 5:
			var actor := actors[seat]
			var rig := rigs[seat]
			var sim := cloths[seat]
			var phase := seat*.41
			var gait := sin(time*4.7+phase)
			actor.position=Vector3(seat*3.+gait*(.08+seat*.031),absf(sin(time*2.7+phase))*.12,-cos(time*3.+phase)*.13)
			actor.rotation.y=.19*sin(time*3.9+phase)
			if seat==4 and tick>=100: actor.position.x+=9.
			var neck := rig.find_bone("neck")
			rig.set_bone_pose_rotation(neck,rig.get_bone_rest(neck).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,gait*.083))
			rig.force_update_all_bone_transforms()
			var start := Time.get_ticks_usec()
			sim._physics_process(1./60.0)
			values.append(float(Time.get_ticks_usec()-start)/1000.)
			for i in [0,1,2,21,22,23]:
				require(sim._current[i].distance_to(sim._targets[i])<0.0008,"collar remains sewn in the animated frame")
			for i in sim.COUNT:
				if sim._weight[i]>0.0:
					var q:Vector3=sim._pose_ci*sim._current[i]
					var f:=((q-Vector3(0,-.22,.358))/Vector3(.229,.314,.209)).length()
					var g:=((q-Vector3(0,-.015,.387))/Vector3(.149,.196,.161)).length()
					contact_min=minf(contact_min,minf(f,g))
			for i in sim._lengths.size():
				if sim._stretch[i]>.8:
					var len:float=(sim._current[sim._edges[2*i]]-sim._current[sim._edges[2*i+1]]).length()
					strain=maxf(strain,len/sim._lengths[i])
			if seat==0:
				var a:Vector3=sim._current[19]-sim._targets[19]
				var b:Vector3=sim._current[40]-sim._targets[40]
				peak=maxf(peak,maxf(a.length(),b.length()))
				a_side_motion=maxf(a_side_motion,a.distance_to(b))
	require(cloths[4].reset_count==reset5+1,"only one scarf reset when seat five warped")
	require(cloths[0].reset_count==reset1,"seat one's scarf was not reset by another seat's warp")
	require(peak>.011 and peak<.32,"free panels react without flying off")
	require(a_side_motion>.006,"the two free ends move independently")
	require(contact_min>.935,"moving cloth is kept outside chest and neck proxies")
	require(strain<1.32,"woven structural links limit cloth stretching")
	values.sort()
	print("SCARF QA rigs=",cloths.size()," points=",cloths[0]._point_count," cage=",cloths[0].COUNT," max_displacement=",peak,
		" tail_difference=",a_side_motion," max_edge_ratio=",strain," proxy_clearance=",contact_min,
		" median_per_scarf_ms=",values[values.size()/2]," p95_ms=",values[int(float(values.size())*.95)],
		" teleports=",cloths[4].reset_count-reset5)
	for item in issues: push_error(item)
	if issues.is_empty():
		print("LARRY DETACHED CLOTH PASS: five separate pinned scarves, contact, strain and isolated teleport reset")
	quit(0 if issues.is_empty() else 1)
