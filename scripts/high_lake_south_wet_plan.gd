extends RefCounted
## Southern public entrance lies on the already verified winding
## market branch. The northern market passage and lower minecar stay
## distinct, and the open final bend is the daylight reveal.
const KNOTS := [Vector3(-17.6,160.4,-760.2),Vector3(-18.8,163.65,-770.7),Vector3(-23.5,166.15,-777.8)]
const BOUNDS := Rect2(-36.0,-789.0,30.5,39.0)
const AIR_WIDTH:=2.28
const AIR_HEIGHT:=3.86
const ROOF:=7.45

static func profile(p:Vector2)->Vector3:
	var out:=Vector3(INF,0.,0.)
	for i in KNOTS.size()-1:
		var a:Vector3=KNOTS[i];var b:Vector3=KNOTS[i+1]
		var origin:=Vector2(a.x,a.z)
		var d:=Vector2(b.x,b.z)-origin
		var t:=clampf((p-origin).dot(d)/d.length_squared(),0.,1.)
		var gap:=p.distance_to(origin+d*t)
		if gap<out.x:out=Vector3(gap,lerpf(a.y,b.y,t),(float(i)+t)/float(KNOTS.size()-1))
	return out

static func grade(p:Vector2,bed:float)->float:
	if not BOUNDS.has_point(p):return bed
	var route:=profile(p)
	if route.x>12.4:return bed
	# A continuous real ridge follows both bends, broadening into the
	# existing elevated market shelf on the west. The lake-side shoulder
	# comes down into the actual snow rather than a stand-alone portal rock.
	var inner:=smoothstep(.01,.18,route.z)*(1.-smoothstep(.84,.994,route.z))
	var cover:=inner*(1.-smoothstep(4.2,11.3,route.x))
	var crest:=route.y+ROOF+.67*sin(route.z*PI)+.37*sin(p.x*.51+p.y*.47)
	crest-=maxf(route.x-3.5,0.)*.39
	var out:=lerpf(bed,maxf(bed,crest),cover)
	for i in [0,KNOTS.size()-1]:
		var end:Vector3=KNOTS[i]
		var toward:Vector3=KNOTS[1] if i==0 else KNOTS[-2]
		var anchor:=Vector2(end.x,end.z)
		var axis:Vector2=(Vector2(toward.x,toward.z)-anchor).normalized()
		var rel:=p-anchor
		var feed:=rel.dot(axis)
		var cross:=absf(rel.cross(axis))
		var pad:=smoothstep(-6.2,-2.1,feed)*(1.-smoothstep(.5,2.55,feed))
		pad*=1.-smoothstep(2.45,4.45,cross)
		# Preserve the previously graded open connector until the visible
		# opening. Only seal the threshold where the new cap approaches.
		out=lerpf(out,minf(out,end.y+.015+maxf(0.,feed)*.24),pad)
		var bank:=smoothstep(2.4,3.35,cross)*(1.-smoothstep(6.0,9.65,cross))
		bank*=smoothstep(-1.3,.55,feed)*(1.-smoothstep(6.8,9.25,feed))
		var bank_y:=end.y+3.56+clampf(feed,0.,6.0)*.54+.26*cos(cross*.67)
		out=lerpf(out,maxf(out,bank_y),bank)
	# Walkers make a sharp turn toward the first shop immediately after
	# the exit. Cut a real open-air apron along that final connector,
	# not merely the extrapolated tunnel axis. Keep the actual roadway
	# floor and the rock cap behind the mouth intact.
	var exit_route:=[KNOTS[-1],Vector3(-24.85,166.67,-779.85),Vector3(-27.9,167.18,-779.25),Vector3(-30.55,167.76,-776.55),Vector3(-33.33,168.58,-771.86)]
	var nearest:=Vector3(INF,0.,0.)
	for i in exit_route.size()-1:
		var a:Vector3=exit_route[i]
		var b:Vector3=exit_route[i+1]
		var origin:=Vector2(a.x,a.z)
		var axis:=Vector2(b.x,b.z)-origin
		var u:=clampf((p-origin).dot(axis)/axis.length_squared(),0.,1.)
		var gap:=p.distance_to(origin+axis*u)
		if gap<nearest.x:nearest=Vector3(gap,lerpf(a.y,b.y,u),float(i)+u)
	var apron:float=(1.-smoothstep(3.0,5.2,nearest.x))*smoothstep(.02,.48,nearest.z)
	out=lerpf(out,minf(out,nearest.y-.055),apron)
	return out
