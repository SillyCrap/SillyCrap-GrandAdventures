extends RefCounted
## One connected strip with a white-hot core, a tinted rim and a faded tip.
## A second, thinner cross section keeps the line legible from a side camera.
var points := PackedVector3Array()
var paint := PackedColorArray()
var index := PackedInt32Array()

static func material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	return mat

func stroke(path: Array, tint: Color, width: float, fork := false) -> void:
	var direction: Vector3 = (path[-1]-path[0]).normalized()
	var up := Vector3.FORWARD if absf(direction.z)<.82 else Vector3.UP
	var rim := direction.cross(up).normalized()
	for k in 2:
		var axis := up if k==0 else rim
		var start := points.size()
		for j in path.size():
			var a: Vector3 = path[maxi(0,j-1)]
			var b: Vector3 = path[mini(path.size()-1,j+1)]
			var sideways := (b-a).cross(axis).normalized()
			var u := float(j)/(path.size()-1)
			var fade := (1.-smoothstep(.52,1.,u)) * (.75 if fork else 1.)
			var scale_ := width*lerpf(1.,.09,pow(u,1.55))*(1. if k==0 else .63)
			for v in [-2.6,-.80,-.22,.22,.80,2.6]:
				var opacity := .0 if absf(v)>2. else .62 if absf(v)>.5 else .97
				var color := tint if absf(v)>.5 else tint.lerp(Color.WHITE,.87)
				color.a = opacity*fade*(1. if k==0 else .69)
				paint.append(color)
				points.append(path[j]+sideways*scale_*v)
			if j==0:
				continue
			for col in 5:
				var m := start+6*(j-1)+col
				index.append_array(PackedInt32Array([m,m+6,m+1,m+1,m+6,m+7]))

func fleck(p: Vector3, half_size: Vector2, tint: Color) -> void:
	var start := points.size()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		points.append(p+Vector3(corner.x*half_size.x,corner.y*half_size.y,0.))
		paint.append(Color(tint,.76))
	index.append_array(PackedInt32Array([start,start+1,start+2,start,start+2,start+3]))

func finish() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = paint
	arrays[Mesh.ARRAY_INDEX] = index
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
