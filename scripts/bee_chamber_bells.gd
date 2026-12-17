extends Node3D
## Old hive signals. Each hemp drop is suspended from a pin through an
## actual roof vertex. Only the rope and bell pivot; the pin remains fixed.
const GEO := preload("res://scripts/bee_chamber_terraces.gd")
const SIZE := [0.40, 0.32, 0.43, 0.28, 0.35]
const DROP := [8.55, 5.25, 9.35, 9.6, 8.1]
const MARKS := [
	Vector2(17,39), Vector2(15,53), Vector2(16,7), Vector2(12,26), Vector2(17,61),
]
var _pivots: Array[Node3D] = []
var _bells: Array[Node3D] = []
var _draft: Node
var _clock := 0.0


func hang(parent: Node3D, anchors: PackedVector3Array) -> void:
	name = "CeilingBellRig"
	parent.add_child(self)
	for i in anchors.size():
		_rig_hanging(anchors[i],DROP[i],SIZE[i],i)


func _ready() -> void:
	_draft = get_node_or_null("/root/Wind")


func _process(dt: float) -> void:
	_clock = fposmod(_clock + dt, 900.0)
	for i in _pivots.size():
		var pivot := _pivots[i]
		var air := Vector3.ZERO
		if _draft != null:
			air = _draft.at(pivot.global_position)
		var weight := 1.0 - i * 0.066
		var phase := _clock*(0.53 + float(i)*0.071) + i*1.74
		var rz := clampf(-air.x * 0.050,-0.035,0.035) + sin(phase)*0.022*weight
		var rx := clampf(air.z * 0.050,-0.035,0.035) + cos(phase*0.84+0.6)*0.017*weight
		pivot.rotation.z = lerpf(pivot.rotation.z,rz,minf(dt*2.4,1.0))
		pivot.rotation.x = lerpf(pivot.rotation.x,rx,minf(dt*2.4,1.0))
		_bells[i].rotation.y = sin(phase*1.20+0.33)*0.11
		_bells[i].rotation.z = -pivot.rotation.z*0.26


func _rig_hanging(anchor: Vector3, length: float, radius: float, index: int) -> void:
	var eye := Node3D.new()
	eye.name="RoofPin%d"%index
	eye.position=anchor
	eye.rotation.y=0.45 + float(index)*1.04
	add_child(eye)
	var aged_iron := _material(Color(0.22,0.17,0.12),0.72,0.68)
	var brace := _material(Color(0.27,0.16,0.081),0.89,0.12)
	var block := Architecture._box(eye,Vector3(0.74,0.35,0.30),Vector3(0,-0.11,0),brace)
	block.rotation.z = -0.13 + float(index)*0.055
	for side in [-1.0,1.0]:
		Architecture._box(eye,Vector3(0.10,0.60,0.11),Vector3(float(side)*0.23,0.07,0),aged_iron)
	var rope_node := Node3D.new()
	rope_node.name="HempPendulum%d"%index
	rope_node.position.y = -0.20
	eye.add_child(rope_node)
	_pivots.append(rope_node)

	var rope := SurfaceTool.new()
	rope.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand in 3:
		var prior := Vector3(0.019*cos(strand*TAU/3.0),0.0,0.019*sin(strand*TAU/3.0))
		var count := ceili(length/0.19)
		for j in range(1,count+1):
			var f := float(j)/count
			var spin := f*length*5.6 + strand*TAU/3.0
			var at := Vector3(0.021*cos(spin)+0.022*sin(f*PI*1.9),-length*f,0.021*sin(spin))
			var tint := Color(0.52,0.38,0.21).lerp(Color(0.69,0.53,0.31),float(strand)*0.33)
			_hemp_segment(rope,prior,at,0.019,tint,5)
			prior=at
	for at: Vector3 in [Vector3(0,0.08,0),Vector3(0,-length+0.045,0)]:
		for j in 4:
			var phase := j*TAU/4.0
			var start := at+Vector3(cos(phase)*0.066,0.08,sin(phase)*0.066)
			var end := at+Vector3(cos(phase+1.7)*0.066,-0.10,sin(phase+1.7)*0.066)
			_hemp_segment(rope,start,end,0.028,Color(0.67,0.47,0.25),6)
	var yarn := _material(Color(1.0,1.0,1.0),0.91,0.0)
	yarn.vertex_color_use_as_albedo=true
	yarn.albedo_texture=Mats.fiber_finish(true).albedo_texture
	yarn.normal_enabled=true
	yarn.normal_texture=Mats.fiber_finish(true).normal_texture
	yarn.normal_scale=0.68
	_mount(rope_node,rope,yarn,"TwistedHemp",true)
	var bell := Node3D.new()
	bell.name="BronzeBell%d"%index
	bell.position.y = -length
	rope_node.add_child(bell)
	_bells.append(bell)
	_chime(bell,radius,index)


func _hemp_segment(st: SurfaceTool, a: Vector3, b: Vector3, r: float, tint: Color, sides: int) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.RIGHT).normalized()
	var cross := axis.cross(side)
	for j in sides:
		var u := float(j)/sides
		var v := float(j+1)/sides
		var x := (side*cos(TAU*u)+cross*sin(TAU*u))*r
		var y := (side*cos(TAU*v)+cross*sin(TAU*v))*r
		var point := PackedVector3Array([a+x,a+y,b+x,b+y])
		var uv := PackedVector2Array([Vector2(u,-a.y*2.0),Vector2(v,-a.y*2.0),
			Vector2(u,-b.y*2.0),Vector2(v,-b.y*2.0)])
		for index in [0,1,2,1,3,2]:
			st.set_color(tint)
			st.set_uv(uv[index])
			st.add_vertex(point[index])


func _chime(parent: Node3D, r: float, index: int) -> void:
	# Turned bronze with a visible underside, heavier lip and soft patina.
	# Radial rings also make the profile readable in silhouette.
	var st := GEO._surface()
	var rings := [Vector2(0.12,0.04),Vector2(0.46,-0.04),Vector2(0.58,-0.17),
		Vector2(0.62,-0.44),Vector2(0.77,-0.68),Vector2(1.0,-0.88),
		Vector2(1.04,-0.97),Vector2(0.94,-1.03),Vector2(0.82,-0.99),Vector2(0.77,-0.86),
		Vector2(0.56,-0.59),Vector2(0.49,-0.24),Vector2(0.11,-0.11)]
	var bronze := Color(0.59,0.36,0.147)
	var moss := Color(0.19,0.32,0.25)
	for row in rings.size()-1:
		for j in 20:
			var q := float(j)*TAU/20.0
			var n := float(j+1)*TAU/20.0
			var at: Vector2 = rings[row]
			var to: Vector2 = rings[row+1]
			var layer := 0.64 if row>=8 else 0.18 + cos(q*3.0+index+row*0.44)*0.17
			var tint := bronze.lerp(moss,clampf(layer,0.0,1.0))
			if row==1 or row==6:
				tint=tint.lightened(0.19)
			GEO._quad(st,_radial(q,at,r),_radial(n,at,r),_radial(q,to,r),_radial(n,to,r),tint)
	var finish := _material(Color.WHITE,0.55,0.78)
	finish.vertex_color_use_as_albedo = true
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	finish.emission_enabled=true
	finish.emission=Color(0.23,0.11,0.035)
	finish.emission_energy_multiplier=0.11
	_mount(parent,st,finish,"TurnedBronze")
	var clapper := SphereMesh.new()
	clapper.radius=r*0.21
	clapper.height=r*0.42
	clapper.radial_segments=8
	clapper.rings=4
	var chew := MeshInstance3D.new()
	chew.name="BellClapper"
	chew.position.y = -1.06*r
	chew.mesh=clapper
	chew.material_override = _material(Color(0.34,0.23,0.10),0.48,0.70)
	parent.add_child(chew)


func _radial(a: float, sample: Vector2, r: float) -> Vector3:
	return Vector3(cos(a)*sample.x,sample.y,sin(a)*sample.x)*r


func _mount(parent: Node3D, s: SurfaceTool, mat: Material, label: String, tangent := false) -> void:
	s.generate_normals()
	if tangent:
		s.generate_tangents()
	var mesh := MeshInstance3D.new()
	mesh.name=label
	mesh.mesh=s.commit()
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


func _material(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=rough
	m.metallic=metal
	return m
