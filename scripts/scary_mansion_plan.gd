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
# An independent scenic west-flank connection from the lower Spires
# highway. It curves around the natural ridge and joins the forecourt
# from the front side of the great stair (not via a railing crossing).
const SECOND_ENTRY:=Vector3(-31.,102.905,-572.714)
const SECOND_ROAD:=[SECOND_ENTRY,Vector3(-42.,108.,-581.),Vector3(-53.,113.,-590.),
	Vector3(-62.,118.3,-602.),Vector3(-64.,122.,-615.),Vector3(-58.,128.,-626.),
	Vector3(-46.,135.,-635.),Vector3(-56.,140.,-645.),Vector3(-47.,146.,-654.),
	Vector3(-36.,151.2,-657.),Vector3(-24.,151.2,-657.)]
const BOUNDS:=Rect2(-60.,-749.,104.,96.)
const SECOND_BOUNDS:=Rect2(-80.,-670.,67.,107.)
const FOOT:=Rect2(-53.,-729.,58.,56.)
const CORE:=Rect2(-47.,-723.,46.,38.)
const EAST_WING:=Rect2(-16.,-686.,14.,10.)
const WEST_WING:=Rect2(-46.,-686.,14.,8.)
const N_LOOK:=Vector3(0.,32.,-16.4)
const S_LOOK:=Vector3(0.,32.,16.4)
static func nearest(p:Vector2,line:Array=ROAD)->Vector3:
	var best:=Vector3(INF,0.,0.)
	for i in line.size()-1:
		var a:Vector3=line[i];var b:Vector3=line[i+1]
		var x:=Vector2(a.x,a.z);var d:=Vector2(b.x,b.z)-x
		var t:=clampf((p-x).dot(d)/d.length_squared(),0.,1.)
		var gap:=p.distance_to(x+d*t)
		if gap<best.x:best=Vector3(gap,lerpf(a.y,b.y,t),float(i)+t)
	return best
static func grade(x:float,z:float,h:float)->float:
	var p:=Vector2(x,z)
	if not BOUNDS.has_point(p) and not SECOND_BOUNDS.has_point(p):return h
	var result:=h
	if BOUNDS.has_point(p):
		var n:=nearest(p)
		var w:float=(1.-smoothstep(4.5,8.7,n.x))*lerpf(.35,1.,smoothstep(0.,.85,n.z))
		result=lerpf(result,n.y-.08,w)
	if SECOND_BOUNDS.has_point(p):
		var n:=nearest(p,SECOND_ROAD)
		var w:float=(1.-smoothstep(4.5,8.7,n.x))*lerpf(.35,1.,smoothstep(0.,.85,n.z))
		# Both arrival roads have the same exact forecourt elevation.
		# Do not alter the first path's final staircase geometry.
		var old:=nearest(p)
		if BOUNDS.has_point(p):w*=lerpf(.2,1.,smoothstep(1.5,4.5,old.x))
		result=lerpf(result,n.y-.08,w)
	# Clear the entire native interior—including boundary triangles and
	# stairwell subfloor—not just the central grid. Feather outside the
	# masonry, never let snow/terrain pierce walls or inhabited rooms.
	var off:=Vector2(maxf(0.,maxf(CORE.position.x-p.x,p.x-CORE.end.x)),maxf(0.,maxf(CORE.position.y-p.y,p.y-CORE.end.y)))
	var core_weight:=1.-smoothstep(0.,5.0,off.length())
	result=lerpf(result,CENTER.y-.66,core_weight)
	for wing:Rect2 in [EAST_WING,WEST_WING]:
		var edge:=Vector2(maxf(0.,maxf(wing.position.x-p.x,p.x-wing.end.x)),maxf(0.,maxf(wing.position.y-p.y,p.y-wing.end.y)))
		result=lerpf(result,minf(result,CENTER.y-.66),1.-smoothstep(0.,3.8,edge.length()))
	# Broad ancient entry stairs climb the final 7.8m into the door.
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
	return (BOUNDS.has_point(p) and (FOOT.has_point(p) or nearest(p).x<5.5)) or (SECOND_BOUNDS.has_point(p) and nearest(p,SECOND_ROAD).x<5.2)
static func ink(p:Vector2)->float:
	var a:=.86*(1.-smoothstep(2.4,4.6,nearest(p).x)) if BOUNDS.has_point(p) else 0.
	var b:=.78*(1.-smoothstep(2.2,4.4,nearest(p,SECOND_ROAD).x)) if SECOND_BOUNDS.has_point(p) else 0.
	return maxf(a,b)
