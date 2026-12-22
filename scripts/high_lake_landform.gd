extends RefCounted
## The marked north-up layout: feeder falls, crossing, lake, then the
## eastern woods and hidden snowy wetland. Heights are world-space meters.
const RAIL:=preload("res://scripts/high_lake_rail_plan.gd")
const MARKET:=preload("res://scripts/high_lake_market_plan.gd")
const SOUTH_WET:=preload("res://scripts/high_lake_south_wet_plan.gd")
const CENTER := Vector2(16.,-812.)
const RADII := Vector2(76.,47.)
const LAKE_Y := 152.20
const TOE := Vector2(-114.0,-823.6)
const TOE_RADIUS := Vector2(9.4,6.20)
const TOE_Y := 163.36
const HOME := Vector3(137.,176.38,-899.)
const THAW_POOLS := [
	[Vector2(127.7,-896.9),Vector2(3.2,3.33)],
	[Vector2(147.5,-894.7),Vector2(3.10,3.42)]]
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
const BRIDGE_SOUTH := Vector3(-68.,MARKET.DECK_Y,-797.)
const BRIDGE_NORTH := Vector3(-68.,MARKET.DECK_Y,-837.)
const SOUTH_PATH := [
	Vector3(-45.,146.,-754.),Vector3(-43.,149.,-765.),
	Vector3(-52.,152.52,-774.),Vector3(-65.5,156.51,-778.),
	Vector3(-74.5,160.3,-785.),Vector3(-82.,162.94,-792.),
	Vector3(-76.2,165.45,-801.4),Vector3(-70.1,167.4,-801.7),BRIDGE_SOUTH]
const NORTH_PATH := [
	BRIDGE_NORTH,Vector3(-67.5,168.72,-843.2),Vector3(-61.3,170.56,-850.),
	Vector3(-51.75,172.36,-858.2),Vector3(-45.6,175.18,-870.),
	Vector3(-40.6,179.2,-876.),Vector3(-31.6,184.05,-886.),
	Vector3(-24.,188.6,-895.)]
# Broad traverses and two rounded reversals below the northern road.
# The margins follow the same collision terrain as the dirt and snow.
const LAKE_DESCENT := [
	Vector3(-67.6,MARKET.DECK_Y,-841.6),Vector3(-58.0,166.42,-845.9),
	Vector3(-49.5,164.32,-848.4),Vector3(-41.5,162.32,-849.65),
	Vector3(-36.0,160.93,-852.2),Vector3(-32.5,159.77,-856.2),
	Vector3(-37.2,158.7,-861.1),Vector3(-37.8,158.12,-862.4),
	Vector3(-36.1,156.72,-865.6),Vector3(-33.0,155.12,-867.4),
	Vector3(-29.0,154.55,-867.),Vector3(-26.8,154.09,-864.9),Vector3(-25.5,153.75,-856.5)]
const DESCENT_BOUNDS := Rect2(-76.,-875.,60.,44.)
const SOUTH_STONE_APPROACH := [BRIDGE_SOUTH,Vector3(-69.2,168.43,-790.6)]
const NORTH_STONE_APPROACH := [BRIDGE_NORTH,Vector3(-68.14,168.58,-842.4)]
const WATERFALL_VIEW_CORRIDOR := [Vector3(-116.5,169.5,-832.),
	Vector3(-105.,153.1,-824.),Vector3(-97.,153.4,-822.),
	Vector3(-90.,153.2,-819.),Vector3(-84.,153.3,-816.)]
const VIEW_WEST := [
	Vector3(-48.,151.0,-776.),Vector3(-68.,153.3,-782.),Vector3(-81.,156.2,-791.)]
# A concealed snowmelt feeder behind the west shelf spills into a
# holding pool and continues east beneath the bridge into the lake.
const FLOW := [
	Vector3(-115.2,196.65,-857.),Vector3(-117.5,196.38,-851.),
	Vector3(-119.4,195.65,-846.),Vector3(-120.5,181.20,-839.),
	Vector3(-118.9,168.33,-831.2),Vector3(-115.,TOE_Y,-823.3),
	Vector3(-105.5,163.21,-819.7),Vector3(-97.,163.01,-816.9),
	Vector3(-84.,162.67,-815.1),Vector3(-69.,162.28,-815.),
	Vector3(-64.,162.12,-815.),Vector3(-59.65,161.96,-815.),
	Vector3(-58.97,161.27,-815.),Vector3(-58.37,158.12,-815.),
	Vector3(-57.78,154.76,-815.),Vector3(-56.74,152.33,-815.),
	Vector3(-54.7,152.24,-815.),Vector3(-39.,152.22,-814.4)]
const LOWER_CREST := Vector3(-59.65,161.96,-815.0)
const LOWER_TOE := Vector3(-56.74,152.33,-815.0)
const LOWER_WIDTH := 5.25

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

## How far [p] is from a route's bounding box: the route itself can't be nearer than that.
static func _box(route: Array) -> Rect2:
	var r:=Rect2(route[0].x,route[0].z,0.,0.)
	for v: Vector3 in route:r=r.expand(Vector2(v.x,v.z))
	return r

static func _off(p: Vector2, r: Rect2) -> float:
	return p.distance_to(p.clamp(r.position,r.end))-.001

static var _walks: Array=[]

static func footway(p: Vector2, include_descent: bool=true) -> Vector3:
	if _walks.is_empty():
		for route: Array in [SHORE,VISTA_SPUR,SOUTH_PATH,NORTH_PATH,VIEW_WEST]:_walks.append([route,_box(route)])
	var best:=sample(p,PATH)
	for walk: Array in _walks:
		if _off(p,walk[1])>best.x:continue
		var test:=sample(p,walk[0])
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
	# Deep snow above the upper lip maintains the original tall fall,
	# by lifting its own headwall, not the neighboring ridge/houses.
	var headwall:=((p-Vector2(-122.6,-853.1))/Vector2(15.8,17.4)).length()
	var head_y:=196.21-11.5*smoothstep(-850.4,-834.0,p.y)
	if headwall<1.16:
		changed=lerpf(changed,maxf(changed,head_y),1.-smoothstep(.42,1.16,headwall))
	if p.x>-120. and p.x< -82.:
		var v:=sample(p,WATERFALL_VIEW_CORRIDOR)
		var k:float=(1.-smoothstep(12.8,29.5,v.x))*smoothstep(-151.,-143.8,p.x)*(1.-smoothstep(-91.,-82.,p.x))
		changed=lerpf(changed,minf(changed,v.y+maxf(0.,v.x-8.)*.44),k)
	# The exposed cliff face is broad across Z. Keep its stone behind
	# the whitewater curtain, not halfway in front of it.
	if p.x>-120.0 and p.x<-103.0 and p.y>-850. and p.y<-814.:
		var face_ceiling:=lerpf(191.,152.1,smoothstep(-847.,-820.0,p.y))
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
	# A gently banked patch behind the woodland approach carries the low
	# screen at the last bend without burying its conifers on a steep cut.
	var screen:=((p-Vector2(129.1,-875.4))/Vector2(4.1,6.2)).length()
	if screen<1.55 and walk.x>3.7:
		var patch:=174.68+clampf((-p.y-875.4)*.22,-1.34,1.22)
		changed=lerpf(changed,maxf(changed,patch),(1.-smoothstep(.58,1.55,screen))*smoothstep(3.7,6.0,walk.x))

	# A tucked woodland bowl rather than a sheer rock wall immediately
	# behind the cottage. A soft bank seats trees around the clearing.
	var offset:=p-Vector2(HOME.x,HOME.z)
	var bowl:float=Vector2(offset.x/20.5,offset.y/17.5).length()
	var rear:float=1.-smoothstep(-14.,1.5,offset.y)
	var bank_y:float=HOME.y-.032+rear*1.8*smoothstep(.30,.82,bowl)
	var home_bank:float=1.-smoothstep(.64,1.12,bowl)
	changed=lerpf(changed,bank_y,home_bank)
	var home:=offset.abs()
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
	var approach_ground:=sample(p,[SOUTH_PATH[2],Vector3(-64.7,159.83,-785.2)])
	var road_feather:float=smoothstep(-790.,-783.3,p.y)*(1.-smoothstep(-778.,-772.,p.y))
	bed_result=lerpf(bed_result,approach_ground.y-.045,(1.-smoothstep(2.6,5.7,approach_ground.x))*road_feather)
	if p.x> -80. and p.x< -24. and p.y< -780. and p.y> -850.:
		var slate:=sample(p,RAIL.OPEN)
		var portal:=smoothstep(-851.0,-843.7,p.y)*(1.-smoothstep(-835.,-831.,p.y))
		var nick:=1.-smoothstep(lerpf(2.1,4.75,portal),lerpf(4.9,8.05,portal),slate.x)
		nick*=1.-smoothstep(-801.6,-797.65,p.y)
		bed_result=lerpf(bed_result,minf(bed_result,slate.y-.46),nick)
	# South entrance is a ground-supported ramp, not a thin floating
	# collider lying partly in the heightfield. Blend one graded tread
	# into the deck and feather only outside the stone walking width.
	if p.x>-80. and p.x<-48. and p.y>=-802. and p.y<-776.:
		var support:=sample(p,SOUTH_STONE_APPROACH)
		var fan:float=(1.-smoothstep(2.6,4.25,support.x))
		fan*=smoothstep(-804.,-800.,p.y)*(1.-smoothstep(-783.1,-776.6,p.y))
		var y:=lerpf(168.645,163.97,clampf((p.y+796.)/13.,0.,1.))
		bed_result=lerpf(bed_result,y,fan)
	# The 4 m terrain cells straddle the deck seam at z=-797.
	# Grade both full cells to the same level, just above the stone lip.
	var landing_seal:float=(1.-smoothstep(4.04,7.85,absf(p.x-BRIDGE_SOUTH.x)))
	landing_seal*=smoothstep(-804.,-800.,p.y)*(1.-smoothstep(-796.,-792.,p.y))
	bed_result=lerpf(bed_result,168.579,landing_seal)
	if p.y>-857. and p.y<-832. and p.x>-80. and p.x<-49.:
		var north:=sample(p,NORTH_PATH.slice(0,4))
		var cap:=lerpf(168.65,171.55,clampf((-p.y-836.)/15.,0.,1.))
		var brushed:float=(1.-smoothstep(2.63,4.5,north.x))*smoothstep(-857.,-850.,p.y)*(1.-smoothstep(-837.,-832.5,p.y))
		bed_result=lerpf(bed_result,cap,brushed)
		var join:float=(1.-smoothstep(4.04,7.85,absf(p.x-BRIDGE_NORTH.x)))
		join*=smoothstep(-844.,-840.,p.y)*(1.-smoothstep(-832.,-828.,p.y))
		var sill:=lerpf(168.535,168.645,smoothstep(-832.,-840.,p.y))
		bed_result=lerpf(bed_result,sill,join)
	# The 4m heightfield needs a broad shoulder for a 2-3m walking tread.
	# Let the wear narrow separately, and leave the gate and waterline intact.
	if DESCENT_BOUNDS.has_point(p):
		var descent:=sample(p,LAKE_DESCENT)
		var upper_fork:=1.-smoothstep(-55.,-49.,p.x)
		var alpha:=1.-smoothstep(lerpf(2.75,3.75,upper_fork),lerpf(6.9,8.6,upper_fork),descent.x)
		alpha*=smoothstep(-68.4,-64.2,p.x)*(1.-smoothstep(-845.2,-838.6,p.y))
		alpha*=smoothstep(.964,1.022,r)
		# Past the fork, don't let the lower bench cut into the uphill
		# route. Protect the entire 4m grid around the uphill centerline.
		if p.y < -846.:
			var climb:=sample(p,[NORTH_PATH[1],NORTH_PATH[2],MARKET.PASSAGE[-1],NORTH_PATH[7]])
			alpha*=1.-(1.-smoothstep(4.3,7.1,climb.x))*(1.-smoothstep(-852.,-846.,p.y))
		bed_result=lerpf(bed_result,descent.y,alpha)
		# Round off the uphill corner at the second bend. The two shared
		# 4 m terrain cells otherwise carry a steep ridge into the tread
		# even when every point on the centerline grades correctly.
		if descent.z>.54 and descent.z<.76:
			var road_gap:=sample(p,[NORTH_PATH[2],MARKET.PASSAGE[-1],NORTH_PATH[7]]).x
			var verge:=smoothstep(4.1,5.35,road_gap)*(1.-smoothstep(3.85,6.25,descent.x))
			var ceiling:=descent.y+.96+maxf(0.,descent.x-3.5)*.91
			bed_result=lerpf(bed_result,minf(bed_result,ceiling),verge)
		if descent.z>.80:
			# Round the final approach into the same dry shore, retaining
			# the wet lake basin on the interior side of the waterline.
			var shore_verge:float=(1.-smoothstep(2.75,5.6,descent.x))*smoothstep(.954,1.010,r)
			bed_result=lerpf(bed_result,descent.y,shore_verge)
	if p.x>-77. and p.x<-34. and p.y>-854. and p.y<-780.:
		var road_gap:=absf(p.x-bridge_center_x(p.y)) if p.y<BRIDGE_SOUTH.z and p.y>BRIDGE_NORTH.z else INF
		road_gap=minf(road_gap,footway(p).x)
		for i in MARKET.MARKET_ROWS.size():
			var spot:Vector3=MARKET.MARKET_ROWS[i][0]
			road_gap=minf(road_gap,p.distance_to(Vector2(spot.x,spot.z)))
		for route:Array in MARKET.NORTH_JOIN+MARKET.SOUTH_JOIN:
			road_gap=minf(road_gap,sample(p,route).x)
		bed_result=RAIL.earth_at(p,bed_result,road_gap)
	# Raise the entire market bench, not individual foundations. Form its
	# downhill face and its uphill mountain shoulder from the same connected
	# terrain; last-mile terrace grading is independent of the old road paint.
	if p.x > -112. and p.x < -16. and p.y > -901. and p.y < -748.:
		bed_result=_market_shelves(p,bed_result,r)
	# The Falls Arcade stop is an underground destination, not a second
	# lake-facing portal. Wrap the last section and boarding platform in a
	# real shoulder continuous with the elevated south market bank.
	var terminal:=((p-Vector2(-33.3,-785.9))/Vector2(12.3,15.1)).length()
	if terminal<1.27:
		var bank:float=168.15+.16*sin(p.y*.39)+.13*cos(p.x*.79+p.y*.24)
		var cover:=1.-smoothstep(.64,1.26,terminal)
		bed_result=lerpf(bed_result,maxf(bed_result,bank),cover)
	if p.x>-73. and p.x<-38. and p.y>-890. and p.y<-858.:
		bed_result=_market_passage_terrain(p,bed_result)
		if p.x>-50. and p.y>-878. and p.y<-861.15:
			var road:=sample(p,NORTH_PATH.slice(3,8))
			var bore:=sample(p,MARKET.PASSAGE)
			var surface_road:float=(1.-smoothstep(2.35,4.3,road.x))*smoothstep(2.2,3.25,bore.x)
			surface_road*=smoothstep(4.3,6.1,sample(p,LAKE_DESCENT).x)
			bed_result=lerpf(bed_result,road.y-.06,surface_road)
		# The terminal shop shares a bank with the low pedestrian adit.
		# Keep its four-metre cells flush below its porch floor, not up
		# through the counter; the eastern portal flank stays untouched.
		var last_shop:Vector3=MARKET.MARKET_ROWS[7][0]
		var porch_clear:=1.-smoothstep(2.6,4.7,p.distance_to(Vector2(last_shop.x,last_shop.z)))
		porch_clear*=1.-smoothstep(-63.8,-62.2,p.x)
		bed_result=lerpf(bed_result,minf(bed_result,MARKET.DECK_Y-.065),porch_clear)
	# Raise just the glacial feeder, not the lake or the trestle. A narrow
	# bedrock berm confines the newly perched race until it reaches this lip.
	# The high west source and the east lake geometry keep their own levels.
	if p.x > -122.0 and p.x < -55.5 and p.y > -834.0 and p.y < -803.0:
		var race := sample(p,FLOW)
		var rise := smoothstep(-122.0,-113.5,p.x)
		var end := 1.0-smoothstep(-61.6,-55.5,p.x)
		var across := 1.0-smoothstep(6.0,10.8,race.x)
		var bank := smoothstep(2.7,6.2,race.x)*(1.0-smoothstep(6.5,9.4,race.x))
		var deck_keep := 1.0-smoothstep(-78.0,-64.0,p.x)
		var shelf := maxf(LAKE_Y-.90,race.y-.67+bank*1.18*deck_keep)
		# A real apron still sits below the lip, not on the beams.
		shelf = minf(shelf,162.02+deck_keep*1.85)
		var candidate:=lerpf(bed_result,shelf,rise*end*across)
		var rail_ground:=sample(p,RAIL.OPEN)
		if rail_ground.x<4.2:
			candidate=minf(candidate,rail_ground.y-.83)
		bed_result=candidate

	var build_gap:=sample(p,SOUTH_PATH)
	if p.x<-72. and p.y>-807. and p.y<-769.:
		var blend:=1.-smoothstep(2.45,6.4,build_gap.x)
		bed_result=lerpf(bed_result,build_gap.y-.03,blend)
	var south_market_road:=sample(p,MARKET.SOUTH_JOIN[0])
	if south_market_road.x<6.5:
		var banking:=1.-smoothstep(2.9,6.5,south_market_road.x)
		bed_result=lerpf(bed_result,south_market_road.y-.036,banking)
	# The first south junction shares two 4m collision cells. Blend its
	# public road up to the same datum as the market branch threshold.
	if p.x>-72. and p.x<-36. and p.y>-790. and p.y<-748.:
		var low_road:=sample(p,SOUTH_PATH.slice(0,6))
		var main_lane:float=(1.-smoothstep(3.10,6.35,low_road.x))
		bed_result=lerpf(bed_result,low_road.y-.032,main_lane)
		var join:=1.-smoothstep(2.5,5.2,p.distance_to(Vector2(-43.,-765.)))
		bed_result=lerpf(bed_result,149.02,join)
	# Hold the elevated public pass outside the bore and away from the
	# shorter low switchback. A full terrain cell needs support at each side.
	if p.x>-66. and p.x<-48. and p.y>-865. and p.y<-848.:
		var high_road:=sample(p,NORTH_PATH.slice(2,5))
		var road_lane:float=(1.-smoothstep(3.5,6.5,high_road.x))
		road_lane*=smoothstep(5.0,7.8,sample(p,LAKE_DESCENT).x)
		road_lane*=smoothstep(2.5,4.2,sample(p,MARKET.PASSAGE).x)
		bed_result=lerpf(bed_result,high_road.y-.045,road_lane)
	return SOUTH_WET.grade(p,bed_result)

static func _market_passage_terrain(p:Vector2,bed:float)->float:
	var route:Array=MARKET.PASSAGE
	var trail:=sample(p,route)
	if trail.x>11.5:return bed
	var result:=bed
	# Build a connected cap over the lining, not a loose rock arch.
	# Set both thresholds flush to the two walking approaches.
	var roof:=5.75+.62*sin(trail.z*PI)+.18*sin(p.x*.67+p.y*.51)
	var inside:=smoothstep(.02,.13,trail.z)*(1.-smoothstep(.84,.975,trail.z))
	var cover:float=inside*(1.-smoothstep(3.6,10.2,trail.x))
	result=lerpf(result,maxf(result,trail.y+roof),cover)
	for i:int in [0,route.size()-1]:
		var end:Vector3=route[i]
		var anchor:=Vector2(end.x,end.z)
		var toward:Vector3=route[1] if i==0 else route[i-1]
		var axis:Vector2=(Vector2(toward.x,toward.z)-anchor).normalized()
		var rel:=p-anchor
		var feed:=rel.dot(axis)
		var cross:=absf(rel.cross(axis))
		var high_mouth:=i!=0
		var pad:=smoothstep(-6.5,-2.9,feed)*(1.-smoothstep(2.30 if high_mouth else .5,5.0 if high_mouth else 4.05,feed))
		pad*=1.-smoothstep(3.25 if high_mouth else 2.3,5.4,cross)
		result=lerpf(result,end.y-.055,pad)
		if not high_mouth:
			# Bed the low portal's flanks in the same terrain so its vault
			# cannot read as a shell sticking out of an open snow cut.
			var shoulders:=smoothstep(2.15,2.95,cross)*(1.-smoothstep(5.05,8.25,cross))
			shoulders*=smoothstep(-1.42,.74,feed)*(1.-smoothstep(5.9,8.4,feed))
			var bank_y:=end.y+2.62+clampf(feed,0.,6.)*.48+.32*cos(cross*.83)
			result=lerpf(result,maxf(result,bank_y),shoulders)
	return result

static func _market_shelves(p:Vector2,bed:float,r:float)->float:
	var result:=bed
	var north:=p.y< -835.
	var south:=p.y> -799.
	if not north and not south:return result
	var row:=4 if north else 0
	# Use a broad mountain shoulder behind the line of stores. The dales
	# between the shoulder and unchanged peaks remain continuous terrain.
	var mountain_a:=Vector2(-94.,-861.) if north else Vector2(-82.,-771.)
	var mountain_b:=Vector2(-83.,-880.) if north else Vector2(-75.,-752.)
	var d0:=((p-mountain_a)/(Vector2(26.,30.) if north else Vector2(29.,28.))).length()
	var d1:=((p-mountain_b)/(Vector2(21.,23.) if north else Vector2(24.,25.))).length()
	var mass:=maxf(200.-28.*pow(d0,.85),198.-30.*pow(d1,1.06))
	mass+=1.15*sin(p.x*.41+p.y*.36)+.75*sin(p.y*.57-p.x*.25)
	var intact:float=smoothstep(1.01,1.16,r)*(1.-smoothstep(.63,1.25,minf(d0,d1)))
	if north:
		intact*=1.-smoothstep(-846.,-836.3,p.y)
		intact*=1.-(1.-smoothstep(4.8,9.2,sample(p,NORTH_PATH).x))
	else:
		intact*=smoothstep(-795.,-788.,p.y)
		intact*=(1.-smoothstep(-59.,-47.,p.x))*smoothstep(4.6,8.8,sample(p,SOUTH_PATH).x)
	result=lerpf(result,maxf(result,mass),intact)
	var shop_line:Array[Vector3]=[]
	var frontage:Array[Vector3]=[]
	var mountain_line:Array[Vector3]=[]
	for i in range(row,row+4):
		var store:Vector3=MARKET.MARKET_ROWS[i][0]
		var porch:=MARKET.front(i)
		var face:=(porch-store).slide(Vector3.UP).normalized()
		shop_line.append(store)
		frontage.append(porch)
		mountain_line.append(store-face*14.5)
	var spine:=sample(p,shop_line)
	var front:=sample(p,frontage)
	var gap:=minf(spine.x,front.x)
	# Carry the mountainside along the bent street instead of keeping
	# the old straight cut behind the storefronts.
	var buttress:=sample(p,mountain_line)
	var buttress_top:=185.5+3.6*sin(buttress.z*PI)+1.2*cos(p.x*.32+p.y*.37)
	var back:float=(1.-smoothstep(6.1,17.5,buttress.x))*smoothstep(5.3,11.3,gap)
	var main_road:=sample(p,NORTH_PATH if north else SOUTH_PATH)
	back*=smoothstep(4.2,7.5,main_road.x)*smoothstep(1.015,1.14,r)
	result=lerpf(result,maxf(result,buttress_top),back*.83)
	var lane:=MARKET.DECK_Y-.043
	# Broader than a single collision cell so the mesh doesn't leave a
	# narrow uphill lip through the porch or slope into the walking lane.
	var shoulder:=1.-smoothstep(5.35,11.9,gap)
	var road:=sample(p,NORTH_PATH if north else SOUTH_PATH)
	# A separately graded branch from the established road preserves its climb.
	var road_protection:float=smoothstep(2.1,5.9,road.x)
	shoulder*=lerpf(road_protection,1.0,1.-smoothstep(3.4,5.15,gap))
	result=lerpf(result,lane,shoulder)
	var connects:=MARKET.NORTH_JOIN if north else MARKET.SOUTH_JOIN
	for route:Array in connects:
		var seam:=sample(p,MARKET.rounded_join(route))
		var join:=1.-smoothstep(3.45,6.15,seam.x)
		var ramp_height:=seam.y-.30
		if seam.z<.07 and route[0].y==MARKET.DECK_Y:ramp_height=MARKET.DECK_Y-.035
		result=lerpf(result,ramp_height,join)
	# Reserve the whole shop/porch footprint plus walking lane. Use the
	# four anchor pairs instead of chopping holes around individual posts.
	var tread:=INF
	for i in range(row,row+3):
		var a_store:Vector3=MARKET.MARKET_ROWS[i][0]
		var b_store:Vector3=MARKET.MARKET_ROWS[i+1][0]
		var a_porch:=MARKET.front(i)
		var b_porch:=MARKET.front(i+1)
		var inner:=a_store.lerp(a_porch,.28)
		var outer:=b_store.lerp(b_porch,.28)
		var axis:=Vector2(outer.x-inner.x,outer.z-inner.z)
		var local:=p-Vector2(inner.x,inner.z)
		tread=minf(tread,(local-axis*clampf(local.dot(axis)/axis.length_squared(),0.,1.)).length())
	result=lerpf(result,lane,1.-smoothstep(3.75,6.5,tread))
	for i in range(row,row+4):
		var site:Vector3=MARKET.MARKET_ROWS[i][0]
		var foundation:=p.distance_to(Vector2(site.x,site.z))
		result=lerpf(result,lane,1.-smoothstep(4.10,6.2,foundation))
	# Keep the original pass above the lower market. Rejoin its real
	# uphill profile at and beyond the northern fork, not the flat
	# foundation feather on the other side of the walls.
	if north and p.y < -843.2:
		var keep_pass:float=(1.-smoothstep(2.75,5.10,road.x))*(1.-smoothstep(-849.5,-843.2,p.y))
		result=lerpf(result,bed,keep_pass)
	# Deck gate should not be affected by the width of the curved shoulder.
	var gate:=BRIDGE_NORTH if north else BRIDGE_SOUTH
	var apron:float=(1.-smoothstep(3.65,5.4,absf(p.x-gate.x)))*(1.-smoothstep(1.6,3.1,absf(p.y-gate.z)))
	result=lerpf(result,MARKET.DECK_Y-.04,apron)
	if north:
		# The market connector and the rocky descent share a landing.
		# Keep the terrain flush with the paving here so returning from
		# the lake can't run into the edge of an otherwise flat sidewalk.
		var throat:float=((1.-smoothstep(3.15,5.25,absf(p.x+67.95)))*
			(1.-smoothstep(2.6,4.1,absf(p.y+839.30))))
		result=lerpf(result,MARKET.DECK_Y+.036,throat)
	if south and p.x>-77. and p.x<-46. and p.y<-793.0:
		var rail:=sample(p,RAIL.OPEN)
		var open_cut:float=(1.-smoothstep(1.65,4.45,rail.x))*smoothstep(-794.3,-798.55,p.y)
		result=lerpf(result,minf(result,bed),open_cut)
	return result

static func bridge_offset(t:float) -> float:
	# S bend returns square to the gate roads and has no sudden tangent.
	return 3.8*sin(TAU*t)*sin(PI*t)

static func bridge_center_x(z:float) -> float:
	var t:=clampf((BRIDGE_SOUTH.z-z)/(BRIDGE_SOUTH.z-BRIDGE_NORTH.z),0.,1.)
	return BRIDGE_SOUTH.x+bridge_offset(t)

## Only the two redundant legacy road strands lose their visible path
## paint. Physical slopes and protective footprints remain unchanged.
## The verified new through-route is the southern market, bridge and
## northern pedestrian tunnel; don't direct players down blocked spurs.
static var _retired:Array=[]
static var _kept:Array=[]
static func retired_road_mask(p:Vector2)->float:
	if p.x< -91. or p.x> -35. or p.y< -878. or p.y> -755.:return 0.
	if _retired.is_empty():                                      # (worked out once: it's asked a couple of hundred thousand times)
		var old_s:Array=[Vector3(-43.,149.,-765.),Vector3(-50.,153.4,-776.),Vector3(-58.,156.55,-784.),Vector3(-65.,159.4,-792.),BRIDGE_SOUTH]
		var old_n:Array=[BRIDGE_NORTH,Vector3(-67.6,160.73,-842.),Vector3(-59.2,163.6,-851.),Vector3(-49.8,170.,-866.),MARKET.PASSAGE[-1]]
		for route:Array in [old_s,SOUTH_PATH.slice(2,8),old_n,NORTH_PATH.slice(1,5)]:_retired.append([route,_box(route)])
		for route:Array in [SOUTH_PATH.slice(0,2),MARKET.SOUTH_JOIN[0],MARKET.SOUTH_JOIN[1],MARKET.NORTH_JOIN[0],MARKET.NORTH_JOIN[1],MARKET.sidewalk(0),MARKET.sidewalk(4),NORTH_PATH.slice(4,8),LAKE_DESCENT]:_kept.append([route,_box(route)])
	var old_gap:=6.01                                            # (past 6 it makes no difference)
	for it:Array in _retired:
		if _off(p,it[1])<old_gap:old_gap=minf(old_gap,sample(p,it[0]).x)
	var retired:=1.-smoothstep(3.2,6.0,old_gap)
	if retired<.001:return 0.
	var keep:=5.41                                               # (nor past 5.4 here)
	for it:Array in _kept:
		if _off(p,it[1])<keep:keep=minf(keep,sample(p,it[0]).x)
	retired*=smoothstep(2.8,5.4,keep)
	var deck_range:=smoothstep(5.0,8.0,p.distance_to(Vector2(BRIDGE_SOUTH.x,BRIDGE_SOUTH.z)))*smoothstep(5.0,8.0,p.distance_to(Vector2(BRIDGE_NORTH.x,BRIDGE_NORTH.z)))
	return retired*deck_range

static func trail_ink(p: Vector2) -> float:
	if not BOUNDS.has_point(p):return 0.
	var d:=footway(p,false).x+.19*sin(p.x*2.6+p.y*1.27)
	var grassway:=.72*(1.-smoothstep(.82,2.65,d))*(1.-retired_road_mask(p))
	for route:Array in [MARKET.SOUTH_JOIN[0],MARKET.SOUTH_JOIN[1],MARKET.NORTH_JOIN[0],MARKET.NORTH_JOIN[1]]:
		var near:=sample(p,route).x
		grassway=maxf(grassway,.58*(1.-smoothstep(.5,2.1,near)))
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
