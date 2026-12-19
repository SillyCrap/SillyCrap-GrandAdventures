extends RefCounted
## Stone flights keep a clear center tread. No physics or mesh edits.
static var _shared_tread_shader: Shader
const CODE := """
	if (terrace_tread_snow) {
		float shoulder = smoothstep(.54,1.08,abs(wpos.z-terrace_tread_center));
		float lee = vn_s(wpos.xz*2.8+vec2(8.2,4.9));
		float toes = vn_s(wpos.xz*6.2);
		float h = has_hmap ? h_at(sp,nrm) : .56;
		float grout = 1.0-smoothstep(.20,.65,h);
		float ledge = .30+.38*lee+.18*toes;
		float dust = smoothstep(.08,.21,ledge*shoulder-(.10+.50*h));
		float tuck = shoulder*grout*smoothstep(.31,.66,lee)*.55;
		float on_top = smoothstep(.44,.88,up);
		float riser_seam = (1.0-on_top)*grout*.14*(.25+.75*shoulder);
		cover = clamp(on_top*max(dust,tuck)+riser_seam,0.0,.87);
	}
"""
static func apply(stair:StaticBody3D) -> ShaderMaterial:
	var original := Mats.stone()
	var material := ShaderMaterial.new()
	if _shared_tread_shader==null:
		_shared_tread_shader = Shader.new()
		var source := original.shader.code
		assert(source.contains("cover *= 1.0-water_wear;"))
		_shared_tread_shader.code=source.replace("void fragment() {","uniform bool terrace_tread_snow = true;\nuniform float terrace_tread_center = 27.5;\nvoid fragment() {").replace("cover *= 1.0-water_wear;",CODE+"\n\tcover *= 1.0-water_wear;")
	material.shader=_shared_tread_shader
	for u in original.shader.get_shader_uniform_list():
		var k:StringName=u.name
		var v:Variant=original.get_shader_parameter(k)
		if v!=null: material.set_shader_parameter(k,v)
	material.set_shader_parameter("terrace_tread_center",stair.position.z)
	var treads: Array[MeshInstance3D]=[]
	for child in stair.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.x>1.5:
			treads.append(child)
	for tread in treads:
		tread.material_override=material
	assert(treads.size()>2)
	return material
