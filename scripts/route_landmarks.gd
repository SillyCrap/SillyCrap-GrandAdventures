extends RefCounted
## Physical signposts tie the map together without adding a new shortcut,
## invisible walls, map pins, quest gates, or extra gameplay pickups.
const ART := preload("res://scripts/dock_harbor_art.gd")
const CRAFT := preload("res://scripts/route_craft.gd")
const JADE := Vector2(-26.9,-1.2)
const BOG := Vector2(-152.9,-107.35)
const BELL := Vector2(55.35,-50.85)
const MINE := Vector2(-165.15,-806.55)


static func install(level, low: Terrain, high: HighMountain) -> void:
	var root := Node3D.new()
	root.name = "TravelLandmarks"
	level.add_child(root)
	var ground := low.visual_surface_vertices()
	_trade_cairn(root, _low(low,ground,JADE))
	_honey_verge(root,low,ground)
	_bell_frame(root,Vector3(BELL.x,Ridge.PEAK[4],BELL.y))
	var mine_y := high.land_face_y(MINE.x,MINE.y)
	_ore_turn(root,high,Vector3(MINE.x,mine_y,MINE.y))


static func _low(terrain: Terrain, vertices: PackedVector3Array, point: Vector2) -> Vector3:
	return Vector3(point.x,terrain.visual_surface_y(point.x,point.y,vertices),point.y)


static func _landmark(root: Node3D, tag: String, at: Vector3, faced: Vector2) -> Node3D:
	var art := ART.new()
	art.name = tag
	art.position = at
	art.rotation.y = atan2(faced.x,faced.y)
	root.add_child(art)
	art.set_process(false)
	return art


static func _jade_tint() -> StandardMaterial3D:
	var jade := ART._finish(Color("#458c6c"),.53)
	jade.emission_enabled = true
	jade.emission = Color("#2f664f")
	jade.emission_energy_multiplier = .20
	return jade


static func _label(art: Node3D, where: Vector3, value: String, ink: Color, pixel: float) -> void:
	var text := Label3D.new()
	text.text = value
	text.font_size = 42
	text.pixel_size = pixel
	text.outline_size = 7
	text.outline_modulate = Color("#2a1a17")
	text.modulate = ink
	text.position = where
	art.add_child(text)


static func _beam_label(art, at: Vector3, width: float, value: String, ink: Color, pixel: float) -> void:
	art.box(at,Vector3(width,.34,.14),Mats.wood(),Basis(Vector3.BACK,-.018))
	_label(art,at+Vector3(0,0,.083),value,ink,pixel)


static func _trade_cairn(root: Node3D, at: Vector3) -> void:
	var art := _landmark(root,"JadeTrailSeal",at,Vector2(.96,.28))
	var wood := Mats.dark_wood()
	var stone := CRAFT.material("stone")
	var jade := CRAFT.material("jade")
	for i in 6:
		var a:=TAU*i/6.0
		CRAFT.ore(art,Vector3(cos(a)*.34,-.13,sin(a)*.31),Vector3(.36,.44,.33),float(i)+1.6,stone)
	art.box(Vector3(-.20,1.11,0),Vector3(.19,2.36,.22),wood,Basis(Vector3.BACK,-.055))
	art.box(Vector3(-.19,2.29,0),Vector3(.96,.17,.73),wood,Basis(Vector3.BACK,.09))
	art.strut(Vector3(-.24,1.82,.07),Vector3(.22,2.23,.08),Vector2(.09,.10),wood)
	for j in 3:
		var theta := float(j)*2.1
		CRAFT.ore(art,Vector3(cos(theta)*.40,.30,sin(theta)*.33),Vector3(.165,.23-.035*j,.13),float(j)+5.5,jade)
	_beam_label(art,Vector3(.03,1.77,.125),2.03,"JADE VALLEY",Color("#cdf4cf"),.0058)
	_label(art,Vector3(.03,1.40,.216),"MARKET ROAD",Color("#e4c796"),.0034)
	art.box(Vector3(.22,1.392,.10),Vector3(1.36,.24,.13),wood)
	# A jade stamp distinguishes the valley road even at a distance or
	# before the player can read the small sign.
	var chip := Basis(Vector3.BACK,PI*.25)
	art.box(Vector3(-.49,2.08,.22),Vector3(.22,.22,.055),jade,chip)
	art.flush("JadeTrailSealFittings")


static func _honey_verge(root: Node3D, ground: Terrain, vertices: PackedVector3Array) -> void:
	var at := _low(ground,vertices,BOG)
	var art := _landmark(root,"AmberSpillAtBogFork",at,Vector2(.90,.38))
	var wood := Mats.dark_wood()
	var pottery := CRAFT.material("clay")
	var finer := CRAFT.material("slip")
	var jar := [Vector2(0,0),Vector2(.22,0),Vector2(.30,.18),Vector2(.345,.36),
		Vector2(.326,.51),Vector2(.255,.64),Vector2(.163,.73),Vector2(.159,.76),
		Vector2(.194,.775),Vector2(.199,.816),Vector2(.151,.826),Vector2(.132,.791),
		Vector2(.128,.70),Vector2(.233,.57),Vector2(.277,.36),Vector2(.209,.11),Vector2(0,.085)]
	# The rolled rim returns into the real bowl, so the hollow interior is
	# visible. Uneven turned walls and two rings of slip catch light.
	CRAFT.profile(art,Vector3(.00,.353,-.30),jar,pottery,Basis(Vector3.BACK,-PI*.502),.072)
	CRAFT.profile(art,Vector3(-.67,.01,-.11),jar,finer,Basis.IDENTITY.scaled(Vector3(.71,.79,.71)),.054)
	CRAFT.profile(art,Vector3(-.67,.01,-.11),[Vector2(.148,.60),Vector2(.151,.627),
		Vector2(.211,.643),Vector2(.183,.668),Vector2(.0,.68)],Mats.dark_wood(),Basis.IDENTITY,.045)
	var amber := Mats.honey().duplicate() as StandardMaterial3D
	amber.albedo_color = Color(.52,.27,.060,.84)
	amber.roughness = .18
	amber.emission_energy_multiplier = .04
	var spread := SurfaceTool.new()
	spread.begin(Mesh.PRIMITIVE_TRIANGLES)
	spread.set_material(amber)
	var run := PackedVector3Array()
	# A continuous thin spill runs down the irregular low edge of the
	# tread and pools near the lip, never a chain of identical round discs.
	for i in 13:
		var t:=float(i)/12.0
		var q := Vector3(lerpf(.787,2.19,t),0,-.30-.18*t+.21*sin(t*3.6))
		var w := .028+.16*sin(PI*pow(t,.80))+.058*(1.0-t)
		for side: float in [-1,1]:
			var mark:Vector3 = art.transform * (q+Vector3(0,0,side*w*(1.0+.23*sin(i*1.37+side))))
			var seat := _low(ground,vertices,Vector2(mark.x,mark.z))+Vector3.UP*.030
			seat.y = lerpf(seat.y,art.position.y+.225,1.0-smoothstep(0.0,.235,t))
			run.append(art.transform.affine_inverse()*seat)
	for i in 12:
		var j:=i*2
		for index:int in [j,j+2,j+1,j+1,j+2,j+3]:
			spread.add_vertex(run[index])
	spread.generate_normals()
	art._batch(spread.commit(),amber,Transform3D.IDENTITY)
	art.box(Vector3(-.55,.89,-.43),Vector3(.13,1.83,.16),wood)
	_beam_label(art,Vector3(-.36,1.67,-.31),1.64,"HONEY BOG",Color("#ffd497"),.0056)
	art.flush("AmberRoadsideTrailFittings")


static func _bell_frame(root: Node3D, at: Vector3) -> void:
	var art := _landmark(root,"CloudDockBellAtFoot",at,Vector2(-.32,.95))
	var wood := Mats.dark_wood()
	var brass := CRAFT.material("brass")
	var rim := ART._finish(Color("#5d4833"),.68,.32)
	var rope := ART._finish(Color("#917447"),.95)
	for x: float in [-.56,.56]:
		art.round_piece(Vector3(x,-.045,0),.26,.33,Mats.stone(),.95)
		art.box(Vector3(x,1.28,0),Vector3(.18,2.61,.22),wood,Basis(Vector3.BACK,-x*.073))
		art.strut(Vector3(x,1.98,.015),Vector3(x*.52,2.47,.015),Vector2(.11,.13),wood)
	art.box(Vector3(0,2.53,0),Vector3(1.69,.17,.31),wood,Basis(Vector3.BACK,.042))
	for z: float in [-.055,.055]:
		art.strut(Vector3(z,2.52,0),Vector3(z*.68,2.13,.03),Vector2(.038,.038),rope)
	CRAFT.profile(art,Vector3(0,1.844,.03),[Vector2(.249,0),Vector2(.247,.038),
		Vector2(.209,.069),Vector2(.160,.151),Vector2(.130,.285),Vector2(.097,.351),
		Vector2(.054,.369),Vector2(.0,.38),Vector2(.0,.323),Vector2(.051,.307),
		Vector2(.105,.271),Vector2(.135,.144),Vector2(.181,.061),Vector2(.213,.023),
		Vector2(.227,0),Vector2(.249,0)],brass,Basis.IDENTITY,.019,20)
	CRAFT.profile(art,Vector3(0,1.847,.03),[Vector2(.246,0),Vector2(.249,.024),
		Vector2(.239,.035)],rim,Basis.IDENTITY,.015,20)
	art.round_piece(Vector3(0,1.75,.03),.064,.155,rim,.78)
	_beam_label(art,Vector3(0,1.19,.16),1.39,"CLOUD DOCK",Color("#e6d4ab"),.0049)
	art.flush("CloudDockBellFittings")


static func _ore_turn(root: Node3D, high: HighMountain, at: Vector3) -> void:
	var art := _landmark(root,"JadeSpillAtMineTurn",at,Vector2(.82,.57))
	var wood := Mats.dark_wood()
	var jade := CRAFT.material("jade")
	for x: float in [-.63,.14,.57,1.02]:
		var foot_world: Vector3 = art.transform * Vector3(x,0,-.40)
		foot_world.y = high.land_face_y(foot_world.x,foot_world.z)-.14
		var foot:Vector3 = art.transform.affine_inverse()*foot_world
		art.strut(foot,Vector3(x,.085,-.40),Vector2(.22,.38),wood)
	art.crate(Vector3(-.25,.105,-.36),1.25,"jade")
	art.crate(Vector3(.80,.105,-.47),.72,"")
	art.strut(Vector3(-.92,.10,.24),Vector3(.33,.02,1.05),Vector2(.20,.10),wood)
	art.box(Vector3(.78,1.01,-.37),Vector3(.16,2.18,.19),wood)
	_beam_label(art,Vector3(.40,1.85,-.245),1.94,"← JADEITE MINE",Color("#d2edb6"),.0057)
	_beam_label(art,Vector3(.56,1.45,-.269),1.49,"ORE LOADING",Color("#e8c491"),.0037)
	for i in 8:
		var x := -.41 + i*.24+sin(i*2.52)*.19
		var z := .34+cos(i*1.94)*.33+i*.12
		var on_map: Vector3 = art.transform * Vector3(x,0,z)
		on_map.y = high.land_face_y(on_map.x,on_map.z)+.08
		var p: Vector3 = art.transform.affine_inverse()*on_map
		var r:=.13+.032*(i%3)
		CRAFT.ore(art,p,Vector3(r,.16+.06*(i%3),r*.84),.98*i+1.2,jade)
	art.flush("JadeMineOreTurnFittings")
