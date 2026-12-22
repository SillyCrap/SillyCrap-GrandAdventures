extends RefCounted
## Shared raised masonry inscription for the cave gate and city-facing lintel.
## The name is actual extruded stone glyph geometry, not a billboard, texture,
## emission, or new collider. Keep the existing gate's aperture unchanged.
const TITLE := "GRAND BEE-LANTIS"
const ROCK := preload("res://assets/textures/painted/rock.png")
const NORMAL := preload("res://assets/textures/painted/rock_n.png")

static func install(parent:Node3D,at:Vector3,width:=4.06,height:=.57)->Node3D:
	var plaque:=Node3D.new()
	plaque.name="BeeLantisStoneInscription"
	plaque.position=at
	plaque.set_meta("inscription",TITLE)
	parent.add_child(plaque)
	var stone:=_stone(Color("#83664e"),.42)
	var border:=_stone(Color("#b6a07d"),.29)
	var letters:=_stone(Color("#fff1cd"),.16)
	# The thick beveled plaque overlaps the original lintel by a few
	# centimeters. Its clipped ends are hand-cut, rather than a flat sign.
	var panel:=MeshInstance3D.new()
	panel.name="BeveledSandstoneLintel"
	panel.mesh=_slab(width,height,.14,.047)
	panel.material_override=stone
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	plaque.add_child(panel)
	# Low narrow relief border, with open chamfered corners. Every stone
	# element is backed by the panel and therefore cannot float.
	for side:float in [-1.,1.]:
		_strip(plaque,Vector3(0,side*(height*.5-.055),.075),Vector3(width-.21,.029,.026),border)
		_strip(plaque,Vector3(side*(width*.5-.064),0,.075),Vector3(.029,height-.19,.026),border)
	var text:=TextMesh.new()
	text.text=TITLE
	text.font=ThemeDB.fallback_font
	text.font_size=64
	text.pixel_size=.01
	text.depth=.064
	text.curve_step=0.32
	text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var bounds:=text.get_aabb()
	var fit:=minf((width-.30)/bounds.size.x,(height-.17)/bounds.size.y)
	var glyph:=MeshInstance3D.new()
	glyph.name="StoneReliefLettering"
	glyph.mesh=text
	glyph.material_override=letters
	glyph.scale=Vector3(fit,fit,1.)
	# Set the rear face just inside the sandstone; the cap protrudes
	# into light and casts the authentic small contact shadow.
	glyph.position=Vector3(-bounds.get_center().x*fit,-bounds.get_center().y*fit,.066-bounds.position.z)
	glyph.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	plaque.add_child(glyph)
	return plaque

static func _stone(color:Color,relief:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.albedo_texture=ROCK
	m.normal_enabled=true
	m.normal_texture=NORMAL
	m.normal_scale=relief
	m.uv1_triplanar=true
	m.uv1_scale=Vector3.ONE*2.50
	m.roughness=.92
	m.metallic=0.
	return m

static func _strip(parent:Node3D,at:Vector3,size:Vector3,material:Material)->void:
	var inst:=MeshInstance3D.new()
	inst.name="ReliefStoneBorder"
	var block:=BoxMesh.new()
	block.size=size
	inst.mesh=block
	inst.position=at
	inst.material_override=material
	parent.add_child(inst)

static func _outline(w:float,h:float,clip:float,z:float)->PackedVector3Array:
	var a:=w*.5
	var b:=h*.5
	return PackedVector3Array([
		Vector3(-a+clip,-b,z),Vector3(a-clip,-b,z),Vector3(a,-b+clip,z),Vector3(a,b-clip,z),
		Vector3(a-clip,b,z),Vector3(-a+clip,b,z),Vector3(-a,b-clip,z),Vector3(-a,-b+clip,z)])

static func _triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	# Godot uses clockwise winding. Reuse the same mesh for both lit face
	# and original gate-facing side, with generated facet normals.
	st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)

static func _slab(w:float,h:float,depth:float,clip:float)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rings:Array[PackedVector3Array]=[
		_outline(w-.025,h-.025,clip,-depth*.5),
		_outline(w,h,clip,.014),
		_outline(w-.065,h-.065,clip*.8,depth*.5)]
	for k in rings.size()-1:
		var a:=rings[k]
		var b:=rings[k+1]
		for i in 8:
			var j:=(i+1)%8
			_triangle(st,a[i],b[j],a[j])
			_triangle(st,a[i],b[i],b[j])
	for i in 8:
		var j:=(i+1)%8
		_triangle(st,Vector3(0,0,depth*.5),rings[-1][j],rings[-1][i])
		_triangle(st,Vector3(0,0,-depth*.5),rings[0][i],rings[0][j])
	st.generate_normals()
	return st.commit()
