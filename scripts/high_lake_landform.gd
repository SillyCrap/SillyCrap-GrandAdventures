extends RefCounted
## One of the snowy pockets north of the Spires–Monastery approach.
## A broad basin, retained south rim, and two dry trails on the east shore.
const CENTER := Vector2(31.4,-800.90)
const RADII := Vector2(49.7,37.5)
const LAKE_Y := 145.48
const TOE := Vector2(39.45,-756.35)
const TOE_RADIUS := Vector2(5.25,3.20)
const TOE_Y := 138.76
const HOME := Vector3(91.,157.60,-770.)
const THAW_POOLS := [
	[Vector2(84.03,-768.0),Vector2(3.2,3.33)],
	[Vector2(98.7,-766.1),Vector2(3.10,3.42)]]
const THAW_Y := 157.32
const PATH := [
	Vector3(51.,136.94,-738.1),Vector3(51.7,140.78,-746.4),
	Vector3(56.1,144.15,-753.8),Vector3(62.2,146.55,-760.35),
	Vector3(69.7,148.52,-762.4),Vector3(77.2,151.22,-760.8),
	Vector3(85.7,154.33,-758.9),Vector3(90.45,156.55,-763.0),
	Vector3(91.0,157.6,-768.64)]
const SHORE := [
	Vector3(62.2,146.55,-760.35),Vector3(66.4,147.12,-764.18),
	Vector3(74.9,147.13,-772.3),Vector3(81.9,147.83,-781.2),
	Vector3(81.55,148.55,-790.9),Vector3(79.82,149.52,-799.1),
	Vector3(72.45,151.08,-805.2)]
const VISTA_SPUR := [
	Vector3(56.1,144.15,-753.8),Vector3(61.45,146.67,-751.75),
	Vector3(68.2,149.41,-752.62)]
const BRIDGE_EAST := Vector3(57.0,147.28,-767.86)
const BRIDGE_WEST := Vector3(41.18,147.28,-768.19)
const BRIDGE_APPROACH := [
	Vector3(62.2,146.55,-760.35),Vector3(59.35,147.18,-764.54),
	Vector3(58.8,147.24,-767.76),BRIDGE_EAST]
const WEST_BANK := [
	BRIDGE_WEST,Vector3(38.26,147.19,-768.24),Vector3(34.45,147.47,-767.8),
	Vector3(28.49,147.9,-766.95),Vector3(21.12,148.33,-767.20),
	Vector3(13.85,148.86,-769.56),Vector3(6.25,149.51,-772.46),
	Vector3(-1.32,150.18,-775.63)]
const FLOW := [
	Vector3(52.0,145.48,-769.2),Vector3(48.0,145.44,-766.0),
	Vector3(47.40,145.10,-765.50),Vector3(46.59,142.7,-764.50),
	Vector3(45.65,140.06,-763.28),Vector3(39.0,138.76,-756.0),
	Vector3(38.35,138.75,-754.1)]
const BOUNDS := Rect2(-42.5,-865.0,152.0,135.0)

static func contour(a: float) -> float:
	return 1.0+.071*sin(a*3.0+.58)+.061*cos(a*5.0-1.6)+.032*sin(a*9.0)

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
	var side:=sample(p,SHORE)
	var vista:=sample(p,VISTA_SPUR)
	var bridge_at:=sample(p,BRIDGE_APPROACH)
	var west:=sample(p,WEST_BANK)
	if side.x<best.x: best=side
	if vista.x<best.x: best=vista
	if bridge_at.x<best.x: best=bridge_at
	if west.x<best.x: best=west
	return best

static func grade(p: Vector2, h: float, clearance: float) -> float:
	if not BOUNDS.has_point(p): return h
	var r:=lake_r(p)
	var waterbed:=LAKE_Y-4.4+4.84*smoothstep(.16,1.025,r)+3.40*smoothstep(.93,1.31,r)
	var bank:=1.0-smoothstep(.99,1.62,r)
	var changed:=lerpf(h,waterbed,bank)
	var outfall:=((p-TOE)/TOE_RADIUS).length()
	var receiver:=TOE_Y-1.05+2.32*smoothstep(.60,1.20,outfall)
	changed=lerpf(changed,receiver,1.0-smoothstep(.89,1.58,outfall))
	var water:=sample(p,FLOW)
	var water_cut:=((1.0-smoothstep(2.4,5.35,water.x))*smoothstep(.025,.13,water.z)*
		(1.0-smoothstep(.87,1.0,water.z)))
	var bed:=water.y-1.24+maxf(0.,water.x-1.65)*.56
	changed=lerpf(changed,minf(changed,bed),water_cut)
	# Open the downstream-facing notch so the waterfall is legible on
	# approach rather than entirely lost behind the snow shoulder. Fade
	# the cut out before the lake rim and restore the higher dry tread next.
	# Cove shoulders are solid at both bridge approaches; do not raise
	# any ground between them. The lake still occupies the span.
	var east_pad:=1.0-smoothstep(1.25,4.1,p.distance_to(Vector2(57.8,-767.88)))
	var west_pad:=1.0-smoothstep(1.58,4.35,p.distance_to(Vector2(40.10,-768.22)))
	changed=lerpf(changed,147.24,maxf(east_pad,west_pad))
	var notch_q := (p-Vector2(51.1,-756.6))/Vector2(6.1,8.0)
	var notch := ((1.0-smoothstep(.30,1.0,notch_q.length()))*
		smoothstep(-764.2,-760.8,p.y))
	var concave := 140.32+clampf((-p.y-754.0)*.28,0.0,2.65)
	changed=lerpf(changed,minf(changed,concave),notch*.94)
	var walk:=footway(p)
	changed=lerpf(changed,walk.y,1.-smoothstep(2.46,6.62,walk.x))
	var home:=(p-Vector2(HOME.x,HOME.z)).abs()
	var clearing:=1.-smoothstep(1.0,1.57,maxf(home.x/8.38,home.y/6.7))
	changed=lerpf(changed,HOME.y-.032,clearing)
	for row: Array in THAW_POOLS:
		var rr:=((p-Vector2(row[0]))/Vector2(row[1])).length()
		if rr<1.48:
			var pit:=HOME.y-.88+.90*smoothstep(.36,1.14,rr)
			changed=lerpf(changed,minf(changed,pit),1.-smoothstep(1.0,1.48,rr))
	# Keep the blue channel under the suspension deck, including the
	# shallow eastern lip that otherwise protrudes into the return walk.
	var ba:=Vector2(BRIDGE_WEST.x,BRIDGE_WEST.z)
	var bb:=Vector2(BRIDGE_EAST.x,BRIDGE_EAST.z)-ba
	var along:=clampf((p-ba).dot(bb)/bb.length_squared(),0.,1.)
	var gap:=p.distance_to(ba+bb*along)
	var under_deck:=(1.-smoothstep(1.55,4.22,gap))*smoothstep(.018,.175,along)*(1.-smoothstep(.81,.98,along))
	changed=lerpf(changed,minf(changed,LAKE_Y-.52),under_deck)
	# Don't regrade the main walk or its running shoulder. Its first fork
	# is near-matched to the old switchback; there is no route closure.
	return lerpf(h,changed,smoothstep(3.45,10.6,clearance))

static func trail_ink(p: Vector2) -> float:
	if not BOUNDS.has_point(p):return 0.
	var d:=footway(p).x+.19*sin(p.x*2.6+p.y*1.27)
	var grassway:=.58*(1.-smoothstep(.70,2.57,d))
	var muddy:=(p-Vector2(HOME.x,HOME.z+2.3))/Vector2(7.1,4.5)
	return maxf(grassway,.98*(1.-smoothstep(.60,1.01,muddy.length()+.07*sin(p.x*1.61+p.y*.781))))

static func wet_stone(p: Vector2) -> float:
	if not BOUNDS.has_point(p): return 0.
	var c:=sample(p,FLOW)
	return .84*(1.-smoothstep(1.4,3.32,c.x))*smoothstep(.08,.20,c.z)*(1.-smoothstep(.87,1.,c.z))

static func clear_plants(p: Vector2) -> bool:
	return BOUNDS.has_point(p) and (lake_r(p)<1.055 or ((p-TOE)/TOE_RADIUS).length()<1.18 		or footway(p).x<2.40 or sample(p,FLOW).x<3.1 		or Rect2(HOME.x-8.74,HOME.z-6.7,17.48,15.0).has_point(p))
