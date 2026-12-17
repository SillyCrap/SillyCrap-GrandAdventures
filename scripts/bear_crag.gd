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
		_lump(head + Vector3(s * 32.0, 34.0, -8.0), Vector3(14, 14, 9), rock)        # ears
		_lump(head + Vector3(s * 32.0, 34.0, -4.0), Vector3(8, 8, 4), dark)           # (inside them)
		_lump(head + Vector3(s * 13.0, 12.0, 34.0), Vector3(9, 6, 5), rock)           # brow ridges over the eyes
		_lump(head + Vector3(s * 14.0, 5.0, 35.0), Vector3(5.5, 4.5, 3.0), dark)       # deep-set eyes
		var glint := MeshInstance3D.new(); var gm := SphereMesh.new(); gm.radius = 1.4; gm.height = 2.8
		var gmat := StandardMaterial3D.new(); gmat.albedo_color = Color(0.6, 0.85, 1.0); gmat.emission_enabled = true
		gmat.emission = Color(0.5, 0.8, 1.0); gmat.emission_energy_multiplier = 3.0; gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.material = gmat; glint.mesh = gm; glint.position = head + Vector3(s * 14.0, 6.0, 38.0)
		add_child(glint)
	_lump(head + Vector3(0, -10.0, 36.0), Vector3(24, 16, 24), rock)   # the muzzle
	_lump(head + Vector3(0, -2.0, 58.0), Vector3(8, 6, 5), dark)       # the nose
	_lump(head + Vector3(0, -26.0, 44.0), Vector3(17, 10, 8), dark)    # the open mouth (the cave)
	for k in 9:                                                       # icicle fangs round it
		var t := (k - 4) / 4.0
		var fang := MeshInstance3D.new(); var fm := CylinderMesh.new()
		fm.top_radius = 1.6; fm.bottom_radius = 0.0; fm.height = 6.0 + (4 - absf(k - 4)) * 1.2; fm.radial_segments = 5
		fm.material = ice; fang.mesh = fm
		fang.position = head + Vector3(t * 15.0, -18.0 - fm.height * 0.5, 48.0 - absf(t) * 4.0)
		add_child(fang)
	return self


## A rounded lump of the crag (an ellipsoid [r] radii) at [at].
func _lump(at: Vector3, r: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0
	sm.radial_segments = 24; sm.rings = 12
	m.mesh = sm; m.material_override = mat
	m.scale = r; m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
