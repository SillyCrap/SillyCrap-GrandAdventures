extends RefCounted
## East Spires shoulder, outside Walter's town, the rope corridors, Alf's
## signed fork and Cheeks' camp. World points are actual walkable heights.
const ANCHOR:=Vector3(150.,131.5,-585.)
const LEGACY_ANCHOR:=Vector3(103.,54.65,-382.)
const ROUTE:=[Vector3(135.2,109.55,-627.),Vector3(142.,112.,-628.),
	Vector3(147.,114.,-622.),Vector3(148.,116.7,-614.),Vector3(145.,117.2,-605.5),
	Vector3(148.,122.,-596.),Vector3(144.,126.1,-586.),
	Vector3(143.5,129.1,-576.5),Vector3(147.,131.5,-568.),
	Vector3(150.,131.5,-568.)]
# East Homes' existing raised gallery crosses the straight old map line.
# Follow its open central lane, skirt the outer end, then rejoin the trail.
const PUBLIC_CONNECTOR:=[Vector3(118.,106.,-612.),Vector3(124.,106.,-613.72),
    Vector3(130.,106.4,-615.43),Vector3(134.,107.1,-617.2),
    Vector3(133.3,108.5,-622.),Vector3(133.0,109.8,-627.),Vector3(134.,110.,-631.)]
const BOUNDS:=Rect2(118.,-640.,94.,86.)
const FOOTPRINT:=Rect2(147.,-607.,57.,44.)
const UPPER:=4.60
const SKY:=8.80
const ROOM_MIN:=Vector3(0.,-.12,-14.)
const ROOM_MAX:=Vector3(36.,8.74,11.)
const SKY_MIN:=Vector3(5.,8.78,-10.)
const SKY_MAX:=Vector3(25.,12.60,5.)
const VIS_MIN:=Vector3(-7.,-4.,-22.)
const VIS_MAX:=Vector3(52.,16.,22.)

static func nearest(p:Vector2,line:Array=ROUTE)->Vector3:
	var best:=Vector3(INF,0.,0.)
	for i in line.size()-1:
		var a:Vector3=line[i];var b:Vector3=line[i+1]
		var q:=Vector2(a.x,a.z)
		var d:=Vector2(b.x,b.z)-q
		var t:=clampf((p-q).dot(d)/d.length_squared(),0.,1.)
		var gap:=p.distance_to(q+d*t)
		if gap<best.x:best=Vector3(gap,lerpf(a.y,b.y,t),float(i)+t)
	return best

static func grade(x:float,z:float,h:float)->float:
	var p:=Vector2(x,z)
	if not BOUNDS.has_point(p):return h
	var at:=nearest(p)
	# Only the selected side road is regraded; blend in on the parent
	# highway. The fully supported timber deck is the final walking skin.
	var weight:float=1.-smoothstep(5.8,10.5,at.x)
	# The first full grid cell is flush with the existing highway, then
	# the road bed eases below the supported timber walking tread.
	var relief:=lerpf(.02,.67,smoothstep(.05,.85,at.z))
	var result:=lerpf(h,at.y-relief,weight)
	if FOOTPRINT.has_point(p):
		# Keep the inland footings and cliffs, but remove any intrusion
		# into the ground floor. Don't fill or level the dramatic gorge.
		var margin:=minf(minf(p.x-FOOTPRINT.position.x,FOOTPRINT.end.x-p.x),minf(p.y-FOOTPRINT.position.y,FOOTPRINT.end.y-p.y))
		result=lerpf(result,minf(result,ANCHOR.y-.68),smoothstep(0.,3.2,margin))
	# A narrow round-ended continuation of the existing town's central
	# footpath. Keep the first span between the original galleries intact.
	var old:=nearest(p,PUBLIC_CONNECTOR)
	var public_weight:float=(1.-smoothstep(2.8,6.0,old.x))*smoothstep(1.25,2.,old.z)
	return lerpf(result,old.y,public_weight)

static func clear(p:Vector2)->bool:
	return BOUNDS.has_point(p) and (nearest(p).x<5.8 or (nearest(p,PUBLIC_CONNECTOR).x<3.8 and nearest(p,PUBLIC_CONNECTOR).z>1.25) or FOOTPRINT.has_point(p))

static func ink(p:Vector2)->float:
	return maxf(.75*(1.-smoothstep(2.3,4.4,nearest(p).x)),.8*(1.-smoothstep(2.3,4.0,nearest(p,PUBLIC_CONNECTOR).x))) if BOUNDS.has_point(p) else 0.
