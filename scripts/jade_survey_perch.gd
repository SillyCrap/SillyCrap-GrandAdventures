extends RefCounted
## Small retired prospectors' station at the last descent bend. Survey gear,
## rough jade samples and a field sketch tell the story without a quest marker.
## The original hillside is the only tread; every added object is visual.
const ART := preload("res://scripts/dock_harbor_art.gd")
const SITE := Vector2(-85.5,-36.3)
const AIM := Vector3(-0.88,0.0,-0.475)
const APPROACH := Vector2(-85.1,-39.0)
const VIEW := Vector2(-86.7,-36.6)

static func attach(parent: Node3D, terrain: Terrain) -> Node3D:
	if terrain == null or terrain.heights.is_empty():
		return null
	var art := ART.new()
	art.name = "RetiredJadeSurveyPerch"
	var surface := terrain.visual_surface_vertices()
	var y := terrain.visual_surface_y(SITE.x,SITE.y,surface)
	art.position = Vector3(SITE.x,y,SITE.y)
	var heading := AIM.normalized()
	art.basis = Basis(Vector3.UP.cross(heading),Vector3.UP,heading)
	parent.add_child(art)
	art.set_process(false)
	var cedar := Mats.dark_wood()
	var weathered := Mats.wood()
	var footstone := Mats.stone()
	var trim := ART._finish(Color(.23,.32,.27),.91,.02)
	var iron := ART._finish(Color(.20,.24,.23),.65,.26)
	var brass := ART._finish(Color(.54,.397,.192),.52,.46)
	var paper := ART._finish(Color(.64,.50,.31),.95)
	var charcoal := ART._finish(Color(.18,.13,.09),.98)
	var ore := ART._finish(Color(.19,.41,.272),.56,.08)
	var stone_dark := ART._finish(Color(.34,.35,.31),.94)

	# The rain hood only shelters the desk at one end. No fence interrupts
	# the original slope at the entry, and the sightline stays broad and open.
	var desk_origin := Vector3(-1.55,0,.52)
	var deck_y := _grade(art,terrain,surface,desk_origin.x,desk_origin.z)+.86
	for x: float in [-2.14,-.98]:
		for z: float in [.14,.96]:
			var ground:=_grade(art,terrain,surface,x,z)
			art.round_piece(Vector3(x,ground+.05,z),.22,.25,footstone,.80)
			art.strut(Vector3(x,ground+.04,z),Vector3(x,deck_y-.06,z),Vector2(.119,.132),cedar)
			art.strut(Vector3(x,ground+.17,z),Vector3(lerpf(x,desk_origin.x,.45),deck_y-.09,z),
				Vector2(.064,.077),weathered)
	for i in 4:
		var z := .115+float(i)*.254
		art.box(Vector3(desk_origin.x+0.023*sin(i*4.2),deck_y,z),Vector3(1.48-.024*float(i%3),.132,.24),weathered)
		for x:float in [-2.15,-.95]:
			art.round_piece(Vector3(x,deck_y+.070,z),.026,.015,iron)
	var left := Vector3(-2.25,deck_y+1.31,1.18)
	var right := Vector3(-.89,deck_y+1.31,1.18)
	for post:Vector3 in [left,right]:
		var g := _grade(art,terrain,surface,post.x,post.z)
		art.round_piece(Vector3(post.x,g+.05,post.z),.23,.29,footstone,.85)
		art.strut(Vector3(post.x,g,post.z),post,Vector2(.16,.145),cedar)
		art.strut(post-Vector3.UP*.43,post+Vector3(0,.019,-.46),Vector2(.076,.088),weathered)
	for i in 7:
		var x := lerpf(left.x-.20,right.x+.18,float(i)/6.0)
		var beam := Vector3(x,deck_y+1.389,1.35)
		var eave := Vector3(x+.037*sin(i*3.0),deck_y+1.12,-.205+.087*cos(i*1.32))
		art.strut(eave,beam,Vector2(.277,.055),trim if i%5!=2 else weathered)
	art.strut(left+Vector3(-.2,.022,-.96),right+Vector3(.18,.022,-.96),Vector2(.076,.089),cedar)
	art.strut(left+Vector3(-.153,.05,.16),right+Vector3(.175,.05,.16),Vector2(.09,.103),cedar)
	_field_notes(art,Vector3(-1.76,deck_y+.086,.61),paper,charcoal,iron)
	for i in 5:
		var p:=Vector3(-1.20+.14*float(i%2),deck_y+.128,.30+.14*float(i))
		var axes:=Basis(Vector3.UP,.69*i)*Basis(Vector3.FORWARD,.28+.24*sin(i*1.6))
		art.round_piece(p,.083+.056*float(i%3),.10+.07*float(i%2),ore if i%3!=1 else stone_dark,.56,axes)

	# Bronze sight with two separate eye rings and an open view through them.
	var instrument := Vector3(.89,_grade(art,terrain,surface,.89,.89)+1.17,.90)
	for i in 3:
		var a := float(i)*TAU/3.0+.49
		var leg := Vector3(instrument.x+.45*cos(a),0,instrument.z+.45*sin(a))
		leg.y=_grade(art,terrain,surface,leg.x,leg.z)-.015
		var ankle:=instrument.lerp(leg,.68)
		art.strut(leg,instrument,Vector2(.087,.091),weathered)
		art.strut(ankle,instrument-Vector3.UP*.08,Vector2(.045,.043),cedar)
		art.round_piece(leg+Vector3.UP*.04,.073,.12,iron,.82)
	art.round_piece(instrument,.145,.13,iron,.88)
	var sight := instrument+Vector3.UP*.16
	art.strut(sight-Vector3.FORWARD*.30,sight+Vector3.FORWARD*.29,Vector2(.10,.079),brass)
	for z:float in [-.245,.25]:
		for i in 10:
			var a := float(i)*TAU/10.0
			var b := float(i+1)*TAU/10.0
			var mid := sight+Vector3(0,.128,z)
			art.strut(mid+Vector3(.086*cos(a),.105*sin(a),0),
				mid+Vector3(.086*cos(b),.105*sin(b),0),Vector2(.029,.026),brass)
	art.round_piece(sight+Vector3(0,.12,.02),.03,.14,iron,1.0,Basis(Vector3.FORWARD,PI*.5))

	# Broken dry stone beyond the viewing spot: no continuous wall or new
	# ledge. Seat each uneven foot to the actual rendered terrain.
	for i in 9:
		if i in [3,4]:
			continue
		var x := -2.43+float(i)*.54
		var z := 1.97+.21*sin(i*1.36)
		var g := _grade(art,terrain,surface,x,z)
		var mat: Material = stone_dark if i%3==1 else footstone
		var theta := .29*sin(i*3.81)
		art.round_piece(Vector3(x,g+.056,z),.26+.02*cos(i*2.),.26,mat,.82,Basis(Vector3.UP,theta))
		if i%3!=2:
			art.round_piece(Vector3(x+.02*sin(i),g+.25,z+.021),.217,.20,mat,.82,
				Basis(Vector3.UP,theta+.41)*Basis(Vector3.RIGHT,.11*cos(i)))
	art.flush("CedarSurveyDeskStoneandBrass")
	return art

static func _grade(art:Node3D,t:Terrain,surface:PackedVector3Array,x:float,z:float)->float:
	var p:=art.transform*Vector3(x,0,z)
	return t.visual_surface_y(p.x,p.z,surface)-art.position.y

static func _field_notes(art:Node3D,p:Vector3,paper:Material,ink:Material,iron:Material)->void:
	var skew := Basis(Vector3.UP,-.18)
	art.box(p,Vector3(.49,.014,.36),paper,skew)
	for i in 4:
		var start := Vector3(-.205+float(i)*.042,.013,-.125+float(i)*.032)
		var prev := p+skew*start
		for j in 5:
			var endpoint := p+skew*(start+Vector3(float(j)*.073,0,.036*sin(float(j)*1.2+i*.6)))
			art.strut(prev,endpoint,Vector2(.008,.008),ink)
			prev=endpoint
	art.strut(p+skew*Vector3(-.1,.02,.015),p+skew*Vector3(.13,.019,-.04),Vector2(.008,.008),ink)
	art.round_piece(p+skew*Vector3(.197,.022,.133),.036,.026,iron)
