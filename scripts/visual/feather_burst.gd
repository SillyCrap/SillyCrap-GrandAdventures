extends Node3D
## A short, world-space spray from the actual contact point. No colliders.
const FEATHER_TIME := .43
var elapsed := 0.0
var feathers: Array[MeshInstance3D] = []
var feather_velocity: Array[Vector3] = []
var _floor := -INF


# Two arched vanes share a tapered keel. Use vertex colour for the pale
# rachis and the alternating edges, with one material per burst.
static func _quill() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var width := [.04,.19,.81,1.0,.75,.83,.53,.02]
	for j in width.size():
		var u := float(j)/(width.size()-1)
		for k in 3:
			var v := float(k-1)
			var length := .29*(u-.5)
			var bow := .026*sin(PI*u)
			vertices.append(Vector3(length+.012*v*sin(PI*u), .046*v*width[j]+.31*bow, bow-.017*absf(v)*width[j]))
			colors.append([Color(.69,.66,.62),Color.WHITE,Color(.89,.85,.83)][k])
		if j==0: continue
		for k in 2:
			var a := (j-1)*3+k
			indices.append_array(PackedInt32Array([a,a+3,a+1,a+1,a+3,a+4]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh


func burst(at: Vector3, velocity: Vector3, floor_y: float, penguin: bool) -> void:
	set_as_top_level(true)
	global_transform = Transform3D(Basis.IDENTITY,at)
	_floor = floor_y-at.y
	var drift := velocity.slide(Vector3.UP).limit_length(7.5)*.32
	var mesh := _quill()
	var shades := [Color("#fff5d7"),Color("#ffd369")] if not penguin else [Color("#f1fbff"),Color("#273552")]
	var materials: Array[StandardMaterial3D] = []
	for tint: Color in shades:
		var mat := StandardMaterial3D.new()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = tint
		materials.append(mat)
	for i in 10:
		var angle := TAU*i/10.0
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.material_override = materials[i%2]
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		feathers.append(piece)
		var launch := Vector3(cos(angle)*(2.3+i%3*.68),1.55+i%4*.43,sin(angle)*(2.45+i%2*.92))
		feather_velocity.append(launch+drift)
	set_process(true)
	_scatter()


func _process(dt: float) -> void:
	if feathers.is_empty(): return
	elapsed += dt
	if elapsed>=FEATHER_TIME:
		queue_free()
		return
	_scatter()


func _scatter() -> void:
	# Analytic air drag, then a sideways flutter as the feather stalls.
	# Sampling absolute age keeps the trajectory independent of frame rate.
	var t := elapsed
	var travel := (1.0-exp(-3.6*t))/3.6
	var settle := smoothstep(.08,.31,t)
	var shrink := 1.0-smoothstep(.24,FEATHER_TIME,t)
	for i in feathers.size():
		var piece := feathers[i]
		var speed := feather_velocity[i]
		var sway := sin((17.0+i%4)*t+i*2.13)
		var pos := speed*travel + Vector3.UP*3.1*(travel-t)
		pos += Vector3(-speed.z,0,speed.x)*(.042*sway*settle)
		pos.y = maxf(pos.y,_floor+.085*shrink)
		piece.position = pos
		piece.rotation = Vector3(.83*sway,atan2(-speed.z,speed.x)+.54*settle*sway,i*.67+t*(9.0-i%4)-.94*settle)
		piece.scale = Vector3.ONE*maxf(.01,shrink*(.74+.13*(i%4)))
