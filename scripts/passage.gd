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
static func tunnel(parent: Node3D, mouth: Vector3, inward: Vector3, length := 10.0, w := 4.4, h := 4.4, exposed_rock := false) -> Vector3:
	inward.y = 0.0; inward = inward.normalized()
	var root := Node3D.new(); root.name = "Tunnel"
	root.position = mouth
	root.rotation.y = atan2(inward.x, inward.z)                        # (local +z: into the rock)
	parent.add_child(root)
	var rock := Terrain.material()
	var dirt := StandardMaterial3D.new(); dirt.albedo_color = Color(0.2, 0.17, 0.14); dirt.roughness = 0.95
	var parts := [[Vector3(0, -0.25, length * 0.5), Vector3(w + 1.0, 0.5, length), dirt],
			[Vector3(-w * 0.5 - 0.5, h * 0.5, length * 0.5), Vector3(1.0, h + 0.5, length), rock],
			[Vector3(w * 0.5 + 0.5, h * 0.5, length * 0.5), Vector3(1.0, h + 0.5, length), rock],
			[Vector3(0, h + 0.5, length * 0.5), Vector3(w + 2.0, 1.0, length), rock],
			[Vector3(0, h * 0.5, length + 0.5), Vector3(w + 2.0, h + 1.0, 1.0), rock]]
	var inside_faces := [Vector3.UP,Vector3.RIGHT,Vector3.LEFT,Vector3.DOWN,Vector3.FORWARD]
	for i in parts.size():
		var part: Array = parts[i]
		var b := StaticBody3D.new(); b.position = part[0]
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = part[1]
		bm.subdivide_depth = int(length)
		m.mesh = bm; m.material_override = part[2]
		var local_dim := ShaderMaterial.new()
		m.material_overlay = local_dim
		b.add_child(m)
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = part[1]; cs.shape = bs
		b.add_child(cs)
		root.add_child(b)
		m.position = Vector3.ZERO
		# (the overlay measures along the tunnel from its mouth: shift the shader's VERTEX by the piece's offset)
		local_dim.shader = _dim_shader(part[0].z,inside_faces[i] if exposed_rock else Vector3.ZERO)
		local_dim.set_shader_parameter("len", length)
	if exposed_rock:
		_rock_shoulders(root,length,w,h)
	zone(mouth + inward * 0.5, mouth + inward * (length - 1.2), w * 0.5 + 0.5)
	return mouth + inward * (length - 0.6)


## The existing tunnel boxes remain the walk and collision volume. This
## bevelled shell is purely visual and follows their roof and flanks,
## ending alongside the sandstone lip instead of across the aperture.
static func _rock_shoulders(root: Node3D, length: float, w: float, h: float) -> void:
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	shell.set_smooth_group(-1)
	const RIBS := 16
	var arch := PackedVector2Array([
		Vector2(-w*.5-1.59,-.88),Vector2(-w*.5-1.39,.62),Vector2(-w*.5-1.20,2.34),
		Vector2(-w*.5-1.12,h+1.03),Vector2(-w*.40,h+1.53),Vector2(-.71,h+2.02),
		Vector2(.66,h+1.80),Vector2(w*.40,h+1.43),Vector2(w*.5+1.13,h+1.04),
		Vector2(w*.5+1.29,2.14),Vector2(w*.5+1.40,.67),Vector2(w*.5+1.48,-.96)])
	var row_size:=arch.size()
	var stone := PackedVector3Array()
	for j in RIBS+1:
		var t := float(j)/RIBS
		for i in row_size:
			var cross:=arch[i]
			var split:=sin(i*.83+j*1.7)
			var rock_x:=cross.x+(sin(i*3.4+j*.78)*.21+split*.12)*smoothstep(.03,.20,t)
			var rock_y:=cross.y+(.31*sin(i*.91+j*.51)+split*.13)*smoothstep(.03,.20,t)
			var rock_z:=lerpf(0.19,length+.91,t)+.15*cos(i*1.87+j*.71)
			stone.append(Vector3(rock_x,rock_y,rock_z))
	for j in RIBS:
		for i in row_size-1:
			var a:=j*row_size+i
			for index: int in [a,a+1,a+row_size,a+1,a+row_size+1,a+row_size]:
				shell.add_vertex(stone[index])
	# Taper into the dirt beyond the black end, rather than sealing with a
	# flat wall the player can see from the elevated tracks.
	var tail := Vector3(.18,-.53,length+2.2)
	for i in row_size-1:
		shell.add_vertex(stone[RIBS*row_size+i])
		shell.add_vertex(stone[RIBS*row_size+i+1])
		shell.add_vertex(tail)
	shell.generate_normals()
	var face := MeshInstance3D.new()
	face.name="DaylitSchistMantle"
	face.mesh=shell.commit()
	face.material_override=Terrain.material()
	root.add_child(face)


static var _dims := {}
static func _dim_shader(offset: float, lit_face: Vector3) -> Shader:
	var oz:=snappedf(offset,.01)
	var key:=Vector4(lit_face.x,lit_face.y,lit_face.z,oz)
	if not _dims.has(key):
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled;
uniform float len = 10.0;
varying float d;
varying vec3 side;
void vertex() { d = VERTEX.z + %.3f; side=NORMAL; }
void fragment() {
	vec3 inside=vec3(%.1f,%.1f,%.1f);
	if(length(inside)>0.1 && (dot(side,inside)<0.95 || !FRONT_FACING)) discard;
	ALBEDO=vec3(mix(0.7,0.04,clamp(d/len,0.0,1.0)));
}
""" % [oz,lit_face.x,lit_face.y,lit_face.z]
		_dims[key] = sh
	return _dims[key]
