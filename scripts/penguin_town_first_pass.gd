extends Node3D
## Walter's town. The three upper districts lead to four lower cliff streets.
## The old ropes, flight and covered route each have their own clearance.

const AXIS := Vector3(0.96152, 0.0, -0.27472)
const SIDE := Vector3(0.27472, 0.0, 0.96152)
const DISTRICTS := [
	["WestHoneyMarket", Vector3(-8,104,-576), "HONEY MARKET", "gold"],
	["WalterFlightLookout", Vector3(55,105,-594), "FLIGHT LOOKOUT", "green"],
	["EastCliffHomes", Vector3(118,106,-612), "CLIFF HOMES", "grey"],
]
const GORGE := preload("res://scripts/visual/spires_gorge.gd")
const EAST_BRIDGE := preload("res://scripts/visual/spires_covered_east_bridge.gd")
const HEIGHT := 2.3
const DECK_HALF := 11.7
const EDGE := 13.25
const THROAT := 1.45
const LANDING := 7.6
const FLIGHT_Z := 8.06
const FLIGHT_END := 14.72
const FLIGHT_HALF := 1.37
var _district: StaticBody3D
var _mountain: Node
var _parts: Dictionary
var _mats: Dictionary
var lower_doors: Array[Transform3D] = []
var _frame := Transform3D.IDENTITY
var doorways: Array[Transform3D] = []

func build(mountain: Node = null) -> Node3D:
	name = "WaltersPenguinTown"
	_mountain = mountain
	_mats = {"timber": Mats.dark_wood(), "deck": Mats.wood(), "lime": Mats.plaster(),
		"red": _local_lacquer(), "snow": _local_powder(), "honey": Mats.gold(),
		"upper": Mats.roof("grey")}
	for index in DISTRICTS.size():
		_build_district(index)
	preload("res://scripts/visual/spires_penguin_residents.gd").install(self)
	if _mountain:
		EAST_BRIDGE.install(self,_mountain)
	return self

## Keep the existing alpine blue-white and red paint, but give the local
## roof shell and scaled timber pillars matching texture relief. The nearby
## covered bridge already uses these exact shared world-detail snow maps.
static func _local_powder() -> StandardMaterial3D:
	var m:=Mats.world_powder_shell().duplicate() as StandardMaterial3D
	m.albedo_color=Color("#e1edf4")
	m.normal_scale=.40
	m.roughness=.94
	return m


static func _local_lacquer() -> StandardMaterial3D:
	var m:=Mats.lacquer().duplicate() as StandardMaterial3D
	m.normal_texture=preload("res://assets/textures/painted/timber_n.png")
	m.normal_enabled=true
	m.normal_scale=.34
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE*.82
	m.roughness=.48
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


func _build_district(index: int) -> void:
	var data: Array = DISTRICTS[index]
	_district = StaticBody3D.new()
	_district.name = data[0]
	_district.basis = Basis(AXIS, Vector3.UP, SIDE)
	_district.position = data[1]
	add_child(_district)
	_parts = {}
	var key: String = data[3]
	_mats.roof = Mats.roof(key)
	for bank in [-1.0, 1.0]:
		_gallery(float(bank), index)
		var s := float(bank)
		# Houses have side windows, real timber braces and curved eaves.
		# Vary silhouette and keep the central walking lane open.
		_house(Vector3(-7.65,HEIGHT,s*11.17),Vector3(4.6,4.05 if index==2 else 3.25,2.9),s,index==0)
		_house(Vector3(6.85,HEIGHT,s*11.18),Vector3(5.9,5.45 if index==1 else 3.7,3.05),s,false)
		if index != 1 or s < 0.0:
			_house(Vector3(0.30,HEIGHT,s*11.45),Vector3(4.4,3.4 if index==2 else 2.60,2.40),s,index==0)
		else:
			_flight_platform(s)
		_sign(data[2], Vector3(-3.9,HEIGHT + 3.28,s*9.57), s)
	if index > 0:
		_cliff_street(-1.,index)
	if index < 2:
		_cliff_street(1.,index)
	_emit()
	if _mountain:
		GORGE.install(_district,index)


func _gallery(bank: float, index: int) -> void:
	var s := bank
	var mid := (LANDING + EDGE) * 0.5
	_box("deck",Vector3(0,HEIGHT-0.22,s*mid),Vector3(DECK_HALF*2.0,0.44,EDGE-LANDING),true)
	var at := Vector3(-1.2 if index == 1 else 0.,HEIGHT,s*LANDING)
	var foot := Vector3(at.x,-.18,s*THROAT)
	_ramp(foot,at,4.35)
	# Close the exposed edges, leaving only the access notch and the separate
	# flight-platform viewing end, which also has its own guard.
	_rail(Vector3(-DECK_HALF,HEIGHT,s*EDGE),Vector3(DECK_HALF,HEIGHT,s*EDGE))
	var launch := index == 0 and s > 0.0
	var receive := index == 1 and s > 0.0
	_end_rail(-DECK_HALF,s,FLIGHT_Z+FLIGHT_HALF if receive else s*LANDING,
		_mountain != null and index==2 and s<0.,s>0. and index>0)
	_end_rail(DECK_HALF,s,FLIGHT_Z+FLIGHT_HALF if launch else s*LANDING,
		_mountain != null and index==1 and s<0.,s>0. and index<2)
	if launch or receive:
		_gorge_lip(1.0 if launch else -1.0)
	# Give Larry's wider body a full-width approach; this short ledge
	# runs alongside the existing gallery and stops at the spire edge.
	var left_gate := at-Vector3(2.18,0,0)
	var right_gate := at+Vector3(2.18,0,0)
	var left_end := Vector3(-DECK_HALF,HEIGHT,s*LANDING)
	var right_end := Vector3(DECK_HALF,HEIGHT,s*LANDING)
	if launch or receive:
		var shoulder := Vector3(0,0,-.45)
		var edge_a := right_gate if launch else left_end
		var edge_b := right_end if launch else left_gate
		_box("deck",(edge_a+edge_b+shoulder)*.5-Vector3.UP*.22,
			Vector3(edge_b.x-edge_a.x,.44,.47),true)
		if launch:
			right_gate+=shoulder
			right_end+=shoulder
		else:
			left_gate+=shoulder
			left_end+=shoulder
	_rail(left_end,left_gate)
	_rail(right_gate,right_end)
	# Triangulated timber cornices are tied into the actual pad. A shoulder
	# column is sunk into the sampled terrain rather than ending in midair.
	for x in [-9.0,-4.4,4.3,9.2]:
		_beam("timber",Vector3(x,HEIGHT-.59,s*12.35),Vector3(x*.41,-2.35,s*5.1),.43)
		_beam("timber",Vector3(x,HEIGHT-.66,s*12.35),Vector3(x,HEIGHT-.66,s*7.7),.27)
	for x in [-6.0,6.6]:
		_foundation(Vector3(x,HEIGHT-.39,s*11.62),1.15)
	for x in [-9.0, -4.55, 4.35, 8.75]:
		_box("timber",Vector3(x,HEIGHT+.048,s*8.43),Vector3(.073,.055,.71))


func _end_rail(x:float,bank:float,inside:float,covered_open:bool,street:bool) -> void:
	if street:
		if 9.91-inside > .10:
			_rail(Vector3(x,HEIGHT,inside),Vector3(x,HEIGHT,9.91))
	elif covered_open:
		_rail(Vector3(x,HEIGHT,EAST_BRIDGE.APPROACH_Z-EAST_BRIDGE.OPENING_HALF),
			Vector3(x,HEIGHT,bank*EDGE))
	else:
		_rail(Vector3(x,HEIGHT,inside),Vector3(x,HEIGHT,bank*EDGE))


func _gorge_lip(wing: float) -> void:
	var launch := wing > 0.0
	var start := Vector3(wing*(DECK_HALF-.048),HEIGHT,FLIGHT_Z)
	var nose := Vector3(wing*FLIGHT_END,HEIGHT+(.72 if launch else -.16),FLIGHT_Z)
	# Stable, non-physical endpoints for later flock paths and scene cameras.
	var endpoint := Marker3D.new()
	endpoint.name = "WindLaunchPoint" if launch else "WindLandingPoint"
	endpoint.position = nose
	_district.add_child(endpoint)
	_ramp(start,nose,FLIGHT_HALF*2.0)
	# Two clearly separate small lips, never a deck through the air.
	for side_: float in [-1.0,1.0]:
		var rail_offset := Vector3(0,0,side_*FLIGHT_HALF)
		_rail(start+rail_offset,nose+rail_offset)
		_box("red",nose+Vector3(0,.40,side_*(FLIGHT_HALF+.14)),Vector3(.24,1.06,.24))
		_box("honey",nose+Vector3(0,.96,side_*(FLIGHT_HALF+.14)),Vector3(.30,.18,.30))
		_beam("timber",nose-Vector3.UP*.26+rail_offset,
			Vector3(wing*(DECK_HALF-1.25),HEIGHT-1.52,FLIGHT_Z+side_*.81),.21)
	_box("honey",nose+Vector3(-wing*.25,-.02,0),Vector3(.16,.13,FLIGHT_HALF*1.94))
	var marker := Label3D.new()
	marker.text = "WIND LAUNCH\nJUMP TOWARD THE GOLD POSTS" if launch else "WIND LANDING"
	marker.font_size = 32
	marker.pixel_size = .010
	marker.outline_size = 5
	marker.modulate = Color(1,.83,.44)
	marker.position = start.lerp(nose,.37)+Vector3(0,1.56,-1.49)
	marker.rotation.y = -PI*.5
	_district.add_child(marker)
	if launch:
		var lip := preload("res://scripts/visual/spires_wind_launch.gd").new()
		lip.setup(nose,AXIS)
		_district.add_child(lip)


## One fork per inhabited cliff, independent of the jump and both bridges.
## The gap in the side rail is aligned with the upper gallery turn.
func _cliff_street(wing: float,index: int) -> void:
	var x := wing*GORGE.APRON
	var y := GORGE.DECK
	var across := Vector3(wing*1.80,0,0)
	var front := Vector3(x,HEIGHT,9.91)
	var top := Vector3(x,HEIGHT,GORGE.TOP)
	var foot := Vector3(x,y,GORGE.FOOT)
	var end := Vector3(x,y,GORGE.END)
	_box("deck",(front+top)*.5-Vector3.UP*.2,Vector3(3.6,.4,GORGE.TOP-front.z),true)
	_rail(front-across,front+across)
	_rail(front+across,top+across)
	_ramp(top,foot,3.60)
	for side in [-1.0,1.0]:
		_rail(top+across*side,foot+across*side)
	for k in 4:
		var p := top.lerp(foot,(k+.5)/4.)
		_beam("timber",p+across*.85-Vector3.UP*.34,p-across*1.9-Vector3.UP*4.35,.28)
		_beam("timber",p+across-Vector3.UP*.34,p-across*1.85-Vector3.UP*.34,.24)
	# Two houses face out over the gorge. The lower street shares a floor
	# with their rooms, so doors and occupants are visible from the other side.
	var back := Vector3(wing*7.3,y,GORGE.END)
	_box("deck",(foot+across+back)*.5-Vector3.UP*.20,Vector3(8.0,.40,GORGE.END-GORGE.FOOT),true)
	_rail(foot+across,end+across)
	_rail(back,end+across)
	var inner := Vector3(back.x,y,GORGE.FOOT)
	_rail(inner,back)
	_rail(inner,foot-across)
	for k in 2:
		var z := 30.38+5.28*k
		var tall := (k+index)%2==0
		_frame = Transform3D(Basis(Vector3.UP,-wing*PI*.5),Vector3(10.05*wing,y,z))
		_house(Vector3.ZERO,Vector3(4.68,5.17 if tall else 3.26,3.85),1.,false)
		_frame = Transform3D.IDENTITY
		_beam("timber",Vector3(15.2*wing,y-.48,z),Vector3(9.5*wing,y-5.6,z),.38)
		_box("red",Vector3(wing*12.18,y+2.32,z-1.58),Vector3(.46,.16,.47))
		_box("honey",Vector3(wing*12.18,y+2.03,z-1.58),Vector3(.34,.47,.34))


func _flight_platform(bank: float) -> void:
	# Open, guarded practice overlook now; launch game and real flight
	# permission are not part of this first foundation pass.
	var p := Vector3(0,HEIGHT,bank*11.08)
	var end := p + Vector3(0,0.68,bank*1.63)
	_ramp(p,end,2.45)
	_rail(end-Vector3(1.23,0,0),end+Vector3(1.23,0,0))
	for x in [-1.23,1.23]:
		_rail(p+Vector3(float(x),0,0),end+Vector3(float(x),0,0))
	_box("honey",p+Vector3(0,.055,0),Vector3(1.68,.11,.14))


func _house(p: Vector3, size: Vector3, bank: float, stall: bool) -> void:
	var leg := 0.22
	var front := -bank
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			_box("red",p+Vector3(float(x)*(size.x*.5-leg*.5),size.y*.5,float(z)*(size.z*.5-leg*.5)),Vector3(leg,size.y,leg))
	_box("timber",p+Vector3(0,.49,size.z*.46*bank),Vector3(size.x,.29,.22))
	_box("timber",p+Vector3(0,maxf(size.y-.41,2.48),size.z*.46*front),Vector3(size.x,.36,.23))
	if not stall:
		_room(p,size,bank)
		for x in [-0.29,0.29]:
			var frame := p+Vector3(float(x)*size.x,size.y*.53,front*(size.z*.5+.012))
			_box("timber",frame,Vector3(size.x*.249,.92,.14))
			_box("honey",frame+Vector3(0,0,front*.09),Vector3(size.x*.193,.70,.07))
			for mullion in [-.24,0.,.24]:
				_box("timber",frame+Vector3(float(mullion)*size.x*.24,0,front*.13),Vector3(.085,.70,.072))
	else:
		var counter := p+Vector3(0,.66,front*(size.z*.5-.14))
		_box("timber",counter,Vector3(size.x*.82,.38,.56),true)
		for i in 4:
			_box("honey",counter+Vector3((i-1.4)*.56,.28,.12),Vector3(.26,.28+(i%2)*.11,.28))
	_roof(p+Vector3.UP*size.y,size.x,size.z,size.x*.197)
	if size.y > 4.8:
		_box("lime",p+Vector3.UP*(size.y+.63),Vector3(size.x*.54,1.30,size.z*.50))
		_roof(p+Vector3.UP*(size.y+1.29),size.x*.62,size.z*.60,.81,"upper")


## One unobstructed threshold for each upper or lower house.
## Record the local doorway plane so tests can walk it from either bank.
func _room(p: Vector3, size: Vector3, bank: float) -> void:
	var width := size.x
	var front := p - Vector3.BACK * bank * (size.z * .5 - .12)
	var back := p + Vector3.BACK * bank * (size.z * .5 - .12)
	var jamb := (width - 1.92) * .5
	var half := Vector3.UP * size.y * .5
	_box("lime", back + half, Vector3(width,size.y,.17), true)
	for side: float in [-1.,1.]:
		_box("lime", p + half + Vector3.RIGHT * side * (width*.5-.12),
				Vector3(.17,size.y,size.z-.28), true)
		_box("lime", front + half + Vector3.RIGHT * side * (width-jamb)*.5,
				Vector3(jamb,size.y,.17), true)
		_box("red", front + Vector3(.99*side,1.15,0), Vector3(.12,2.3,.27))
		# Low sleeping shelves and folded wool stay out of the entry aisle.
		var berth := back + Vector3(side*(width*.5-.63),.21,-bank*.65)
		_box("timber",berth,Vector3(.81,.42,.97),true)
		_box("honey",berth+Vector3.UP*.25,Vector3(.74,.08,.74))
		_box("lime",berth+Vector3(0,.34,bank*.24),Vector3(.58,.13,.25))
	_box("timber",front+Vector3.UP*(size.y+2.3)*.5,Vector3(1.92,size.y-2.3,.20),true)
	_box("timber",p+Vector3.UP*(size.y-.04),Vector3(width,.08,size.z),true)
	_box("red",back+Vector3(0,1.29,-bank*.13),Vector3(.95,1.14,.08))
	_box("honey",back+Vector3(0,1.29,-bank*.2),Vector3(.61,.81,.07))
	var door := _district.transform * _frame * Transform3D(Basis(Vector3.UP,0. if bank>0. else PI),front)
	if _frame == Transform3D.IDENTITY:
		doorways.append(door)
	else:
		lower_doors.append(door)


func _roof(at: Vector3, w: float, d: float, h: float, key := "roof") -> void:
	# Shared low-poly curved hip profile; place scaled copies as instances.
	_add(key,Transform3D(Basis.from_scale(Vector3(w+.82,h,d+.82)),at))
	# Reveal the dark tile edge below a shallow, wind-offset snow skin.
	_add("snow",Transform3D(Basis.from_scale(Vector3(w+.54,h,d+.58)),at+Vector3(.08,.087,.018)))
	_box("timber",at+Vector3.UP*(h+.05),Vector3((w+.82)*.32,.13,.16))


func _sign(label: String, p: Vector3, bank: float) -> void:
	_box("timber",p,Vector3(3.4,.57,.12))
	var lettering:=Label3D.new()
	lettering.text=label
	lettering.font_size=36
	lettering.pixel_size=.010
	lettering.outline_size=3
	lettering.modulate=Color(1.0,.82,.45)
	lettering.position=p+Vector3(0,0,-bank*.082)
	lettering.rotation.y=PI if bank > 0.0 else 0.0
	_district.add_child(lettering)


func _foundation(top: Vector3, width: float) -> void:
	var minimum := top.y-8.8
	if _mountain != null and _district.get_parent() != null:
		var world := _district.transform * top
		minimum = minf(top.y-.35,float(_mountain.land_face_y(world.x,world.z))-_district.position.y-.5)
	minimum=maxf(minimum,-6.5)
	_box("timber",Vector3(top.x,(top.y+minimum)*.5,top.z),Vector3(width*.47,top.y-minimum,width*.47))


func _ramp(a: Vector3, b: Vector3, w: float) -> void:
	var travel := (b-a).normalized()
	var across := Vector3(travel.z,0,-travel.x).normalized()
	var up := travel.cross(across)
	var frame := Basis(across,up,travel)
	var length := a.distance_to(b)
	var tr := Transform3D(frame,(a+b)*.5-up*.17)
	var size := Vector3(w,.34,length+.035)
	_add("deck",tr.scaled_local(size))
	_hit(tr,size)


func _rail(a: Vector3, b: Vector3) -> void:
	var count := maxi(2,ceili(a.distance_to(b)/2.35))
	for i in count+1:
		_box("timber",a.lerp(b,float(i)/count)+Vector3.UP*.63,Vector3(.16,1.28,.16))
	for h in [.62,1.13]:
		var from := a+Vector3.UP*float(h)
		var to := b+Vector3.UP*float(h)
		_beam("timber",from,to,.105)
	# One invisible box is the solid rail, not dozens of tiny post shapes.
	var along := (b-a).normalized()
	var z := Vector3(-along.z,0,along.x).normalized()
	var up := z.cross(along)
	_hit(Transform3D(Basis(along,up,z),(a+b)*.5+Vector3.UP*.66),Vector3(a.distance_to(b),1.26,.14))


func _beam(key: String, a: Vector3, b: Vector3, width: float) -> void:
	var y := (b-a).normalized()
	var x := (Vector3.RIGHT if absf(y.x) < .70 else Vector3.FORWARD).cross(y).normalized()
	var z := x.cross(y)
	_add(key,Transform3D(Basis(x*width,y*a.distance_to(b),z*width),(a+b)*.5))


func _box(key: String, p: Vector3, size: Vector3, collide := false) -> void:
	var tr := Transform3D(Basis.IDENTITY,p)
	_add(key,tr.scaled_local(size))
	if collide:
		_hit(tr,size)


func _hit(tr: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var hit := CollisionShape3D.new()
	hit.shape = shape
	hit.transform = _frame * tr
	_district.add_child(hit)


func _add(key: String, tr: Transform3D) -> void:
	if not _parts.has(key):
		_parts[key] = []
	_parts[key].append(_frame * tr)


func _emit() -> void:
	var cube := BoxMesh.new()
	var roof := _curved_hip()
	for key: String in _parts:
		var mult := MultiMesh.new()
		mult.transform_format = MultiMesh.TRANSFORM_3D
		mult.mesh = roof if key in ["roof","upper","snow"] else cube
		mult.instance_count = _parts[key].size()
		for i in mult.instance_count:
			mult.set_instance_transform(i,_parts[key][i])
		var n := MultiMeshInstance3D.new()
		n.name = key.capitalize()
		n.multimesh = mult
		n.material_override = _mats[key]
		_district.add_child(n)


static func _curved_hip() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 4:
		var theta := TAU*float(j)/4
		var e0 := Vector3(-.5,0,.5).rotated(Vector3.UP,theta)
		var e1 := Vector3(.5,0,.5).rotated(Vector3.UP,theta)
		var top0 := Vector3(-.16,1,0) if j==0 or j==2 else Vector3(.16 if j==1 else -.16,1,0)
		var top1 := Vector3(.16,1,0) if j==0 or j==2 else top0
		if j == 2:
			top0.x *= -1
			top1.x *= -1
		for a in 8:
			for b in 4:
				var p := _eave(e0,e1,top0,top1,float(a)/8.,float(b)/4.)
				var q := _eave(e0,e1,top0,top1,float(a+1)/8.,float(b)/4.)
				var r := _eave(e0,e1,top0,top1,float(a)/8.,float(b+1)/4.)
				var s := _eave(e0,e1,top0,top1,float(a+1)/8.,float(b+1)/4.)
				for v:Vector3 in [p,r,q,q,r,s]:
					st.set_uv(Vector2(v.x,v.z)+Vector2(.5,.5))
					st.add_vertex(v)
	st.generate_normals()
	st.index()
	return st.commit()


static func _eave(e0:Vector3,e1:Vector3,a:Vector3,b:Vector3,u:float,v:float) -> Vector3:
	var p := e0.lerp(e1,u).lerp(a.lerp(b,u),v)
	p.y = pow(v,1.83)+pow(absf(u*2.-1.),4.)*pow(1.-v,2.)*.27
	return p
