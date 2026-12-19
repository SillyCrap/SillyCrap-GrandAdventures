extends RefCounted
## Small non-physical seams in the existing excavation. One stone mesh and
## one mineral mesh per pocket group, using local coordinates for culling.
const PAINT := preload("res://scripts/visual/painted_mesh.gd")
const STRATA := preload("res://scripts/visual/strata.gd")
const BASALT := [Color("#464043"),Color("#56483f"),Color("#3b4141"),Color("#655447")]
const LODE := [Color("#13755e"),Color("#159770"),Color("#226553")]
const INVERT := Basis(Vector3.RIGHT, PI)
static var _glaze: StandardMaterial3D


static func _install(parent: Node3D, name_: String, at: Vector3, mask: int, stone, bright) -> void:
	if not _glaze:
		_glaze = StandardMaterial3D.new()
		_glaze.vertex_color_use_as_albedo = true
		_glaze.vertex_color_is_srgb = true
		_glaze.roughness = .32
		_glaze.emission_enabled = true
		_glaze.emission = Color.WHITE
		_glaze.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_glaze.emission_energy_multiplier = .33
	var shell := stone.install(parent, name_+"Bed") as MeshInstance3D
	var seam := bright.install(parent, name_+"Vein", _glaze) as MeshInstance3D
	for part in [shell,seam]:
		part.layers = mask
		part.position = at


## Outcrops occupy alternating gaps between the timber bents. Keep the
## cart sidings free by turning the largest stones over the upper braces.
static func shaft(parent: Node3D, entry: Vector3, mask: int) -> void:
	var rock := PAINT.new()
	var ore := PAINT.new()
	for bay: int in [0, 1, 3, 4, 6]:
		var z := -3.6 - bay * 5.2
		for side: float in [-1.0,1.0]:
			var n: int = bay * 8 + (1 if side > 0 else 4)
			var toe := Vector3(side * 4.36, .10, z)
			STRATA.ledge(rock,Transform3D(Basis.IDENTITY,toe),.68,2.1+.50*sin(n),1.32,
				n,BASALT[n%4],Color("#807360"))
			for row in 3:
				var at := Vector3(side*(4.21-.38*row), 6.22-.63*row, z+.31*sin(n+row))
				var angle := side * (-.22-.21*row)
				var xf := Transform3D(Basis(Vector3.BACK,angle)*INVERT,at)
				STRATA.ledge(rock,xf,1.12+.12*row,2.60-row*.63,1.58-.15*row,
					n+row,BASALT[(n+row)%4],Color("#534739"))
			if (bay % 2 == 0) == (side > 0.0):
				continue
			# A tapering green seam cuts through the shoulder, then disappears
			# into the vault. The small points catch the nearby lanterns.
			for j in 5:
				var at := Vector3(side*(3.09-.24*j),3.29+.40*j,z+.38*sin(n+j*.85))
				var xf := Transform3D(Basis(Vector3.BACK,side*.38),at)
				STRATA.ledge(ore,xf,.50-.043*j,.57,.61-.045*j,n+j,
					LODE[(n+j)%3],Color("#79d6a7"))
			var root := Vector3(side*2.37,4.05,z+.16)
			STRATA.ledge(ore,Transform3D(INVERT,root),.19,.66,.22,n,
				Color("#c88322"),Color("#ffd674"))
		if bay == 1 or bay == 4:
			for j in range(-1,2):
				var pin := Vector3(j*1.26,6.34,z-.15*j)
				STRATA.ledge(rock,Transform3D(INVERT,pin),1.25,1.24+.21*absf(j),
					1.64,9+bay+j,BASALT[bay%4],Color("#605550"))
	_install(parent,"JadeArch",entry,mask,rock,ore)


# Radius and height pairs. Vary the profile of the neck and the bead at the
# end so the pendant reads as viscous amber even without transparency.
const AMBER := [Vector2(.23,0),Vector2(.10,.21),Vector2(.04,.56),
	Vector2(.068,.85),Vector2(.052,.94),Vector2(.016,1)]
const CAP := [Vector2(.075,.60),Vector2(.44,.69),Vector2(.42,.78),
	Vector2(.22,.97),Vector2(.046,1.0)]
const TEAL := Color("#36bdc2")
const GOLD := Color("#eda445")


static func _profile(art, at: Vector3, basis: Basis, height: float, rings: Array,
		tint: Color, under: Color, seed_: int) -> void:
	var prev := PackedVector3Array()
	for row in rings.size():
		var ring := PackedVector3Array()
		var p: Vector2 = rings[row]
		for j in 7:
			var angle := j*TAU/7.0
			var r := p.x*(1.0+.09*sin(seed_+j*2.5))
			var y := p.y+p.x*.095*cos(j*3.7+seed_)
			ring.append(at + basis*Vector3(r*cos(angle),y,r*sin(angle))*height)
		if row > 0:
			for j in 7:
				var k := (j+1)%7
				var shade := under if row == 1 else tint
				shade = shade.lightened(.07+.07*cos(j*2.5+seed_))
				art.tri(prev[j],prev[k],ring[k],shade)
				art.tri(prev[j],ring[k],ring[j],shade.lightened(.054))
		prev = ring
	for j in range(1,6):
		art.tri(prev[0],prev[j],prev[j+1],tint.lightened(.28))


static func _cluster(bed, bright, root: Vector3, side: float, seed_: int) -> void:
	STRATA.ledge(bed, Transform3D(Basis.IDENTITY,root),.62,.38,.81,
		seed_,Color("#574a39"),Color("#6c783c"))
	for j in 4:
		var foot := root + Vector3(-side*(.13+.15*sin(seed_+j)),.21,(j-1.5)*.24)
		var h: float = [.54, .89, .43, .63][j]
		var basis := Basis(Vector3.BACK,side*(.14+.22*sin(seed_+j))) * Basis(Vector3.RIGHT,(j-1.5)*.34)
		var tint := TEAL if (seed_+j)%3 else GOLD
		bed.beam(foot,foot+basis.y*h*.73, .115*h,.125*h,Color("#ffd594").lerp(tint,.33))
		_profile(bright,foot,basis,h,CAP,tint,tint.lightened(.58),seed_+j)


static func _honey(rock, bright, mount: Vector3, scale_: float, seed_: int, basis: Basis) -> void:
	var xf := Transform3D(basis*INVERT,mount)
	STRATA.ledge(rock,xf,1.07*scale_,.52*scale_,.74*scale_,seed_,
		Color("#66513c"),Color("#744922"))
	STRATA.ledge(bright,xf,.79*scale_,.57*scale_,.58*scale_,seed_,
		Color("#9e541c"),Color("#ce761a"))
	for j in 5:
		var delta := Vector3((j-2)*.238,.33,.15*cos(j*2.87+seed_))
		var length := (.44+.58*absf(sin(j*1.75+seed_)))*scale_
		_profile(bright,xf*(delta*scale_),INVERT,length,AMBER,Color("#ed9d17"),
			Color("#b96309"),seed_+j)


## Use the actual cross sections, including their wandering radius. Start
## beyond the daylight shaft. Leave the near entrance and final joint alone.
static func passage(parent: Node3D, stations: Array[Vector3], rims: Array[PackedVector3Array],
		mask: int) -> void:
	var stone := PAINT.new()
	var bright := PAINT.new()
	var origin := stations[stations.size()/2]
	var next_z := -152.3
	var group := 0
	for i in stations.size():
		var center := stations[i]
		if center.z > next_z or center.z < -183.0:
			continue
		var side := -1.0 if group%2 else 1.0
		var rim := rims[i]
		var root := rim[0 if side < 0 else -1]-origin
		root.x -= .18*side
		_cluster(stone,bright,root,side,group)
		var ceiling := rim[5 if side > 0 else 9]-origin
		# Leave additional headroom where the steep slope levels out.
		var size := .49 if center.z < -178.0 else .77+.12*sin(group)
		_honey(stone,bright,ceiling,size,group,Basis.IDENTITY)
		next_z = center.z - 3.46 - .72*cos(group*2.1)
		group += 1
	_install(parent,"HoneyGrotto",origin,mask,stone,bright)


static func terraces(parent: Node3D, lips: PackedVector3Array) -> void:
	var stone := PAINT.new()
	var bright := PAINT.new()
	for i in lips.size():
		var lip := lips[i]
		var out := Vector3(lip.x,0,lip.z).normalized()
		var basis := Basis.looking_at(-out)
		_honey(stone,bright,lip-Vector3.UP*.43,1.72+.33*sin(i*2.5),17+i,basis)
	_install(parent,"AmberFalls",Vector3.ZERO,2,stone,bright)
