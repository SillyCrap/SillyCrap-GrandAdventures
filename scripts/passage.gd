extends RefCounted
class_name Passage
## Ways in and out of the places under the mountain (the bee cave, the mine), without a jump cut: every one is a
## real tunnel you walk into, and it gets darker the further in you go (each player's own screen darkens with
## how deep they are, main.gd). By the far end it's pitch black, and that's where you're carried through; on
## the other side you come to in the dark end of another tunnel and walk out into the light. No pop, no flash.

static var zones: Array = []         # [light end, dark end, half width]


## A dark stretch from [light_end] (not dark) to [dark_end] (black), [half] wide either side.
static func zone(light_end: Vector3, dark_end: Vector3, half := 3.0) -> void:
	zones.append([light_end, dark_end, half])


## How dark it is at [at]: 0 out in the open, 1 at the black end of a tunnel.
static func darkness(at: Vector3) -> float:
	var best := 0.0
	for z in zones:
		var a: Vector3 = z[0]; var b: Vector3 = z[1]
		var ab := b - a
		var t := clampf((at - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var off := at - a.lerp(b, t)
		if (at - a).dot(ab) < 0.0:
			continue                                                    # (outside the light end: nothing)
		if Vector2(off.x, off.z).length() < z[2] and absf(off.y) < 5.0:
			best = maxf(best, smoothstep(0.0, 1.0, t))
	return best


## Build a tunnel into the rock from [mouth] going [inward], [length] long: floor, walls and roof, dark inside.
## It registers its darkness; returns its far (black) end.
static func tunnel(parent: Node3D, mouth: Vector3, inward: Vector3, length := 10.0, w := 4.4, h := 4.4) -> Vector3:
	inward.y = 0.0; inward = inward.normalized()
	var root := Node3D.new(); root.name = "Tunnel"
	root.position = mouth
	root.rotation.y = atan2(inward.x, inward.z)                        # (local +z: into the rock)
	parent.add_child(root)
	var rock := Terrain.material()
	var dirt := StandardMaterial3D.new(); dirt.albedo_color = Color(0.2, 0.17, 0.14); dirt.roughness = 0.95
	var dim := ShaderMaterial.new(); var sh := Shader.new()          # (the rock darkens the deeper in it goes)
	sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mul, depth_draw_never, cull_disabled;\nuniform float len = 10.0;\nvarying float d;\nvoid vertex() { d = VERTEX.z; }\nvoid fragment() { ALBEDO = vec3(mix(0.7, 0.04, clamp(d / len, 0.0, 1.0))); }"
	dim.shader = sh; dim.set_shader_parameter("len", length)
	for part in [[Vector3(0, -0.25, length * 0.5), Vector3(w + 1.0, 0.5, length), dirt],
			[Vector3(-w * 0.5 - 0.5, h * 0.5, length * 0.5), Vector3(1.0, h + 0.5, length), rock],
			[Vector3(w * 0.5 + 0.5, h * 0.5, length * 0.5), Vector3(1.0, h + 0.5, length), rock],
			[Vector3(0, h + 0.5, length * 0.5), Vector3(w + 2.0, 1.0, length), rock],
			[Vector3(0, h * 0.5, length + 0.5), Vector3(w + 2.0, h + 1.0, 1.0), rock]]:
		var b := StaticBody3D.new(); b.position = part[0]
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = part[1]
		bm.subdivide_depth = int(length)
		m.mesh = bm; m.material_override = part[2]
		var local_dim := dim.duplicate() as ShaderMaterial               # (each piece knows where it sits along)
		m.material_overlay = local_dim
		local_dim.set_shader_parameter("len", length)
		b.add_child(m)
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = part[1]; cs.shape = bs
		b.add_child(cs)
		root.add_child(b)
		m.position = Vector3.ZERO
		# (the overlay measures along the tunnel from its mouth: shift the shader's VERTEX by the piece's offset)
		local_dim.shader = _dim_shader(part[0].z)
		local_dim.set_shader_parameter("len", length)
	zone(mouth + inward * 0.5, mouth + inward * (length - 1.2), w * 0.5 + 0.5)
	return mouth + inward * (length - 0.6)


static var _dims := {}
static func _dim_shader(offset: float) -> Shader:
	var k := snappedf(offset, 0.01)
	if not _dims.has(k):
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mul, depth_draw_never, cull_disabled;\nuniform float len = 10.0;\nvarying float d;\nvoid vertex() { d = VERTEX.z + %.3f; }\nvoid fragment() { ALBEDO = vec3(mix(0.7, 0.04, clamp(d / len, 0.0, 1.0))); }" % offset
		_dims[k] = sh
	return _dims[k]
