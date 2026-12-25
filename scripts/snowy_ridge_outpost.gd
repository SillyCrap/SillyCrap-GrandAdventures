extends Node3D
## First ridge patrol shelter. One grounded side stop, not a second 2 Spoons
## storefront. No second officer or through-trail changes.
const SITE := Vector2(-147.0,-535.0)
const ROAD := Vector2(-139.94,-528.91)
var path: PackedVector3Array
var ground: Node3D

func build(high: Node3D) -> Node3D:
	name = "SnowyRidgeOutpost"
	ground = high
	var front := ROAD-SITE
	rotation.y = atan2(front.x,front.y)
	var tall := -INF
	for x in [-3.05,-1.50,0.0,1.5,3.05]:
		for z in [-2.20,-1.0,0.0,1.0,2.15]:
			var w := Vector3(SITE.x,0,SITE.y) + basis * Vector3(x,0,z)
			tall = maxf(tall, _terrain(w))
	position = Vector3(SITE.x,tall+.10,SITE.y)
	_fitted_deck()
	_hut()
	_stoop()
	_snow_yard_marker()
	_roadside_wayfinding()
	preload("res://scripts/visual/ridge_snow_surface.gd").install(self,high)
	preload("res://scripts/visual/ridge_snow_yard.gd").install(self,high)
	preload("res://scripts/ridge_main_street.gd").install(self,high)
	var lane=preload("res://scripts/ridge_patrol_lane.gd").install(self,high)
	preload("res://scripts/police_counter_service.gd").install_ridge(self,lane)
	return self

func _terrain(w: Vector3) -> float:
	return ground.land_face_y(w.x,w.z)

func _point(p: Vector3) -> Vector3:
	return position+basis*p

func _part(at: Vector3, size: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size=size
	view.mesh = m
	view.position = at
	view.material_override = mat
	add_child(view)
	if solid:
		var body := StaticBody3D.new()
		body.position=at
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size=size
		col.shape=box
		body.add_child(col)
		add_child(body)
	return view

func _fitted_deck() -> void:
	_part(Vector3(0,-.12,0),Vector3(6.1,.24,4.55),Mats.wood())
	for x in [-2.70,0.0,2.70]:
		for z in [-1.85,1.75]:
			var tip := Vector3(x,-.24,z)
			var y := minf(-.29,_terrain(_point(tip))-position.y-.18)
			_part(Vector3(x,(-.24+y)*.5,z),Vector3(.46,-.24-y,.48),Mats.stone())
	for x in [-3.01,3.01]:
		_part(Vector3(x,.49,1.06),Vector3(.105,.97,2.28),Mats.dark_wood(),true)
	for x in [-2.15,2.15]:
		_part(Vector3(x,.49,2.23),Vector3(1.72,.97,.10),Mats.dark_wood(),true)

func _hut() -> void:
	var wood := Mats.dark_wood()
	var lime := Mats.plaster()
	var band := Mats.lacquer()
	_part(Vector3(0,1.22,-2.05),Vector3(4.95,2.44,.15),lime,true)
	for x in [-2.43,2.43]:
		_part(Vector3(x,1.22,-.80),Vector3(.15,2.44,2.43),lime,true)
		for z in [-2.02,.41]:
			_part(Vector3(x,1.27,z),Vector3(.20,2.54,.20),wood)
		_part(Vector3(x*.63,1.26,.42),Vector3(.74,2.52,.15),wood)
	_part(Vector3(0,2.55,-.79),Vector3(5.03,.22,2.66),band)
	var r := Architecture.roof(5.10,2.72,1.24,.61,.46,Mats.roof("grey"))
	r.position=Vector3(0,2.63,-.80)
	add_child(r)
	for side in [-1.,1.]:
		_part(Vector3(side*1.63,.30,-1.56),Vector3(1.0,.60,.65),Mats.wood(),true)
		_part(Vector3(side*1.63,.67,-1.57),Vector3(.96,.11,.57),Mats.stone())
	var label:=Label3D.new()
	label.text="HONEY PATROL • RIDGE POST"
	label.position=Vector3(0,2.52,.66)
	label.pixel_size=.006
	label.font_size=39
	label.outline_size=6
	label.modulate=Color("#f3d09a")
	add_child(label)
	var lantern := OmniLight3D.new()
	lantern.position=Vector3(.04,2.08,.44)
	lantern.light_color=Color("#ecaa57")
	lantern.light_energy=.58
	lantern.omni_range=3.8
	add_child(lantern)

func _stoop() -> void:
	var tip := Vector3(0,0,7.18)
	var w := _point(tip)
	tip.y = _terrain(w)-position.y-.045
	var end := Vector3(0,0,2.275)
	var delta := tip-end
	var b := Basis.looking_at(delta.normalized())
	var deck := _part((tip+end)*.5 - b.y*.075,Vector3(2.43,.15,delta.length()+.02),Mats.wood())
	deck.basis=b
	var collision := StaticBody3D.new()
	collision.name = "ConnectedRidgePostFloor"
	var shape := CollisionShape3D.new()
	var slab := ConcavePolygonShape3D.new()
	var faces := PackedVector3Array()
	var edges := [-3.05,-1.215,1.215,3.05]
	for i in 3:
		var x: float = edges[i]
		var xx: float = edges[i+1]
		_push_floor(faces, Vector3(x,0,-2.275),Vector3(xx,0,-2.275),Vector3(x,0,2.275),Vector3(xx,0,2.275))
	_push_floor(faces, end + Vector3.LEFT*1.215,end + Vector3.RIGHT*1.215,
		tip + Vector3.LEFT*1.215,tip + Vector3.RIGHT*1.215)
	slab.set_faces(faces)
	slab.backface_collision = true
	shape.shape=slab
	collision.add_child(shape)
	add_child(collision)
	var marker:=Vector3(0,0,0.0)
	var rr := _point(Vector3(0,0,ROAD.distance_to(SITE)-.7))
	path = PackedVector3Array([Vector3(rr.x,_terrain(rr),rr.z),
		_point(tip.lerp(end,.45)),_point(Vector3(0,0,1.2)),_point(marker),
		_point(Vector3(0,0,-.94))])

func _snow_yard_marker() -> void:
	var at := Vector3(-4.10,0,1.42)
	var w := _point(at)
	at.y = _terrain(w)-position.y
	var post := _part(at+Vector3.UP*.62,Vector3(.105,1.25,.10),Mats.dark_wood(),true)
	post.name = "QuietSnowYardPost"
	var placard := Label3D.new()
	placard.text="SNOW YARD"
	placard.position=at+Vector3(0,1.20,.06)
	placard.pixel_size=.004
	placard.font_size=32
	placard.modulate=Color("#f5eacc")
	add_child(placard)

func _roadside_wayfinding() -> void:
	var at:=Vector3(1.72,0,6.2)
	var w:=_point(at);at.y=_terrain(w)-position.y
	var post:=_part(at+Vector3.UP*.91,Vector3(.12,1.82,.12),Mats.dark_wood())
	post.name="HoneyPatrolTrailSign"
	var marker:=Label3D.new();marker.text="HONEY PATROL RIDGE POST\nCROOKED STREET • SNOW YARD"
	marker.position=at+Vector3.UP*1.81;marker.pixel_size=.005;marker.font_size=35
	marker.modulate=Color("ffdd9e");marker.outline_size=7
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.visibility_range_end=32.
	add_child(marker)

func _push_floor(faces: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	faces.append_array(PackedVector3Array([a,c,b,b,c,d]))
