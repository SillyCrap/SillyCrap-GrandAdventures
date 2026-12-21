extends Node3D
## A small lee-side fold below Wind-Bell, approached from its existing hoofway.
## A small local snowmelt race is fitted only if it can drain downhill.
const ENTRY := Vector2(-92,-452)
const ROUTE := [ENTRY,Vector2(-95.5,-452.5),Vector2(-99.5,-454.0),Vector2(-104.4,-455.1),Vector2(-107,-456.0)]
const BENCH := Vector2(-104.0,-456.25)
const GARDENS := [Vector2(-103.6,-459.2),Vector2(-105.8,-452.4)]
const EDGE := [Vector2(-104.5,-451.1),Vector2(-106.4,-451.3),Vector2(-107.6,-452.1),Vector2(-109,-454),Vector2(-110,-458),Vector2(-108,-461),Vector2(-105,-462),Vector2(-101,-461.4)]
var _high: Node3D
var _wood: Material
var _stone: Material
var _slate: Material
var _props: Array[MeshInstance3D]=[]

static func route_distance(p:Vector2) -> float:
	var best := INF
	for i in ROUTE.size()-1:
		best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,ROUTE[i],ROUTE[i+1])))
	return best

static func grade(x:float,z:float,h:float) -> float:
	if x < -114.0 or x > -92.1 or z < -466.0 or z > -445.0:
		return h
	var p:=Vector2(x,z)
	var q:=p-BENCH
	var shelf:=1.0-smoothstep(1.0,1.49,Vector2(q.x/6.2,q.y/5.8).length())
	var approach:=1.0-smoothstep(2.4,5.2,route_distance(p))
	# Hold the existing hoofway exactly; the side track peels off gradually.
	var blend:=smoothstep(92.1,96.2,-x)
	var grade_y:=71.8+1.75*clampf((x+104.0)/12.0,0.0,1.0)
	return lerpf(h,grade_y,maxf(shelf,approach)*blend)

static func clear(x:float,z:float) -> bool:
	if x < -112 or x > -92 or z < -463 or z > -449:
		return false
	return Vector2(x,z).distance_to(BENCH)<7.6 or route_distance(Vector2(x,z))<2.0

static func path_ink(x:float,z:float) -> float:
	return 0.62*(1.0-smoothstep(0.75,2.25,route_distance(Vector2(x,z)))) if clear(x,z) else 0.0

func build(high:Node3D) -> Node3D:
	name="CarlQuietTerrace"
	_high=high
	_wood=Mats.dark_wood()
	_stone=Mats.stone()
	_slate=_finish(Color("#515248"),0.94)
	# Timber boundary and low stone footings follow the natural outer fold.
	for i in EDGE.size()-1:
		_fence(EDGE[i],EDGE[i+1],true)
	for i in GARDENS.size():
		_garden(GARDENS[i],i)
	# A cobbled dry swale with a low set of boards that meet the walking surface.
	var swale:=Vector2(-100.4,-454.35)
	for i in 8:
		var p:=swale+Vector2(-0.19+0.30*cos(i*1.7),-3.75+i*1.06)
		if absf(p.y-swale.y)>1.03:
			_stone_at(p,0.59+0.14*sin(i*19.6),0.35,i)
	for i in 6:
		var p:=swale+Vector2(-0.94+i*0.36,0.018*sin(i*1.8))
		var plank:=_box(_floor(p)+Vector3.UP*.014,Vector3(.35,.09,1.96+.08*sin(i*15.0)),_wood)
		plank.rotation.z=atan((_floor(p+Vector2(.19,0)).y-_floor(p-Vector2(.19,0)).y)/.38)
	# Lookout seat, dry hay under a little timber lean-to, and a hand-lettered spur sign.
	var sit:=_floor(Vector2(-107.0,-456.85))
	_box(sit+Vector3(0,.40,0),Vector3(2.22,.15,.56),_wood,true)
	for x in [-.80,.8]:
		_box(sit+Vector3(x,.21,0),Vector3(.20,.43,.53),_slate)
	_lean_to(Vector2(-107.0,-459.18))
	var sign_pos:=_floor(Vector2(-94.75,-451.65))
	_box(sign_pos+Vector3.UP*.52,Vector3(.125,1.07,.125),_wood)
	_box(sign_pos+Vector3.UP*1.02,Vector3(2.0,.36,.12),_wood)
	var sign:=Label3D.new()
	sign.text="←  CARL’S QUIET TERRACE"
	sign.font_size=28
	sign.pixel_size=.0068
	sign.modulate=Color("#f5dba5")
	sign.position=sign_pos+Vector3(0,1.02,.067)
	add_child(sign)
	_batch_props()
	var melt := preload("res://scripts/visual/terrace_meltwater.gd").new()
	if melt.build(_high):
		add_child(melt)
	else:
		melt.free()
	return self

func _floor(p:Vector2) -> Vector3:
	return Vector3(p.x,_high.land_face_y(p.x,p.y),p.y)

static func _finish(c:Color,r:float) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=c
	mat.roughness=r
	return mat

func _box(p:Vector3,size:Vector3,material:Material,solid:=false) -> Node3D:
	var marker:=Node3D.new()
	add_child(marker)
	marker.position=p
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=material
	var view:=MeshInstance3D.new()
	view.mesh=mesh
	view.visibility_range_end=110
	view.visibility_range_end_margin=8
	marker.add_child(view)
	_props.append(view)
	if solid:
		var body:=StaticBody3D.new()
		var shape:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=size
		shape.shape=box
		body.add_child(shape)
		marker.add_child(body)
	return marker

func _batch_props() -> void:
	var batches:={}
	for item in _props:
		var material:Material=item.mesh.material
		if not batches.has(material):
			batches[material]=SurfaceTool.new()
			batches[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[material].append_from(item.mesh,0,item.get_parent().transform)
		item.free()
	for material:Material in batches:
		var view:=MeshInstance3D.new()
		view.mesh=batches[material].commit()
		view.material_override=material
		view.visibility_range_end=110.0
		view.visibility_range_end_margin=8.0
		add_child(view)
	_props.clear()

func _fence(a:Vector2,b:Vector2,solid:bool) -> void:
	var u:=_floor(a)
	var v:=_floor(b)
	var along:=v-u
	_box(u+Vector3.UP*.45,Vector3(.17,1.03,.20),_wood)
	for h in [.36,.76]:
		var plank:=_box((u+v)*.5+Vector3.UP*h,Vector3(.14,.125,along.length()+.06),_wood)
		plank.basis=Basis.looking_at(along)
	# The low rail is readable as timber; one clean physics barrier avoids gaps.
	if solid:
		var body:=StaticBody3D.new()
		body.name="TerraceOuterRail"
		body.add_to_group("quiet_terrace_guard")
		var shape:=CollisionShape3D.new()
		var bounds:=BoxShape3D.new()
		bounds.size=Vector3(.14,1.23,along.length()+.15)
		shape.shape=bounds
		body.add_child(shape)
		add_child(body)
		body.transform=Transform3D(Basis.looking_at(along),(u+v)*.5+Vector3.UP*.47)

func _stone_at(p:Vector2,width:float,depth:float,i:int) -> void:
	var n:=_box(_floor(p)+Vector3.UP*.055,Vector3(width,.22,depth),_slate if i%3==0 else _stone)
	n.rotation.y=.4*sin(i*13.27)

func _garden(center:Vector2,index:int) -> void:
	var greens:=[Color("#617643"),Color("#758951"),Color("#8a974f")]
	var rng:=RandomNumberGenerator.new()
	rng.seed=4128+index
	# One terrain-following soil mesh and one baked leafy crop mesh per plot.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 6:
		for i in 10:
			var p:=center+Vector2(-2.0+i*.4,-.94+j*.32)
			for corner:Vector2 in [Vector2.ZERO,Vector2(.4,0),Vector2(0,.32),Vector2(.4,0),Vector2(.4,.32),Vector2(0,.32)]:
				st.set_color(Color("#624938").lightened(rng.randf_range(.0,.16)))
				st.add_vertex(_floor(p+corner)+Vector3.UP*.068)
	st.generate_normals()
	var soil:=MeshInstance3D.new()
	soil.mesh=st.commit()
	var dirt:=_finish(Color.WHITE,.96)
	dirt.vertex_color_use_as_albedo=true
	soil.material_override=dirt
	add_child(soil)
	var leaf:=SphereMesh.new()
	leaf.radial_segments=5
	leaf.rings=3
	leaf.radius=.18
	leaf.height=.32
	var arrays:=leaf.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var crop_surface:=SurfaceTool.new()
	crop_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 45:
		var p:=center+Vector2(-1.7+(k%9)*.42,-.64+floorf(k/9.0)*.32)+Vector2(rng.randf_range(-.11,.11),rng.randf_range(-.06,.06))
		var s:=rng.randf_range(.62,1.32)
		var b:=Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(s*1.3,s,s*.82))
		var origin:=_floor(p)+Vector3.UP*(.13*s+.06)
		var normal_xform:=b.inverse().transposed()
		crop_surface.set_color(greens[k%greens.size()])
		for j in indices:
			crop_surface.set_normal((normal_xform*normals[j]).normalized())
			crop_surface.add_vertex(origin+b*vertices[j])
	crop_surface.index()
	var leaves:=_finish(Color.WHITE,.86)
	leaves.vertex_color_use_as_albedo=true
	var crop:=MeshInstance3D.new()
	crop.mesh=crop_surface.commit()
	crop.material_override=leaves
	crop.visibility_range_end=88.0
	crop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crop)
	for side:float in [-1.0,1.0]:
		for i in 6:
			_stone_at(center+Vector2(-1.9+i*.76,side*1.03),.69,.30,i)
		var a:=center+Vector2(-2.05,side*.92)
		var b:=center+Vector2(-2.05,side*1.35)
		_fence(a,b,false)
	_fence(center+Vector2(-2.05,-.92),center+Vector2(-2.05,.92),false)

func _lean_to(p:Vector2) -> void:
	var b:=_floor(p)
	for x:float in [-1.04,1.04]:
		for z:float in [-.68,.65]:
			var t:=_floor(p+Vector2(x,z))
			var roof:=b.y+1.55+z*.29
			_box(Vector3(t.x,(t.y+roof)*.5,t.z),Vector3(.14,roof-t.y,.14),_wood)
	for i in 9:
		var roof:=_box(b+Vector3(-1.16+i*.29,1.61,0),Vector3(.28,.10,1.83),_wood)
		roof.rotation.x=-.27
	var straw:=_finish(Color("#9d7f45"),.97)
	for i in 3:
		var hay:=_box(_floor(p+Vector2(-.73+i*.72,-.22))+Vector3.UP*.24,Vector3(.62,.49,.70),straw)
		hay.rotation.y=(i-1)*.12

