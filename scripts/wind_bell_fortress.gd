extends Node3D

const BLOCK_COLOR := preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const BLOCK_RELIEF := preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const MORTAR_COLOR := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const MORTAR_RELIEF := preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const WOOL_COLOR := preload("res://assets/shared/world_detail/wool_016_color.webp")
const WOOL_RELIEF := preload("res://assets/shared/world_detail/wool_016_normal.webp")
const WOOL_ROUGHNESS := preload("res://assets/shared/world_detail/wool_016_roughness.webp")
const SNOW_COLOR := preload("res://assets/shared/world_detail/snow_04_color.webp")
const SNOW_RELIEF := preload("res://assets/shared/world_detail/snow_04_normal.webp")
const QUIET_TERRACE := preload("res://scripts/carl_quiet_terrace.gd")
const CENTER := Vector3(-72.0, 79.0, -486.0)
# x, z, y altitude. This is a turn off the existing climb, not a replacement.
# Skirt the west/downhill side of Lantern Pass's last raised cliff
# foundation and its stair. The old chord passed through the stone footing.
const TRAIL := [Vector3(-108.0,-430.24,71.52), Vector3(-109.8,-435.4,72.0),
	Vector3(-111.0,-441.8,73.1), Vector3(-108.0,-446.8,73.7),
	Vector3(-102.0,-447.9,74.2), Vector3(-93.0,-449.0,74.9), Vector3(-85, -461, 77.7), Vector3(-76, -470, 79.0),
	Vector3(-72,-476,79.0), Vector3(-72,-478.65,79.0),
	Vector3(-72.65,-480.6,79.0), Vector3(-72.85,-483,79.0)]
const EAST_LANE := [Vector2(4.7,1.9), Vector2(11.5,1.7), Vector2(16.9,2.62), Vector2(22.1,1.45), Vector2(26.8,0.55), Vector2(30.3,1.3), Vector2(34.0,1.1)]
# Plans follow the individual benches, with different shoreline-like frontages.
# location, width, depth, storeys, tile, angle, bench height, bench radii.
const HOMES := [
	[Vector2(16.4,-8.4),4.5,4.0,2,"grey",-15.0,81.15,5.1,4.0],
	[Vector2(24.3,-12.4),5.6,4.4,2,"green",17.0,83.8,5.1,4.3],
	[Vector2(34.4,-10.1),5.0,4.6,1,"grey",-24.0,82.05,5.2,4.9],
	[Vector2(34.2,12.5),7.7,5.0,2,"grey",157.0,73.5,6.6,5.45],
	[Vector2(20.0,11.3),5.4,4.2,1,"red",-150.0,76.2,5.2,4.85],
]
const UPPER_LANE := [Vector2(18.4,1.52),Vector2(19.8,-3.8),Vector2(22.0,-6.4),Vector2(26.5,-7.5),Vector2(32.0,-7.2)]
const LOWER_LANE := [Vector2(23.1,1.4),Vector2(24.4,5.4),Vector2(27.8,8.35),Vector2(34.2,8.4)]
# Named homes, jobs and short reversible rounds on the measured terraces.
# Each stop is [fortress-relative XZ, activity, seconds, facing, optional sale].
# The original four locals retain their names and town dialogue.
const COW_FINISH := preload("res://scripts/visual/wind_bell_cow_finish.gd")
const RESIDENTS := [
	{"name":"Bellkeeper Baozi","job":"bellkeeper","height":1.57,"pitch":.81,"line":"We ring the big bell for fog. The little ones are just for gossip.",
		"round":[[Vector2(6.8,.5),"cow_mill",6.,PI],[Vector2(8.1,1.1),"view",3.0,PI/2],[Vector2(6.8,.5),"view",2.0,PI]]},
	{"name":"Auntie Buttercup","job":"dairy farmer","height":1.42,"pitch":1.10,"line":"Wide ramps, warm hay, and no stairs before breakfast.",
		"round":[[Vector2(28.3,7.8),"cow_feed",6.,.55],[Vector2(30.,7.8),"view",1.,PI/2],[Vector2(32.3,8.),"cow_feed",4.,.0],[Vector2(30.,7.8),"view",1.,PI]]},
	{"name":"Moss Hoof","job":"upper miller","height":1.68,"pitch":.74,"line":"I sent the first batch of cloud butter down to Lantern Town.",
		"round":[[Vector2(26.1,-6.9),"cow_mill",5.,PI],[Vector2(28.,-6.2),"view",1.0,-PI/2],[Vector2(31.6,-6.6),"cow_mill",4.0,PI],[Vector2(28.,-6.2),"view",1.0,PI/2]]},
	{"name":"Copper Nose","job":"ridge trader","height":1.46,"pitch":.95,"line":"The little path is steep, but at least it isn’t stairs.",
		"round":[[Vector2(34.,1.8),"sell",13.,PI,"market_bells"],[Vector2(35.5,1.3),"view",3.,PI/2],[Vector2(36.6,1.2),"view",3.0,PI/2],[Vector2(35.5,1.3),"view",1.0,-PI/2]]},
	{"name":"Flour Sack Bo","job":"courtyard miller","height":1.61,"pitch":.83,"line":"A wind from the south means extra flour and a very dusty snout.",
		"round":[[Vector2(-7.4,1.2),"cow_mill",5.,PI],[Vector2(-8.3,2.),"cow_mill",2.,-PI/2],[Vector2(-6.4,3.1),"view",3.,0.],[Vector2(-5.8,2.3),"cow_mill",4.,PI]]},
	{"name":"Juniper Turnip","job":"mill apprentice","height":1.24,"pitch":1.26,"line":"I oil the cogs, not the sail. Learned that the hard way.",
		"round":[[Vector2(18.2,-2.4),"cow_mill",4.,PI],[Vector2(19.,-3.8),"view",2.,PI],[Vector2(20.5,-4.6),"cow_mill",5.,PI],[Vector2(19.,-3.8),"view",1.,0.]]},
	{"name":"Poppy Haybale","job":"feed farmer","height":1.38,"pitch":1.14,"line":"We store the dry feed high, and keep the freshest hay for the calves.",
		"round":[[Vector2(20.2,6.4),"cow_feed",6.,0.],[Vector2(22.5,7.),"view",1.5,PI/2],[Vector2(23.5,8.6),"cow_feed",4.,0.],[Vector2(22.5,7.),"view",1.,PI]]},
	{"name":"Cloud Cream Mei","job":"milk trader","height":1.48,"pitch":1.03,"line":"Fresh milk and cloud butter from our dairy. Copper Nose has the counter.",
		"round":[[Vector2(17.1,4.9),"view",15.,PI],[Vector2(18.2,4.8),"view",3.,PI/2],[Vector2(16.2,5.3),"view",3.,-PI/2]]},
	{"name":"Rough Oats Rui","job":"quiet terrace gardener","height":1.44,"pitch":.91,"line":"The snowmelt waters these winter roots. Little gardens, big mountains.",
		"round":[[Vector2(-31.5,30.9),"cow_feed",5.,PI],[Vector2(-29.6,30.7),"view",2.,PI/2],[Vector2(-30.5,31.5),"cow_feed",4.,0.]]},
	{"name":"Slatehorn Tala","job":"dairy porter","height":1.70,"pitch":.72,"line":"Dairy crates need a steady hoof. There's no rushing a mountain.",
		"round":[[Vector2(35.8,7.1),"cow_mill",5.,0.],[Vector2(36.6,4.9),"view",4.,PI],[Vector2(35.8,7.1),"cow_feed",3.,0.]]}
]

var casts: Array[Npc] = []
var _population_ready := false
var _population_retry := 0.0
var _wheel: Node3D
var _bell: Node3D
var _clapper: Node3D
var _bell_handle: Node3D
var _bell_reach: Area3D
var _bell_voice: AudioStreamPlayer3D
var _bell_kick := Vector2.ZERO
var _bell_elapsed := 9.0
var _bell_contacts := {}
var _bell_pulls := {}
var _chimes: Array[Node3D] = []
var _clock := 0.0
var _wind_clock := 0.0
var _sound_clock := 8.0
var _resident_clock := 3.0
var _next_line := 0
var _mild_wind := 0.0
var _ring: AudioStreamWAV
var _stone: Material
var _wood: Material
var _red: Material
var _gold: Material
var _snow: Material
var _cloth: Material
var _hay: Material
var _masonry: Material
var _bronze: Material
var _rope: Material
var _stone_blocks:Array[Transform3D]

static func route_sample(x: float, z: float) -> Vector2:
	var p := Vector2(x,z)
	var best := INF
	var y := 0.0
	for i in TRAIL.size()-1:
		var u: Vector3 = TRAIL[i]; var v: Vector3 = TRAIL[i+1]
		var a := Vector2(u.x,u.y); var b := Vector2(v.x,v.y)
		var t := clampf((p-a).dot(b-a) / (b-a).length_squared(),0.0,1.0)
		var d := p.distance_to(a.lerp(b,t))
		if d < best:
			best = d
			y = lerpf(u.z,v.z,t)
	return Vector2(best,y)

static func _lane_offset(p: Vector2, path: Array) -> float:
	var best:=INF
	for i in path.size()-1:
		best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[i],path[i+1])))
	return best

static func _shelf(x:float,z:float,p:Vector2,rx:float,rz:float,soft:float)->float:
	return 1.0-smoothstep(1.0,1.0+soft,Vector2((x-p.x)/rx,(z-p.y)/rz).length())

static func grade(x: float, z: float, h: float) -> float:
	if x < -124.0 or x > -22.0 or z < -513.0 or z > -421.0:
		return h
	var q := Vector2(x-CENTER.x,z-CENTER.z)
	var dx := q.x/1.05
	var dz := q.y/1.08
	var r := Vector2(dx,dz).length()
	# Keep the gate and courtyard floor, but step the rear hall, the upper
	# homes and the lower barn around it rather than flattening the entire spur.
	h = lerpf(h,CENTER.y,1.0-smoothstep(16.0,23.0,r))
	h = lerpf(h,80.9,_shelf(q.x,q.y,Vector2(-6.1,-7.1),5.5,5.2,0.40))
	# Preserve bedding beneath the houses, but give each home its own altitude.
	# The foothill gutters between these ledges stay connected to terrain.
	h = lerpf(h,81.45,_shelf(q.x,q.y,Vector2(26.4,-8.0),12.1,5.1,0.66))
	h = lerpf(h,74.05,_shelf(q.x,q.y,Vector2(27.4,10.1),12.2,5.6,0.72))
	for spec in HOMES:
		h=lerpf(h,spec[6],_shelf(q.x,q.y,spec[0],spec[7],spec[8],0.43))
	# Fold two irregular shale noses below the exposed approach wall.
	var nose:=_shelf(q.x,q.y,Vector2(-9.3,11.5),5.8,4.3,1.16)
	var shoulder:=_shelf(q.x,q.y,Vector2(6.8,11.8),4.4,3.1,1.25)
	h=lerpf(h,78.05,nose*0.79)
	h=lerpf(h,77.25,shoulder*0.71)
	var east:=minf(_lane_offset(q,EAST_LANE), q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2(30.0,1.3),Vector2(39.0,1.1))))
	var upper:=_lane_offset(q,UPPER_LANE)
	var lower:=_lane_offset(q,LOWER_LANE)
	h=lerpf(h,79.0-3.8*smoothstep(10.5,35.0,q.x),1.0-smoothstep(3.1,5.6,east))
	h=lerpf(h,78.7+3.1*(1.0-smoothstep(-7.4,1.6,q.y)),1.0-smoothstep(2.1,4.0,upper))
	h=lerpf(h,77.5-3.55*smoothstep(1.4,8.5,q.y),1.0-smoothstep(2.15,4.1,lower))
	var tr := route_sample(x,z)
	return QUIET_TERRACE.grade(x,z,lerpf(h,tr.y,1.0-smoothstep(3.7,9.5,tr.x)))

static func clear(x: float,z: float) -> bool:
	if QUIET_TERRACE.clear(x,z):
		return true
	if x < -119 or x > -25 or z > -424 or z < -507:
		return false
	var q:=Vector2(x-CENTER.x,z-CENTER.z)
	return q.length()<19.0 or (q.x>11.0 and q.x<42.0 and absf(q.y)<16.0) or route_sample(x,z).x<3.7

static func path_ink(x: float,z: float) -> float:
	if x < -117 or x > -32 or z > -425 or z < -503:
		return 0.0
	var q:=Vector2(x-CENTER.x,z-CENTER.z)
	var lanes:=minf(_lane_offset(q,EAST_LANE),minf(_lane_offset(q,UPPER_LANE),_lane_offset(q,LOWER_LANE)))
	return maxf(QUIET_TERRACE.path_ink(x,z),maxf(0.70*(1.0-smoothstep(1.85,3.2,minf(lanes,route_sample(x,z).x))),
		0.44*(1.0-smoothstep(8.0,13.0,q.length()))))

func build(high: Node3D) -> Node3D:
	name = "WindBellFortress"
	position = CENTER
	_stone = Mats.stone()
	_wood = Mats.dark_wood()
	_gold = Mats.gold()
	_red = Mats.lacquer()
	_snow = _surface(SNOW_COLOR,SNOW_RELIEF,Color("#e4ebf2"),.91,.53,1.45)
	_cloth = _surface(WOOL_COLOR,WOOL_RELIEF,Color("#c3ae88"),.94,.82,3.4,false)
	_cloth.roughness_texture=WOOL_ROUGHNESS
	_hay = _finish(Color("#94703d"),0.95)
	_masonry=_surface(MORTAR_COLOR,MORTAR_RELIEF,Color("#9e9385"),.95,.53,.78)
	var cast_bronze:=StandardMaterial3D.new()
	cast_bronze.albedo_color=Color("#a87f44"); cast_bronze.metallic=0.61; cast_bronze.roughness=0.42
	_bronze=cast_bronze
	_rope=Mats.fiber_finish(true).duplicate()
	_rope.uv1_triplanar=true
	_rope.uv1_scale=Vector3.ONE*2.7
	_rope.normal_scale=.63
	# Low masonry keeps the courtyard and wide gate usable by the herd.
	# The west wall climbs in short bays to a corner embedded in the rock.
	# The approach and the east gateway continue at their original openings.
	var west_outline:=[Vector3(-3.4,0,8.4),Vector3(-8.7,0,8.0),Vector3(-12.7,0,4.55),
		Vector3(-13.9,0,-1.5),Vector3(-12.1,0,-7.1),Vector3(-8.65,0,-11.35)]
	var crown:=[2.6,2.84,3.13,3.38,3.5]
	for i in west_outline.size()-1:
		_wall(west_outline[i],west_outline[i+1],crown[i])
	_wall(west_outline[-1],Vector3(6.8,0,-10.55),3.36)
	_wall(Vector3(6.8,0,-10.55),Vector3(11.6,0,-7.7),3.16)
	_wall(Vector3(11.6,0,-7.7),Vector3(12,0,-1.9),3.00)
	_wall(Vector3(12,0,5.5),Vector3(11.15,0,7.65),2.94)
	_wall(Vector3(3.4,0,8.4),Vector3(11.15,0,7.65),2.66)
	for corner:Vector2 in [Vector2(-12.7,4.55),Vector2(-12.05,-7.1),Vector2(11.15,7.65),Vector2(11.6,-7.7)]:
		var x:=corner.x
		var z:=corner.y
		_box(self,Vector3(x,1.87,z),Vector3(2.95,3.8,2.95),_masonry,true)
		_box(self,Vector3(x,3.72,z),Vector3(3.41,0.35,3.41),_stone)
		for dx in [-1.34,0,1.34]:
			for dz in [-1.34,0,1.34]:
				if dx==0 and dz==0: continue
				_box(self,Vector3(x+dx,4.13,z+dz),Vector3(0.60,0.59,0.59),_masonry)
				_box(self,Vector3(x+dx,4.46,z+dz),Vector3(0.65,0.10,0.63),_snow)
		for row in 5:
			for j in 3:
				var cx:=x-0.91+j*0.90+(row%2-0.5)*0.23
				_stone_blocks.append(Transform3D(Basis.from_scale(Vector3(0.80,0.55,0.092)),
					Vector3(cx,0.42+row*0.64,z+1.50)))
	var gate := Architecture.paifang(12.0,4.4)
	gate.name = "OpenHoofGate"; gate.position = Vector3(0,0.025,8.5); add_child(gate)
	preload("res://scripts/visual/wind_bell_gate_drift.gd").install(gate)
	_sign(Vector3(0,3.53,9.01),"WIND-BELL FORTRESS",4.5,0.63)
	_sign(Vector3(3.35,1.13,12.9),"CAUTION: LOUD BELLS",2.9,0.56)
	# A broad sheltered barn and loft behind the courtyard, with stock and milk churns outside.
	var home := Architecture.house(9.15,6.6,3,"grey",true,false,true)
	home.name = "GustwatchHall"; home.position = Vector3(-6.0,1.35,-6.7); add_child(home)
	_watch_cupola(Vector3(-6.0,11.71,-6.7))
	for tier in 3:
		var widening:=1.0-float(tier)*0.19
		for i in 7:
			var q:=Vector3(-6.0+(-3.76+1.25*i)*widening,3.99+tier*3.46,-6.70+3.66*widening)
			_bell_mesh(self,q,0.22-0.025*tier)
	_tower(Vector3(5.55,0,-4.16))
	_walk_to_belfry(high)
	_flush_ashlar()
	_hamlet(high)
	_wind_cloth()
	_laced_rock(high)
	for at: Vector3 in [Vector3(-8.8,0,4.1),Vector3(8.4,0,5.45)]:
		_box(self,at+Vector3(0,0.25,0),Vector3(2.7,0.49,1.13),_wood,true)
		_box(self,at+Vector3(0,0.54,0),Vector3(2.44,0.24,0.86),_hay)
		for i in 3:
			var jar := CylinderMesh.new(); jar.top_radius=0.20; jar.bottom_radius=0.25
			jar.height=0.56; jar.radial_segments=8; jar.material=_gold
			var item := MeshInstance3D.new(); item.mesh=jar; item.position=at+Vector3(i*0.50-0.50,0.28,0.92)
			add_child(item)
	# Same ground samples as the walking path; this never adds a second collider.
	_route_mark(high)
	add_child(QUIET_TERRACE.new().build(high))
	get_node("CarlQuietTerrace").position=-CENTER
	# In graphical boots Main yields several frames before Folk is attached.
	# Wait for the actual assembled host instead of a one-shot deferred call.
	return self


func _hamlet(high:Node3D) -> void:
	# Upper row of homes, summer feed terrace and a large low windbreak barn.
	for index in HOMES.size():
		var spec:Array=HOMES[index]
		var q:Vector2=spec[0]
		var azimuth:=deg_to_rad(spec[5])
		var w:float=spec[1]; var d:float=spec[2]
		var low:=INF; var peak:=-INF
		for j in [-1.0,0.0,1.0]:
			for k in [-1.0,0.0,1.0]:
				var local:Vector2=q+Vector2(j*w*0.53,k*d*0.53).rotated(-azimuth)
				var ground:float=maxf(high.ground_y(CENTER.x+local.x,CENTER.z+local.y),
					high.land_face_y(CENTER.x+local.x,CENTER.z+local.y))
				low=minf(low,ground); peak=maxf(peak,ground)
		var here:=Vector3(q.x,peak-CENTER.y-0.13,q.y)
		var house:=_stock_house(w,d,index)
		house.position=here
		house.rotation.y=azimuth
		add_child(house)
		# Build down from the floor to bedrock. The downhill face drops onto
		# stone buttresses, while the uphill side disappears into the ledge.
		var footing:=maxf(0.65,peak-low+0.4)
		var base:=_box(self,here-Vector3.UP*footing*0.48,Vector3(w+0.54,footing,d+0.54),_stone,true)
		base.rotation.y=azimuth
		var front:=Vector2(0,1).rotated(-azimuth)
		for j in [-1.0,1.0]:
			var buttress:=q+Vector2(j*w*0.32,d*0.5+0.30).rotated(-azimuth)
			var at:=_walk_point(high,buttress,-0.22)
			var top_y:=here.y-0.13
			var rise:=top_y-at.y
			if rise<0.63: continue
			for k in 3:
				var shelf:=_box(self,Vector3(at.x,at.y+rise*(k+0.5)/3.0,at.z)
					+Vector3(front.x,0,front.y)*(2-k)*0.14,
					Vector3(0.98-k*0.13,rise/3.0,1.29-k*0.21),_stone)
				shelf.rotation.y=azimuth
		var door:=q+front*(d*0.5+0.68)
		var landing:=Vector3(door.x,here.y+0.20,door.y)
		var sill:=_box(self,landing,Vector3(1.70,0.28,0.91),_wood)
		sill.rotation.y=azimuth
		# Short treads up each threshold. The top two houses' terrain has rocky
		# dips, so sample the exact slope past their sill rather than floating.
		var foot:=door+front*1.62
		var toe:=_walk_point(high,foot,0.035)
		var stair:=landing-toe
		# Exposed risers are a braced stair/ladder, not floating treads.
		var across:=Vector3(front.y,0,-front.x)*0.61
		for side in [-1.0,1.0]:
			var brace:Vector3=across*side-Vector3.UP*0.15
			if absf(stair.y)>1.2:
				_beam(self,toe+brace,landing+brace,0.15,_wood)
		for k in 6:
			var t:=float(k+1)/6.0
			var pos:=toe+stair*t
			var tread:=_box(self,pos-Vector3.UP*0.10,Vector3(1.51,0.18,0.38),_wood)
			tread.rotation.y=azimuth
	for at: Vector2 in [Vector2(19.3,7.3),Vector2(26.6,13.6),Vector2(28.2,13.1),Vector2(38.4,6.2)]:
		var y:float=high.ground_y(CENTER.x+at.x,CENTER.z+at.y)-CENTER.y
		_box(self,Vector3(at.x,y+0.22,at.y),Vector3(1.25,0.43,1.01),_hay,true)
	# Protect the exposed end and distinguish boards from the stone retaining piers.
	for i in range(9):
		var q:=Vector2(38.0+i*0.38,-6.7+i*1.72)
		var y:float=high.ground_y(CENTER.x+q.x,CENTER.z+q.y)-CENTER.y
		_box(self,Vector3(q.x,y+0.34,q.y),Vector3(0.45,0.68,0.40),_stone)
	for at: Vector2 in [Vector2(14.5,3.6),Vector2(23.0,-4.9),Vector2(29.0,5.0)]:
		var y:float=high.ground_y(CENTER.x+at.x,CENTER.z+at.y)-CENTER.y
		Kit.place(self,"bell_post",Vector3(at.x,y,at.y),0.3,2.15,"")
	for path in [EAST_LANE,UPPER_LANE,LOWER_LANE]:
		_paint_lane(high,path)

## Cow-folk buildings share a stone-and-oak language, not a common floorplan.
## Static pieces are combined per building/material, retaining independent culling.
const CLOSED_ROOM := preload("res://scripts/visual/closed_room.gd")

func _stock_house(w:float,d:float,index:int)->Node3D:
	const NAMES := ["HoofkeepersCottage","UpperSignalHouse","RidgeWatchHouse","CloudButterDairy","WinterFeedStore"]
	var home:=Node3D.new(); home.name=NAMES[index]
	var batch:Dictionary={}
	var wall:=Mats.snowy(Mats.stone_texture(),0.63,0.22,Color("#a3947d"),false,0.92,0.63)
	var oak:=Mats.snowy(Mats.wood_texture(),0.67,0.3,Color("#896247"),false,0.88,0.42)
	var gallery:=CLOSED_ROOM.new()
	var holes:Array[Rect2]=[]
	var warm:=index in [0,3]
	var roof_kind:="green" if index==1 else "grey"
	var crest:=Mats.snowy(Mats.painted("tiles"),0.76,0.48 if index!=2 else 0.32,
		Color("#658777") if roof_kind=="green" else Color("#767d88"),true,0.74,0.65) if Mats.painted("tiles") else Mats.roof(roof_kind)
	var h:float=[2.62,3.12,2.36,2.83,1.96][index]
	var front:=d*0.5
	# Same footprint and obstacle dimensions as the old building; deck and paths stay unchanged.
	var collider:=StaticBody3D.new(); var shape:=CollisionShape3D.new(); var bounds:=BoxShape3D.new()
	bounds.size=Vector3(w+0.4,6.8 if index in [0,1,3] else 3.6,d+0.4)
	shape.shape=bounds; shape.position.y=bounds.size.y*0.5; collider.add_child(shape); home.add_child(collider)

	_stock_box(batch,_stone,Vector3(0,0.24,0),Vector3(w+0.24,0.43,d+0.28))
	# Framed front stone bands, side pilasters, timber lintel.
	for x in [-w*0.45,w*0.45]:
		for y in 4:
			var depth:=0.40 if y%2==0 else 0.30
			_stock_box(batch,_stone,Vector3(x,(y+0.52)*h*0.247,front-0.025),Vector3(0.57, h*0.217,depth))
	_stock_box(batch,oak,Vector3(0,h-0.09,0),Vector3(w+0.15,0.28,d+0.12))
	var door:float=2.48 if index==3 else (1.88 if index==4 else 1.31)
	var tall:=1.68 if index==4 else 1.91
	_stock_box(batch,_wood,Vector3(0,tall*0.50+0.10,front-0.008),Vector3(door,tall,0.12))
	for k in [-1,1]:
		_stock_box(batch,oak,Vector3(k*(door*0.50+0.09),tall*0.52,front+0.04),Vector3(0.18,tall+0.12,0.24))
		for j in [0.43,1.33]:
			_stock_box(batch,oak,Vector3(k*door*0.24,j,front+0.083),Vector3(door*0.44,0.09,0.09),k*0.22)
		_stock_box(batch,_bronze,Vector3(k*0.16,tall*0.53,front+0.147),Vector3(0.075,0.11,0.07))
	var lintel:=Vector3(0,tall+0.13,front+0.052)
	_stock_box(batch,wall,lintel,Vector3(door+0.40,0.32,0.39))
	for k in [-1.0,1.0]:
		var off:float=k*(w*0.29)
		var wz:=front-0.022
		if index==4:
			_stock_box(batch,_hay,Vector3(off,0.33,front+0.17),Vector3(0.66,0.56,0.51))
		else:
			var wide:=0.76 if warm else 0.56
			var wy:=1.32 if index<3 else 1.49
			var at:=Vector3(off,wy,front-.095)
			holes.append(CLOSED_ROOM.aperture(at,wide,.76))
			gallery.pane(at,wide,.76)
			for side:float in [-1.,1.]:
				_stock_box(batch,_wood,Vector3(off+side*(wide*.5+.042),wy,wz),Vector3(.085,.97,.15))
			for x in [-0.18,0,0.18]:
				_stock_box(batch,oak,Vector3(off+x,wy,wz+0.103),Vector3(0.055,0.79,0.055))
			_stock_box(batch,wall,Vector3(off,wy-0.49,wz+0.10),Vector3(wide+0.23,0.15,0.27))
	# Stepped interlocking timber brackets under the bowed tile eaves.
	for x in [-w*0.39,w*0.39]:
		for j in 3:
			_stock_box(batch,oak,Vector3(x,h-0.43+j*0.12,front+0.035+j*0.099),
				Vector3(0.29+j*0.12,0.13,0.21+j*0.16))
	var rooflift:float=[1.20,1.33,1.08,0.93,0.74][index]
	var roof:=Architecture.roof(w,d,rooflift,0.64 if index==4 else 0.82,0.51,crest)
	_stock_roof(batch,roof,Vector3.UP*h)
	# Two peak-facing watch functions read from below: different cupola heights.
	if index in [1,2]:
		var tower_h:=1.9 if index==1 else 1.21
		var platform:=Vector3(-0.48 if index==1 else 0.37,h+rooflift*0.71,-0.18)
		_stock_box(batch,_wood,platform,Vector3(1.58,0.28,1.44))
		for px in [-0.61,0.61]:
			for pz in [-0.51,0.51]:
				_stock_box(batch,oak,platform+Vector3(px,tower_h*0.5,pz),Vector3(0.16,tower_h,0.17))
		_stock_roof(batch,Architecture.roof(1.52,1.29,0.45,0.33,0.22,crest),platform+Vector3.UP*tower_h)
		_bell_mesh(home,platform+Vector3(0,tower_h-0.24,0),0.34 if index==1 else 0.21)
	# Lower dairy has a broad sling beam, shutters and milk pots, not a second house storey.
	if index==3:
		_stock_box(batch,_wood,Vector3(0,2.32,front+0.40),Vector3(3.72,0.29,0.31))
		for k in [-1.0,1.0]:
			_stock_box(batch,oak,Vector3(k*1.77,1.68,front+0.35),Vector3(0.17,1.26,0.19),k*0.25)
		_stock_box(batch,_wood,Vector3(0,2.61,front+0.21),Vector3(2.32,0.37,0.19))
		var tag:=Label3D.new(); tag.text="CLOUD BUTTER"; tag.font_size=29; tag.pixel_size=0.009
		tag.modulate=Color("#ffe2a0"); tag.outline_size=2; tag.position=Vector3(0,2.61,front+0.317); home.add_child(tag)
		var jar:=CylinderMesh.new(); jar.top_radius=0.16; jar.bottom_radius=0.21; jar.radial_segments=8; jar.rings=0; jar.height=0.53
		for x in [-1.95,-2.47,-2.93]:
			_stock_mesh(batch,jar,0,_bronze,Transform3D(Basis.IDENTITY,Vector3(x,0.32,front+0.31)))
	# A broad, shallow upper loft only on the cottage.
	if index==0:
		var loft_y:=h+0.54
		var center:=Vector3(-.43,loft_y,.42)
		var size:=Vector3(1.90,1.11,1.61)
		var at:=Vector3(-.43,loft_y,1.193)
		var opening:Array[Rect2]=[CLOSED_ROOM.aperture(at,.72,.53)]
		for part:AABB in CLOSED_ROOM.shell(center,size,opening):
			_stock_box(batch,oak,part.get_center(),part.size)
		gallery.pane(at,.72,.53)
		gallery.furnish(center,size,0)
		_stock_box(batch,_wood,Vector3(-0.43,loft_y,1.285),Vector3(0.075,0.56,0.066))
		_stock_roof(batch,Architecture.roof(1.82,1.60,0.44,0.31,0.20,crest),Vector3(-0.43,loft_y+0.63,0.42))
	var mid:=Vector3(0.,h*.5,0.)
	var size:=Vector3(w-.12,h,d-.12)
	for part:AABB in CLOSED_ROOM.shell(mid,size,holes):
		_stock_box(batch,wall,part.get_center(),part.size)
	_stock_emit(home,batch)
	if index!=4:
		gallery.furnish(mid,size,1 if warm else 2)
		gallery.install(home)
	return home

func _stock_box(batch:Dictionary,mat:Material,at:Vector3,size:Vector3,lean:=0.0)->void:
	var cube:=BoxMesh.new(); cube.size=size
	_stock_mesh(batch,cube,0,mat,Transform3D(Basis(Vector3.FORWARD,lean),at))

func _stock_roof(batch:Dictionary,roof:Node3D,at:Vector3)->void:
	for piece in roof.get_children():
		if not piece is MeshInstance3D: continue
		for i in piece.mesh.get_surface_count():
			var mat:Material=piece.material_override if piece.material_override else piece.mesh.surface_get_material(i)
			_stock_mesh(batch,piece.mesh,i,mat,Transform3D(Basis.IDENTITY,at)*piece.transform)
	roof.free()

func _stock_mesh(batch:Dictionary,mesh:Mesh,surface:int,mat:Material,xform:Transform3D)->void:
	var st:SurfaceTool
	if batch.has(mat):
		st=batch[mat]
	else:
		st=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); batch[mat]=st
	st.append_from(mesh,surface,xform)

func _stock_emit(home:Node3D,batch:Dictionary)->void:
	var stock:=ArrayMesh.new()
	for mat in batch:
		var st:SurfaceTool=batch[mat]
		st.commit(stock)
	var built:=MeshInstance3D.new(); built.name="BatchedStoneAndOak"; built.mesh=stock; home.add_child(built)

## One low-density cloth mesh for the entire settlement. UV.y pins the
## upper edge; horizontal wind and ripples only move the free hem.
func _wind_cloth()->void:
	var scene:=SurfaceTool.new(); scene.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cords:Dictionary={}
	const DYES:=[Color("#ab342b"),Color("#dac195"),Color("#946c33"),Color("#406457"),Color("#762e39")]
	# Bunting arcs between stockade posts, leaving the lane open well below it.
	for line in [[Vector3(-10.5,4.28,8.15),Vector3(-3.2,4.80,8.71)],
			[Vector3(3.1,4.77,8.71),Vector3(10.65,4.28,7.84)],
			[Vector3(3.3,3.47,-1.13),Vector3(7.99,3.62,-1.13)]]:
		var a:Vector3=line[0]; var b:Vector3=line[1]
		var tilt:=atan2(-(b.z-a.z),b.x-a.x)
		var count:=int(a.distance_to(b)/0.73)
		var previous:=a
		for k in count:
			var t:=float(k+1)/count
			var anchor:=a.lerp(b,t)-Vector3.UP*(sin(t*PI)*0.38)
			var cord:=BoxMesh.new(); cord.size=Vector3(0.043,0.043,previous.distance_to(anchor))
			_stock_mesh(cords,cord,0,_rope,Transform3D(Basis.looking_at((anchor-previous).normalized(),Vector3.UP),(anchor+previous)*0.5))
			var knot:=previous.lerp(anchor,0.45)
			_cloth_panel(scene,Transform3D(Basis(Vector3.UP,tilt),knot),0.38,0.57,DYES[k%DYES.size()],0.92)
			previous=anchor
	# Long guild strips hang from the gate posts; dairy leaves pinned cloths out on an upper rail.
	for side in [-1.0,1.0]:
		_cloth_panel(scene,Transform3D(Basis.IDENTITY,Vector3(side*2.30,3.19,8.98)),
			0.54,1.6,DYES[0 if side<0 else 4],0.29)
	var dairy:=get_node_or_null("CloudButterDairy") as Node3D
	if dairy:
		for k in 5:
			var local:=Vector3(-1.28+float(k)*0.64,2.14,2.96)
			_cloth_panel(scene,dairy.transform*Transform3D(Basis.IDENTITY,local),0.49,0.74+(k%2)*0.36,
				DYES[1] if k%2==1 else DYES[0],0.11)
	var rope_frame:=Node3D.new(); rope_frame.name="PennantCords"; add_child(rope_frame)
	_stock_emit(rope_frame,cords)
	var cloth_:=MeshInstance3D.new()
	cloth_.name="WorkingSpurCloth"
	scene.generate_normals()
	scene.generate_tangents()
	cloth_.mesh=scene.commit()
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
global uniform vec3 wind;
uniform sampler2D cloth_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_rough : filter_linear_mipmap, repeat_enable;
void vertex(){
	float hang=UV.y;
	float phase=VERTEX.x*2.0+VERTEX.z*0.7;
	vec3 w=(inverse(MODEL_MATRIX)*vec4(wind,0.0)).xyz;
	vec3 flutter=vec3(w.x*0.034,0.0,w.z*0.04+sin(TIME*3.8+phase-hang*1.8)*0.15);
	VERTEX+=clamp(flutter,vec3(-0.37),vec3(0.37))*hang;
	VERTEX.y+=min(length(wind)*0.035,0.21)*hang;
}
void fragment(){
	float seam=smoothstep(0.025,0.075,min(UV.x,1.0-UV.x));
	vec2 weave_uv=UV*vec2(2.0,3.4);
	vec3 dyed_wool=COLOR.rgb*mix(vec3(.54),texture(cloth_color,weave_uv).rgb,.66)*1.43;
	float border=1.0-smoothstep(0.063,0.13,abs(UV.y-0.80));
	ALBEDO=mix(dyed_wool,vec3(0.71,0.41,0.14),border*0.36)*mix(0.68,1.0,seam);
	NORMAL_MAP=texture(cloth_relief,weave_uv).rgb;
	NORMAL_MAP_DEPTH=.83;
	ROUGHNESS=mix(.78,1.0,texture(cloth_rough,weave_uv).r);
}
"""
	var mat:=ShaderMaterial.new(); mat.shader=shader
	mat.set_shader_parameter("cloth_color",WOOL_COLOR)
	mat.set_shader_parameter("cloth_relief",WOOL_RELIEF)
	mat.set_shader_parameter("cloth_rough",WOOL_ROUGHNESS)
	cloth_.material_override=mat
	cloth_.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth_.extra_cull_margin=0.5
	add_child(cloth_)

static func _cloth_panel(st:SurfaceTool,tf:Transform3D,w:float,h:float,dye:Color,taper:float)->void:
	for row in 5:
		for col in 4:
			for v in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1)]:
				var u:=float(col+v.x)*0.25
				var t:=float(row+v.y)*0.2
				var side:=u-0.5
				st.set_color(dye)
				st.set_uv(Vector2(u,t))
				st.add_vertex(tf*Vector3(side*w*(1.0-t*taper),-t*h,sin(u*TAU)*0.021*t))

func _laced_rock(high:Node3D)->void:
	# Faceted slate fragments on the outer edge, not dressed stone blocks or a
	# second mountain. One static batch; leave the approach and walkways clear.
	var mesh:=SurfaceTool.new(); mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new(); rng.seed=2970
	for i in 46:
		var q:Vector2
		if i<22:
			q=Vector2(rng.randf_range(-15.1,-7.7),rng.randf_range(4.5,12.8))
		elif i<34:
			q=Vector2(rng.randf_range(-15.9,-13.5),rng.randf_range(-14.4,-4.1))
		else:
			q=Vector2(rng.randf_range(15.0,36.9),rng.randf_range(15.5,19.9))
		var p:=_walk_point(high,q,-0.32)
		var rad:=rng.randf_range(0.40,1.42)
		var y:=rng.randf_range(0.38,1.21)
		var ring:Array[Vector3]=[]
		var cap:Array[Vector3]=[]
		for j in 5:
			var theta:=TAU*j/5.0+1.8
			var s:=rad*rng.randf_range(0.71,1.13)
			var v:=Vector2(cos(theta)*s,sin(theta)*s*0.73)
			ring.append(p+Vector3(v.x,-0.38,v.y))
			cap.append(p+Vector3(v.x*0.68+0.26,y+rng.randf_range(-0.15,0.16),v.y*0.67-0.11))
		var top:=p+Vector3(0.26,y*1.19,-0.14)
		for j in 5:
			var k: int=(j+1)%5
			for v in [ring[j],ring[k],cap[j],cap[j],ring[k],cap[k],cap[j],cap[k],top]:
				mesh.set_uv(Vector2(v.x,v.z)*0.18)
				mesh.add_vertex(v)
	mesh.generate_normals()
	var scree:=MeshInstance3D.new(); scree.name="FortressBedrockShale"
	scree.mesh=mesh.commit(); scree.material_override=_stone
	add_child(scree)

func _walk_point(high:Node3D, q:Vector2, lift:float) -> Vector3:
	var x := CENTER.x+q.x; var z := CENTER.z+q.y
	var h:float=maxf(high.ground_y(x,z),high.land_face_y(x,z))
	return Vector3(q.x,h-CENTER.y+lift,q.y)

func _paint_lane(high:Node3D, path:Array) -> void:
	# Tight samples across each board keep the deck above the real rock
	# triangles. A second continuous surface provides actual boardwalk footing
	# while the tight dark seams between boards remain purely visual.
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var collider:=SurfaceTool.new(); collider.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body:=StaticBody3D.new()
	body.name="TimberDeckFooting"
	for j in path.size()-1:
		var a:Vector2=path[j]; var b:Vector2=path[j+1]
		var axis:Vector2=(b-a).normalized()
		var side:=Vector2(-axis.y,axis.x)
		var n:=ceili(a.distance_to(b)/0.49)
		var depth:=a.distance_to(b)/n
		for k in n:
			var t:=float(k)/n
			var p:=a.lerp(b,t)
			var w:=1.63+0.11*sin(float(k)*1.37+float(j)*2.8)
			for kx in 8:
				for ix in [0,2,1,1,2,3]:
					var v:=float(floori(float(ix)*0.5))
					var offset:=v*(depth-0.016)+0.008
					var flank:=float(kx+ix%2)/4.0-1.0
					var q:=p+axis*offset+side*w*flank
					st.set_uv(Vector2((flank+1.0)*0.48,v*0.66+float(k%7)*0.16))
					st.add_vertex(_walk_point(high,q,0.19))
					var cq:=p+axis*(v*depth)+side*w*flank
					collider.add_vertex(_walk_point(high,cq,0.19))

		# Dark stringers follow either side below the deck. Perimeter segments
		# have rail posts, but branches keep their crossings wide and open.
		for sign_ in [-1.0,1.0]:
			var q0:=_walk_point(high,a+side*float(sign_)*1.57,-0.015)
			var q1:=_walk_point(high,b+side*float(sign_)*1.57,-0.015)
			_beam(self,q0,q1,0.17,_wood)
		if j>=1:
			var q0:=a+side*1.76
			var q1:=b+side*1.76
			var start:=_walk_point(high,q0,0.88)
			var end:=_walk_point(high,q1,0.88)
			for span in _lane_guard_ranges(path,q0,q1):
				_lane_guard(body,start.lerp(end,span.x),start.lerp(end,span.y))
	st.generate_normals()
	var lane:=MeshInstance3D.new()
	lane.name="RaisedTimberWalk"
	lane.mesh=st.commit(); lane.material_override=Mats.wood()
	lane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lane)
	var shape:=CollisionShape3D.new(); shape.shape=collider.commit().create_trimesh_shape()
	body.add_child(shape); add_child(body)

## A branch portal is visible and physically open. Trim the existing visual
## segment wherever an existing connected route needs its full clear width.
static func _lane_guard_ranges(path:Array,a:Vector2,b:Vector2)->Array[Vector2]:
	var spans:Array[Vector2]=[]
	var metres:=a.distance_to(b)
	var steps:=maxi(1,ceili(metres/.10))
	var opening:float=-1.
	for i in steps+1:
		var t:=float(i)/steps
		var p:=a.lerp(b,t)
		var keep:=true
		for branch in [EAST_LANE,UPPER_LANE,LOWER_LANE]:
			if branch==path: continue
			if _lane_offset(p,branch)<2.21:
				keep=false
				break
		if keep and opening<0.:
			opening=t
		if opening>=0. and (not keep or i==steps):
			var finish:=t if keep else float(i-1)/steps
			if (finish-opening)*metres>=.42:
				spans.append(Vector2(opening,finish))
			opening=-1.
	return spans


func _lane_guard(body:StaticBody3D,a:Vector3,b:Vector3)->void:
	_beam(self,a,b,0.10,_red)
	var sections:=maxi(1,ceili(a.distance_to(b)/2.7))
	for i in sections+1:
		var post:=a.lerp(b,float(i)/sections)
		_box(self,post-Vector3.UP*.45,Vector3(.13,.95,.13),_wood)
	# Shape reaches from feet to the top timber and follows the exact segment
	# slope. No projected endcaps connect across deliberate gaps.
	var across:=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)*.067
	var mid:=(a+b)*.50
	var points:=PackedVector3Array()
	for end in [a,b]:
		for sign_ in [-1.,1.]:
			for y in [-.79,.05]:
				points.append(end-mid+float(sign_)*across+Vector3.UP*float(y))
	var guard:=CollisionShape3D.new()
	guard.name="TimberBoardwalkGuard%d"%body.get_child_count()
	var hull:=ConvexPolygonShape3D.new()
	hull.points=points
	guard.shape=hull
	guard.position=mid
	body.add_child(guard)


static func _beam(parent:Node3D,a:Vector3,b:Vector3,w:float,material_:Material)->void:
	var beam:=_box(parent,(a+b)*0.5,Vector3(w,w,a.distance_to(b)),material_)
	beam.basis=Basis.looking_at((b-a).normalized(),Vector3.UP)

func _route_mark(high: Node3D) -> void:
	var route := SurfaceTool.new(); route.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Keep the existing worn flagstone footprint; intermediate columns
	# hold shoveled-off snow at the edge rather than blanching the hoofway.
	const BANDS := [-1.0, -.78, -.47, 0.0, .47, .78, 1.0]
	var count := 0
	for j in TRAIL.size()-1:
		var a: Vector3=TRAIL[j]; var b: Vector3=TRAIL[j+1]
		var run := Vector2(b.x-a.x,b.y-a.y).normalized()
		var n := ceili(Vector2(b.x-a.x,b.y-a.y).length()/1.05)
		for step in range(0 if j==0 else 1,n+1):
			var p := a.lerp(b,float(step)/n)
			var axis := run
			if step == n and j+2 < TRAIL.size():
				var c: Vector3=TRAIL[j+2]
				axis = (run+Vector2(c.x-b.x,c.y-b.y).normalized()).normalized()
			var side := Vector2(-axis.y,axis.x)
			var width := 1.70-0.17*absf(sin(p.x*.78+p.y*.51))
			for across: float in BANDS:
				var q := Vector2(p.x,p.y)+side*width*across
				var shoulder := smoothstep(.25,1.0,absf(across))
				# Small drifts form on alternating sides instead of two
				# continuous white lines. Only the outermost edge is white.
				var shelter := sin(q.x*.39+q.y*.81)*sin(q.x*.58-q.y*.24)
				shoulder = clampf(shoulder+shelter*.22*sin(PI*shoulder),0.0,1.0)
				route.set_uv(q*0.35)
				route.set_color(Color(shoulder,0,0,1))
				# Sink the last snowy edge through the stock terrain rather
				# than leaving any centimetre-high silhouette along the ribbon.
				var lift := lerpf(.075,-.044,smoothstep(.51,1.0,absf(across)))
				route.add_vertex(Vector3(q.x,high.land_face_y(q.x,q.y)+lift,q.y)-CENTER)
			count+=1
	for j in count-1:
		for band in BANDS.size()-1:
			var i := j*BANDS.size()+band
			var k := i+BANDS.size()
			route.add_index(i); route.add_index(k); route.add_index(i+1)
			route.add_index(i+1); route.add_index(k); route.add_index(k+1)
	route.generate_normals()
	var lane := MeshInstance3D.new()
	lane.name = "HoofwayFlagstones"
	lane.mesh = route.commit()
	lane.material_override = Mats.snow_feathered(Mats.snowy(Mats.stone_texture(),
		.45,.39,Color("#e6ddcf"),false,.92,.69))
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lane)
	var first: Vector3=TRAIL[1]
	var p:=Vector3(first.x-2.4,high.ground_y(first.x-2.4,first.y),first.y)-CENTER
	_box(self,p+Vector3(0,0.8,0),Vector3(0.18,1.6,0.18),_wood)
	_sign(p+Vector3(0,1.64,0.11),"WIND-BELL FORTRESS →",3.2,0.51)

func _population_tick(dt: float) -> void:
	if _population_ready:
		return
	_population_retry -= dt
	if _population_retry > 0.0:
		return
	_population_retry = .25
	var host := get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if not is_instance_valid(host) or not is_instance_valid(host.folk):
		return
	_populate(host)
	_population_ready = true


## Ray onto the real collider (including raised timber lane strips). Never
## place an actor using the analytical terrain height alone, or on scenery.
func _resident_floor(q: Vector2, height: float, excludes: Array[RID]) -> Vector3:
	var x := CENTER.x+q.x
	var z := CENTER.z+q.y
	var land: float = get_parent().land_face_y(x,z)
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x,land+3,z),Vector3(x,land-1.5,z),1,excludes)
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < .72 or absf(hit.position.y-land)>.65:
		return Vector3.INF
	var p: Vector3 = hit.position
	var cap := CapsuleShape3D.new()
	cap.radius = height*.28
	cap.height = height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = cap
	query.transform = Transform3D(Basis.IDENTITY,p+Vector3.UP*(height*.5+.095))
	query.collision_mask = 1
	query.exclude = excludes
	if not space.intersect_shape(query,1).is_empty():
		return Vector3.INF
	return p


func _populate(host: Node) -> void:
	# Preserve Folk.CAST, names, quest actors and their existing ordering.
	# These local extras are named individually, never the playable Carl.
	var excludes: Array[RID] = []
	for n in get_tree().get_nodes_in_group("folk"):
		if n is CollisionObject3D: excludes.append(n.get_rid())
	for n in get_tree().get_nodes_in_group("pet"):
		if n is CollisionObject3D: excludes.append(n.get_rid())
	for look in RESIDENTS.size():
		var entry: Dictionary = RESIDENTS[look]
		if host.folk.by_name.has(entry.name):
			continue
		var round_: Array = []
		for stop: Array in entry.round:
			var p := _resident_floor(stop[0],entry.height,excludes)
			if not p.is_finite():
				push_warning("Wind-Bell skipped unsuitable stop for %s: %s"%[entry.name,stop[0]])
				continue
			var work := stop.duplicate()
			work[0] = p
			round_.append(work)
		if round_.is_empty():
			push_warning("Wind-Bell no walkable resident stop for "+entry.name)
			continue
		var home: Vector3 = round_[0][0]
		var n: Npc = host.folk._add({"name":entry.name,"role":"cowfolk","model":"carl","height":entry.height,
			"at":home,"voice":"carl","pitch":entry.pitch,"speed":.95 + .14*float(look%3),
			"roam":0.0,"vary":false,"face":round_[0][3]})
		# Their physics capsule still contacts landscape, floors and walls.
		# A passerby can never be wedged between an NPC and a narrow railing,
		# and proximity dialogue and trading still work (body bumps deferred).
		n.collision_layer=0
		n.routine=round_
		n.extra["windbell_job"]=entry.job
		n.extra["windbell_line"]=entry.line
		n.extra["routine_reach"]=.46
		n.set_meta("windbell_cow",true)
		n.next_line=INF
		n.on_visual_ready(func(m):
			COW_FINISH.apply(m,look)
			COW_FINISH.attach_job_wear(m,entry.job,look))
		casts.append(n)

func _wall(a:Vector3,b:Vector3,h:float) -> void:
	var run:=b-a
	var wall:=_box(self,(a+b)*0.5+Vector3.UP*h*0.5,Vector3(run.length()+0.1,h,0.76),_masonry,true)
	wall.rotation.y=-atan2(run.z,run.x)
	var t:=run.normalized()
	var side:=Vector3(-t.z,0,t.x)
	for row in ceili(h/0.55):
		var k:=0
		while true:
			var off:=0.45+k*0.92+float(row%2)*0.39
			if off>run.length()-0.4: break
			var span_y:=minf(0.48,h-row*0.55)
			var c:=a+t*off+Vector3.UP*(span_y*0.5+row*0.55)
			var v:=Basis(Vector3.UP,-atan2(run.z,run.x)).scaled(Vector3(0.84,span_y,0.10))
			_stone_blocks.append(Transform3D(v,c+side*0.40))
			_stone_blocks.append(Transform3D(v,c-side*0.40))
			k+=1
	for i in ceili(run.length()/1.24):
		var d:=0.65+1.24*i
		if d>run.length()-0.26: break
		var p:=a+t*d
		var b1:=_box(self,p+Vector3.UP*(h+0.28),Vector3(0.58,0.58,0.87),_stone)
		b1.rotation.y=wall.rotation.y
		var b2:=_box(self,p+Vector3.UP*(h+0.59),Vector3(0.66,0.12,0.95),_snow)
		b2.rotation.y=wall.rotation.y

func _flush_ashlar() -> void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	var cube:=BoxMesh.new(); cube.size=Vector3.ONE
	var mat:=_surface(BLOCK_COLOR,BLOCK_RELIEF,Color("#d6d1c5"),.92,1.0,1.09)
	mat.vertex_color_use_as_albedo=true
	cube.material=mat
	mm.mesh=cube
	mm.instance_count=_stone_blocks.size()
	for i in _stone_blocks.size():
		mm.set_instance_transform(i,_stone_blocks[i])
		var l:=0.78+fposmod(sin(float(i)*51.43)*11.65,0.20)
		mm.set_instance_color(i,Color(l,l*.979,l*.942))
	var inst:=MultiMeshInstance3D.new(); inst.name="HandLaidMasonry"; inst.multimesh=mm
	add_child(inst)

func _watch_cupola(at:Vector3) -> void:
	_box(self,at,Vector3(2.16,0.21,1.96),_red)
	for x in [-0.82,0.82]:
		for z in [-0.66,0.66]:
			_box(self,at+Vector3(x,0.91,z),Vector3(0.14,1.82,0.14),_red)
	var cap:=Architecture.roof(1.98,1.83,0.60,0.46,0.41,Mats.roof("grey"))
	cap.position=at+Vector3.UP*1.81; add_child(cap)
	_bell_mesh(self,at+Vector3(0,1.24,0),0.28)
	var mastpos:=at+Vector3(0,2.25,0)
	_box(self,mastpos+Vector3.UP*0.56,Vector3(0.07,1.19,0.07),_wood)
	for i in 5:
		_box(self,mastpos+Vector3(0.13+i*0.20,1.07-i*0.055,0),Vector3(0.20,0.31-i*0.036,0.11),_red if i%2==0 else _cloth)

func _belfry_rail(body:StaticBody3D,a:Vector3,b:Vector3)->void:
	for y in [0.31,0.85]:
		_beam(self,a+Vector3.UP*y,b+Vector3.UP*y,0.12,_red)
	var n:=maxi(1,ceili(a.distance_to(b)/0.81))
	for i in n+1:
		var p:=a.lerp(b,float(i)/n)
		_box(self,p+Vector3.UP*0.46,Vector3(0.115,0.94,0.115),_red)
	# Follow the precise above-deck span (including grade), without extending
	# either end over a landing or a neighboring walkable approach.
	var across:=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)*.061
	var mid:=(a+b)*.50
	var vertices:=PackedVector3Array()
	for end in [a,b]:
		for side in [-1.,1.]:
			for y in [-.08,.915]:
				vertices.append(end-mid+float(side)*across+Vector3.UP*float(y))
	var guard:=CollisionShape3D.new()
	guard.name="BelfryTimberGuard%d"%body.get_child_count()
	var hull:=ConvexPolygonShape3D.new()
	hull.points=vertices
	guard.shape=hull
	guard.position=mid
	body.add_child(guard)

func _tower(at:Vector3) -> void:
	_box(self,at+Vector3.UP*1.75,Vector3(5.0,3.5,4.35),_masonry,true)
	_box(self,at+Vector3.UP*0.52,Vector3(5.27,1.05,4.60),_stone)
	_box(self,at+Vector3.UP*3.58,Vector3(5.22,0.28,4.54),_stone)
	_box(self,at+Vector3.UP*3.72,Vector3(6.56,0.24,5.72),_wood)
	for j in 5:
		for k in 5:
			var dx:float=-1.97+k*0.86+0.33*float(j%2)
			if absf(dx)>2.25: continue
			var h:float=0.51+j*0.61
			_stone_blocks.append(Transform3D(Basis.from_scale(Vector3(0.81,0.51,0.10)),at+Vector3(dx,h,2.205)))
			_stone_blocks.append(Transform3D(Basis.from_scale(Vector3(0.10,0.51,0.81)),at+Vector3(-2.53,h,dx*0.85)))
	_box(self,at+Vector3(0.39,1.16,2.30),Vector3(1.28,2.05,0.14),_wood)
	_box(self,at+Vector3(0.39,2.22,2.36),Vector3(1.47,0.17,0.20),_red)
	_box(self,at+Vector3(0.65,1.09,2.395),Vector3(0.15,0.14,0.08),_bronze)
	for x in [-2.29,2.29]:
		for z in [-1.92,1.92]:
			_box(self,at+Vector3(x,7.15,z),Vector3(0.44,6.64,0.44),_wood)
			for o in [-1.0,1.0]:
				_beam(self,at+Vector3(x,5.30,z),at+Vector3(x+o*0.74,4.01,z),0.22,_wood)
	for z in [-1.92,1.92]:
		_box(self,at+Vector3(0,10.49,z),Vector3(5.64,0.51,0.53),_wood)
	_box(self,at+Vector3(0,10.54,0),Vector3(5.90,0.67,0.65),_wood)
	for x in [-1.79,0.0,1.79]:
		for i in 4:
			_box(self,at+Vector3(x+0.095*float(i-2),10.54,0.33),Vector3(0.05,0.70,0.051),_rope)
	var guards:=StaticBody3D.new()
	guards.name="BelfryPlatformGuards"
	add_child(guards)
	_belfry_rail(guards,at+Vector3(-3.06,3.85,-2.69),at+Vector3(3.06,3.85,-2.69))
	_belfry_rail(guards,at+Vector3(3.09,3.85,-2.69),at+Vector3(3.09,3.85,2.62))
	_belfry_rail(guards,at+Vector3(3.06,3.85,2.64),at+Vector3(0.38,3.85,2.64))
	# The platform finishes to the left of the bell, level with the flight.
	# Stop both red timber and its collider short of the 1.7 m stair mouth.
	_belfry_rail(guards,at+Vector3(-0.35,3.85,2.64),at+Vector3(-1.72,3.85,2.64))
	_bell = Node3D.new(); _bell.name="GreatWindBell"; _bell.position=at+Vector3(0,10.21,0); add_child(_bell)
	_hero_bell(_bell)
	_build_bell_reach(at)
	_sign(at+Vector3(2.29,4.89,2.17),"RING THE BELL",1.13,.25)
	for i in 7:
		var q:=Node3D.new()
		q.position=at+Vector3(-2.62+i*0.865,3.61,2.76); add_child(q)
		_bell_mesh(q,Vector3(0,-0.36,0),0.25+0.025*absf(3-i))
		_chimes.append(q)
	_wheel = Node3D.new(); _wheel.name="WindWheel"
	_wheel.position=at+Vector3(-2.42,10.24,-2.32); add_child(_wheel)
	_box(_wheel,Vector3.ZERO,Vector3(0.75,0.75,0.62),_bronze)
	for i in 7:
		var arm:=Node3D.new(); arm.rotation.z=float(i)*TAU/7.0; _wheel.add_child(arm)
		_beam(arm,Vector3.ZERO,Vector3(0.05,5.45,0),0.17,_wood)
		var cloth_points:=[Vector3(0.09,1.57,0),Vector3(0.72,1.77,0.14),Vector3(1.91,4.79,0.12),Vector3(0.20,5.02,0)]
		var panel:=SurfaceTool.new(); panel.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ix in [0,1,2,0,2,3,2,1,0,3,2,0]:
			panel.add_vertex(cloth_points[ix])
		panel.generate_normals()
		var sail:=MeshInstance3D.new(); sail.mesh=panel.commit(); sail.material_override=_cloth; arm.add_child(sail)
		for k in 4:
			_beam(arm,cloth_points[k],cloth_points[(k+1)%4],0.062,_wood)
		_beam(arm,Vector3(0.12,3.05,0),Vector3(1.25,3.16,0.095),0.07,_wood)
		_beam(arm,Vector3(0,5.20,0),Vector3(-2.28,4.67,0),0.09,_rope)

func _hero_bell(root:Node3D)->void:
	# Revolved hollow bronze shell so the bell lip and clapper read from beneath.
	var rings:=[Vector2(0.18,-0.02),Vector2(0.39,-0.38),Vector2(0.67,-0.50),Vector2(0.94,-0.69),
		Vector2(1.17,-0.99),Vector2(1.31,-1.51),Vector2(1.46,-2.07),Vector2(1.65,-2.43),
		Vector2(1.91,-2.67),Vector2(2.0,-2.83),Vector2(1.97,-2.98),Vector2(1.78,-3.01),
		Vector2(1.64,-2.73),Vector2(1.40,-2.45),Vector2(1.17,-1.59),Vector2(1.04,-0.99),
		Vector2(0.62,-0.63)]
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings.size()-1:
		for j in 40:
			for pair in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
				var r:Vector2=rings[pair.x]
				var a:=float(pair.y)*TAU/40.0
				st.add_vertex(Vector3(cos(a)*r.x,r.y,sin(a)*r.x))
	st.generate_normals()
	var bell:=MeshInstance3D.new(); bell.mesh=st.commit()
	var bronze:StandardMaterial3D=_bronze.duplicate(); bronze.cull_mode=BaseMaterial3D.CULL_DISABLED
	bell.material_override=bronze; root.add_child(bell)
	_clapper=Node3D.new(); _clapper.name="GreatBellClapper"
	root.add_child(_clapper)
	_box(_clapper,Vector3(0,-1.83,0),Vector3(0.16,3.05,0.16),_wood)
	var ball:=SphereMesh.new(); ball.radius=0.29; ball.height=0.55; ball.radial_segments=12; ball.rings=6
	var clapper:=MeshInstance3D.new(); clapper.mesh=ball; clapper.position.y=-3.28; clapper.material_override=_bronze
	_clapper.add_child(clapper)
	# The bronze is high over the deck; either hero can reach its clapper rope.
	_bell_handle=Node3D.new(); _bell_handle.name="GreatBellRopeHandle"
	_bell_handle.position.y=-5.25; _clapper.add_child(_bell_handle)
	var rope_mesh:=MeshInstance3D.new()
	var rope:=CylinderMesh.new(); rope.height=1.8; rope.top_radius=.038
	rope.bottom_radius=.039; rope.radial_segments=8; rope.rings=1; rope.material=_rope
	rope_mesh.mesh=rope; rope_mesh.position.y=-4.35; _clapper.add_child(rope_mesh)
	_beam(_bell_handle,Vector3(-.21,0,0),Vector3(.21,0,0),.115,_wood)
	for x in [-.10,0.,.10]:
		_box(_bell_handle,Vector3(x,0,0),Vector3(.039,.124,.124),_rope)


func _build_bell_reach(at:Vector3)->void:
	# A local, non-solid sensor. No general player collision or move changes.
	_bell_reach=Area3D.new(); _bell_reach.name="GreatBellReach"
	_bell_reach.position=at+Vector3(0,4.93,0)
	_bell_reach.collision_layer=0; _bell_reach.collision_mask=1
	_bell_reach.monitorable=false
	var reach_shape:=CollisionShape3D.new()
	var reach_box:=BoxShape3D.new(); reach_box.size=Vector3(5.4,2.8,5.4)
	reach_shape.shape=reach_box; _bell_reach.add_child(reach_shape); add_child(_bell_reach)
	_bell_voice=AudioStreamPlayer3D.new(); _bell_voice.name="GreatBellVoice"
	_bell_voice.bus="SFX"; _bell_voice.volume_db=-6.0
	_bell_voice.pitch_scale=.78; _bell_voice.unit_size=9.0; _bell_voice.max_distance=68.0
	_bell_voice.max_polyphony=1
	_bell_voice.position=at+Vector3(0,7.30,0); add_child(_bell_voice)


func _physics_process(dt:float)->void:
	_population_tick(dt)
	if not _bell_reach:
		return
	for body in _bell_reach.get_overlapping_bodies():
		var pet:=body as Pet
		if not pet or not pet.controlled or pet.frozen:
			continue
		var offset:=_bell_handle.global_position-pet.global_position
		var flat:=Vector2(offset.x,offset.z)
		# Deck only: the courtyard, stairs and simple walk-throughs cannot ring it.
		if offset.y<-.55 or offset.y>1.72:
			continue
		var id:=pet.get_instance_id()
		if flat.length_squared()<2.56:
			preload("res://scripts/ui/context_interaction_offers.gd").publish(pet,_bell_handle,"Ring the bell","interact")
		if flat.length_squared()<2.56 and pet.power_t-pet.last_interact_t<.15 and _bell_pulls.get(id,-INF)!=pet.last_interact_t:
			_bell_pulls[id]=pet.last_interact_t
			_strike_bell(flat,false)
		var active:=pet.butt>0. or pet.charging>0. or pet.scooting
		var facing:=Vector2(pet.facing.x,pet.facing.z)
		if active and flat.length_squared()<1.65 and (flat.length_squared()<.08 or facing.dot(flat.normalized())>.38) and _bell_contacts.get(id,-INF)!=pet.last_action_t:
			_bell_contacts[id]=pet.last_action_t
			_strike_bell(flat,true)


func _strike_bell(direction:Vector2,hit:bool)->void:
	# A shared cooldown keeps two simultaneous inputs from stacking the sound.
	if _bell_elapsed<2.65:
		return
	var dir:=direction.normalized() if direction.length_squared()>.04 else Vector2(0.,-1.)
	var kick:=.25 if hit else .19
	_bell_kick=Vector2(dir.y,-dir.x)*kick
	_bell_elapsed=0.
	_sound_clock=maxf(_sound_clock,14.)
	if _ring==null:
		_ring=_make_ring()
	_bell_voice.stream=_ring
	_bell_voice.play()


func _walk_to_belfry(high:Node3D)->void:
	# An open flight beside the tower joins the working platform, not the roof.
	# It sits north of the courtyard's through-lane and leaves the gateways intact.
	var ground:float=high.ground_y(CENTER.x+2.43,CENTER.z+5.62)-CENTER.y
	var a:=Vector3(2.43,ground+0.04,5.62)
	var b:=Vector3(2.89,3.86,-1.04)
	var flat:Vector3=(b-a).slide(Vector3.UP)
	var run:=flat.normalized()
	var side:=run.cross(Vector3.UP)
	var n:=23
	for i in n:
		var f0:=float(i)/n; var f1:=float(i+1)/n
		var mid:=a.lerp(b,(f0+f1)*0.5)
		var tread:=_box(self,Vector3(mid.x,lerpf(a.y,b.y,f1)-0.12,mid.z),Vector3(1.73,0.24,flat.length()/n+0.044),_wood)
		tread.basis=Basis.looking_at(run,Vector3.UP)
	# Lay a flush trim board over the small gap between the last visible
	# tread and the platform. The walking surface below remains continuous.
	_box(self,Vector3(3.06,3.77,-1.17),Vector3(1.58,0.14,0.35),_wood)
	var slope:=SurfaceTool.new(); slope.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One connected walking surface across the stair and landing. A separate
	# deck box put a solid vertical lip across the downhill end of the ramp.
	var foot:=a+Vector3.UP*0.03-run*0.12
	var hi:=Vector3(8.83,3.84,-1.30)
	var joint_l:=Vector3(2.27,3.84,-1.30)
	var joint_r:=Vector3(3.79,3.84,-1.30)
	var back_l:=Vector3(2.27,3.84,-7.02)
	var back_mid:=Vector3(3.79,3.84,-7.02)
	var back_r:=Vector3(8.83,3.84,-7.02)
	var foot_l:=foot-side*0.83
	var foot_r:=foot+side*0.83
	for v in [foot_l,joint_l,foot_r,foot_r,joint_l,joint_r,
		joint_l,back_l,joint_r,joint_r,back_l,back_mid,
		joint_r,back_mid,hi,hi,back_mid,back_r]:
		slope.add_vertex(v)
	var body:=StaticBody3D.new(); body.name="BelfryStairFooting"
	var c:=CollisionShape3D.new(); var face:=slope.commit().create_trimesh_shape() as ConcavePolygonShape3D
	face.backface_collision=true
	c.shape=face; body.add_child(c); add_child(body)
	for d in [-1.0,1.0]:
		_belfry_rail(body,a+side*d*0.92,b+side*d*0.92)
		_beam(self,a+side*d*0.91-Vector3.UP*0.19,b+side*d*0.91-Vector3.UP*0.19,0.20,_wood)

func _bell_mesh(parent:Node3D,at:Vector3,scale_:float) -> void:
	# Three low-sided sections, a visible clapper, and a hanging timber peg.
	var pivot:=Node3D.new(); pivot.position=at; parent.add_child(pivot)
	for ring in [[0.28,0.57,0.70,0.0],[0.57,0.76,0.22,-0.43],[0.76,0.76,0.10,-0.58]]:
		var c:=CylinderMesh.new(); c.top_radius=ring[0]*scale_; c.bottom_radius=ring[1]*scale_
		c.height=ring[2]*scale_; c.radial_segments=16; c.material=_gold
		var mesh:=MeshInstance3D.new(); mesh.mesh=c; mesh.position.y=ring[3]*scale_; pivot.add_child(mesh)
	_box(pivot,Vector3(0,-0.74,0)*scale_,Vector3(0.10,0.38,0.10)*scale_,_wood)
	_box(pivot,Vector3(0,-0.92,0)*scale_,Vector3(0.22,0.20,0.22)*scale_,_gold)

func _process(dt:float) -> void:
	if not _wheel:
		return
	_clock += dt; _wind_clock += dt; _sound_clock -= dt
	_resident_clock-=dt
	if _resident_clock<0.0 and not casts.is_empty():
		_resident_clock=1.5
		for offset in casts.size():
			var index:=(_next_line+offset)%casts.size()
			var n:=casts[index]
			if not is_instance_valid(n) or not n.is_inside_tree() or n.speech.speaking():
				continue
			var nearby:=false
			for pet in get_tree().get_nodes_in_group("pet"):
				if pet.global_position.distance_squared_to(n.global_position)<82.0:
					nearby=true
					break
			if nearby:
				n.say(n.extra.get("windbell_line","The wind's singing today.")); n.next_line=INF
				_next_line=(index+1)%casts.size()
				_resident_clock=13.0
				break
	if _wind_clock>0.20:
		_mild_wind=clampf(Wind.at(CENTER+Vector3.UP*8.0).length()*0.08,0.08,0.85)
		_wind_clock=0.0
	_wheel.rotate_z(dt*(0.20+_mild_wind*1.38))
	_bell_elapsed+=dt
	var wind_swing:=sin(_clock*2.66)*_mild_wind*.11
	var swing:=_bell_kick*sin(_bell_elapsed*3.6)*exp(-_bell_elapsed*1.22)
	_bell.rotation=Vector3(swing.x,0.,wind_swing+swing.y)
	var clap:=_bell_kick*sin(_bell_elapsed*3.6-.66)*exp(-_bell_elapsed*1.60)*.65*smoothstep(0.,.12,_bell_elapsed)
	_clapper.rotation=Vector3(clap.x,0.,clap.y)
	for i in _chimes.size():
		_chimes[i].rotation.z=sin(_clock*(2.4+i*0.24)+i)*_mild_wind*0.28
	if _sound_clock<0.0:
		_sound_clock=4.0
		if _mild_wind<0.24:
			return
		for pet in get_tree().get_nodes_in_group("pet"):
			if pet.global_position.distance_squared_to(CENTER)<42.0*42.0:
				if _ring==null: _ring=_make_ring()
				Sfx.play_stream(_ring,CENTER+Vector3(5.55,4.8,-4.16),-14.0,1.0)
				_sound_clock=14.0
				break

static func _make_ring() -> AudioStreamWAV:
	const RATE := 22050
	var data:=PackedByteArray(); data.resize(RATE*4)
	for i in RATE*2:
		var t:=float(i)/RATE
		var v:float=(sin(t*TAU*232)*0.55*exp(-t*2.4)+sin(t*TAU*467)*0.25*exp(-t*3.8)+sin(t*TAU*763)*0.20*exp(-t*6.4))*minf(1.0,t*800)
		data.encode_s16(i*2,roundi(v*24570))
	var w:=AudioStreamWAV.new(); w.format=AudioStreamWAV.FORMAT_16_BITS; w.mix_rate=RATE; w.data=data
	return w

func _sign(at:Vector3,text_:String,width:float,h:float) -> void:
	_box(self,at,Vector3(width,h,0.14),_wood)
	var l:=Label3D.new(); l.text=text_; l.font_size=47; l.pixel_size=0.008
	l.modulate=Color("#ffe2a0"); l.outline_size=3
	l.position=at+Vector3(0,0,0.079); add_child(l)

static func _surface(color_map: Texture2D, detail: Texture2D, tint: Color,
		rough: float, relief: float, density: float, world := true) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.albedo_texture=color_map
	mat.normal_enabled=true
	mat.normal_texture=detail
	mat.normal_scale=relief
	mat.roughness=rough
	mat.uv1_triplanar=true
	mat.uv1_world_triplanar=world
	mat.uv1_scale=Vector3.ONE*density
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

static func _finish(color:Color,rough:float) -> Material:
	var m:=StandardMaterial3D.new(); m.albedo_color=color; m.roughness=rough
	return m

static func _box(parent:Node3D,at:Vector3,size:Vector3,mat:Material,solid:=false) -> Node3D:
	var root:=Node3D.new(); parent.add_child(root); root.position=at
	var m:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=size; mesh.material=mat; m.mesh=mesh
	root.add_child(m)
	if solid:
		var b:=StaticBody3D.new(); var c:=CollisionShape3D.new(); var q:=BoxShape3D.new()
		q.size=size; c.shape=q; b.add_child(c); root.add_child(b)
	return root
