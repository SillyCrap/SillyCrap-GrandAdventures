extends RefCounted
## Surveyed central ridge in the owner's marked green polygon.
const CENTER:=Vector3(-24.,159.,-704.)
const FLOOR_H:=8.0
const ROAD_ENTRY:=Vector3(32.,138.80,-738.325)
const ROAD:=[ROAD_ENTRY,Vector3(28.,140.4,-732.),Vector3(25.,143.1,-725.),
	Vector3(18.,145.4,-718.),Vector3(15.,147.9,-709.),Vector3(18.,149.5,-700.),
	Vector3(10.,150.3,-691.),Vector3(0.,150.7,-672.),Vector3(-8.,151.,-659.),Vector3(-24.,151.2,-657.),
	Vector3(-24.,151.2,-660.),Vector3(-24.,154.7,-671.),
	Vector3(-24.,154.7,-675.),Vector3(-24.,159.,-686.)]
const BOUNDS:=Rect2(-60.,-749.,104.,96.)
const FOOT:=Rect2(-49.,-725.,50.,46.)
const N_LOOK:=Vector3(0.,32.,-16.4)
const S_LOOK:=Vector3(0.,32.,16.4)
static func nearest(p:Vector2)->Vector3:
	var best:=Vector3(INF,0.,0.)
	for i in ROAD.size()-1:
		var a:Vector3=ROAD[i];var b:Vector3=ROAD[i+1]
		var x:=Vector2(a.x,a.z);var d:=Vector2(b.x,b.z)-x
		var t:=clampf((p-x).dot(d)/d.length_squared(),0.,1.)
		var gap:=p.distance_to(x+d*t)
		if gap<best.x:best=Vector3(gap,lerpf(a.y,b.y,t),float(i)+t)
	return best
static func grade(x:float,z:float,h:float)->float:
	var p:=Vector2(x,z)
	if not BOUNDS.has_point(p):return h
	var n:=nearest(p)
	var w:float=1.-smoothstep(4.5,8.7,n.x)
	# Fade the intervention at the public road. The branch begins at the
	# exact original hiking height and becomes its own graded shoulder.
	w*=lerpf(.35,1.,smoothstep(0.,.85,n.z))
	var result:=lerpf(h,n.y-.08,w)
	if FOOT.has_point(p):
		var margin:=minf(minf(p.x-FOOT.position.x,FOOT.end.x-p.x),minf(p.y-FOOT.position.y,FOOT.end.y-p.y))
		result=lerpf(result,CENTER.y-.16,smoothstep(0.,4.,margin))
	# Broad ancient entry stairs climb the final 2.2m into the door.
	# Terrain follows beneath the real staircase's smooth collision.
	var local:=p-Vector2(CENTER.x,CENTER.z)
	if local.y>=18. and local.y<=44.:
		var stair_y:float=CENTER.y+entry_y(local.y)-.10+.20*smoothstep(42.,44.,local.y)
		result=lerpf(result,stair_y,1.-smoothstep(4.7,8.0,absf(local.x)))
	return result
static func entry_y(z:float)->float:
	if z>=33.:return lerpf(-4.3,-7.8,clampf((z-33.)/11.,0.,1.))
	if z>=29.:return -4.3
	return lerpf(0.,-4.3,clampf((z-18.)/11.,0.,1.))
static func clear(p:Vector2)->bool:
	return BOUNDS.has_point(p) and (FOOT.has_point(p) or nearest(p).x<5.5)
static func ink(p:Vector2)->float:
	return .86*(1.-smoothstep(2.4,4.6,nearest(p).x)) if BOUNDS.has_point(p) else 0.
