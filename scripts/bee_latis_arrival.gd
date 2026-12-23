extends "res://scripts/grand_bee_latis_overlook.gd"
## A real arrival district. The campaign reuses the concept model's building
## kit, never its blocked approach, dummy span or developer teleport.
const WORKERS := preload("res://scripts/bog_reed_bees.gd")
const CHIMES := preload("res://scripts/cloud_berth_chimes.gd")
const FUN_CLOUDS := preload("res://scripts/world/fun_clouds.gd")
const RED := Color("#aa482c")
const CEDAR := Color("#68402d")
const BEE_VIEW := preload("res://scripts/bee_latis_view_access.gd")
const BRIDGE := preload("res://scripts/grand_bee_latis_arrival.gd")
const PATH := preload("res://scripts/bee_latis_path.gd")
const PLAZA := PATH.PLAZA
const BALCONIES := PATH.BALCONIES
var lamps: Array[OmniLight3D] = []
var couriers: Array[Node3D] = []
var wings: Array = []
var clock := 0.0
var glow: DirectionalLight3D
var notes := 0

func _ready() -> void:
	honey_city_finish=true
	_built = _surface()
	_rock = _surface()
	_warm = _surface()
	_fall = _surface()
	_fall.set_uv2(Vector2.ZERO)
	_gate_metal = _surface()
	_lookout()
	grand_arrival_art = true
	_grand_city(true)
	var bridge := BRIDGE.new()
	bridge.name = "ArrivalSpan"
	bridge.joins_plaza = true
	add_child(bridge)
	for i in range(1,7):
		for side: float in [-1,1]:
			var post: Vector3 = bridge._edge(i,side)
			_beam(_built,post,post+Vector3.UP*2.54,0.15,0.15,RED)
			var arm := post+Vector3.UP*2.52
			var tip := arm-Vector3.RIGHT*side*0.48
			_beam(_built,arm,tip,0.12,0.13,CEDAR)
			add_child(HangingLantern.new().build(tip,0.22,false))
	_square()
	_skyline()
	_sealed_galleries.install(self)
	_finish(_rock,"CaveFrameAndIslands",0.94)
	_finish(_built,"TieredEavesAndCarvedHoneycomb",0.78)
	_finish(_gate_metal,"CarvedComb",0.48,0.08)
	_finish(_warm,"HoneyFinialsAndLanterns",0.52,0.38)
	_finish(_fall,"HoneyCascades",0.27,0.56)
	_cloud_sea()
	# Two pairs of worker bees fly between the chime balconies.
	for k in 4:
		var courier := Node3D.new()
		add_child(courier)
		couriers.append(courier)
		courier.scale = Vector3.ONE * 3.7
		wings.append(WORKERS._bee(courier,k%2))
	# Cull the whole district by distance from each camera independently.
	for node in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 154.0
		node.visibility_range_end_margin = 8.0

	# Far backdrop nodes have their own camera-local visibility gate and
	# depth; don't apply the nearby architecture's draw range to them.
	add_to_group(BEE_VIEW.GROUP)
	var massif := preload("res://scripts/bee_latis_massif.gd").new()
	add_child(massif)
	var wrap := preload("res://scripts/bee_latis_cloud_wrap.gd").new()
	wrap.name = "HoneyCloudWrap"
	wrap.layers = BEE_VIEW.MASK
	add_child(wrap)
	add_child(FUN_CLOUDS.new().build(BEE_VIEW.MASK))
	_own_light()
	only_from_inside(self)

func _lookout() -> void:
	_deck(Vector3(0,0,-0.14),Vector2(10,4.38))
	_island(Vector3(0,-0.57,1),Vector2(9.0,10.0),17,8)
	for side: float in [-1,1]:
		_guard(Vector3(side*1.88,0,-2.3),Vector3(side*5,0,-2.3))
		_guard(Vector3(side*5,0,-2.3),Vector3(side*5,0,2))
		_guard(Vector3(side*5,0,2),Vector3(side*2.14,0,2))
		# Eroded cliff sill around the real arch instead of six stacked
		# octagonal drums. The stone never crosses the travel opening.
		for i in 4:
			var x:=side*(5.15+float(i)*1.60)
			var near:=Vector3(x,-1.76,3.8+float(i)*1.40)
			var top:=near+Vector3(side*(.39*sin(i*1.13)),9.8+float(i)*1.59,3.4+float(i)*.36)
			var foot:=_ring(near,Vector2(2.15+float(i)*.27,3.1),8, float(i)*.54)
			var shoulder:=_ring(near.lerp(top,.68),Vector2(1.92+float(i)*.25,2.7),8,float(i)*.54)
			var crown:=_ring(top,Vector2(1.24+float(i)*.21,2.03),8,float(i)*.54)
			var earth:=_honey(Color("#c97c35").darkened(.08+.088*sin(float(i)*2.2+side)),.17)
			_walls(_rock,foot,shoulder,earth,67+i)
			_walls(_rock,shoulder,crown,earth.darkened(.10),79+i)
			_cap(_rock,top+Vector3.UP*.72,crown,earth.lightened(.03))
			HONEY_FINISH.rock_glaze(_fall,[crown,shoulder,foot], 97.0+side*11.0+float(i)*7.0,true)
			honey_glazed_rocks+=1
		_beam(_built,Vector3(side*3.26,0,0),Vector3(side*3.26,6.3,0),0.61,0.56,RED)
		_beam(_built,Vector3(side*3.26,3.67,0),Vector3(side*1.2,5.68,0),0.29,0.32,CEDAR)
		add_child(HangingLantern.new().build(Vector3(side*2.47,4.45,-0.39),0.85,true))
	var base:=_ring(Vector3(0.,5.86,6.05),Vector2(8.5,4.1),9,.33)
	var crown:=_ring(Vector3(.67,12.9,10.23),Vector2(6.7,3.3),9,.33)
	_walls(_rock,base,crown,_honey(Color("#ce8139"),.17),325)
	_cap(_rock,Vector3(-1.,14.4,10.8),crown,_honey(Color("#d69a53"),.17))
	HONEY_FINISH.rock_glaze(_fall,[crown,base],112.0,false)
	honey_glazed_rocks+=1
	_beam(_built,Vector3(-6.6,5.75,0),Vector3(6.6,5.75,0),0.86,0.56,CEDAR)
	_beam(_built,Vector3(-2.45,4.55,1.64),Vector3(2.45,4.55,1.64),0.49,0.62,CEDAR)
	_label("BEE CAVE",Vector3(0,4.52,1.35),true)
	preload("res://scripts/bee_latis_stone_inscription.gd").install(self,Vector3(0,4.55,1.92))

func _deck(at: Vector3, size: Vector2) -> void:
	_solid_box("Plaza",at-Vector3.UP*0.29,Vector3(size.x,0.58,size.y))
	var n := ceili(size.y/0.47)
	for i in n:
		var a := at+Vector3(-size.x*0.5,-0.13,((i+0.5)/n-0.5)*size.y)
		_beam(_built,a,a+Vector3.RIGHT*size.x,size.y/n*0.991,0.26,BRONZE.lightened(0.053+0.059*sin(i*4.22)))
	for side: float in [-1,1]:
		var end := at+Vector3(0,-0.46,side*(size.y*0.5-0.11))
		_beam(_built,end-Vector3.RIGHT*size.x*0.52,end+Vector3.RIGHT*size.x*0.52,0.34,0.47,RED)
		_beam(_warm,end-Vector3.RIGHT*size.x*0.52,end+Vector3.RIGHT*size.x*0.52,0.37,0.068,GOLD)

func _guard(a: Vector3, b: Vector3) -> void:
	var n := ceili(a.distance_to(b)/1.84)
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		_beam(_built,p,p+Vector3.UP*1.34,0.17,0.17,RED)
		_beam(_warm,p+Vector3.UP*.22,p+Vector3.UP*.30,.20,.20,GOLD.darkened(.29))
		_shaft(_warm,p+Vector3.UP*1.32,Vector2.ONE*0.145,0.15,GOLD,0.17)
	for h: float in [0.4,1.12]:
		_beam(_built,a+Vector3.UP*h,b+Vector3.UP*h,0.12,0.12,CEDAR)
	_barrier(a,b)

func _barrier(a: Vector3, b: Vector3) -> void:
	var box := _solid_box("Handrail",(a+b)*0.5+Vector3.UP*0.58,Vector3(0.16,1.25,a.distance_to(b)+0.05))
	box.basis = Basis.looking_at(b-a)

func _bridge(a: Vector3, b: Vector3, half_width: float) -> void:
	var cross := (b-a).cross(Vector3.UP).normalized()*half_width
	var steps := ceili(a.distance_to(b)/0.45)
	var faces := PackedVector3Array()
	var prev := a
	var pegs := a
	for i in range(1,steps+1):
		var t := float(i)/steps
		var d := sin(t*PI)
		var p := a.lerp(b,smoothstep(0.0,1.0,t))
		p.x = lerpf(a.x,b.x,t)
		p.z = lerpf(a.z,b.z,t)
		p.y -= minf(2.32,a.distance_to(b)*0.079)*d*d
		faces.append_array(PackedVector3Array([prev-cross,prev+cross,p-cross,p-cross,prev+cross,p+cross]))
		var plank := (p+prev)*0.5-Vector3.UP*0.107
		_beam(_built,plank-cross*1.09,plank+cross*1.09,prev.distance_to(p)*0.996,0.194,BRONZE.darkened(0.14+0.10*sin(i*2.47)))
		if i%4 == 0 or i == steps:
			for k: float in [-1.0,1.0]:
				var low := pegs+cross*k
				var high := p+cross*k
				_beam(_built,high-Vector3.UP*0.38,high+Vector3.UP*1.3,0.17,0.17,CEDAR)
				_beam(_built,low-Vector3.UP*0.25,high-Vector3.UP*0.25,0.19,0.25,RED)
				for y: float in [0.56,1.17]:
					var bend := (low+high)*0.5+Vector3.UP*(y-0.11)
					_beam(_built,low+Vector3.UP*y,bend,0.072,0.072,LIME)
					_beam(_built,bend,high+Vector3.UP*y,0.072,0.072,LIME)
				_barrier(low,high)
				if i%16 == 8:
					_beam(_built,high,high+Vector3.UP*2.83,0.15,0.15,RED)
					var tip := high+Vector3.UP*2.78-cross.normalized()*k*0.46
					_beam(_built,high+Vector3.UP*2.78,tip,0.13,0.14,BRONZE)
					add_child(HangingLantern.new().build(tip,0.33,false))
			pegs = p
		prev = p
	var body := StaticBody3D.new()
	body.name = "SuspensionBridge"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)

func _square() -> void:
	# Dot's bridge hands over at x=2.44. Leave that mouth open and
	# put continuous barriers on the remainder of the cliff edge.
	_deck(PLAZA,Vector2(20,5.36))
	_guard(PLAZA+Vector3(-10,0,-2.55),PLAZA+Vector3(10,0,-2.55))
	_guard(PLAZA+Vector3(-10,0,2.53),PLAZA+Vector3(0.07,0,2.53))
	_guard(PLAZA+Vector3(4.81,0,2.53),PLAZA+Vector3(10,0,2.53))
	for side: float in [-1,1]:
		for sign_: float in [-1,1]:
			_guard(PLAZA+Vector3(side*10,0,sign_*2.55),PLAZA+Vector3(side*10,0,sign_*1.62))
		var court: Vector3 = BALCONIES[0 if side < 0 else 1]
		_bridge(PLAZA+Vector3(side*10,0,0),court-Vector3.RIGHT*side*4,1.62)
		_island(court-Vector3.UP*0.67,Vector2(7.6,7.72),11.5,4)
		_deck(court,Vector2(8,8))
		for k: float in [-1,1]:
			_guard(court+Vector3(-4,0,k*4),court+Vector3(4,0,k*4))
			_guard(court+Vector3(-side*4,0,k*4),court+Vector3(-side*4,0,k*1.62))
		if side < 0:                                        # (open in the middle: that's where the clouds start)
			_guard(court+Vector3(-4,0,4),court+Vector3(-4,0,1.4))
			_guard(court+Vector3(-4,0,-1.4),court+Vector3(-4,0,-4))
		else:
			_guard(court+Vector3(4,0,4),court+Vector3(4,0,-4))
		_canopy(court)
		_chime(court,1 if side < 0 else 2)

	_chime(PLAZA,0)

func _canopy(p: Vector3) -> void:
	for x: float in [-2.65,2.65]:
		for z: float in [-2.65,2.65]:
			var at := p+Vector3(x,0,z)
			_beam(_built,at,at+Vector3.UP*4.27,0.26,0.26,RED)
			_solid_box("Pillar",at+Vector3.UP*2.11,Vector3(0.27,4.22,0.27))
			_shaft(_warm,at+Vector3.UP*0.22,Vector2.ONE*0.27,0.13,GOLD)
			add_child(HangingLantern.new().build(at+Vector3(-signf(x)*0.56,3.86,0),0.49,false))
		_beam(_built,p+Vector3(x,3.97,-3.23),p+Vector3(x,3.97,3.23),0.29,0.34,CEDAR)
	_roof(p+Vector3.UP*3.92,4.78,2.12)
	_roof(p+Vector3.UP*5.38,2.94,1.8)
	_shaft(_warm,p+Vector3.UP*6.6,Vector2.ONE*0.49,2.2,GOLD,0.07)

func _skyline() -> void:
	# A high outer ring, offset so the central palace keeps the lead.
	for row: Vector3 in [Vector3(-42,2,-76),Vector3(37,4,-82),Vector3(-23,8,-97),Vector3(13,10,-103)]:
		_island(row,Vector2(7.4,6.6),13.5,int(row.x))
		_pagoda(row,3.48,5 if row.x > 0 else 6,12)
		_falling(row+Vector3(1.1,-0.03,4.8),1.17,26.0,3)
	_span(Vector3(-37,2,-77),Vector3(-27,8,-93),37)
	_span(Vector3(32,4,-83),Vector3(18,10,-100),38)
	for p: Vector3 in [Vector3(-5.25,-6.22,-35.7),Vector3(8.05,-6.31,-36.75)]:
		_shaft(_rock,p-Vector3.UP*1.02,Vector2(2.14,1.62),0.83,STONE,1.13,10)
		_shaft(_fall,p-Vector3.UP*0.19,Vector2(1.82,1.52),0.22,GOLD,0.96,10)
		var bowl := p+Vector3(0,-18.1,1)
		var rock_rings := _island(bowl,Vector2(4.26,3.82),6.3,6,true)
		const HONEY := preload("res://scripts/bee_latis_honey_cascade.gd")
		HONEY.catch_pool(_fall,bowl,rock_rings[0])
		_wax_bowl_apron(rock_rings)
		HONEY.overflow(_fall,bowl,rock_rings)

func _wax_bowl_apron(rings: Array[PackedVector3Array]) -> void:
	# Real shallow cup-shaped wax cells on the outer stone, like a
	# comb skirt under the overflowing rim. No meshes cross the pool.
	for i in 5:
		var u := 3.38-float(i)*.40
		var p := HONEY_FINISH._face(rings[0],rings[1],u,.63+.08*cos(i*1.63))
		p.z += .071
		_wax_cell(p,.26,.098,75+i*19)


## Honey light from the front left, on the city and nothing else: the sun it has is painted (shaders/bee_sky.gdshaderinc).
func _own_light() -> void:
	glow = DirectionalLight3D.new()
	glow.name = "HoneyLight"
	glow.light_color = Color(1.0,0.83,0.56)
	glow.light_energy = 0.9
	glow.light_specular = 0.25
	glow.shadow_enabled = false
	glow.light_cull_mask = BEE_VIEW.MASK
	glow.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	glow.look_at_from_position(Vector3(-0.66,0.52,0.54),Vector3.ZERO)
	add_child(glow)

## Nobody sees any of it from outside: it's all on the layer only the cameras of whoever came in by the gate have (bee_latis_view_access.gd).
## And while nobody's in, it isn't drawn at all: no shadows on the mountain, no lamplight, no work.
static func only_from_inside(node: Node) -> void:
	if node is GeometryInstance3D:
		node.layers = BEE_VIEW.MASK
	for child in node.get_children():
		only_from_inside(child)

## The clouds it stands over, and the ones to bounce about on: scripts/world/fun_clouds.gd.
func _cloud_sea() -> void:
	var sea := FUN_CLOUDS.sea()
	sea.name = "CloudSea"
	add_child(sea)

func _label(title: String, at: Vector3, inward: bool) -> void:
	var sign_ := Label3D.new()
	sign_.text = title
	sign_.position = at
	sign_.pixel_size = 0.006
	sign_.font_size = 35
	sign_.rotation.y = PI if inward else 0.0
	sign_.modulate = Color("#ffe7ad")
	sign_.outline_size = 8
	add_child(sign_)

func _chime(p: Vector3, index: int) -> void:
	var post := p+Vector3(-0.81,0,-1.78)
	CHIMES.attach(self,post,index)
	var lamp := OmniLight3D.new()
	lamp.position = post+Vector3(0.81,2.65,0.37)
	lamp.light_color = Color("#ffbd59")
	lamp.omni_range = 6.1
	lamp.light_energy = 0.2
	add_child(lamp)
	lamps.append(lamp)
	var sensor := Area3D.new()
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.86
	col.shape = sphere
	sensor.add_child(col)
	sensor.position = p+Vector3.UP*0.79
	sensor.body_entered.connect(_ring_note.bind(index,lamp))
	add_child(sensor)

func _ring_note(body: Node, index: int, lamp: OmniLight3D) -> void:
	if not body.is_in_group("pet") or (notes & (1<<index)) != 0:
		return
	notes |= 1<<index
	lamp.light_energy = 3.65
	Sfx.play("bell",lamp.global_position,-6.0,[1.0,1.25,1.5][index])
	if notes == 7:
		var tune := create_tween()
		for pitch: float in [1.0,1.25,1.5,2.0]:
			tune.tween_interval(0.24)
			tune.tween_callback(Sfx.play.bind("bell",lamp.global_position,-8.0,pitch))

func _process(dt: float) -> void:
	clock = fmod(clock+dt,360.0)
	var who := get_tree().get_nodes_in_group("pet")
	var anybody := who.is_empty()
	for p in who:
		anybody = BEE_VIEW.came_in(self,p) or anybody
	visible = anybody
	if is_instance_valid(glow):
		var game := get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
		var dusk: float = game.day._last_glass if game != null and game.get("day") != null else 0.0
		glow.light_energy = lerpf(0.9,0.12,clampf(dusk,0.0,1.0))
	for k in couriers.size():
		var phase := clock*TAU/18.0+k*PI*0.5
		var bee := couriers[k]
		bee.position = PLAZA+Vector3(23.5*sin(phase),4.5+1.3*sin(phase*3),2.1*cos(phase)+0.44)
		bee.rotation.y = atan2(-23.5*cos(phase),2.1*sin(phase))
		for i in 2:
			wings[k][i].rotation.z = (1.0 if i == 0 else -1.0)*0.72*sin(clock*TAU*14+k)
