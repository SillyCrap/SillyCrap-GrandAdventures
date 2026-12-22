extends RefCounted
## The marked north-up layout: feeder falls, crossing, lake, then the
## eastern woods and hidden snowy wetland. Heights are world-space meters.
const RAIL:=preload("res://scripts/high_lake_rail_plan.gd")
const MARKET:=preload("res://scripts/high_lake_market_plan.gd")
const CENTER := Vector2(16.,-812.)
const RADII := Vector2(76.,47.)
const LAKE_Y := 152.20
const TOE := Vector2(-114.0,-823.6)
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
# A contour trail from the north gate to a dry shelf on the lake's
# northwest bank. It rolls over the enclosed rail, not across its rails.
const LAKE_DESCENT := [
	Vector3(-67.6,160.645,-841.6),Vector3(-61.4,161.21,-844.0),
	Vector3(-52.5,160.72,-846.3),Vector3(-46.2,159.6,-849.65),
	Vector3(-41.1,158.20,-855.50),Vector3(-37.2,156.5,-859.1),
	Vector3(-30.8,154.55,-856.3),Vector3(-28.8,153.75,-852.4)]
const DESCENT_BOUNDS := Rect2(-76.,-869.,56.,38.)
const SOUTH_STONE_APPROACH := [BRIDGE_SOUTH,Vector3(-59.,156.01,-783.)]
const NORTH_STONE_APPROACH := [BRIDGE_NORTH,Vector3(-59.2,163.6,-851.)]
const WATERFALL_VIEW_CORRIDOR := [Vector3(-116.5,169.5,-832.),
	Vector3(-105.,153.1,-824.),Vector3(-97.,153.4,-822.),
	Vector3(-90.,153.2,-819.),Vector3(-84.,153.3,-816.)]
const VIEW_WEST := [
	Vector3(-48.,151.0,-776.),Vector3(-68.,153.3,-782.),Vector3(-81.,156.2,-791.)]
# A concealed snowmelt feeder behind the west shelf spills into a
# holding pool and continues east beneath the bridge into the lake.
const FLOW := [
	Vector3(-115.2,188.65,-857.0),Vector3(-117.5,188.38,-851.0),
	Vector3(-119.4,187.65,-846.0),Vector3(-120.5,176.8,-839.0),
	Vector3(-118.9,163.2,-831.2),Vector3(-115.0,152.48,-823.3),
	Vector3(-105.5,152.44,-819.7),Vector3(-97.0,152.41,-816.2),
	Vector3(-93.,152.38,-814.2),Vector3(-90.,152.34,-813.5),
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

static func footway(p: Vector2, include_descent: bool=true) -> Vector3:
	var best:=sample(p,PATH)
	for route: Array in [SHORE,VISTA_SPUR,SOUTH_PATH,NORTH_PATH,VIEW_WEST]:
		var test:=sample(p,route)
		if test.x<best.x: best=test
	if include_descent and DESCENT_BOUNDS.has_point(p):
		var descent:=sample(p,LAKE_DESCENT)
		if descent.x<best.x:best=descent
	return best

static func grade_backdrop(p:Vector2,bed:float)->float:
	# The source belongs to a real mountain shoulder behind the falls.
	# Overlapping, asymmetrical spurs leave the low feeder cleft exposed
	# only on its downstream side; the cart and paths lie below the fan.
	if p.x<-151. and p.x>-205. and p.y<-842. and p.y>-897.:
		var spur0:=((p-Vector2(-175.,-875.))/Vector2(35.,31.)).length()
		var spur1:=((p-Vector2(-191.,-888.))/Vector2(28.,27.)).length()
		var spur2:=((p-Vector2(-170.,-863.))/Vector2(25.,18.)).length()
		var range_y:=maxf(229.-42.*pow(spur0,.93),maxf(221.-34.*pow(spur1,1.10),218.-36.*pow(spur2,1.16)))
		range_y+=1.7*sin(p.x*.23+p.y*.32)+.85*sin(p.y*.84-p.x*.74)
		var back:=1.-smoothstep(.69,1.22,minf(minf(spur0,spur1),spur2))
		back*=smoothstep(-205.,-185.,p.x)*(1.-smoothstep(-162.,-151.,p.x))
		back*=smoothstep(-897.,-885.,p.y)*(1.-smoothstep(-860.,-842.,p.y))
		return lerpf(bed,maxf(bed,range_y),back)
	return bed

static func grade(p: Vector2, h: float, clearance: float) -> float:
	if not BOUNDS.has_point(p): return h
	var r:=lake_r(p)
	var basin:=LAKE_Y-5.3+5.77*smoothstep(.14,1.035,r)+4.2*smoothstep(.96,1.24,r)
	var changed:=lerpf(h,basin,1.0-smoothstep(.99,1.55,r))
	var outfall:=((p-TOE)/TOE_RADIUS).length()
	var receiver:=TOE_Y-2.18+3.88*smoothstep(.48,1.18,outfall)
	changed=lerpf(changed,receiver,1.0-smoothstep(.89,1.58,outfall))
	var west_wall:=((p-Vector2(-130.4,-852.2))/Vector2(27.6,27.8)).length()
	var summit:=185.6-12.2*smoothstep(-853.6,-822.4,p.y)
	changed=lerpf(changed,maxf(changed,summit),1.-smoothstep(.36,1.09,west_wall))
	if p.x>-120. and p.x< -82.:
		var v:=sample(p,WATERFALL_VIEW_CORRIDOR)
		var k:float=(1.-smoothstep(12.8,29.5,v.x))*smoothstep(-151.,-143.8,p.x)*(1.-smoothstep(-91.,-82.,p.x))
		changed=lerpf(changed,minf(changed,v.y+maxf(0.,v.x-8.)*.44),k)
	# The exposed cliff face is broad across Z. Keep its stone behind
	# the whitewater curtain, not halfway in front of it.
	if p.x>-120.0 and p.x<-103.0 and p.y>-850. and p.y<-814.:
		var face_ceiling:=lerpf(183.,151.1,smoothstep(-847.,-820.0,p.y))
		var face_extent:=smoothstep(-120.,-115.9,p.x)*(1.-smoothstep(-108.,-103.,p.x))
		var lip_feather:=smoothstep(-850.,-843.,p.y)*(1.-smoothstep(-821.,-814.,p.y))
		changed=lerpf(changed,minf(changed,face_ceiling),face_extent*lip_feather)
	var water:=sample(p,FLOW)
	var width:=lerpf(7.4,11.5,smoothstep(.26,.78,water.z))
	var cut:=1.0-smoothstep(5.05,width,water.x)
	var bed:=water.y-1.68+maxf(0.,water.x-3.4)*.61
	var fed:=smoothstep(0.,.075,water.z)
	# The upper source shelf is graded as well as cut, keeping the fall
	# attached instead of hanging off the ambient steep slope.
	var upper:=1.-smoothstep(.17,.46,water.z)
	changed=lerpf(changed,lerpf(minf(changed,bed),bed,upper),cut*fed)
	var walk:=footway(p,false)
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
	# A gently banked patch behind the woodland approach carries the low
	# screen at the last bend without burying its conifers on a steep cut.
	var screen:=((p-Vector2(129.1,-875.4))/Vector2(4.1,6.2)).length()
	if screen<1.55 and walk.x>3.7:
		var patch:=174.68+clampf((-p.y-875.4)*.22,-1.34,1.22)
		changed=lerpf(changed,maxf(changed,patch),(1.-smoothstep(.58,1.55,screen))*smoothstep(3.7,6.0,walk.x))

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
		var support:float=(1.-smoothstep(4.55,8.15,track.x))*(1.-smoothstep(.95,1.,track.z))
		bed_result=lerpf(bed_result,minf(bed_result,track.y-.19),support)
	# Meet the southern stone ramp with an actual walkable ground grade.
	# The old road base here had an abrupt depression before the stone lip.
	var approach_ground:=sample(p,[SOUTH_PATH[2],Vector3(-58.7,156.08,-782.8)])
	var road_feather:float=smoothstep(-790.,-783.3,p.y)*(1.-smoothstep(-778.,-772.,p.y))
	bed_result=lerpf(bed_result,approach_ground.y-.045,(1.-smoothstep(2.6,5.7,approach_ground.x))*road_feather)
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
	# South entrance is a ground-supported ramp, not a thin floating
	# collider lying partly in the heightfield. Blend one graded tread
	# into the deck and feather only outside the stone walking width.
	if p.x>-80. and p.x<-48. and p.y>=-802. and p.y<-776.:
		var support:=sample(p,SOUTH_STONE_APPROACH)
		var fan:float=(1.-smoothstep(2.6,4.25,support.x))
		fan*=smoothstep(-804.,-800.,p.y)*(1.-smoothstep(-783.1,-776.6,p.y))
		var y:=lerpf(160.645,155.97,clampf((p.y+796.)/13.,0.,1.))
		bed_result=lerpf(bed_result,y,fan)
	# The 4 m terrain cells straddle the deck seam at z=-797.
	# Grade both full cells to the same level, just above the stone lip.
	var landing_seal:float=(1.-smoothstep(4.04,7.85,absf(p.x-BRIDGE_SOUTH.x)))
	landing_seal*=smoothstep(-804.,-800.,p.y)*(1.-smoothstep(-796.,-792.,p.y))
	bed_result=lerpf(bed_result,160.579,landing_seal)
	if p.y>-857. and p.y<-832. and p.x>-80. and p.x<-49.:
		var north:=sample(p,NORTH_PATH.slice(0,4))
		var cap:=lerpf(160.65,163.55,clampf((-p.y-836.)/15.,0.,1.))
		var brushed:float=(1.-smoothstep(2.63,4.5,north.x))*smoothstep(-857.,-850.,p.y)*(1.-smoothstep(-837.,-832.5,p.y))
		bed_result=lerpf(bed_result,cap,brushed)
		var join:float=(1.-smoothstep(4.04,7.85,absf(p.x-BRIDGE_NORTH.x)))
		join*=smoothstep(-844.,-840.,p.y)*(1.-smoothstep(-832.,-828.,p.y))
		var sill:=lerpf(160.535,160.645,smoothstep(-832.,-840.,p.y))
		bed_result=lerpf(bed_result,sill,join)
	# The 4m heightfield needs a broad shoulder for a 2-3m walking tread.
	# Let the wear narrow separately, and leave the gate and waterline intact.
	if DESCENT_BOUNDS.has_point(p):
		var descent:=sample(p,LAKE_DESCENT)
		var alpha:=1.-smoothstep(3.75,8.6,descent.x)
		alpha*=smoothstep(-68.4,-64.2,p.x)*(1.-smoothstep(-845.2,-838.6,p.y))
		alpha*=smoothstep(.964,1.022,r)
		# Past the fork, don't let the lower bench cut into the uphill
		# route. Protect the entire 4m grid around the uphill centerline.
		if p.y < -846.:
			var climb:=sample(p,NORTH_PATH)
			alpha*=1.-(1.-smoothstep(5.2,9.4,climb.x))*(1.-smoothstep(-852.,-846.,p.y))
		bed_result=lerpf(bed_result,descent.y,alpha)
	return bed_result

static func bridge_offset(t:float) -> float:
	# S bend returns square to the gate roads and has no sudden tangent.
	return 3.8*sin(TAU*t)*sin(PI*t)

static func bridge_center_x(z:float) -> float:
	var t:=clampf((BRIDGE_SOUTH.z-z)/(BRIDGE_SOUTH.z-BRIDGE_NORTH.z),0.,1.)
	return BRIDGE_SOUTH.x+bridge_offset(t)

static func trail_ink(p: Vector2) -> float:
	if not BOUNDS.has_point(p):return 0.
	var d:=footway(p,false).x+.19*sin(p.x*2.6+p.y*1.27)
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
	if ((p-Vector2(105.5,-796.5))/Vector2(10.7,13.6)).length_squared()<1.0:return true
	if BOUNDS.has_point(p):
		if p.x>-80. and p.x<-24. and p.y>-850. and p.y<-780. and sample(p,RAIL.OPEN).x<2.5:return true
		for row:Array in MARKET.MARKET_ROWS:
			var at:Vector3=row[0]
			if p.distance_to(Vector2(at.x,at.z))<4.2:return true
	return BOUNDS.has_point(p) and (lake_r(p)<1.055 or ((p-TOE)/TOE_RADIUS).length()<1.18 or footway(p).x<3.40 or sample(p,FLOW).x<6.1 or Rect2(HOME.x-10.,HOME.z-7.9,20.,17.4).has_point(p))
