extends RefCounted
## The original manor's color batches mix interior and exterior. Split
## only exterior transforms; never retile interior artwork, alter boxes,
## navigation, aperture geometry, collision or the owner's mansion layout.
const ASSET:="res://assets/textures/mansion_exterior/"
const BRICK:=Color("#292e32")
const STONE:=Color("#50534e")
const MORTAR:=Color("#74776c")
const PLASTER:=Color("#b7b5a6")
const WOOD:=Color("#43362e")
const TIMBER:=Color("#6b5040")
const FLOOR:=Color("#796052")
const ROOF:=Color("#263332")
const JADE:=Color("#365456")

static func family(mat:StandardMaterial3D)->String:
	var c:=mat.albedo_color
	if c.is_equal_approx(BRICK):return "brick"
	if c.is_equal_approx(STONE):return "stone"
	if c.is_equal_approx(MORTAR):return "mortar"
	if c.is_equal_approx(PLASTER):return "plaster"
	if c.is_equal_approx(WOOD.lightened(.22)):return "wood"
	if c.is_equal_approx(TIMBER.lightened(.22)):return "timber"
	if c.is_equal_approx(FLOOR.lightened(.22)):return "floor"
	if c.is_equal_approx(ROOF):return "roof"
	if c.is_equal_approx(JADE):return "jade"
	return ""

static func exterior(xf:Transform3D,kind:String)->bool:
	var p:=xf.origin
	# The open roof lookout and physical crown are exterior, not occupied
	# interior rooms. Do not retile the interior stair landing below.
	if p.y>=32.0:return true
	# Ground-level genuine outdoor gate, stone lamps and supporting plinths.
	if p.z>=28.4:return true
	# Outer rear / sides of core, including projecting eaves and brackets.
	if p.z<=-17.60:return true
	if absf(p.x)>=21.45:return true
	# Main south facade remains exterior except the internal shared wing
	# walls while closed wing rooms are occupied.
	if p.z>=17.60 and p.z<=20.05:
		if absf(p.x)<=8.20 or p.y>=16.1:return true
		if kind in ["roof","jade"]:return true
		if p.x< -8.2 and p.z>=18.40:return true # open western veranda
	# East wing outer front and inward/outward side faces.
	if p.x>=7.55 and p.x<=22.70 and p.z>=18.0 and p.z<=27.9:
		if p.z>=26.45 or p.x<=8.40 or p.x>=21.45:return true
		if p.y>=15.75 and kind in ["roof","jade"]:return true
	# West open veranda, roof edges and both genuine roof terrace posts.
	if p.x<=-8.0 and p.z>=24.32:return true
	return false

static func _material(old:StandardMaterial3D,kind:String)->StandardMaterial3D:
	var m:=old.duplicate() as StandardMaterial3D
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_triplanar_sharpness=4.0
	# World-metre scale prevents giant box faces stretching 512px across
	# 44m of wall; actual physical box dimensions remain untouched.
	if kind in ["brick","stone","mortar"]:
		m.albedo_texture=load(ASSET+"mansion_slate_color.png")
		m.normal_enabled=true
		m.normal_texture=load(ASSET+"mansion_slate_normal.png")
		m.normal_scale=.76 if kind=="brick" else .66
		m.roughness_texture=load(ASSET+"mansion_slate_roughness.png")
		m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness=.96
		m.uv1_scale=Vector3.ONE*(.48 if kind=="brick" else .59)
	elif kind=="plaster":
		m.albedo_texture=load(ASSET+"mansion_plaster_color.png")
		m.normal_enabled=true;m.normal_texture=load(ASSET+"mansion_plaster_normal.png")
		m.normal_scale=.49;m.roughness_texture=load(ASSET+"mansion_plaster_roughness.png")
		m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness=.97;m.uv1_scale=Vector3.ONE*.62
	elif kind in ["wood","timber","floor"]:
		m.normal_scale=.70 if kind=="wood" else .62
		m.roughness=.81
		m.uv1_scale=Vector3(.68,.54,.68)
	elif kind in ["roof","jade"]:
		m.normal_scale=.67;m.roughness=.74
		m.uv1_scale=Vector3.ONE*.64
	return m

static func _subset(source:MultiMesh,indices:Array[int],mat:Material=null)->MultiMesh:
	var m:=MultiMesh.new()
	var mesh:=source.mesh
	if mat!=null:
		mesh=mesh.duplicate() as Mesh
		if mesh is PrimitiveMesh:mesh.material=mat
	m.mesh=mesh;m.transform_format=source.transform_format
	m.use_colors=source.use_colors;m.use_custom_data=source.use_custom_data
	m.instance_count=indices.size()
	for k in indices.size():
		var i:=indices[k]
		m.set_instance_transform(k,source.get_instance_transform(i))
		if source.use_colors:m.set_instance_color(k,source.get_instance_color(i))
		if source.use_custom_data:m.set_instance_custom_data(k,source.get_instance_custom_data(i))
	return m

static func apply(manor:Node3D)->Dictionary:
	if manor.has_meta("exterior_finish_applied"):return manor.get_meta("exterior_finish_applied")
	var counts:Dictionary={}
	for child:Node in manor.get_children():
		if not child is MultiMeshInstance3D:continue
		var node:=child as MultiMeshInstance3D
		var mm:=node.multimesh
		if mm==null or not mm.mesh is BoxMesh:continue
		var old:=mm.mesh.material as StandardMaterial3D
		if old==null:continue
		var kind:=family(old)
		if kind.is_empty():continue
		var ext:Array[int]=[];var inner:Array[int]=[]
		for i in mm.instance_count:
			if exterior(mm.get_instance_transform(i),kind):ext.append(i)
			else:inner.append(i)
		if ext.is_empty():continue
		var finish:=_material(old,kind)
		if inner.is_empty():
			node.multimesh=_subset(mm,ext,finish)
			node.name="ExteriorFinish_"+kind
		else:
			var e:=MultiMeshInstance3D.new();e.name="ExteriorFinish_"+kind
			e.transform=node.transform;e.cast_shadow=node.cast_shadow
			e.visibility_range_begin=node.visibility_range_begin;e.visibility_range_end=node.visibility_range_end
			e.extra_cull_margin=node.extra_cull_margin
			e.multimesh=_subset(mm,ext,finish)
			node.multimesh=_subset(mm,inner)
			manor.add_child(e)
		counts[kind]=Vector2i(ext.size(),inner.size())
	manor.set_meta("exterior_finish_applied",counts)
	return counts
