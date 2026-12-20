extends RefCounted
## Shared art-only materials and a shallow cut-slate plinth, no new physics.
const SURFACE := preload("res://shaders/brazier_surface.gdshader")
const MASK := preload("res://assets/textures/props/brazier_wear_rgb.png")
static var _slate: ArrayMesh

static func metal(tint: String, metallic: float, roughness: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("base_tint",Color(tint))
	material.set_shader_parameter("metal_content",metallic)
	material.set_shader_parameter("dry_roughness",roughness)
	material.set_shader_parameter("wear_mask",MASK)
	return material

static func plinth() -> MeshInstance3D:
	if _slate == null:
		_slate = _make_slate()
	var stone := MeshInstance3D.new()
	stone.name = "GroundSetSlatePlinth"
	stone.mesh = _slate
	return stone

static func _make_slate() -> ArrayMesh:
	# Undercut into the terrain at y=-.12; top lands just under the paws.
	# Angular support, not a new collider. Extremes inside the old .98 x .76 ring.
	var edge := PackedVector3Array([
		Vector3(-.461,.011,-.081),Vector3(-.390,.039,-.274),Vector3(-.232,.029,-.345),
		Vector3(-.038,.050,-.371),Vector3(.192,.034,-.351),Vector3(.393,.022,-.252),
		Vector3(.467,.048,-.082),Vector3(.431,.021,.129),Vector3(.357,.055,.276),
		Vector3(.146,.018,.368),Vector3(-.124,.047,.359),Vector3(-.351,.024,.258),
		Vector3(-.452,.043,.119),
	])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var top:=PackedVector3Array()
	var seam:=PackedVector3Array()
	var foot:=PackedVector3Array()
	for i in edge.size():
		var p := edge[i]
		var k := 0.78 + float(i%3)*.032
		top.append(Vector3(p.x*k,.015 + float(i%4)*.004,p.z*k))
		seam.append(Vector3(p.x*(.92+float(i%2)*.05),-.035+float(i%3)*.008,p.z*.96))
		foot.append(Vector3(p.x*.88,-.12+float(i%4)*.009,p.z*.88))
	var center := Vector3(.028,.012,-.017)
	for i in edge.size():
		var j := (i + 1) % edge.size()
		_tri(st,center,top[i],top[j])
		_tri(st,top[i],edge[i],edge[j]);_tri(st,top[i],edge[j],top[j])
		_tri(st,edge[i],seam[i],seam[j]);_tri(st,edge[i],seam[j],edge[j])
		_tri(st,seam[i],foot[i],foot[j]);_tri(st,seam[i],foot[j],seam[j])
	# Two low cleaved flakes make the front edge less like a single molded puck.
	_flake(st,Vector3(-.322,.005,.247),Vector2(.11,.076),.045)
	_flake(st,Vector3(.280,.009,.275),Vector2(.089,.082),.038)
	st.generate_normals()
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("is_slate", true)
	material.set_shader_parameter("base_tint", Color("#303844"))
	material.set_shader_parameter("wear_mask", MASK)
	st.set_material(material)
	return st.commit()

static func _flake(st: SurfaceTool, p: Vector3, r: Vector2, height: float) -> void:
	var a := p + Vector3(-r.x,.005,-r.y*.76)
	var b := p + Vector3(r.x*.73,.011,-r.y*.52)
	var c := p + Vector3(r.x,.002,r.y*.34)
	var d := p + Vector3(-r.x*.62,-.013,r.y*.68)
	var top := p + Vector3(-r.x*.16,height,.008)
	_tri(st,top,a,b);_tri(st,top,b,c);_tri(st,top,c,d);_tri(st,top,d,a)

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)
