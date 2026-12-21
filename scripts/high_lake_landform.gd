extends RefCounted
## The marked north-up layout: feeder falls, crossing, lake, then the
## eastern woods and hidden snowy wetland. Heights are world-space meters.
const RAIL:=preload("res://scripts/high_lake_rail_plan.gd")
const MARKET:=preload("res://scripts/high_lake_market_plan.gd")
const CENTER := Vector2(16.,-812.)
const RADII := Vector2(76.,47.)
const LAKE_Y := 152.20
const TOE := Vector2(-145.0,-823.6)
const TOE_RADIUS := Vector2(9.4,6.20)
const TOE_Y := 152.48
const HOME := Vector3(137.,176.38,-899.)
const THAW_POOLS := [
	[Vector2(130.03,-897.0),Vector2(3.2,3.33)],
	[Vector2(144.7,-895.1),Vector2(3.10,3.42)]]
const THAW_Y := 176.10
const PATH := [
	Vector3(100.,130.3,-722.7),Vector3(111.,139.7,-744.),
	Vector3(120.,148.2,-765.),Vector3(121.,153.9,-784.),
	Vector3(113.,157.5,-806.),Vector3(115.,161.6,-827.),
	Vector3(124.,166.9,-849.),Vector3(119.,171.0,-868.),
	Vector3(128.,174.5,-883.),Vector3(135.,176.1,-891.),
	Vector3(137.,176.38,-897.64)]
const SHORE := [
	Vector3(120.,148.2,-765.),Vector3(110.,151.2,-772.),
	Vector3(98.,153.,-782.),Vector3(88.,154.4,-793.),
	Vector3(93.,154.6,-808.),Vector3(98.,155.2,-824.)]
const VISTA_SPUR := [
	Vector3(98.,153.,-782.),Vector3(95.,155.2,-775.),Vector3(90.,157.,-768.)]
const BRIDGE_SOUTH := Vector3(-68.,160.58,-797.)
const BRIDGE_NORTH := Vector3(-68.,160.58,-837.)
const SOUTH_PATH := [
	Vector3(-45.,146.,-754.),Vector3(-43.,149.,-765.),Vector3(-50.,153.4,-776.),
	Vector3(-58.,156.55,-784.),Vector3(-65.0,159.4,-792.),BRIDGE_SOUTH]
const NORTH_PATH := [
	BRIDGE_NORTH,Vector3(-67.6,160.73,-842.),Vector3(-59.2,163.6,-851.),
	Vector3(-49.8,170.0,-866.),Vector3(-40.6,175.8,-876.),
	Vector3(-31.6,183.7,-886.),Vector3(-24.,188.6,-895.)]
const SOUTH_STONE_APPROACH := [BRIDGE_SOUTH,Vector3(-59.,156.01,-783.)]
const NORTH_STONE_APPROACH := [BRIDGE_NORTH,Vector3(-59.2,163.6,-851.)]
const WATERFALL_VIEW_CORRIDOR := [Vector3(-149.,173.2,-842.),
	Vector3(-136.,165.5,-837.),Vector3(-119.,162.6,-829.),
	Vector3(-97.,157.1,-823.),Vector3(-84.,157.,-819.)]
const VIEW_WEST := [
	Vector3(-48.,151.0,-776.),Vector3(-68.,153.3,-782.),Vector3(-81.,156.2,-791.)]
# A concealed snowmelt feeder behind the west shelf spills into a
# holding pool and continues east beneath the bridge into the lake.
const FLOW := [
	Vector3(-140.2,188.65,-857.4),Vector3(-143.5,188.38,-850.0),
	Vector3(-147.4,187.65,-846.0),Vector3(-151.5,176.8,-839.0),
	Vector3(-151.6,163.2,-831.2),Vector3(-146.8,152.48,-823.3),
	Vector3(-135.5,152.44,-819.7),Vector3(-121.0,152.41,-815.9),
	Vector3(-107.,152.38,-814.0),Vector3(-90.,152.34,-813.5),
	Vector3(-76.,152.28,-815.0),Vector3(-66.,152.26,-815.0),
	Vector3(-57.,152.23,-814.0),Vector3(-45.,152.22,-814.0),Vector3(-31.,152.208,-815.0)]
const BOUNDS := Rect2(-177.,-937.,366.,222.)

static func contour(a: float) -> float:
	return 1.0+.081*sin(a*3.0+.58)+.065*cos(a*5.0-1.6)+.040*sin(a*9.0)

static func lake_r(p: Vector2) -> float:
	var q:=(p-CENTER)/RADII
	return q.length()/contour(atan2(q.y,q.x))

static func edge(a: float,f: float) -> Vector2:
	return CENTER+Vector2(cos(a),sin(a))*RADII*f*contour(a)

static func sample(p: Vector2, route: Array) -> Vector3:
	var best:=Vector3(1.0e5,0.,0.)
	for i in route.size()-1:
		var a: Vector3=route[i]; var b: Vector3=route[i+1]
		var u:=Vector2(a.x,a.z); var v:=Vector2(b.x,b.z)-u
		var t:=clampf((p-u).dot(v)/v.length_squared(),0.,1.)
		var dist:=p.distance_to(u+v*t)
		if dist<best.x:
			best=Vector3(dist,lerpf(a.y,b.y,t),(float(i)+t)/(route.size()-1))
	return best

static func footway(p: Vector2) -> Vector3:
	var best:=sample(p,PATH)
	for route: Array in [SHORE,VISTA_SPUR,SOUTH_PATH,NORTH_PATH,VIEW_WEST]:
		var test:=sample(p,route)
		if test.x<best.x: best=test
	return best

static func grade(p: Vector2, h: float, clearance: float) -> float:
	if not BOUNDS.has_point(p): return h
	var r:=lake_r(p)
	var basin:=LAKE_Y-5.3+5.77*smoothstep(.14,1.035,r)+4.2*smoothstep(.96,1.24,r)
	var changed:=lerpf(h,basin,1.0-smoothstep(.99,1.55,r))
	var outfall:=((p-TOE)/TOE_RADIUS).length()
	var receiver:=TOE_Y-2.18+3.88*smoothstep(.48,1.18,outfall)
	changed=lerpf(changed,receiver,1.0-smoothstep(.89,1.58,outfall))
	var west_wall:=((p-Vector2(-148.4,-849.8))/Vector2(25.6,27.8)).length()
	var summit:=185.6-12.2*smoothstep(-853.6,-822.4,p.y)
	changed=lerpf(changed,maxf(changed,summit),1.-smoothstep(.36,1.09,west_wall))
	if p.x>-150. and p.x< -83.:
		var v:=sample(p,WATERFALL_VIEW_CORRIDOR)
		var k:float=(1.-smoothstep(11.1,23.6,v.x))*smoothstep(-150.,-141.,p.x)*(1.-smoothstep(-94.,-83.,p.x))
		changed=lerpf(changed,minf(changed,v.y+maxf(0.,v.x-8.)*.66),k)
	var water:=sample(p,FLOW)
	var width:=lerpf(7.4,11.5,smoothstep(.26,.78,water.z))
	var cut:=1.0-smoothstep(5.05,width,water.x)
	var bed:=water.y-1.68+maxf(0.,water.x-3.4)*.61
	var fed:=smoothstep(0.,.075,water.z)
	# The upper source shelf is graded as well as cut, keeping the fall
	# attached instead of hanging off the ambient steep slope.
	var upper:=1.-smoothstep(.17,.46,water.z)
	changed=lerpf(changed,lerpf(minf(changed,bed),bed,upper),cut*fed)
	var walk:=footway(p)
	changed=lerpf(changed,walk.y,1.-smoothstep(5.2,11.45,walk.x))
	for i in MARKET.MARKET_ROWS.size():
		var row:Array=MARKET.MARKET_ROWS[i]
		var pad:Vector3=row[0]
		var d:=p.distance_to(Vector2(pad.x,pad.z))
		changed=lerpf(changed,pad.y-.065,1.-smoothstep(2.8,5.2,d))
	for route:Array in [MARKET.SOUTH_JOIN[0],MARKET.SOUTH_JOIN[1],MARKET.NORTH_JOIN[0],MARKET.NORTH_JOIN[1],
		[MARKET.front(0),MARKET.front(1),MARKET.front(2),MARKET.front(3)],
		[MARKET.front(4),MARKET.front(5),MARKET.front(6),MARKET.front(7)]]:
		var lane:=sample(p,route)
		changed=lerpf(changed,lane.y-.06,1.-smoothstep(2.2,4.4,lane.x))
	var home:=(p-Vector2(HOME.x,HOME.z)).abs()
	var clearing:=1.-smoothstep(1.0,1.68,maxf(home.x/8.38,home.y/6.7))
	changed=lerpf(changed,HOME.y-.032,clearing)
	for row: Array in THAW_POOLS:
		var rr:=((p-Vector2(row[0]))/Vector2(row[1])).length()
		if rr<1.53:
			var pit:=HOME.y-.95+1.01*smoothstep(.32,1.18,rr)
			changed=lerpf(changed,minf(changed,pit),1.-smoothstep(1.0,1.53,rr))
	# Protect the retained road ends, mine access and the new bridge landings.
	# The abandoned western loop no longer contributes to this clearance.
	var graded:=lerpf(h,changed,smoothstep(2.9,8.9,clearance))
	# Grade the air gap after the trail shoulder blend. This keeps the
	# collision heightfield from lifting into the suspended planks.
	var t:=clampf((BRIDGE_SOUTH.z-p.y)/(BRIDGE_SOUTH.z-BRIDGE_NORTH.z),0.,1.)
	var river_span:=1.0-smoothstep(10.8,24.2,absf(p.x-bridge_center_x(p.y)))
	var under:float=river_span*smoothstep(.015,.133,t)*(1.-smoothstep(.867,.985,t))
	var bed_result:=lerpf(graded,minf(graded,LAKE_Y-1.15),under)
	# Keep the entire paved, winding approach clear of heightfield seams.
	# Lower, rather than raise, terrain below the stone span; its outer
	# feather rejoins the existing trail at the last stone course.
	for approach: Array in [SOUTH_STONE_APPROACH,NORTH_STONE_APPROACH]:
		var start:Vector3=approach[0]
		var delta:=p.y-start.z
		if absf(delta)>24. or (start.z==BRIDGE_SOUTH.z and delta< -1.) or (start.z==BRIDGE_NORTH.z and delta>1.):continue
		var track:=sample(p,approach)
		var support:float=(1.-smoothstep(3.73,6.9,track.x))*(1.-smoothstep(.89,1.,track.z))
		bed_result=lerpf(bed_result,minf(bed_result,track.y-.19),support)
	# Clear stone ramps after the protected-route blend so that no raw
	# heightfield triangle can stand proud through a market curb.
	if p.x>-81. and p.x<-35. and p.y>-870. and p.y<-766.:
		for route:Array in MARKET.SOUTH_JOIN+MARKET.NORTH_JOIN:
			var ramp:=sample(p,route)
			var apron:=1.0-smoothstep(2.55,4.78,ramp.x)
			bed_result=lerpf(bed_result,minf(bed_result,ramp.y-.20),apron)
	if p.x> -80. and p.x< -24. and p.y< -780. and p.y> -850.:
		var slate:=sample(p,RAIL.OPEN)
		var portal:=smoothstep(-851.0,-843.7,p.y)*(1.-smoothstep(-835.,-831.,p.y))
		var nick:=1.-smoothstep(lerpf(2.1,4.75,portal),lerpf(4.9,8.05,portal),slate.x)
		bed_result=lerpf(bed_result,minf(bed_result,slate.y-.46),nick)
	return bed_result

static func bridge_offset(t:float) -> float:
	# S bend returns square to the gate roads and has no sudden tangent.
	return 3.8*sin(TAU*t)*sin(PI*t)

static func bridge_center_x(z:float) -> float:
	var t:=clampf((BRIDGE_SOUTH.z-z)/(BRIDGE_SOUTH.z-BRIDGE_NORTH.z),0.,1.)
	return BRIDGE_SOUTH.x+bridge_offset(t)

static func trail_ink(p: Vector2) -> float:
	if not BOUNDS.has_point(p):return 0.
	var d:=footway(p).x+.19*sin(p.x*2.6+p.y*1.27)
	var grassway:=.72*(1.-smoothstep(.82,2.65,d))
	for route:Array in [MARKET.SOUTH_JOIN[0],MARKET.SOUTH_JOIN[1],MARKET.NORTH_JOIN[0],MARKET.NORTH_JOIN[1]]:
		var near:=sample(p,route).x
		grassway=maxf(grassway,.42*(1.-smoothstep(.5,1.9,near)))
	var muddy:=(p-Vector2(HOME.x,HOME.z+2.3))/Vector2(8.1,5.1)
	return maxf(grassway,.98*(1.-smoothstep(.52,1.07,muddy.length()+.07*sin(p.x*1.61+p.y*.781))))

static func wet_stone(p: Vector2) -> float:
	if not BOUNDS.has_point(p): return 0.
	var c:=sample(p,FLOW)
	return .84*(1.-smoothstep(3.1,6.9,c.x))*smoothstep(.01,.10,c.z)

static func clear_plants(p: Vector2) -> bool:
	if BOUNDS.has_point(p):
		if p.x>-80. and p.x<-24. and p.y>-850. and p.y<-780. and sample(p,RAIL.OPEN).x<2.5:return true
		for row:Array in MARKET.MARKET_ROWS:
			var at:Vector3=row[0]
			if p.distance_to(Vector2(at.x,at.z))<4.2:return true
	return BOUNDS.has_point(p) and (lake_r(p)<1.055 or ((p-TOE)/TOE_RADIUS).length()<1.18 or footway(p).x<3.40 or sample(p,FLOW).x<6.1 or Rect2(HOME.x-10.,HOME.z-7.9,20.,17.4).has_point(p))
