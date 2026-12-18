extends Node3D
class_name CityTiers
## Jade Valley grows up the hill (docs/refs/world_map.jpg: the great city climbing the mountain's foot): three
## walled terraces stepping up the valley's east slope above the city, each a street of houses (red, green and
## gold roofs, two storeys) behind a stone retaining wall, stone stairs up the middle, lanterns strung along the
## fronts, and on the top terrace a tall pagoda you can see from all over the valley.

const TIERS := [[-92.0, -80.0, 4.5], [-80.0, -68.0, 9.0], [-68.0, -56.0, 13.5]]   # [x from, x to, height above the valley]
const Z0 := -94.0
const Z1 := -54.0
const STAIR_Z := -74.0                       # the stairs up, through the middle
const STAIR_W := 3.0

var houses: Array = []
var pagoda: Node3D
var _gallery_blocks: Dictionary = {}


## The land: each terrace flat, a sheer step (the retaining wall hides it) between them.
static func shape(x: float, z: float, h: float) -> float:
	if z < Z0 - 6.0 or z > Z1 + 6.0 or x < TIERS[0][0] - 6.0 or x > TIERS[-1][1] + 8.0:
		return h
	var ez := 1.0 - smoothstep(0.0, 6.0, maxf(Z0 - z, z - Z1))           # (easing back into the hill at the ends)
	for t in TIERS:
		if x >= t[0] and x < t[1]:
			var y: float = Valley.Y + t[2]
			if absf(z - STAIR_Z) < STAIR_W:                              # the stairs: a ramp up through the tier
				var k: float = (x - t[0]) / (t[1] - t[0])
				var lo: float = Valley.Y + (t[2] - 4.5)
				y = lerpf(lo, y, smoothstep(0.0, 0.6, k))
			return lerpf(h, y, ez)
	if x >= TIERS[-1][1]:                                                 # behind the top: back into the hill
		var top: float = Valley.Y + TIERS[-1][2]
		return lerpf(h, maxf(h, top), ez * (1.0 - smoothstep(0.0, 8.0, x - TIERS[-1][1])))
	return h


static func clear(x: float, z: float) -> bool:
	return x > TIERS[0][0] - 1.0 and x < TIERS[-1][1] + 2.0 and z > Z0 - 1.0 and z < Z1 + 1.0


func build(_level) -> CityTiers:
	name = "CityTiers"
	var masonry := Mats.snowy(Mats.stone_texture(), 0.36, 0.24, Color(0.79, 0.77, 0.73), false, 0.93, 1.0)
	var coping := Mats.snowy(Mats.stone_texture(), 0.66, 0.36, Color(0.96, 0.90, 0.82), false, 0.92, 0.72)
	# Low slate shops, green guild halls, and dark red halls beneath a gold crown.
	const DISTRICTS := [["grey", "grey", "green", "grey"],
		["green", "green", "green", "grey"], ["red", "red", "grey", "red"]]
	var k := 0
	var lamps: Array[Transform3D] = []
	for i in TIERS.size():
		var t: Array = TIERS[i]
		var y: float = Valley.Y + t[2]
		var below: float = Valley.Y + (t[2] - 4.5)
		for seg in [[Z0, STAIR_Z - STAIR_W], [STAIR_Z + STAIR_W, Z1]]:
			_retaining(t[0], y, below, seg[0], seg[1], masonry, coping)
		var house_index := 0
		for z in range(int(Z0) + 5, int(Z1) - 2, 8):
			if absf(z - STAIR_Z) < STAIR_W + 3.0:
				continue
			var stores := 2 if (k % 3) != 1 else 1
			var roof_kind: String = DISTRICTS[i][house_index]
			var h := Architecture.house(5.0, 4.6, stores, roof_kind)
			_remap_roofs(h, roof_kind, _district_tiles(roof_kind))
			if i == 2 and stores == 2 and house_index == 3:
				# Upper district hall rises above the standard shop roof tier.
				_tier_hall(h)
			h.position = Vector3(t[1] - 3.6, y, z)
			h.rotation.y = -PI * 0.5
			add_child(h)
			houses.append(h)
			for storey in stores:
				var q := 1.0 - 0.22 * storey
				for off: float in [-1.7, -0.83, 0.83, 1.7]:
					var loc := h.position + Vector3(-2.3 * q - 0.22, 2.96 + 3.0 * storey, off * q)
					var span := Vector3(0.21, 0.25 if storey == 0 else 0.19, 0.16)
					lamps.append(Transform3D(Basis.from_scale(span), loc))
			house_index += 1
			k += 1
		for z in range(int(Z0) + 2, int(Z1), 6):
			if absf(z - STAIR_Z) < STAIR_W + 1.0:
				continue
			add_child(HangingLantern.new().build(Vector3(t[0] + 0.6, y + 2.4, z), 0.35, z % 18 == 0))
			Architecture._box(self, Vector3(0.12, 2.6, 0.12), Vector3(t[0] + 0.25, y + 1.3, z), Mats.dark_wood())
		if i > 0:
			# The upper fronts read as two connected terraced blocks, not
			# four stand-alone model houses. Nothing crosses the stair or
			# protrudes into the sidewalk along x = t[0].
			_covered_gallery(Vector3(t[1] - 4.22, y, -85.0), "green" if i == 1 else "gold", lamps)
			_covered_gallery(Vector3(t[1] - 4.64, y, -61.0), "grey" if i == 1 else "red", lamps)
		var gate := Architecture.paifang(STAIR_W * 2.6, 4.8)
		gate.position = Vector3(t[0] + 2.0, y, STAIR_Z)
		gate.rotation.y = PI * 0.5
		add_child(gate)
	var top: Array = TIERS[-1]
	pagoda = _gold_crown()
	pagoda.position = Vector3((top[0] + top[1]) * 0.5 + 1.0, Valley.Y + top[2], STAIR_Z - 12.0)
	add_child(pagoda)
	_flush_gallery_blocks()
	_eave_lamps(lamps)
	return self


## High enclosed gallery across a narrow side alley. It joins the sides
## of neighboring existing roofs, so its open underside needs no pillars.
## The public approach, shops and original physics are deliberately unchanged.
func _covered_gallery(at: Vector3, palette: String, lamps: Array[Transform3D]) -> void:
	var link := Node3D.new()
	link.name = "LanternGallery_%d_%d" % [absi(roundi(at.x)), absi(roundi(at.z))]
	link.position = at
	link.rotation.y = -PI * 0.5
	add_child(link)
	var beam := Mats.lacquer()
	var dark := Mats.dark_wood()
	var plaster := Mats.plaster()
	var paper := Mats.paper(1.20)
	_gallery_box(link, Vector3(3.95,0.25,1.79), Vector3(0,3.77,0), dark)
	_gallery_box(link, Vector3(3.86,0.22,1.85), Vector3(0,5.81,0), beam)
	_gallery_box(link, Vector3(3.78,0.62,1.64), Vector3(0,4.10,0), beam)
	_gallery_box(link, Vector3(3.70,1.03,0.12), Vector3(0,4.96,-0.76),plaster)
	_gallery_box(link, Vector3(3.54,0.055,0.11), Vector3(0,4.44,0.83), Mats.gold())
	for post: float in [-1.89,-0.94,0.0,0.94,1.89]:
		_gallery_box(link, Vector3(0.13,1.54,0.14), Vector3(post,5.12,0.83), beam)
		_gallery_box(link, Vector3(0.29,0.16,0.19), Vector3(post,5.75,0.84), dark)
	for window: float in [-1.42,-0.47,0.47,1.42]:
		_gallery_box(link, Vector3(0.76,0.91,0.07), Vector3(window,5.02,0.77),paper)
		_gallery_box(link, Vector3(0.044,0.91,0.10), Vector3(window,5.02,0.82),dark)
		_gallery_box(link, Vector3(0.77,0.050,0.10), Vector3(window,5.03,0.82),dark)
	var roof := Architecture.roof(3.96,1.90,0.74,0.41,0.45,_district_tiles(palette))
	roof.position.y = 5.92
	link.add_child(roof)
	for s: float in [-1.0,1.0]:
		var loc := at + Vector3(-1.14,5.45,s*1.55)
		lamps.append(Transform3D(Basis.from_scale(Vector3(0.27,0.33,0.24)),loc))
		_gallery_box(link, Vector3(0.05,0.43,0.05), Vector3(s*1.55,5.75,1.14),dark)


func _gallery_box(link: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> void:
	# Batch all vertical joinery by material per link: mobile does not
	# need a draw for each window mullion, post, or trim strip.
	if not _gallery_blocks.has(link):
		_gallery_blocks[link] = {}
	var group: Dictionary = _gallery_blocks[link]
	if not group.has(material):
		group[material] = [] as Array[Transform3D]
	var stream: Array[Transform3D] = group[material]
	stream.append(Transform3D(Basis.from_scale(dimensions),at))


func _flush_gallery_blocks() -> void:
	for link: Node3D in _gallery_blocks:
		var group: Dictionary = _gallery_blocks[link]
		for material: Material in group:
			var mesh := BoxMesh.new()
			mesh.size = Vector3.ONE
			mesh.material = material
			var batch := MultiMesh.new()
			batch.mesh = mesh
			batch.transform_format = MultiMesh.TRANSFORM_3D
			var stream: Array[Transform3D] = group[material]
			batch.instance_count = stream.size()
			for i in stream.size():
				batch.set_instance_transform(i,stream[i])
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = batch
			# Shadow-casting roof retained; thin vertical trim doesn't need its own shadow pass.
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			link.add_child(instance)
	_gallery_blocks.clear()


func _retaining(x: float, y: float, below: float, z0: float, z1: float, masonry: Material, trim: Material) -> void:
	var span := z1 - z0
	var mid := (z0 + z1) * 0.5
	# Preserve each original wall collider and the original stair opening exactly.
	var w := StaticBody3D.new()
	w.position = Vector3(x - 0.4, (y + below) * 0.5 + 0.3, mid)
	var size := Vector3(0.9, y - below + 1.4, span)
	Architecture._box(w, size, Vector3.ZERO, masonry)
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	hit.shape = box
	w.add_child(hit)
	add_child(w)
	# Visual wall cap and base courses bind the district together from the valley lookout.
	var face := x - 0.87
	Architecture._box(self, Vector3(0.32, 0.30, span), Vector3(face, y + 0.72, mid), trim)
	Architecture._box(self, Vector3(0.42, 0.44, span), Vector3(face, below + 0.47, mid), trim)
	for j in 3:
		var z := lerpf(z0, z1, (j + 0.5) / 3.0)
		var foot := Architecture._box(self, Vector3(0.52, 2.71, 0.96), Vector3(face - 0.12, below + 1.43, z), masonry)
		foot.rotation.z = 0.075
		Architecture._box(self, Vector3(0.28, 1.48, 0.66), Vector3(face, y - 0.81, z), masonry)
		Architecture._box(self, Vector3(0.38, 0.19, 0.87), Vector3(face, y - 0.01, z), trim)


static func _district_tiles(kind: String) -> ShaderMaterial:
	var base: Color = {
		"grey": Color(0.28, 0.35, 0.43),
		"green": Color(0.19, 0.44, 0.35),
		"red": Color(0.61, 0.225, 0.115),
		"gold": Color(0.86, 0.57, 0.20),
	}[kind]
	var snow := 0.49 if kind in ["gold", "red"] else 0.565
	var painted := Mats.painted("tiles")
	if painted != null:
		return Mats.snowy(painted, 0.68, snow, Color(base.r / 0.55, base.g / 0.55, base.b / 0.55), true, 0.56, 0.95)
	return Mats.snowy(Mats.tile_texture(base), 1.40, snow, Color.WHITE, true, 0.58, 0.87)


static func _remap_roofs(house: Node3D, kind: String, new_finish: Material) -> void:
	var original := Mats.roof(kind)
	for n in house.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override == original:
			mi.material_override = new_finish


static func _tier_hall(house: Node3D) -> void:
	# A visible lantern hall over an existing building footprint, not a new ground obstacle.
	Architecture._box(house, Vector3(2.25, 1.44, 2.1), Vector3(0.0, 7.45, 0.0), Mats.lacquer())
	Architecture._window(house, Vector3(0.0, 7.43, 1.07), 0.86, 0.61, 1.13)
	var r := Architecture.roof(2.45, 2.34, 0.79, 0.72, 0.44, _district_tiles("gold"))
	r.position.y = 8.17
	house.add_child(r)


func _gold_crown() -> Node3D:
	var crown := Architecture.pagoda(6.0, 7)
	var glazed := _district_tiles("gold")
	# Stretch only visual storeys, not the footing collider. The deep eaves and finial remain.
	var roof_index := 0
	for child in crown.get_children():
		if child is StaticBody3D:
			continue
		var visual := child as Node3D
		visual.position.y *= 1.20
		visual.scale.y *= 1.20
		if visual.get_child_count() < 1:
			continue
		var roof_mesh := visual.get_child(0) as MeshInstance3D
		if roof_mesh == null or roof_mesh.material_override == null:
			continue
		if roof_mesh.material_override == Mats.roof("grey") or roof_mesh.material_override == Mats.roof("green"):
			roof_mesh.material_override = _district_tiles("red") if roof_index in [2, 4] else glazed
			roof_index += 1
	return crown


func _eave_lamps(transforms: Array[Transform3D]) -> void:
	# Single unshadowed instance batch. No extra local lights across the skyline.
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.81, 0.29, 0.11)
	m.emission_enabled = true
	m.emission = Color(0.86, 0.25, 0.07)
	m.emission_energy_multiplier = 0.55
	m.roughness = 0.82
	var shade := SphereMesh.new()
	shade.radius = 0.5
	shade.height = 1.0
	shade.radial_segments = 6
	shade.rings = 3
	shade.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = shade
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var lights := MultiMeshInstance3D.new()
	lights.name = "DistrictEaves"
	lights.multimesh = mm
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lights)
