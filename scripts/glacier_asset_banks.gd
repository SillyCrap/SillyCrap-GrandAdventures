extends RefCounted
## Art only: existing kit rock meshes and the texture bank. No new contacts.
const STONE := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const SNOW := preload("res://assets/shared/world_detail/snow_02_color.webp")
const SNOW_DETAIL := preload("res://assets/shared/world_detail/snow_02_normal.webp")
const SHADER := preload("res://shaders/glacier_asset_banks.gdshader")
static var _finish: ShaderMaterial

static func finish() -> ShaderMaterial:
	if not _finish:
		_finish=ShaderMaterial.new()
		_finish.shader=SHADER
		_finish.set_shader_parameter("stone_color",STONE)
		_finish.set_shader_parameter("snow_color",SNOW)
		_finish.set_shader_parameter("snow_detail",SNOW_DETAIL)
	return _finish

static func _props(parent:Node3D, mesh:Mesh, poses:Array[Transform3D], group:String)->void:
	if poses.is_empty():return
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	batch.instance_count=poses.size()
	for i in poses.size():batch.set_instance_transform(i,poses[i])
	var node:=MultiMeshInstance3D.new()
	node.name=group
	node.multimesh=batch
	node.material_override=finish()
	parent.add_child(node)

static func race(parent:Node3D, span:float)->bool:
	var kit:=Terrain.kit_mesh("rocks_d")
	if kit.is_empty():return false
	var poses:Array[Transform3D]=[]
	var m:Mesh=kit[0]
	var unit:float=kit[1]
	var rng:=RandomNumberGenerator.new()
	rng.seed=91594
	for i in 6:
		for side:float in [-1.,1.]:
			if side < 0.0 and i>2:continue # keep the trail-side edge legible
			var w:=rng.randf_range(.45,.75)
			var b:=Basis(Vector3.UP,rng.randf_range(-.22,.28)).scaled(Vector3(w,rng.randf_range(.21,.45),.29)*unit)
			var p:=Vector3(i*span+rng.randf_range(-.21,.19),1.16-i*.21+.15,side*1.20)
			poses.append(Transform3D(b,p-b*m.get_aabb().get_center()))
	_props(parent,m,poses,"FracturedRaceBanks")
	return true

static func cliff(parent:Node3D,terrain:Terrain,samples:PackedVector3Array)->void:
	var kit:=Terrain.kit_mesh("boulders")
	if kit.is_empty():return
	var m:Mesh=kit[0]
	var box:=m.get_aabb()
	var poses:Array[Transform3D]=[]
	# Dry rock face to the west of the existing overflow sheet; each
	# shoulder is terrain-seated, and the toe is left outside the catchpool.
	for row:Array in [[74.40,5.52,1.26],[74.62,5.85,1.18],[74.8,6.43,.92],
			[75.36,5.20,1.45],[75.65,5.72,1.14],[75.20,6.35,.84]]:
		var x:float=row[0]
		var z:float=row[1]
		var h:float=row[2]
		if preload("res://scripts/glacier_lower_walk.gd").distance(Vector2(x,z))<1.60:continue
		var y:=terrain.visual_surface_y(x,z,samples)
		if not is_finite(y) or y<19.55:continue
		var b:=Basis(Vector3.UP,x*.57).rotated(Vector3.FORWARD,-.20).scaled(Vector3(.77,1.10,.80)*(h*float(kit[1])))
		var p:=Vector3(x,y-h*.43,z)
		poses.append(Transform3D(b,p-b*box.get_center()))
	_props(parent,m,poses,"GlacierFracturedRockShoulder")
