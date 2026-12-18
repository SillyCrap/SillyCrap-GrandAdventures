extends RefCounted
## A breadcrumb route from the plaza to the Bee Cave. Signs are off the
## footway; inlaid chevrons follow the actual path rather than the camera.

const WALKING_ROUTES := preload("res://scripts/walking_routes.gd")

# Junction, rearward view vector, outgoing vector, destination, subtitle.
const SIGNS := [
	[Vector2(-18.9,-5.15), Vector2(1,0.08), Vector2(-1,-0.08), "JADE VALLEY", "HONEY BOG"],
	[Vector2(-44.4,-4.5), Vector2(1,0.10), Vector2(-1,-0.30), "JADE VALLEY", "PAST THE CAMP"],
	[Vector2(-74.5,-40.5), Vector2(0.56,0.83), Vector2(-1,-0.23), "JADE VALLEY", "STAY ON THE LOWER TRAIL"],
	[Vector2(-119,-62), Vector2(0,1), Vector2(0,-1), "JADE FOREST", "HONEY BOG  /  BEE CAVE"],
	[Vector2(-119.7,-96.0), Vector2(0.16,1), Vector2(-1,-0.29), "HONEY BOG", "BEE CAVE"],
	[Vector2(-158.0,-103.4), Vector2(1,-0.15), Vector2(-1,0.13), "BEE CAVE", "FOLLOW THE AMBER MARKERS"],
	[Vector2(-168.6,-106.1), Vector2(0.88,0.47), Vector2(-0.25,-1), "BEE CAVE", "ACROSS THE BOARDWALK"],
	[Vector2(-176.1,-127.0), Vector2(0.52,0.85), Vector2(-0.57,-0.82), "BEE CAVE", "UP THE DRY BANK"],
]
const TURNS := [
	[Vector2(-23.7,-5.55), Vector2(-1,-0.07)],
	[Vector2(-34.3,-5.12), Vector2(-1,0.19)],
	[Vector2(-51.1,-7.1), Vector2(-0.90,-0.38)],
	[Vector2(-60.0,-16.8), Vector2(-0.57,-0.83)],
	[Vector2(-67.0,-31.5), Vector2(-0.54,-0.83)],
	[Vector2(-91.0,-43.0), Vector2(-1.0,0.0)],
	[Vector2(-123.5,-94.6),Vector2(-1,-0.27)],
	[Vector2(-140.7,-100.75),Vector2(-1,-0.42)],
	[Vector2(-154.8,-104.0),Vector2(-1,0.16)],
	[Vector2(-164.2,-102.71),Vector2(-0.77,-0.64)],
	[Vector2(-178.1,-130.2), Vector2(-0.54,-0.84)],
]

static func install(parent: Node3D, terrain: Terrain, descent: Array, forest_route: Array) -> void:
	var root := Node3D.new()
	root.name = "JadeValleyBeeRoute"
	parent.add_child(root)
	for row in SIGNS:
		_sign(root, terrain, row)
	var loam := []
	var widths := []
	for p: Vector3 in descent:
		var guide_z := p.y
		# Match the center opening of the city gate, rather than the nearby
		# support post at z = -44.17. No terrain or collision is changed.
		if p.x < -85.0:
			guide_z = -43.0
		if p.x > -20.0:
			guide_z = -4.15
		loam.append(Vector3(p.x,p.z,guide_z))
		widths.append(2.75)
	BogAtmosphere.guide_trail(root, terrain, loam, widths)
	BogAtmosphere.guide_trail(root, terrain, WALKING_ROUTES.lifted(terrain, WALKING_ROUTES.CITY_CROSSING),
		[1.65, 1.58, 1.52, 1.38, 1.42, 1.42, 1.56, 1.45], 0.19)
	BogAtmosphere.guide_trail(root, terrain, WALKING_ROUTES.lifted(terrain, WALKING_ROUTES.FOREST),
		[1.19, 1.22, 1.18, 1.53, 1.42, 0.75], 0.37)
	var forest: Array = forest_route.duplicate()
	forest.reverse()
	BogAtmosphere.guide_trail(root, terrain, forest, [2.0, 2.2, 2.25, 2.4, 2.3, 2.25, 2.0], 0.65)
	var slats := StandardMaterial3D.new()
	slats.albedo_color = Color(0.92,0.65,0.28)
	slats.emission_enabled = true
	slats.emission = Color(0.97,0.58,0.20)
	slats.emission_energy_multiplier = 0.28
	slats.roughness = 0.88
	for turn in TURNS:
		_chevron(root, terrain, turn[0], turn[1], slats)


static func _sign(parent: Node3D, terrain: Terrain, row: Array) -> void:
	var at: Vector2 = row[0]
	var toward: Vector2 = row[1].normalized()
	var outgoing: Vector2 = row[2].normalized()
	var away := Vector2(-outgoing.y, outgoing.x)
	if away.dot(toward) < 0.0:
		away = -away
	var verge := at + away * (3.8 if at.x > -99 and at.y > -46 else 2.6)
	var height := terrain.ground_y(verge.x, verge.y)
	var post := Node3D.new()
	post.name = "Guide_%s" % String(row[3]).replace(" ","")
	post.position = Vector3(verge.x, height - 0.07, verge.y)
	post.rotation.y = atan2(toward.x,toward.y)
	parent.add_child(post)
	Architecture._box(post, Vector3(0.42,0.30,0.38), Vector3(0,0.02,0), Mats.stone())
	Architecture._box(post, Vector3(0.12,2.01,0.14), Vector3(0,0.92,-0.062), Mats.dark_wood())
	Architecture._box(post, Vector3(1.80,0.34,0.10), Vector3(0,1.68,0), Mats.dark_wood())
	Architecture._box(post, Vector3(1.54,0.20,0.085), Vector3(0,1.39,0), Mats.dark_wood())
	var across := Vector2(toward.y, -toward.x)
	var turn := outgoing.dot(across)
	var arrow := "← " if turn < -0.43 else ("→ " if turn > 0.43 else "↑ ")
	_label(post,arrow + String(row[3]),1.69,0.0039,Color(1.0,0.86,0.58))
	_label(post,row[4],1.39,0.0026,Color(0.94,0.79,0.56))
	var warm := StandardMaterial3D.new()
	warm.albedo_color = Color(0.90,0.54,0.18)
	warm.emission_enabled = true
	warm.emission = Color(0.95,0.52,0.17)
	warm.emission_energy_multiplier = 0.56
	Architecture._box(post,Vector3(0.20,0.13,0.19),Vector3(0,1.98,0.025),warm)


static func _label(post: Node3D, message: String, y: float, pixel: float, ink: Color) -> void:
	var label := Label3D.new()
	label.text = message
	label.font_size = 40
	label.pixel_size = pixel
	label.outline_size = 8
	label.modulate = ink
	label.no_depth_test = false
	label.position = Vector3(0,y,0.085)
	post.add_child(label)


static func _chevron(parent: Node3D, terrain: Terrain, at: Vector2, heading: Vector2, finish: Material) -> void:
	var f := heading.normalized()
	var side := Vector2(-f.y,f.x)
	for sign_ in [-1.0,1.0]:
		var footprint := at + side * float(sign_) * 0.28 - f * 0.10
		var point := at + f * 0.25
		var a := Vector3(footprint.x,terrain.ground_y(footprint.x,footprint.y)+0.105,footprint.y)
		var b := Vector3(point.x,terrain.ground_y(point.x,point.y)+0.105,point.y)
		var mid := (a+b)*0.5
		var beam := Architecture._box(parent,Vector3(0.083,(b-a).length()+0.045,0.064),mid,finish)
		beam.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
