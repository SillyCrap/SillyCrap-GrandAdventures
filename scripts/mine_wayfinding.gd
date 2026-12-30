extends RefCounted
## Public route only: signed surface fork, ordinary Jadeite Incline and
## working carts. Never marks the Old Survey Walk or Golden Honey Chasm.
const JADE := Color("#79e5b6")
const GOLD := Color("#f5d69a")

static func install(mine: Node3D, high: HighMountain) -> void:
	var guides := Node3D.new()
	guides.name = "PublicMineWayfinding"
	mine.add_child(guides)
	var spur: Array = HighMountain.MINE_SPUR
	var fork := Vector2(spur[0].x,spur[0].y)
	var turn := Vector2(spur[1].x,spur[1].y)-fork
	# Reminders at major, already public landmarks; arrows follow the trail
	# here, not a straight line toward the mine through the mountainside.
	_road(guides,high,Vector2(95.6,-272.4),Vector2(-.73,.69),Vector2(.73,-.69),"JADEITE MINE","HIGH TRAIL • VIA FROSTBITE")
	_road(guides,high,Vector2(-129,-445.4),Vector2(.93,.37),Vector2(-.93,-.37),"JADEITE MINE","VIA THE SPIRES & FROSTBITE")
	_road(guides,high,Vector2(47,-738.75),Vector2(1,.165),Vector2(-1,-.165),"JADEITE MINE","FORK BEFORE FROSTBITE")
	_road(guides,high,fork,Vector2(1,.1),turn,"JADEITE MINE","CARTS TO THE EXCHANGE",true)
	# The southern market approach joins the same junction. On the return
	# from Frostbite, turn onto the southern bench; never climb its backdrop.
	_road(guides,high,Vector2(-45,-754),Vector2(.1,-1),Vector2(.3,1),"JADEITE MINE","RETURN TO THE SIGNED SOUTH FORK",true)
	for row in [[Vector2(-78,-737.57),Vector2(1,-.035),Vector2(-1,.035)],
			[Vector2(-103,-740.19),Vector2(1,.19),Vector2(-1,-.19)],
			[Vector2(-147,-757),Vector2(.86,.5),Vector2(-.61,-.79)],
			[Vector2(-159,-773.5),Vector2(.55,.83),Vector2(-.55,-.83)],
			[Vector2(-170,-789),Vector2(.37,.93),Vector2(.2,-1)]]:
		_road(guides,high,row[0],row[1],row[2],"JADEITE MINE","EXCHANGE CARTS AHEAD")
	# Entry side is east on both public rock cuts. Use the actual surveyed
	# mouth and return tunnel anchors rather than a decorative cave.
	var mouth: Vector3 = mine.MOUTH
	_post(guides,high,Vector2(mouth.x+3.8,mouth.z+3.95),Vector2(1,.25),Vector2(-1,0),
		"JADEITE INCLINE","BOARD CART IN TUNNEL",Vector2(mouth.x+4.,mouth.z))
	var gloom: Vector3 = preload("res://scripts/jade_bores.gd").GLOOM[-1]
	_post(guides,high,Vector2(gloom.x+1.4,gloom.z+3.45),Vector2(1,.04),Vector2(-1,0),
		"JADEITE MINE","LINE 3 • RETURN TO EXCHANGE",Vector2(gloom.x+5.,gloom.z))


static func _road(parent: Node3D, high: HighMountain, at: Vector2, toward: Vector2,
		outgoing: Vector2, title: String, subtitle: String, fork:=false) -> void:
	var facing := toward.normalized()
	var right := Vector2(facing.y,-facing.x)
	var road_y := high.land_face_y(at.x,at.y)
	var preferred := 1.0 if right.dot(outgoing) <= 0.0 else -1.0
	var best := INF
	var position := at+right*preferred*4.8
	# At each shoulder choose a planted verge close in height to the walk.
	# Keep the two-way road clear; no colliders or floating scenery.
	for side: float in [preferred,-preferred]:
		for offset: float in [4.6,5.2,5.8]:
			var candidate := at+right*side*offset
			var y := high.land_face_y(candidate.x,candidate.y)
			var score := absf(y-road_y)+absf(offset-4.6)*.28
			if side!=preferred:score+=.65 if fork else .25
			if score<best:
				best=score;position=candidate
	_post(parent,high,position,facing,outgoing,title,subtitle,at)


static func _post(parent: Node3D, high: HighMountain, at: Vector2, toward: Vector2,
		outgoing: Vector2, title: String, subtitle: String, road: Vector2) -> void:
	var post := Node3D.new()
	post.name = "JadeTrailGuide%d" % parent.get_child_count()
	post.position = Vector3(at.x,high.land_face_y(at.x,at.y)-.025,at.y)
	post.rotation.y = atan2(toward.x,toward.y)
	parent.add_child(post)
	post.set_meta("road_center",road)
	post.set_meta("destination",outgoing.normalized())
	# Solid-looking staked wood and a jade marker; render only, away from lane.
	Architecture._box(post,Vector3(.48,.27,.47),Vector3(0,.01,0),Mats.stone())
	Architecture._box(post,Vector3(.17,2.56,.19),Vector3(0,1.16,-.08),Mats.dark_wood())
	Architecture._box(post,Vector3(3.70,.92,.16),Vector3(0,2.00,0),Mats.dark_wood())
	Architecture._box(post,Vector3(3.78,.06,.18),Vector3(0,2.45,0),Mats.gold())
	Architecture._box(post,Vector3(3.78,.05,.18),Vector3(0,1.55,0),Mats.gold())
	var ore := Architecture._box(post,Vector3(.23,.24,.22),Vector3(0,2.60,0),Mats.jadeite())
	ore.rotation.z = PI*.25
	var across := Vector2(toward.y,-toward.x)
	var d := outgoing.normalized().dot(across)
	var arrow := "← " if d<-.42 else ("→ " if d>.42 else "↑ ")
	_label(post,arrow+title,2.18,.0067,JADE)
	_label(post,subtitle,1.78,.0038,GOLD)


static func _label(post: Node3D, words: String, y: float, pixel: float, ink: Color) -> void:
	var l := Label3D.new()
	l.text=words
	l.font_size=56
	l.pixel_size=pixel
	l.outline_size=8
	l.modulate=ink
	l.position=Vector3(0,y,.10)
	post.add_child(l)
