extends RefCounted
const TRAINING:=preload("res://scripts/chick_camp_training_landform.gd")
## The broad eastern shoulder between the Lantern Pass and Wind-Bell bends.
## Ground mesh and native HeightMap share the same shelf and rounded trail.
const ORIGIN := Vector3(64.,84.,-492.)
const PAD := Rect2(32.,-520.,64.,56.)
const BOUNDS := Rect2(4.,-535.,110.,149.)
const ROUTE := [
	Vector3(20.,60.,-392.),Vector3(23.,60.5,-398.),Vector3(26.,63.,-408.),
	Vector3(25.,66.,-419.),Vector3(32.,69.,-430.),Vector3(45.,72.,-437.),
	Vector3(58.,75.,-441.),Vector3(70.,77.,-450.),Vector3(72.,79.8,-459.),
	Vector3(68.,82.6,-467.),Vector3(64.,84.,-470.),Vector3(64.,84.,-477.)]
const START := ORIGIN+Vector3(-3.,0.,3.0)
const FIRE := ORIGIN+Vector3(9.,0.,12.)
const OLD_CHECKPOINT := Vector3(-22.095,5.795,38.339)
const NEW_CHECKPOINT := FIRE+Vector3(0,.515,0)
const DRILL := Vector3(-3.3,0,4.7)
const SELL := ORIGIN+Vector3(-16.,0.,5.)
const STOPS := [
	[ORIGIN+DRILL+Vector3(0,0,-2.2),"drill",12.,0.],
	[ORIGIN+Vector3(-8.,0.,4.),"walk",.1],
	[SELL,"sell",25.,-PI*.5,"eggs"],
	[ORIGIN+Vector3(-10.,0.,-6.),"walk",.1],
	[ORIGIN+Vector3(-4.,0.,-10.),"drill",12.,0.],
	[ORIGIN+Vector3(8.,0.,-10.),"walk",.1],
	[ORIGIN+Vector3(13.,0.,0.),"drill",12.,0.],
	[ORIGIN+Vector3(8.,0.,10.),"walk",.1],
	[ORIGIN+Vector3(-3.,0.,10.),"walk",.1]
]
static var _rounded:=PackedVector3Array()

static func route()->PackedVector3Array:
	if _rounded.is_empty():
		for i in ROUTE.size()-1:
			var a:Vector3=ROUTE[maxi(i-1,0)]
			var b:Vector3=ROUTE[i]
			var c:Vector3=ROUTE[i+1]
			var d:Vector3=ROUTE[mini(i+2,ROUTE.size()-1)]
			var n:=ceili(b.distance_to(c))
			for j in n:
				var t:=float(j)/n
				var p:=b.cubic_interpolate(c,a,d,t)
				p.y=lerpf(b.y,c.y,t)
				_rounded.append(p)
		_rounded.append(ROUTE[-1])
	return _rounded

static func sample(p:Vector2)->Vector2:
	var out:=Vector2(INF,0)
	var pts:=route()
	for i in pts.size()-1:
		var a:=Vector2(pts[i].x,pts[i].z)
		var b:=Vector2(pts[i+1].x,pts[i+1].z)
		var t:=clampf((p-a).dot(b-a)/(b-a).length_squared(),0.,1.)
		var d:=p.distance_to(a.lerp(b,t))
		if d<out.x:out=Vector2(d,lerpf(pts[i].y,pts[i+1].y,t))
	return out

static func pad_distance(p:Vector2)->float:
	return p.distance_to(p.clamp(PAD.position,PAD.end))

static func grade(x:float,z:float,h:float)->float:
	var p:=Vector2(x,z)
	if not BOUNDS.has_point(p):return TRAINING.grade(p,h)
	var shelf:=1.-smoothstep(0.,15.,pad_distance(p))
	h=lerpf(h,ORIGIN.y,shelf)
	var road:=sample(p)
	var blend:float=1.-smoothstep(6.5,13.,road.x)
	# Feather only the first bend over the old public climb.
	blend*=smoothstep(-392.,-398.,z)
	return TRAINING.grade(p,lerpf(h,road.y,blend))

static func clear_plants(p:Vector2)->bool:
	if TRAINING.clear_plants(p):return true
	if not BOUNDS.has_point(p):return false
	return pad_distance(p)<1.5 or sample(p).x<6.0

static func formation(slot:int,center:=DRILL)->Vector3:
	return center+Vector3(-2.8+1.4*(slot%5),0.,float(floori(slot/5.))*1.5)

static func migrate_checkpoint(at:Vector3)->Vector3:
	return NEW_CHECKPOINT if at.distance_to(OLD_CHECKPOINT)<.30 else at

static func ink(p:Vector2)->float:
	if not BOUNDS.has_point(p):return TRAINING.ink(p)
	var road:=.88*(1.-smoothstep(2.2,5.1,sample(p).x))
	var q:=p-Vector2(ORIGIN.x,ORIGIN.z)
	if absf(q.x)<17. and absf(q.y)<19.:
		road=maxf(road,.50*(1.-smoothstep(10.,15.,absf(q.x)))*(1.-smoothstep(12.,18.,absf(q.y))))
	return maxf(road,TRAINING.ink(p))
