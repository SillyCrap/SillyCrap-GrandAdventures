extends Node3D
## First physically walkable district beyond the carved Bee-latis gate.
## Gate-local coordinates shared with grand_bee_latis_overlook.gd. This
## module does not touch the Old Hive outlet, story, atlas, or dev apron.
const ROUTE := [
	Vector3(0.,0.,-2.23),Vector3(0.,0.,-4.6),Vector3(.55,-.70,-9.),
	Vector3(2.60,-2.05,-16.),Vector3(4.45,-3.35,-23.),
	Vector3(4.85,-4.65,-30.),Vector3(3.55,-5.54,-34.9),
	Vector3(2.56,-5.77,-37.1),Vector3(2.44,-5.77,-41.2),
]
const WOOD:=Color("#886641")
const GOLD:=Color("#b57b32")
const STONE:=Color("#9b9277")
const HALF_WIDTH:=1.88
const RAIL_H:=1.62

## Only the live city supplies a floor and onward spans beyond the last pier.
var joins_plaza := false
var _floor:=PackedVector3Array()
var _tiles:SurfaceTool
var _trim:SurfaceTool
var _stone:SurfaceTool

func _ready()->void:
	_tiles=_material_surface()
	_trim=_material_surface()
	_stone=_material_surface()
	for i in range(ROUTE.size()-1):
		_segment(i)
	_floor_body()
	_finish(_tiles,"Walkway and courtyard",.91)
	_finish(_trim,"Carved lattice",.78)
	_finish(_stone,"Stone landings",.94)

func _material_surface()->SurfaceTool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	st.set_color(color)
	for v in [a,b,c,a,c,d]:st.add_vertex(v)

func _finish(st:SurfaceTool,label:String,roughness:float)->void:
	st.generate_normals()
	var mi:=MeshInstance3D.new()
	mi.name=label
	mi.mesh=st.commit()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=roughness
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if label in ["Walkway and courtyard","Carved lattice"]:
		var grain:=ShaderMaterial.new()
		grain.shader=preload("res://shaders/bee_city_surface.gdshader")
		grain.set_shader_parameter("detail_map",preload("res://assets/textures/painted/planks.png"))
		grain.set_shader_parameter("meters_to_uv",.59)
		grain.set_shader_parameter("texture_strength",.70)
		mi.material_override=grain
	else:
		mi.material_override=m
	add_child(mi)

func _edge(i:int,side:float)->Vector3:
	var prev:Vector3=ROUTE[maxi(0,i-1)]
	var next:Vector3=ROUTE[mini(ROUTE.size()-1,i+1)]
	var tangent:=next-prev
	var across:=Vector3(-tangent.z,0,tangent.x).normalized()
	return ROUTE[i]+across*side*(2.38 if i>=ROUTE.size()-2 else HALF_WIDTH)

func _segment(i:int)->void:
	var al:=_edge(i,-1.)
	var ar:=_edge(i,1.)
	var bl:=_edge(i+1,-1.)
	var br:=_edge(i+1,1.)
	_floor.append_array(PackedVector3Array([al,ar,br,al,br,bl]))
	var terminal:=i>=ROUTE.size()-3
	var steps:=ceili(al.distance_to(bl)/.45)
	for k in steps:
		var t:=float(k)/steps
		var u:=float(k+1)/steps
		var tint:Color=(STONE if terminal else WOOD).lightened(.07*sin(i*8.3+k*2.15))
		var l:=al.lerp(bl,t)
		var r:=ar.lerp(br,t)
		var l2:=al.lerp(bl,u)
		var r2:=ar.lerp(br,u)
		_quad(_tiles,l,r,r2,l2,tint)
		if not terminal and k>0:
			_quad(_trim,l+Vector3.UP*.004,r+Vector3.UP*.004,r.lerp(r2,.035)+Vector3.UP*.004,l.lerp(l2,.035)+Vector3.UP*.004,WOOD.darkened(.30))
	for side in [-1.,1.]:
		var start:=_edge(i,side)
		var end:=_edge(i+1,side)
		_rail(start,end)
		_beam(_stone,start+Vector3.DOWN*.23,end+Vector3.DOWN*.23,.20,.45,STONE.darkened(.24))
		if not terminal:
			_beam(_trim,start+Vector3.DOWN*.35,end+Vector3.DOWN*.92,.16,.21,GOLD.darkened(.31))
	if i==ROUTE.size()-2 and not joins_plaza:
		_rail(bl,br)

func _rail(a:Vector3,b:Vector3)->void:
	var bar:=Vector3.UP*.94
	_beam(_trim,a+bar,b+bar,.16,.13,GOLD.darkened(.17))
	_beam(_trim,a+Vector3.UP*.28,b+Vector3.UP*.28,.11,.10,WOOD.darkened(.25))
	var div:=ceili(a.distance_to(b)/.90)
	for i in div+1:
		var at:=a.lerp(b,float(i)/div)
		_beam(_trim,at,at+Vector3.UP*(1.11 if i%4==0 else .92),.14,.12,GOLD if i%4!=0 else WOOD)
		if i>0:
			var last:=a.lerp(b,float(i-1)/div)
			_beam(_trim,last+Vector3.UP*.30,at+Vector3.UP*.83,.065,.06,GOLD.darkened(.19))
	var box:=BoxShape3D.new()
	box.size=Vector3(.16,RAIL_H,a.distance_to(b)+.23)
	var rail:=StaticBody3D.new()
	add_child(rail)
	rail.position=(a+b)*.5+Vector3.UP*(RAIL_H*.50)
	rail.look_at(rail.global_position+global_basis*(b-a),global_basis.y.normalized())
	var collision:=CollisionShape3D.new()
	collision.shape=box
	rail.add_child(collision)

func _beam(st:SurfaceTool,a:Vector3,b:Vector3,w:float,h:float,tint:Color)->void:
	var axis:=(b-a).normalized()
	var across:=axis.cross(Vector3.UP)
	if across.length_squared()<.01:across=Vector3.RIGHT
	across=across.normalized()*w*.5
	var normal:=axis.cross(across).normalized()*h*.5
	var o:=[-across-normal,across-normal,across+normal,-across+normal]
	for i in 4:
		var k:=(i+1)%4
		_quad(st,a+o[i],a+o[k],b+o[k],b+o[i],tint.darkened(float(i)*.06))
	_quad(st,a+o[0],a+o[1],a+o[2],a+o[3],tint)
	_quad(st,b+o[0],b+o[1],b+o[2],b+o[3],tint)

func _floor_body()->void:
	var hull:=ConcavePolygonShape3D.new()
	hull.backface_collision=true
	hull.set_faces(_floor)
	var body:=StaticBody3D.new()
	body.name="ContinuousBridgeFloor"
	var collision:=CollisionShape3D.new()
	collision.shape=hull
	body.add_child(collision)
	add_child(body)
