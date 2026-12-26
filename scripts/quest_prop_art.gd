extends RefCounted
## Small close-range quest props. Load actual texture/model resources only
## for an active nearby job; no PackedScene or texture preload in this script.
const CRATE := "res://assets/shared/world_detail/wooden_crate_02.glb"
const WOOL := "res://assets/shared/world_detail/wool_016_"

static func _material(color:Color, roughness:=.82, metal:=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=roughness
	m.metallic=metal
	return m

static func _lathe(parent:Node3D, name_:String, profile:Array, segments:int, mat:Material, brim_warp:=false)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in profile.size()-1:
		for i in segments:
			var a:=TAU*float(i)/segments
			var b:=TAU*float(i+1)/segments
			for q in [[ring,a],[ring+1,a],[ring+1,b],[ring,a],[ring+1,b],[ring,b]]:
				var idx:int=q[0]
				var angle:float=q[1]
				var p:Vector2=profile[idx]
				var rim:=smoothstep(.24,.43,p.x) if brim_warp else 0.0
				var r:=p.x*(1.0+rim*.028*cos(angle*3.0+.45))
				st.set_uv(Vector2(angle/TAU,float(idx)/float(profile.size()-1)))
				st.add_vertex(Vector3(r*cos(angle),p.y+rim*(.017*sin(angle*2.0)+.011*cos(angle*3.0)),r*sin(angle)))
	st.generate_normals()
	st.generate_tangents()
	var mi:=MeshInstance3D.new()
	mi.name=name_
	mi.mesh=st.commit()
	mi.material_override=mat
	parent.add_child(mi)
	return mi

static func _straw()->ShaderMaterial:
	var sh:=Shader.new()
	sh.code="""
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 u=UV;
	float rows=u.y*70.0;
	float wave=sin(rows*6.283185);
	float strand=sin(u.x*6.283185*112.0 + 1.8*sin(rows*3.14159));
	float binder=sin(u.x*6.283185*56.0-rows*6.283185*.5);
	float aa=clamp(1.0-fwidth(rows)*1.6,0.0,1.0);
	float weave=(wave*.11+strand*.065+binder*.04)*aa;
	ALBEDO=mix(vec3(.33,.205,.079),vec3(.76,.56,.28),.57+weave);
	ROUGHNESS=.86;
	SPECULAR=.28;
	NORMAL_MAP=vec3(.5+.09*strand*aa,.5+.12*wave*aa,1.0);
	NORMAL_MAP_DEPTH=.35;
}
"""
	var m:=ShaderMaterial.new()
	m.shader=sh
	return m

static func hat()->Node3D:
	var root:=Node3D.new()
	root.name="WensWovenHatArt"
	# Closed, gently irregular brim, open hollow underside, tapered crown.
	# Slender profile thickness and woven material make this read as straw,
	# not the earlier cylindrical/conical collision primitive.
	var shell:=_lathe(root,"WovenStraw",[
		Vector2(.115,.018),Vector2(.205,.018),Vector2(.29,.012),Vector2(.36,.004),Vector2(.425,.012),
		Vector2(.43,.025),Vector2(.418,.038),Vector2(.35,.025),Vector2(.28,.045),Vector2(.237,.064),
		Vector2(.215,.107),Vector2(.19,.168),Vector2(.153,.221),Vector2(.105,.262),Vector2(.03,.277),
		Vector2(.001,.28),Vector2(.001,.252),Vector2(.03,.25),Vector2(.095,.238),Vector2(.14,.199),Vector2(.177,.143),
		Vector2(.198,.084),Vector2(.205,.04),Vector2(.115,.018)
	],80,_straw(),true)
	var fabric:=_material(Color(.22,.13,.105),.93)
	fabric.albedo_texture=load(WOOL+"color.webp") as Texture2D
	fabric.normal_enabled=true
	fabric.normal_texture=load(WOOL+"normal.webp") as Texture2D
	fabric.roughness_texture=load(WOOL+"roughness.webp") as Texture2D
	_lathe(root,"WornWoolBand",[Vector2(.235,.067),Vector2(.222,.105),Vector2(.219,.113),Vector2(.212,.110)],64,fabric)
	# Clean rolled binding around the brim instead of a razor edge.
	_lathe(root,"BraidedBrim",[Vector2(.414,.018),Vector2(.427,.015),Vector2(.433,.025),Vector2(.426,.037),Vector2(.415,.033)],80,_material(Color(.52,.34,.125),.92),true)
	root.set_meta("authentic_hollow_straw_hat",true)
	return root

static func crate()->Node3D:
	var root:=Node3D.new()
	root.name="QuestCrate"
	var source:=load(CRATE) as PackedScene
	if source==null:
		return root
	var wood:=source.instantiate() as Node3D
	var box:=Kit._bounds(wood)
	if box.size.length_squared()<=.0001:
		wood.free()
		return root
	var scale_:=.62/maxf(box.size.x,box.size.z)
	wood.scale=Vector3.ONE*scale_
	wood.position=-Vector3(box.get_center().x,box.position.y,box.get_center().z)*scale_
	root.add_child(wood)
	var top:=box.size.y*scale_
	# Sealed amber glazed honey crock, lip, stopper and wrapped label.
	# Separate shapes, all generated locally and bounded; no 90k-poly
	# scenery storage jar is put on every player's back.
	var pottery:=_material(Color(.59,.28,.075),.39)
	var wax:=_material(Color(.94,.62,.22),.55)
	var cloth:=_material(Color(.96,.80,.48),.83)
	var jar:=Node3D.new()
	jar.name="SealedHoneyCrock"
	jar.position=Vector3(0,top*.48,.015)
	root.add_child(jar)
	_lathe(jar,"GlazedCrock",[Vector2(.001,0),Vector2(.097,.004),Vector2(.12,.03),Vector2(.137,.10),Vector2(.13,.165),Vector2(.108,.21),Vector2(.085,.228),Vector2(.086,.246),Vector2(.001,.246)],48,pottery)
	_lathe(jar,"WaxSeal",[Vector2(.001,.245),Vector2(.094,.245),Vector2(.094,.263),Vector2(.086,.269),Vector2(.001,.269)],48,wax)
	_lathe(jar,"PaperBellyBand",[Vector2(.133,.082),Vector2(.139,.105),Vector2(.135,.137),Vector2(.131,.148)],48,cloth)
	var label:=Label3D.new()
	label.name="HoneyMark"
	label.text="HONEY"
	label.font_size=28
	label.pixel_size=.0019
	label.modulate=Color(.25,.105,.035)
	label.outline_size=0
	label.position=Vector3(0,.118,.141)
	jar.add_child(label)
	root.set_meta("wood_source",CRATE)
	return root
