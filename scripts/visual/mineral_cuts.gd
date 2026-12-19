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
