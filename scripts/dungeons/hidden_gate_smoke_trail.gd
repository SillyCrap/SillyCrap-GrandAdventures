extends Node3D
## Render-only, intermittent environmental clue. No collision, gameplay state,
## destination marker, guide, reward or map entry. Configure in local coordinates
## ordered from the actual gate outward along a surveyed approach.
const SMOKE = preload("res://shaders/dungeons/hidden_gate_smoke.gdshader")
const MAX_ANCHORS := 12
const MAX_SEGMENT_METERS := 22.0
const MAX_TOTAL_METERS := 105.0
const MAX_RANGE_METERS := 55.0
var _wisps: Array[MeshInstance3D] = []
var _enabled := false
var _anchors := PackedVector3Array()

func configure(anchors: PackedVector3Array, seed: int, enabled: bool = true) -> bool:
	if anchors.size() < 2 or anchors.size() > MAX_ANCHORS:
		return false
	var total := 0.0
	for i in anchors.size():
		if not anchors[i].is_finite():
			return false
		if i == 0: continue
		var delta := anchors[i] - anchors[i-1]
		var segment := delta.length()
		if segment < 1.0 or segment > MAX_SEGMENT_METERS or Vector2(delta.x, delta.z).length() < 0.6:
			return false
		total += segment
	if total > MAX_TOTAL_METERS: return false
	clear_trail()
	_anchors = anchors.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in _anchors.size():
		var along := _anchors[mini(i+1,_anchors.size()-1)] - _anchors[maxi(i-1,0)]
		var heading := Vector3(along.x,0.0,along.z).normalized()
		# At the outside peek, keep it faint/short and near the route edge.
		var strength := lerpf(0.94,0.50,float(i)/float(_anchors.size()-1))
		_add_wisp(_anchors[i],heading,rng.randf_range(1.8,3.25),rng.randf_range(0.45,0.90),rng.randf_range(0.0,90.0),strength)
	set_clue_active(enabled)
	return true

func _add_wisp(anchor: Vector3,heading: Vector3,length: float,width: float,phase: float,strength: float) -> void:
	# Two gently crossed ribbons, one native ArrayMesh and draw surface per anchor.
	# Deliberate gaps between anchors avoid a breadcrumb highway or a visible line.
	var side := heading.cross(Vector3.UP).normalized()
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var sections := 8
	for plane in 2:
		var cross := (Vector3.UP*0.89 + side*(0.46 if plane == 0 else -0.46)).normalized()
		var first := vertices.size()
		for k in range(sections+1):
			var t := float(k)/float(sections)
			var envelope := 0.24+0.76*sin(t*PI)
			var center := heading*((t-0.45)*length) + side*sin(t*PI*1.65+phase)*0.17 + Vector3.UP*(0.58+0.13*sin(t*PI*1.7))
			vertices.append(center-cross*(width*envelope*0.5))
			vertices.append(center+cross*(width*envelope*0.5))
			uv.append(Vector2(t,0.0)); uv.append(Vector2(t,1.0))
			if k == sections: continue
			var j := first+k*2
			indices.append_array(PackedInt32Array([j,j+1,j+2,j+1,j+3,j+2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := ShaderMaterial.new()
	material.shader = SMOKE
	material.set_shader_parameter("phase_seed",phase)
	material.set_shader_parameter("opacity_scale",strength)
	var n := MeshInstance3D.new()
	n.name = "WindWisp_%02d" % _wisps.size()
	n.mesh = m
	n.material_override=material
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	n.visibility_range_end=MAX_RANGE_METERS
	n.visibility_range_end_margin=12.0
	n.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	n.extra_cull_margin=0.35
	add_child(n)
	n.position=anchor
	_wisps.append(n)

func set_clue_active(active: bool) -> void:
	_enabled=active
	for w in _wisps:
		if is_instance_valid(w): w.visible=active

func clear_trail() -> void:
	for w in _wisps:
		if is_instance_valid(w):
			remove_child(w)
			w.queue_free()
	_wisps.clear()
	_anchors.clear()
	_enabled=false
