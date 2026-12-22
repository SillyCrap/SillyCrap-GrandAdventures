extends RefCounted
## Pit Coliseum: a real hollowed western mountain valley, using native heightfield.
## The spur leaves the upper trail east of the patrol outpost, before the bowl.
const CENTER:=Vector3(-160.,109.,-644.)
const FLOOR_Y:=109.
const RIM_Y:=129.
const RIM_RADIUS:=34.
const GATE:=Vector3(-160.,126.2,-609.)
const FIRE:=Vector3(-158.,125.8,-601.5)
const ARRIVAL:=Vector3(-160.,126.2,-609.)
const GONG:=Vector3(-160.,109.,-631.)
const BOUNDS:=Rect2(-208.,-691.,98.,163.)
const APPROACH:=[Vector3(-132.,92.15,-538.),
	Vector3(-133.5,94.,-547.),Vector3(-143.,98.2,-557.),Vector3(-154.,105.,-570.),
	Vector3(-158.,111.6,-582.),Vector3(-173.,117.1,-594.),
	Vector3(-177.,121.2,-601.),Vector3(-174.,124.4,-609.),GATE]
static var _approach:=PackedVector3Array()
static var _ramp:=PackedVector3Array()
static var _side_spur:=PackedVector3Array()
static func _curve(points:Array)->PackedVector3Array:
	var out:=PackedVector3Array()
	for i in points.size()-1:
		var a:Vector3=points[maxi(0,i-1)];var b:Vector3=points[i]
		var c:Vector3=points[i+1];var d:Vector3=points[mini(points.size()-1,i+2)]
		var n:=maxi(5,ceili(b.distance_to(c)*.55))
		for j in n:
			var t:=float(j)/n
			var p:=b.cubic_interpolate(c,a,d,t)
			p.y=lerpf(b.y,c.y,t)
			out.append(p)
	out.append(points.back());return out

static func approach()->PackedVector3Array:
	if _approach.is_empty():_approach=_curve(APPROACH)
	return _approach

## The sole fighting descent is broad, grades gently, and curls around the
## inside of the tiers. Its entire length is native collision.
static func ramp()->PackedVector3Array:
	if _ramp.is_empty():
		var controls:Array=[GATE]
		for i in range(1,23):
			var t:=float(i)/22.
			var a:=t*PI*1.02
			var r:=lerpf(35.,16.,t)
			controls.append(CENTER+Vector3(sin(a)*r,lerpf(GATE.y,FLOOR_Y,clampf(t/.84,0.,1.))-FLOOR_Y,cos(a)*r))
		controls.append(CENTER+Vector3(-.5,0.,-7.))
		controls.append(CENTER)
		_ramp=_curve(controls)
	return _ramp

static func side_spur()->PackedVector3Array:
	if _side_spur.is_empty():
		var points:Array=[CENTER+Vector3(-6.,0.,9.)]
		for i in range(1,16):
			var t:=float(i)/15.
			var rad:=lerpf(12.,24.8,t)
			var a:=lerpf(-.58,-1.79,t)
			var y:=lerpf(FLOOR_Y,117.32,clampf((t-.27)/.73,0.,1.))
			points.append(CENTER+Vector3(sin(a)*rad,y-FLOOR_Y,cos(a)*rad))
		_side_spur=_curve(points)
	return _side_spur

static func nearest(p:Vector2,line:PackedVector3Array)->Vector2:
	var d:=INF;var y:=0.
	for i in line.size()-1:
		var a:=Vector2(line[i].x,line[i].z);var b:=Vector2(line[i+1].x,line[i+1].z)
		var v:=b-a
		if v.length_squared()<.00001:continue
		var t:=clampf((p-a).dot(v)/v.length_squared(),0.,1.)
		var dist:=p.distance_to(a+v*t)
		if dist<d:d=dist;y=lerpf(line[i].y,line[i+1].y,t)
	return Vector2(d,y)

static func grade(x:float,z:float,base:float)->float:
	var p:=Vector2(x,z)
	if not BOUNDS.has_point(p):return base
	var r:=p.distance_to(Vector2(CENTER.x,CENTER.z))
	var b:=base
	if r<=12.7:return FLOOR_Y
	if r<44.:
		# The compacted arena floor is flat; the buried support bank follows
		# the seating slope under real stone treads. The rim merges into
		# the existing mountain, never exposes the underside of a mesh.
		var target:=lerpf(FLOOR_Y,120.7,smoothstep(17.5,34.5,r))
		target=lerpf(target,RIM_Y,smoothstep(35.6,40.3,r))
		b=lerpf(b,target,1.-smoothstep(37.,44.,r))
	# Broaden the arrival shoulder so the checkpoint's five pads sit clear
	# of the public ramp. Rim is sculpted, not a floating checkpoint deck.
	var f:=p.distance_to(Vector2(FIRE.x,FIRE.z))
	if f<5.8:b=lerpf(b,FIRE.y,1.-smoothstep(3.6,5.8,f))
	var a:=nearest(p,approach())
	var s:=nearest(p,ramp())
	var side:=nearest(p,side_spur())
	var side_wins:=side.x<s.x
	if side_wins:s=side
	# Evaluate closest route, not two independently blended steep grades.
	var on_approach:=a.x<s.x
	var route:=a if on_approach else s
	var width:=7.5 if on_approach else 6.1
	var fade:=13.0 if on_approach else 11.2
	if route.x<fade:
		b=lerpf(b,route.y,(1.-smoothstep(width,fade,route.x))*smoothstep(12.7,16.7,r))
	# The actual stone rows sit over a buried embankment, not through
	# the skin. Leave an extra lattice cell of clearance beyond the
	# seating mesh's own cutout; its wide approach and ramp are untouched.
	if r>=17.4 and r<=35.2:
		var tier:=clampi(floori((r-18.)/2.76),0,5)
		var cap_y:=111.8+float(tier)*2.76-1.3
		var away:=minf(nearest(p,approach()).x,minf(nearest(p,ramp()).x,nearest(p,side_spur()).x))
		var pad_away:=p.distance_to(Vector2(FIRE.x,FIRE.z))
		if away>7.8 and pad_away>6.5:
			b=lerpf(b,minf(b,cap_y),smoothstep(7.8,9.1,away))
	# A completely graded checkpoint shoulder, set back from the aisle.
	# Apply its gentle merge last so all five seats share the same floor.
	if f<10.5:b=lerpf(b,FIRE.y,1.-smoothstep(6.3,10.5,f))
	return b

static func clear(p:Vector2)->bool:
	if not BOUNDS.has_point(p):return false
	var r:=p.distance_to(Vector2(CENTER.x,CENTER.z))
	return r<40.5 or nearest(p,approach()).x<8.8 or nearest(p,ramp()).x<7.7 or nearest(p,side_spur()).x<6.0 or p.distance_to(Vector2(FIRE.x,FIRE.z))<6.

static func ink(p:Vector2)->float:
	if not BOUNDS.has_point(p):return 0.
	var floor_ink:=.94*(1.-smoothstep(14.,17.9,p.distance_to(Vector2(CENTER.x,CENTER.z))))
	var d:=minf(nearest(p,side_spur()).x,minf(nearest(p,approach()).x,nearest(p,ramp()).x))
	return maxf(floor_ink,.95*(1.-smoothstep(2.65,4.45,d)))

static func seating_clear(p:Vector2)->bool:
	return nearest(p,side_spur()).x>=8.8 and nearest(p,ramp()).x>=8.8 and nearest(p,approach()).x>=8.8 and p.distance_to(Vector2(FIRE.x,FIRE.z))>=6.2
