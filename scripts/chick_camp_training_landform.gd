extends RefCounted
## Three adjacent training terraces on the surveyed shoulder, not a single
## broad fill across the Spires gorge. Keep the existing camp footprint and
## its road untouched. North spur intentionally stays on the central ridge.
const BOUNDS:=Rect2(0.,-563.,130.,107.)
const EAST:=Rect2(96.,-518.,21.,52.)
const WEST:=Rect2(10.,-515.,22.,39.)
const NORTH:=Rect2(59.,-550.,27.,27.)
const EAST_Y:=86.0
const WEST_Y:=82.0
const NORTH_Y:=92.0
const EAST_ACCESS:=[
	Vector3(89.,84.,-502.),Vector3(94.,84.25,-502.),
	Vector3(99.,85.5,-505.),Vector3(99.,86.,-511.),
	Vector3(99.,86.,-518.),Vector3(96.,87.3,-525.),
	Vector3(91.,88.5,-529.),Vector3(85.,90.,-531.),
	Vector3(79.,91.4,-533.),Vector3(73.,92.,-536.)]
const WEST_ACCESS:=[
	Vector3(45.,84.,-477.),Vector3(37.,84.,-477.),
	Vector3(32.,83.3,-477.6),Vector3(27.,82.1,-480.),
	Vector3(21.,82.,-484.),Vector3(16.,82.,-490.),
	Vector3(14.,82.,-501.),Vector3(15.,82.,-510.)]
const EAST_BYPASS:=[
	Vector3(99.,85.5,-505.),Vector3(98.,86.,-497.),
	Vector3(98.,86.,-488.),Vector3(98.,86.,-478.),
	Vector3(101.,86.,-470.)]
const BRIDGE_FROM:=Vector3(107.,86.03,-481.)
const BRIDGE_TO:=Vector3(107.,86.03,-497.)
const HURDLES:=[-470.8,-474.5,-478.2]
const BALANCE_START:=Vector3(26.,82.,-487.)
const BALANCE_TOP_A:=Vector3(26.,83.05,-492.)
const BALANCE_TOP_B:=Vector3(26.,83.05,-502.)
const BALANCE_END:=Vector3(26.,82.,-507.)
const CLIMB_START:=Vector3(101.,86.,-510.)
const CLIMB_TOP:=Vector3(110.,88.3,-510.)
const CLIMB_DECK_END:=Vector3(113.4,88.3,-510.)
const CLIMB_DESCENT_START:=Vector3(113.4,88.3,-511.2)
const CLIMB_EXIT:=Vector3(113.4,86.,-518.4)
# Independent platoons share the physical instructor patrols below. Each
# group uses its own ten unique chick rigs and marked drill stations.
const WEST_PATROL:=[
	[Vector3(21.5,82.0,-478.),"drill",12.,PI],
	[Vector3(16.,82.0,-485.),"walk",.20],
	[Vector3(14.3,82.,-492.),"walk",.20],
	[Vector3(14.,82.,-502.),"walk",.20],
	[Vector3(14.4,82.,-509.),"drill",11.,PI],
	[Vector3(14.,82.,-502.),"walk",.20],
	[Vector3(14.3,82.,-492.),"walk",.20],
	[Vector3(16.,82.,-485.),"walk",.20]
]
const NORTH_PATROL:=[
	[Vector3(66.,92.,-531.5),"drill",14.,PI],
	[Vector3(73.,92.,-532.),"walk",.20],
	[Vector3(79.,92.,-533.5),"walk",.20],
	[Vector3(79.,92.,-537.),"drill",13.,PI],
	[Vector3(74.,92.,-539.),"walk",.20],
	[Vector3(69.,92.,-539.),"drill",10.,0.],
	[Vector3(66.,92.,-531.5),"walk",.20]
]
const SQUADS:=[
	{"name":"Snow Guard","leader":"Sergeant Peep","members":["Recruit Noodle","Recruit Dumpling","Recruit Biscuit","Recruit Pepper","Recruit Miso","Recruit Pickles","Recruit Waffles","Recruit Nugget","Recruit Cocoa","Recruit Sprout"],
		"stops":WEST_PATROL,"marks":{0:Vector3(21.5,82.,-481.),4:Vector3(14.,82.,-511.)}},
	{"name":"Ridge Runners","leader":"Range Marshal","members":["Recruit Snowball","Recruit Mochi","Recruit Pudding","Recruit Ginger","Recruit Popcorn","Recruit Sesame","Recruit Peanut","Recruit Clover","Recruit Marshmallow","Recruit Tater"],
		"stops":NORTH_PATROL,"marks":{0:Vector3(66.,92.,-534.),3:Vector3(79.,92.,-539.),5:Vector3(69.,92.,-536.3)}}
]
const TRAINERS:=[
	["Sergeant Peep",.64,WEST_PATROL],
	["Cadet Buttons",.46,[[Vector3(13.8,82,-509),"train",9.],[Vector3(14.2,82,-486),"view",7.]]],
	["Coach Cluck",.68,[[Vector3(111.5,86,-468.5),"train",11.],[Vector3(111.8,86,-482),"walk",.2],[Vector3(114.7,86,-486),"walk",.2],
		[Vector3(115.1,86,-500),"view",8.],[Vector3(114.7,86,-486),"walk",.2],[Vector3(111.8,86,-482),"walk",.2]]],
	["Cadet Pancake",.49,[[Vector3(98.5,86,-480),"view",7.],[Vector3(98.5,86,-498),"train",9.]]],
	["Range Marshal",.66,NORTH_PATROL],
	["Cadet Cricket",.48,[[Vector3(64.5,92,-538),"train",7.],[Vector3(80,92,-538),"train",8.]]]
]
static func mark(group:int,station:int,slot:int)->Vector3:
	var data:Dictionary=SQUADS[group]
	var center:Vector3=data["marks"][station]
	var direction:float=-1. if station!=5 or group==0 else 1.
	return center+Vector3(-2.20+float(slot%5)*1.10,0.,direction*float(floori(slot/5.))*1.24)

static var _lines:Array[PackedVector3Array]=[]

static func routes()->Array[PackedVector3Array]:
	if _lines.is_empty():
		for points:Array in [EAST_ACCESS,WEST_ACCESS,EAST_BYPASS]:
			var line:=PackedVector3Array()
			for i in points.size()-1:
				var a:Vector3=points[maxi(i-1,0)]
				var b:Vector3=points[i]
				var c:Vector3=points[i+1]
				var d:Vector3=points[mini(i+2,points.size()-1)]
				var n:=ceili(b.distance_to(c))
				for j in n:
					var t:=float(j)/n
					var p:=b.cubic_interpolate(c,a,d,t)
					p.y=lerpf(b.y,c.y,t)
					line.append(p)
			line.append(points[-1]);_lines.append(line)
	return _lines

static func _distance(p:Vector2,r:Rect2)->float:
	return p.distance_to(p.clamp(r.position,r.end))

static func nearest(p:Vector2)->Vector2:
	var result:=Vector2(INF,0.)
	for line:PackedVector3Array in routes():
		for i in line.size()-1:
			var a:=Vector2(line[i].x,line[i].z)
			var b:=Vector2(line[i+1].x,line[i+1].z)
			var t:=clampf((p-a).dot(b-a)/(b-a).length_squared(),0.,1.)
			var d:=p.distance_to(a.lerp(b,t))
			if d<result.x:result=Vector2(d,lerpf(line[i].y,line[i+1].y,t))
	return result

static func grade(p:Vector2,h:float)->float:
	if not BOUNDS.has_point(p):return h
	var east:float=(1.-smoothstep(0.,11.,_distance(p,EAST)))*smoothstep(91.,96.,p.x)
	var west:float=(1.-smoothstep(0.,10.,_distance(p,WEST)))*(1.-smoothstep(32.,36.,p.x))
	var north:float=(1.-smoothstep(0.,12.,_distance(p,NORTH)))*(1.-smoothstep(-523.,-519.,p.y))
	h=lerpf(h,EAST_Y,east)
	h=lerpf(h,WEST_Y,west)
	h=lerpf(h,NORTH_Y,north)
	var route:=nearest(p)
	var weight:float=1.-smoothstep(5.8,11.5,route.x)
	# Blend out of the original yard only adjacent to its new exit gates.
	if p.y>-520. and p.x>36. and p.x<92.:weight=0.
	h=lerpf(h,route.y,weight)
	# Shallow native ditch below the rope crossing. Its east & west grassy
	# shoulders slope out over 6m rather than trapping a fallen player.
	var trench:float=(1.-smoothstep(3.,9.,absf(p.x-107.)))*(1.-smoothstep(3.5,7.5,absf(p.y+489.)))
	return h-2.75*trench

static func clear_plants(p:Vector2)->bool:
	if not BOUNDS.has_point(p):return false
	return _distance(p,EAST)<1.0 or _distance(p,WEST)<1.0 or _distance(p,NORTH)<1.0 or nearest(p).x<6.0

static func ink(p:Vector2)->float:
	if not BOUNDS.has_point(p):return 0.
	var worn:float=.82*(1.-smoothstep(2.1,5.4,nearest(p).x))
	# Foot traffic down each course lane without painting the whole terrace.
	if WEST.has_point(p):
		worn=maxf(worn,maxf(.56*(1.-smoothstep(1.2,2.8,absf(p.x-19.))),.50*(1.-smoothstep(.8,2.4,absf(p.x-26.)))))
	if EAST.has_point(p):
		worn=maxf(worn,.64*(1.-smoothstep(1.2,3.2,absf(p.x-107.))))
	return worn

