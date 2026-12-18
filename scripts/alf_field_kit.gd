extends RefCounted
## Farm Alf keeps his original character art and rig. The bags follow the
## hips on that rig; town Alf and player Alf do not inherit these meshes.

static func dress(model: Node3D) -> Node3D:
	if model == null:
		return null
	var rigs := model.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty():
		return null
	var sk := rigs[0] as Skeleton3D
	var hip := sk.find_bone("hips")
	if hip < 0:
		return null
	var bone := BoneAttachment3D.new()
	bone.name = "WorkingAlfHipAttachment"
	bone.bone_name = "hips"
	sk.add_child(bone)
	var kit := Node3D.new()
	kit.name = "AlfFieldKit"
	bone.add_child(kit)
	# Author in visible rest-mesh space; BoneAttachment3D keeps that fit when
	# Alf turns, walks or puts his head down to tend the crop.
	kit.transform = sk.get_bone_global_rest(hip).affine_inverse()
	var leather := _finish(Color(.29,.151,.095),.88)
	var flap := _finish(Color(.42,.229,.133),.90)
	var canvas := _finish(Color(.46,.45,.30),.96)
	var thread := _finish(Color(.70,.57,.36),.95)
	var jade := _finish(Color(.24,.53,.37),.58)
	var iron := _finish(Color(.30,.34,.31),.53)
	iron.metallic = .59

	_rod(kit,"HarnessOverBack",Vector3(-.174,.489,-.208),Vector3(-.129,.523,-.199),.013,leather)
	_rod(kit,"HarnessAcrossBack",Vector3(.100,.524,-.106),Vector3(.135,.498,-.132),.014,leather)
	_rod(kit,"HarnessDownFlank",Vector3(.135,.498,-.132),Vector3(.152,.445,-.137),.013,leather)

	var pouch := Vector3(.149,.411,-.134)
	_oval(kit,"OilskinSeedPouch",pouch,Vector3(.047,.073,.064),canvas)
	_oval(kit,"FoldedSeedPouchFlap",pouch+Vector3(.028,.034,-.001),Vector3(.031,.039,.059),flap)
	_oval(kit,"JadePouchFastener",pouch+Vector3(.057,.030,.008),Vector3(.008,.013,.013),jade)
	for i in 5:
		var at := pouch+Vector3(.052,-.008+.006*sin(i*.91),-.037+i*.015)
		_rod(kit,"PouchSaddleStitch",at,at+Vector3(.001,.004,.010),.0019,thread)

	var case_at := Vector3(-.168,.432,-.213)
	_oval(kit,"TrowelSheath",case_at,Vector3(.049,.086,.082),leather)
	_rod(kit,"TrowelLanyard",case_at+Vector3(0,.052,.039),case_at+Vector3(-.021,.108,-.035),.008,flap)
	_rod(kit,"WornTrowelHandle",case_at+Vector3(-.043,.028,.028),case_at+Vector3(-.049,.103,-.052),.012,flap)
	_oval(kit,"TrowelCollar",case_at+Vector3(-.044,.024,.032),Vector3(.015,.014,.015),iron)
	return kit


static func _finish(col: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic_specular = 0.27
	return m


static func _oval(root: Node3D, title: String, at: Vector3, radii: Vector3, finish: Material) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 12
	s.rings = 6
	m.name = title
	m.mesh = s
	m.material_override = finish
	m.scale = radii
	m.position = at
	root.add_child(m)


static func _rod(root: Node3D, title: String, a: Vector3, b: Vector3, radius: float, finish: Material) -> void:
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 7
	mesh.rings = 1
	m.mesh = mesh
	m.name = title
	m.material_override = finish
	m.position = (a+b)*.5
	m.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	root.add_child(m)
