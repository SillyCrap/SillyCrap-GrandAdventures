extends RefCounted
## The south rail bends off the trestle, descends beneath the existing
## market ridge, and swings back to the same siding behind a blind curve.
## Branch off Cliffworks near the mine, through the west hillside and
## onto a lower timber trestle running along the lake face of the stone bridge.
const TRACK := [
	Vector3(-184.2,159.8,-777.1),
	Vector3(-178.2,159.6,-771.7),
	Vector3(-167.1,159.66,-776.6),
	Vector3(-157.4,160.13,-791.5),
	Vector3(-152.2,161.,-812.2),
	Vector3(-148.3,161.40,-828.4),
	Vector3(-137.,161.80,-840.9),
	Vector3(-119.,162.11,-848.8),
	Vector3(-100.5,162.31,-849.7),
	Vector3(-84.2,162.48,-847.2),
	Vector3(-72.4,162.52,-844.4),
	Vector3(-59.3,162.52,-837.7),
	Vector3(-60.8,162.52,-829.3),
	Vector3(-62.1,162.52,-823.1),
	Vector3(-59.3,162.52,-816.),
	Vector3(-56.3,162.52,-809.0),
	Vector3(-55.4,162.52,-802.),
	Vector3(-55.14,162.15,-798.9),
	Vector3(-58.25,161.13,-793.4),
	# Turn beneath the high market shelf before the low approach valley.
	# The short undercrossing follows rock cover rather than crossing the
	# pedestrian trail with an exposed arch.
	Vector3(-61.8,159.94,-787.9),
	Vector3(-60.9,159.13,-784.6),
	Vector3(-57.,158.30,-784.2),
	Vector3(-49.,157.30,-786.0),
	Vector3(-42.,157.99,-786.5),
	Vector3(-37.1,158.95,-785.65),
	Vector3(-34.0,159.53,-785.0),
	Vector3(-31.4,159.59,-786.7)]
const OPEN := [
	Vector3(-72.4,162.52,-844.4),
	Vector3(-59.3,162.52,-837.7),
	Vector3(-60.8,162.52,-829.3),
	Vector3(-62.1,162.52,-823.1),
	Vector3(-59.3,162.52,-816.),
	Vector3(-56.3,162.52,-809.0),
	Vector3(-55.4,162.52,-802.),
	Vector3(-55.14,162.15,-798.9),
	Vector3(-58.25,161.13,-793.4)]
const ROCK := [
	Vector3(-178.2,159.6,-771.7),
	Vector3(-167.1,159.66,-776.6),
	Vector3(-157.4,160.13,-791.5),
	Vector3(-152.2,161.,-812.2),
	Vector3(-148.3,161.40,-828.4),
	Vector3(-137.,161.80,-840.9),
	Vector3(-119.,162.11,-848.8),
	Vector3(-100.5,162.31,-849.7),
	Vector3(-84.2,162.48,-847.2),
	Vector3(-72.4,162.52,-844.4),
	Vector3(-65.2,162.51,-840.8)]
const CUT := Rect2(-172.,-861.,114.,92.)
const PORTAL_RADIUS := 3.0
# Surveyed tube-to-open boundaries from JadeBores.line(TRACK), with
# inland axes. The terrain mass joins the two banks behind these mouths.
const PORTAL_MOUNTAIN := [
	[Vector3(-60.12946,162.5181,-836.8071),Vector2(-.444518,-.895770),13.6,17.0,7.75,2.4]]
const PORTAL_CARVE := [Rect2(-76.,-851.,27.,18.), Rect2(-69.,-804.,43.,39.)]

static func earth_at(p:Vector2,ground:float,walk_gap:float) -> float:
	var out:=ground
	for form:Array in PORTAL_MOUNTAIN:
		var mouth:Vector3=form[0]
		var axis:Vector2=form[1]
		var d:=p-Vector2(mouth.x,mouth.z)
		var inland:=d.dot(axis)
		var cross:=d.dot(axis.orthogonal())
		if inland < -5.4 or inland > float(form[3])+2.0 or absf(cross)>float(form[2])+2.0:continue
		# Asymmetric hillside relief rises from the wet toe, crests beyond
		# the cut, and feathers continuously into original mountain ground.
		var from_front:=smoothstep(-4.9,-.65,inland)
		var shoulder:=1.-smoothstep(float(form[3])*.72,float(form[3])+1.7,inland)
		var flank:=1.-smoothstep(5.1,float(form[2]),absf(cross-float(form[5])*smoothstep(1.,9.,inland)))
		var ridge:=mouth.y+float(form[4])+2.4*smoothstep(.7,9.1,inland)
		ridge-=.18*absf(cross)+.68*pow(absf(cross)/6.,1.4)
		ridge+=.29*sin(p.x*.49+p.y*.61)+.16*sin(p.y*1.3-p.x*.7)
		# No changed height at the stone road, shop lane or rocky shoreline cut.
		var keep_clear:=smoothstep(4.0,6.6,walk_gap)
		out=lerpf(out,maxf(out,ridge),from_front*shoulder*flank*keep_clear)
		if mouth.z<-825.:
			# The road turns above this bore. Fill the low saddle between
			# the raised arch and that road's existing, higher walking grade.
			# Fade before reaching the actual treads on top.
			var crown_strength:float=(smoothstep(-2.55,-.31,inland)*
				(1.-smoothstep(7.4,10.9,inland))*(1.-smoothstep(3.7,7.8,absf(cross)))*
				smoothstep(1.92,3.62,walk_gap))
			var crown:=mouth.y+6.78-.054*absf(cross)
			out=lerpf(out,maxf(out,crown),crown_strength)
	return out
const REVEAL := Vector2(-837.,-791.0)

static func is_open_bridge(p:Vector3)->bool:
	return p.x> -71. and p.z>=REVEAL.x and p.z<=REVEAL.y

const WEST_LABEL := "CLIFFWORKS TRANSFER"
const EAST_LABEL := "FALLS ARCADE"
