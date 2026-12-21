extends StaticBody3D
## The public crossing. All coordinates below are relative to the floor of the
## through-room. Keep both flight corridors (world x=0 and x=8) wide open.
const ART := preload("res://scripts/dock_harbor_art.gd")
const FINISHES := preload("res://scripts/chasm_survey_finishes.gd")
const CRAFT := preload("res://scripts/route_craft.gd")
const CENTER := Vector3(-3.42, 12.60, -118.50)
const BANK := 7.2
const FOOT := 17.15
const RISE := 4.20
const DOOR := 2.15
const SIDES := [-1.0, 1.0]
# SurfaceTool.append_from does not add missing indices when a surface
# mixes procedural triangles with indexed boxes. Normalize the small custom
# pieces before they enter the same material batch as the timber and kiln.
class TowerArt extends "res://scripts/dock_harbor_art.gd":
	func _batch(piece: Mesh, finish: Material, xform: Transform3D) -> void:
		if piece is ArrayMesh and piece.surface_get_array_index_len(0) == 0:
			var indexed := SurfaceTool.new()
			indexed.create_from(piece, 0)
			indexed.index()
			piece = indexed.commit()
		super._batch(piece, finish, xform)


var art := TowerArt.new()
var timber := Mats.wood()
var oak := Mats.dark_wood()
var stone := CRAFT.material("stone").duplicate() as ShaderMaterial
var frost := FINISHES.get_finish("powder")
var bronze := CRAFT.material("brass")
var teal := CRAFT.material("jade")
var tile := CRAFT.material("clay")
var red := Mats.lacquer()
var paper := Mats.lantern_paper()
var lime := FINISHES.get_finish("tower_lime")
var hemp := FINISHES.get_finish("rope")
var ink := ART._finish(Color("#221911"), .97)


func build() -> StaticBody3D:
	name = "ChasmBellTower"
	position = CENTER
	stone.set_shader_parameter("dark", Color("#505562"))
	stone.set_shader_parameter("light", Color("#787c80"))
	collision_mask = 0
	add_child(art)
	art.set_process(false)
	_spire()
	_signal_room()
	for side: float in SIDES:
		_crossing(side)
		_terrace(side)
	_belfry()
	art.flush("SurveyTowerAndBanks")
	return self


func _solid(at: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = Transform3D(axes, at)
	add_child(collider)


func _beam(a: Vector3, b: Vector3, width: float, mat: Material) -> void:
	art.strut(a, b, Vector2.ONE * width, mat)


func _lamp(at: Vector3) -> void:
	art.round_piece(at, .145, .33, paper, 1.0)
	for side: float in SIDES:
		art.round_piece(at + Vector3.UP * (.18 * side), .135, .047, red)
	art.round_piece(at + Vector3.DOWN * .28, .034, .16, red, .55)


func _spire() -> void:
	# A fluted column rooted in the chasm, tapering under the balcony.
	CRAFT.profile(art, Vector3.ZERO, [
		Vector2(2.05,-53), Vector2(1.44,-24), Vector2(1.69,-12),
		Vector2(1.40,-10), Vector2(1.63,-9.85), Vector2(1.30,-5.7),
		Vector2(1.53,-5.4), Vector2(1.26,-2.4), Vector2(1.72,-.25)
	], stone, Basis.IDENTITY, .115, 13)
	var column := CylinderShape3D.new()
	column.radius = 1.46
	column.height = 52.
	var shaft := CollisionShape3D.new()
	shaft.shape = column
	shaft.position.y = -26.1
	add_child(shaft)
	for i in 7:
		var angle := TAU * i / 7.
		var p := Vector3(cos(angle), 0, sin(angle))
		CRAFT.ore(art, p * 1.07 + Vector3.DOWN * (11. + i), Vector3(.53, 9.7 + i, .59), i, stone)
	for side: float in SIDES:
		for z: float in SIDES:
			_beam(Vector3(.72*side,-3.48,.8*z), Vector3(1.83*side,-.30,1.96*z), .18, oak)
			_beam(Vector3(.48*side,-2.3,1.16*z), Vector3(1.8*side,-.25,1.25*z), .12, timber)
	# Small nest boxes in the rock face echo the reference's stacked round doors.
	for row in 3:
		for side: float in SIDES:
			var base := Vector3(side * .63, -3.05 - 2.30 * row, side * 1.32)
			_nest(base, side, row % 2 == 0)
			_beam(base + Vector3(0,-.65,-.55*side), base + Vector3(0,0,.47*side), .10, oak)


func _nest(base: Vector3, side: float, green: bool) -> void:
	art.box(base, Vector3(1.19,.15,1.12), oak)
	art.box(base + Vector3.UP*.53, Vector3(.93,1.,.89), lime if green else timber)
	var face := base + Vector3(0,.65,.455*side)
	art.round_piece(face, .20, .06, ink, 1., Basis(Vector3.RIGHT, PI*.5))
	art.box(face + Vector3(0,-.32,.07*side), Vector3(.58,.075,.3), timber)
	art.working_roof(base + Vector3.UP*1.04, [Vector2(-.66,0),Vector2(0,.54),Vector2(.66,0)],
			.66, teal if green else tile, oak, 2)


func _signal_room() -> void:
	# Window seats face the valley, with an uninterrupted two-way path in between.
	_solid(Vector3(0,-.16,0), Vector3(4.18,.32,DOOR*2))
	for i in 17:
		art.box(Vector3(0,-.14,(i-8)*DOOR/8.5), Vector3(4.18,.28,DOOR/8.5-.006), timber)
	for side: float in SIDES:
		var x := side * 1.92
		_solid(Vector3(x,1.55,0), Vector3(.16,3.1,4.26))
		art.box(Vector3(x,.42,0), Vector3(.16,.84,4.28), lime)
		art.box(Vector3(x,2.8,0), Vector3(.17,.55,4.28), timber)
		for y in [.12,.84,2.53,3.02]:
			art.box(Vector3(x,y,0), Vector3(.25,.13,4.4), oak)
		for y in [1.97,2.22]:
			art.box(Vector3(x,y,0),Vector3(.088,.064,4.2),oak)
		for i in range(-2,3):
			art.box(Vector3(x,1.55,i*1.03), Vector3(.19,3.10,.125), oak)
		for end: float in SIDES:
			var post := Vector3(1.12*side,1.54,2.05*end)
			art.box(post, Vector3(.16,3.08,.19), red)
			var wall := Vector3(1.54*side,1.52,2.05*end)
			art.box(wall, Vector3(.68,3.04,.15), lime)
			_solid(wall, Vector3(1.,3.04,.20))
			_lamp(wall + Vector3(0,.59,.25*end))
			_beam(post + Vector3(0,.77,0),post + Vector3(-.49*side,1.35,0),.105,oak)
		art.box(Vector3(0,2.98,side*2.04),Vector3(4.25,.24,.25),oak)
		# Surveyor's worktop and a rolled map with two brass weights.
		var desk := Vector3(1.58*side,.42,0)
		_solid(desk, Vector3(.54,.84,1.56))
		art.box(desk + Vector3.UP*.36, Vector3(.61,.12,1.60), timber)
		for z in [-.63,.63]:
			art.box(desk + Vector3(0,-.07,z), Vector3(.47,.72,.10), oak)
			art.round_piece(desk + Vector3(0,.49,z*.72),.08,.14,bronze,.55)
		art.box(desk + Vector3.UP*.431, Vector3(.45,.02,.93), lime)
		art.round_piece(desk + Vector3(0,.49,.23),.055,.46,lime,1.,Basis(Vector3.BACK,PI*.5))
	art.box(Vector3(0,3.21,0), Vector3(4.32,.23,4.45), oak)
	_solid(Vector3(0,3.21,0), Vector3(4.32,.23,4.45))
	art.working_roof(Vector3.UP*3.27,[Vector2(-2.44,.15),Vector2(-1.84,.19),
		Vector2(0,1.06),Vector2(1.84,.19),Vector2(2.44,.15)],2.56,teal,oak,9)


# Build smooth, solid walking faces and guards from the same end points as
# the timber. A slight dip in each span gives a visible suspended profile.
func _run(a: Vector3, b: Vector3, hanging: bool) -> void:
	var d := b-a
	var basis_ := Basis(Vector3.RIGHT,-atan(d.y/d.z))
	var mid := (a+b)*.5
	_solid(mid - basis_.y*.10, Vector3(2.16,.20,d.length()+.02), basis_)
	var count := ceili(d.length()/.28)
	for i in count:
		var p := a.lerp(b,(i+.5)/count)
		art.box(p-basis_.y*.072,Vector3(2.16,.144,d.length()/count-.007),timber,basis_)
	for side: float in SIDES:
		var offset := Vector3(1.02*side,0,0)
		_solid(mid+offset+Vector3.UP*.48,Vector3(.12,.95,d.length()+.02),basis_)
		_beam(a+offset+Vector3.DOWN*.18,b+offset+Vector3.DOWN*.18,.13,oak)
		for h in [.43,.93]:
			_beam(a+offset+Vector3.UP*h,b+offset+Vector3.UP*h,.07 if hanging else .09,hemp if hanging else oak)
		var posts := ceili(d.length()/1.30)
		for i in posts:
			var pos := a.lerp(b,float(i)/posts) + offset
			art.box(pos+Vector3.UP*.42,Vector3(.105,1.28,.105),oak)
			if not hanging and pos.y > -3.6:
				# Set supports back from the five-player landing pads.
				var foot := pos - offset*.24
				_beam(foot+Vector3.DOWN*.16,Vector3(foot.x,-4.35,foot.z),.14,oak)
				_beam(foot+Vector3.DOWN*.54,pos+Vector3.DOWN*.19,.10,oak)
				if i%2 == 0:
					_beam(foot+Vector3.DOWN*.35,Vector3(foot.x,-4.25,foot.z+signf(foot.z)*1.15),.108,timber)


func _crossing(side: float) -> void:
	var outer := Vector3(0,0,BANK*side)
	var inner := Vector3(0,0,DOOR*side)
	var low := outer.lerp(inner,.5) - Vector3.UP*.19
	_run(inner,low,true)
	_run(low,outer,true)
	_run(outer,Vector3(0,-RISE-.045,FOOT*side),false)
	for x: float in SIDES:
		var end := outer + Vector3(x*1.02,0,0)
		art.box(end + Vector3.UP*.44, Vector3(.19,2.34,.19),oak)
		_lamp(end + Vector3.UP*1.32 + Vector3(x*.19,0,0))
		_beam(end + Vector3.DOWN*.19, end + Vector3(0,-3.68,side*.95), .20, oak)
	# Give the hanging end a rock sill below the bridge. Keep the snow deck clear.
	for i in 4:
		CRAFT.ore(art, Vector3((i-1.5)*.74,-13.-i*.31,6.98*side),
			Vector3(.73,7.80+i*.28,.98), 4.5+i,stone)


func _belfry() -> void:
	CRAFT.profile(art,Vector3.UP*3.85,[Vector2(1.22,0),Vector2(1.,1.8),
		Vector2(.93,2.95),Vector2(1.08,3.15)],stone)
	for side: float in SIDES:
		for i in 2:
			_nest(Vector3(side*(.62-i*1.23),4.0+i*1.09,side*1.00),side,i==1)
		for z: float in SIDES:
			_beam(Vector3(.5*side,5.3,.53*z),Vector3(1.33*side,7.,1.33*z),.13,oak)
			art.box(Vector3(1.09*side,8.22,1.09*z),Vector3(.16,2.51,.16),red)
			art.box(Vector3(1.47*side,7.38,1.47*z),Vector3(.13,.91,.13),oak)
		for h in [7.32,7.73]:
			art.box(Vector3(0,h,1.47*side),Vector3(3.1,.075,.075),oak)
			art.box(Vector3(1.47*side,h,0),Vector3(.075,.075,3.1),oak)
	art.box(Vector3.UP*7.02,Vector3(3.22,.24,3.22),timber)
	# Flared bell and clapper in an open lantern, visible from either shore.
	art.round_piece(Vector3.UP*8.70,.075,1.65,bronze)
	CRAFT.profile(art,Vector3.UP*7.92,[Vector2(.63,0),Vector2(.65,.08),
		Vector2(.47,.32),Vector2(.38,.83),Vector2(.22,.99),Vector2(.01,1.04)],bronze)
	art.round_piece(Vector3.UP*7.77,.132,.21,bronze)
	art.working_roof(Vector3.UP*9.43,[Vector2(-1.86,.16),Vector2(-1.38,0),
		Vector2(0,.92),Vector2(1.38,0),Vector2(1.86,.16)],1.77,tile,oak,7)
	art.box(Vector3.UP*10.84,Vector3(.085,1.65,.085),oak)
	art.box(Vector3(.56,11.32,0),Vector3(1.10,.41,.043),red,Basis(Vector3.BACK,-.12))


func _terrace(side: float) -> void:
	# Pile up fractured shelves behind the existing two walk-in survey lodges.
	# The western wall is outside the playable bank. No new floor over the void.
	for i in 6:
		var z := (3.30+i*2.75)*side
		var top := 2.5 + 1.86*sin(1.47*i+side) + .35*i
		var x := -10.65 - .42*cos(i*1.82)
		for layer in 2:
			var edge := Vector3(x-1.90*layer,top+layer*3.75,z+.59*layer*side)
			var width := 1.42 + .18*cos(i*4.7+layer)
			var axes := Basis(Vector3.UP,i*1.389).scaled_local(Vector3(.94,1,1.27))
			CRAFT.profile(art,edge,[Vector2(width*1.14,-17),Vector2(width,-5.7),
				Vector2(width*.87,-3.25),Vector2(width*1.12,-3.08),Vector2(width,-.76),
				Vector2(width*.81,0),Vector2(.001,.07)],stone,axes,.13,9)
			CRAFT.profile(art,edge,[Vector2(width*.80,-.19),Vector2(width*.83,-.05),
				Vector2(width*.65,.11),Vector2(.001,.16)],frost,axes,.115,9)
	var p := Vector3(-6.75,-RISE,14.14*side)
	if side > 0:
		# Striped awning, stocked counter and open front facing the climb.
		for z: float in SIDES:
			for x: float in SIDES:
				art.box(p+Vector3(x*1.13,1.2,z*1.49),Vector3(.11,2.46,.11),oak)
			_lamp(p + Vector3(1.13,2.1,z*1.49))
			art.crate(p + Vector3(.5,.04,z*.91),.87,"honey")
		for i in 7:
			var a := p + Vector3(-1.34,2.88,(i-3)*.51)
			var b := a+Vector3(1.72,-.56,0)
			var c := b+Vector3(1.07,.11,0)
			var cloth := [FINISHES.get_finish("russet_wool"),FINISHES.get_finish("teal_wool"),FINISHES.get_finish("teal_wool"),FINISHES.get_finish("russet_wool")][i%4] as Material
			art.strut(a,b,Vector2(.515,.075),cloth)
			art.strut(b,c,Vector2(.515,.075),cloth)
			art.box(c+Vector3.DOWN*.13,Vector3(.07,.27,.515),cloth)
		art.box(p+Vector3(.87,.41,0),Vector3(.54,.82,3.02),timber)
		_solid(p+Vector3(.91,.44,0),Vector3(.62,.88,3.12))
		art.box(p+Vector3(.9,.85,0),Vector3(.74,.08,3.17),oak)
		for i in 6:
			art.round_piece(p+Vector3(.94,1.04,-1.14+.42*i),.13,.30,tile if i%2 else teal,.76)
		art.box(p+Vector3(-1.13,1.16,0),Vector3(.15,2.34,3.04),timber)
		_solid(p+Vector3(-1.13,1.16,0),Vector3(.15,2.34,3.04))
		_solid(p+Vector3(0,2.5,0),Vector3(2.55,.18,3.47))
	else:
		# Stone kiln and a jib for hauling freight onto the north ledge.
		art.box(p+Vector3.UP*.85,Vector3(2.36,1.83,2.82),stone)
		_solid(p+Vector3.UP*.85,Vector3(2.36,1.83,2.82))
		art.box(p+Vector3(1.19,.81,0),Vector3(.055,1.27,1.59),oak)
		art.box(p+Vector3(1.23,.68,0),Vector3(.065,.71,1.01),paper)
		for i in 5:
			art.box(p+Vector3(1.30,.61,(i-2)*.22),Vector3(.07,.69,.057),ink)
		CRAFT.profile(art,p,[Vector2(1.13,1.76),Vector2(1.28,1.94),Vector2(.52,3.1),
			Vector2(.45,5.4),Vector2(.62,5.42),Vector2(.6,5.74)],tile)
		for h in [2.95,4.75,5.39]:
			art.round_piece(p+Vector3.UP*h,.59,.14,oak)
		var jib := p+Vector3(.83,0,1.36)
		_beam(jib,jib+Vector3.UP*4.38,.2,oak)
		_beam(jib+Vector3.UP*4.17,jib+Vector3(1.91,4.17,0),.18,oak)
		_beam(jib+Vector3.UP*2.79,jib+Vector3(1.35,4.17,0),.13,timber)
		_beam(jib+Vector3(1.72,4.17,0),jib+Vector3(1.72,3.1,0),.042,hemp)
		_lamp(jib+Vector3(1.72,2.97,0))
	# Catenary silhouettes run over the low bridge, never across a doorway.
	var a := Vector3(-.94,7.32,side*1.38)
	var b := Vector3(-9.75,3.0,side*10.91)
	var last := a
	for i in range(1,17):
		var t := i/16.
		var next := a.lerp(b,t)-Vector3.UP*(7.8*t*(1.-t))
		_beam(last,next,.046,oak)
		if i%4==0 and i<16:
			_lamp(next+Vector3.DOWN*.20)
		elif i%2:
			art.box(next+Vector3.DOWN*.25,Vector3(.065,.49,.39),teal if i%4==1 else tile,Basis(Vector3.UP,-.72*side))
		last = next
