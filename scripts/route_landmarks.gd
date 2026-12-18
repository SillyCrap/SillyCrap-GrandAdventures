extends RefCounted
## Physical signposts tie the map together without adding a new shortcut,
## invisible walls, map pins, quest gates, or extra gameplay pickups.
const ART := preload("res://scripts/dock_harbor_art.gd")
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
	var stone := Mats.stone()
	var jade := _jade_tint()
	art.round_piece(Vector3(0,-.11,0),.76,.58,stone,.84,Basis(Vector3.UP,.35))
	art.round_piece(Vector3(.04,.24,.02),.61,.30,stone,.92,Basis(Vector3.UP,.58))
	art.box(Vector3(-.20,1.11,0),Vector3(.19,2.36,.22),wood,Basis(Vector3.BACK,-.055))
	art.box(Vector3(-.19,2.29,0),Vector3(.96,.17,.73),wood,Basis(Vector3.BACK,.09))
	art.strut(Vector3(-.24,1.82,.07),Vector3(.22,2.23,.08),Vector2(.09,.10),wood)
	for j in 3:
		var theta := float(j)*2.1
		art.round_piece(Vector3(cos(theta)*.41,.46+.08*j,sin(theta)*.38),.12,.36-.065*j,jade,.62,
			Basis(Vector3.BACK,-.24+.21*j)*Basis(Vector3.UP,theta))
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
	var pottery := ART._finish(Color("#8e5840"),.79)
	var lid := ART._finish(Color("#5d3924"),.92)
	# A tipped honey pot and small drops seat on the verge; the actual
	# bog route, pools and sticky volumes are untouched.
	art.round_piece(Vector3(.30,.31,-.05),.41,.72,pottery,.88,
		Basis(Vector3.FORWARD,-1.03)*Basis(Vector3.UP,.48))
	art.round_piece(Vector3(.60,.44,-.05),.31,.13,lid,1.16,Basis(Vector3.FORWARD,-1.03))
	art.round_piece(Vector3(-.42,.36,-.22),.26,.61,pottery,.88,Basis(Vector3.BACK,-.065))
	art.round_piece(Vector3(-.43,.67,-.23),.29,.10,lid,.93)
	var amber := Mats.honey()
	for i in 6:
		var q := BOG + Vector2(.15+i*.31,-.24+i*.13+sin(i*1.67)*.13)
		var seat := _low(ground,vertices,q) + Vector3.UP*.022
		# Use actual terrain heights and transform back into local space.
		var local: Vector3 = art.transform.affine_inverse()*seat
		art.round_piece(local,lerpf(.36,.058,float(i)/5.0),.045-i*.003,amber,.84)
	art.box(Vector3(-.55,.89,-.43),Vector3(.13,1.83,.16),wood)
	_beam_label(art,Vector3(-.36,1.67,-.31),1.64,"HONEY BOG",Color("#ffd497"),.0056)
	art.flush("AmberRoadsideTrailFittings")


static func _bell_frame(root: Node3D, at: Vector3) -> void:
	var art := _landmark(root,"CloudDockBellAtFoot",at,Vector2(-.32,.95))
	var wood := Mats.dark_wood()
	var brass := ART._finish(Color("#b38a4e"),.57,.35)
	var rim := ART._finish(Color("#5d4833"),.68,.32)
	var rope := ART._finish(Color("#917447"),.95)
	for x: float in [-.56,.56]:
		art.round_piece(Vector3(x,-.045,0),.26,.33,Mats.stone(),.95)
		art.box(Vector3(x,1.28,0),Vector3(.18,2.61,.22),wood,Basis(Vector3.BACK,-x*.073))
		art.strut(Vector3(x,1.98,.015),Vector3(x*.52,2.47,.015),Vector2(.11,.13),wood)
	art.box(Vector3(0,2.53,0),Vector3(1.69,.17,.31),wood,Basis(Vector3.BACK,.042))
	for z: float in [-.055,.055]:
		art.strut(Vector3(z,2.52,0),Vector3(z*.68,2.13,.03),Vector2(.038,.038),rope)
	art.round_piece(Vector3(0,2.04,.03),.18,.27,brass,.59)
	art.round_piece(Vector3(0,1.89,.03),.25,.11,brass,.73)
	art.round_piece(Vector3(0,1.846,.03),.248,.06,rim,.93)
	art.round_piece(Vector3(0,1.75,.03),.064,.155,rim,.78)
	_beam_label(art,Vector3(0,1.19,.16),1.39,"CLOUD DOCK",Color("#e6d4ab"),.0049)
	art.flush("CloudDockBellFittings")


static func _ore_turn(root: Node3D, high: HighMountain, at: Vector3) -> void:
	var art := _landmark(root,"JadeSpillAtMineTurn",at,Vector2(.82,.57))
	var wood := Mats.dark_wood()
	var jade := _jade_tint()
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
		var axes := Basis(Vector3.UP,.75*i)*Basis(Vector3.FORWARD,.37*cos(i*3.05))
		art.round_piece(p,.13+ .032*(i%3),.18+.05*(i%3),jade,.65,axes)
	art.flush("JadeMineOreTurnFittings")
