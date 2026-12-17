extends Node3D
class_name BearCrag
## The bear's head: a great crag carved by the weather into a bear's head, high behind the Bear's Peak and
## facing down the mountain, so you can see where you're headed from all the way down in town. A domed brow
## under snow, round ears, a long muzzle with a dark nose, deep-set eyes with a cold glint in them, and an open
## mouth ringed with icicle fangs: the way into the bear's cave.

var head := Vector3.ZERO


func build(at: Vector3) -> BearCrag:
	name = "BearCrag"
	position = at
	var rock := Terrain.material()                                     # (rock on the steep, snow where it can lie)
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.08, 0.08, 0.1); dark.roughness = 1.0
	var ice := Mats.ice()
	# the mountain it's carved from
	var body := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 40.0; cm.bottom_radius = 110.0; cm.height = 150.0; cm.radial_segments = 12; cm.rings = 6
	body.mesh = cm; body.material_override = rock; body.position.y = 75.0
	add_child(body)
	head = Vector3(0, 168.0, 10.0)
	_lump(head, Vector3(46, 40, 42), rock)                              # the head
	_lump(head + Vector3(0, 24.0, -6.0), Vector3(36, 18, 32), rock)    # the brow, domed
	for s in [-1.0, 1.0]:
		_lump(head + Vector3(s * 32.0, 34.0, -8.0), Vector3(14, 14, 9), rock)        # ears, laid back a little
		_lump(head + Vector3(s * 32.0, 34.0, -4.0), Vector3(8, 8, 4), dark)           # (inside them)
		var brow := _lump(head + Vector3(s * 13.0, 10.0, 36.0), Vector3(12, 5, 6), rock)   # brows, slanting down into a scowl
		brow.rotation.z = s * 0.38
		_lump(head + Vector3(s * 14.0, 4.0, 36.5), Vector3(5.5, 2.4, 3.0), dark)       # narrowed, glaring eyes
		var glint := MeshInstance3D.new(); var gm := SphereMesh.new(); gm.radius = 1.5; gm.height = 1.6
		var gmat := StandardMaterial3D.new(); gmat.albedo_color = Color(0.7, 0.9, 1.0); gmat.emission_enabled = true
		gmat.emission = Color(0.55, 0.85, 1.0); gmat.emission_energy_multiplier = 5.0; gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.material = gmat; glint.mesh = gm; glint.position = head + Vector3(s * 14.0, 4.2, 39.2)
		add_child(glint)
		var wr := _lump(head + Vector3(s * 7.0, -2.0, 52.0), Vector3(7, 3, 6), rock)   # snarl wrinkles up the muzzle
		wr.rotation.z = -s * 0.3
	_lump(head + Vector3(0, -8.0, 38.0), Vector3(24, 15, 24), rock)    # the muzzle, the lip curled up
	_lump(head + Vector3(0, -1.0, 59.0), Vector3(9, 6, 5), dark)       # the nose
	_lump(head + Vector3(0, -30.0, 46.0), Vector3(21, 15, 10), dark)   # the mouth, wide open: the way into his cave
	_lump(head + Vector3(0, -47.0, 40.0), Vector3(22, 8, 22), rock)    # the lower jaw, dropped in a roar
	var glow := OmniLight3D.new(); glow.light_color = Color(0.5, 0.75, 1.0); glow.light_energy = 3.0; glow.omni_range = 30.0
	glow.position = head + Vector3(0, -30.0, 52.0); add_child(glow)    # (a cold light deep in the throat)
	for k in 11:                                                       # icicle fangs: down from the lip...
		var t := (k - 5) / 5.0
		var long := 7.0 + (1.0 - absf(t)) * 7.0 + (6.0 if k == 2 or k == 8 else 0.0)
		_fang(head + Vector3(t * 18.0, -18.0 - long * 0.5, 50.0 - absf(t) * 6.0), long, false, ice)
	for k in 7:                                                        # ...and up from the jaw
		var t := (k - 3) / 3.0
		var long := 5.0 + (1.0 - absf(t)) * 4.0 + (5.0 if k == 1 or k == 5 else 0.0)
		_fang(head + Vector3(t * 16.0, -41.0 + long * 0.5, 54.0 - absf(t) * 6.0), long, true, ice)
	for k in 5:                                                        # icy drool off the jaw
		_fang(head + Vector3(-12.0 + k * 6.0, -56.0 - k % 2 * 2.0, 50.0), 6.0 + (k % 3) * 3.0, false, ice)
	return self


func _fang(at: Vector3, length: float, up: bool, ice: Material) -> void:
	var f := MeshInstance3D.new(); var fm := CylinderMesh.new()
	fm.top_radius = 0.0 if up else 2.0; fm.bottom_radius = 2.0 if up else 0.0; fm.height = length; fm.radial_segments = 6
	fm.material = ice; f.mesh = fm; f.position = at
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)


## A rounded lump of the crag (an ellipsoid [r] radii) at [at].
func _lump(at: Vector3, r: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0
	sm.radial_segments = 24; sm.rings = 12
	m.mesh = sm; m.material_override = mat
	m.scale = r; m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m
