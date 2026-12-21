extends "res://scripts/dock_harbor_art.gd"
## Only the wharf tread/rim boxes use the Watch Terrace grain shader.
## Preserve BoxMesh vertex positions, normals and indices; chart each face
## before batching so a sloped gangway doesn't inherit world-grid grain.

func box(at: Vector3, size: Vector3, finish: Material, axes := Basis.IDENTITY) -> void:
	var box_mesh:=BoxMesh.new()
	box_mesh.size=size
	var a:=box_mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var uv:=PackedVector2Array()
	var uv2:=PackedVector2Array()
	var tangents:=PackedFloat32Array()
	var grain:=Vector3.RIGHT if size.x>=maxf(size.y,size.z) else (Vector3.FORWARD if size.z>=size.y else Vector3.UP)
	var piece_seed:=fposmod(at.dot(Vector3(.171,.337,.618))+.27,1.)
	for i in vertices.size():
		var n:=normals[i]
		var long:=grain
		if absf(n.dot(long))>.9:
			long=Vector3.RIGHT if absf(n.x)<.9 else Vector3.FORWARD
		var side:=long.cross(n).normalized()
		var width:=side.abs().dot(size)
		var v:=vertices[i]
		uv.append(Vector2(v.dot(side)/maxf(width,.01)+.5,v.dot(long)))
		uv2.append(Vector2(piece_seed,0.))
		tangents.append_array(PackedFloat32Array([side.x,side.y,side.z,1.]))
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	a[Mesh.ARRAY_TANGENT]=tangents
	var charted:=ArrayMesh.new()
	charted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	_batch(charted,finish,Transform3D(axes,at))
