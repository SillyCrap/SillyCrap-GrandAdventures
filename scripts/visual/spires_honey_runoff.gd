extends Node3D
## Two distinct catchments. Control points are measured from the nearest
## rope head pad in the gorge survey frame. Sample the actual triangles.
const GORGE := preload("res://scripts/visual/spires_gorge.gd")
const WEST := [Vector2(17.9,-27.8),Vector2(20.6,-25.),Vector2(21.9,-22.4),
	Vector2(23.4,-18.6),Vector2(26.5,-13.8),Vector2(28.7,-6.3)]
const EAST := [Vector2(17.2,-28.0),Vector2(18.9,-24.),Vector2(19.5,-22.),
	Vector2(20.6,-18.6),Vector2(24.0,-15.5),Vector2(27.2,-6.2)]
static var _shared: ShaderMaterial
const SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_burley;
void fragment() {
	float lane = UV.x;
	float run = UV.y;
	float lines = 0.5 + 0.5 * sin(lane * 29.0 + sin(run * 0.57) * 1.23);
	float waves = 0.5 + 0.5 * sin(run * 3.2 - TIME * 7.5 + lane * 12.0);
	float slow = 0.5 + 0.5 * sin(run * 1.07 - TIME * 2.9 + lane * 18.0);
	float thread = pow(lines, 3.8) * (0.53 + 0.47 * pow(waves, 2.9));
	float edge = smoothstep(0.0,0.27,lane) * (1.0-smoothstep(0.80,1.0,lane));
	float glint = clamp(thread * 0.62 + slow * 0.22,0.0,1.0);
	vec3 syrup = mix(vec3(0.52,0.19,0.019),vec3(1.0,0.72,0.24),glint);
	ALBEDO = syrup * (0.68 + edge * 0.32);
	EMISSION = syrup * (0.09 + thread * 0.11);
	ROUGHNESS = mix(0.46,0.24,glint);
	SPECULAR = 0.52;
}
"""
var samples := PackedVector3Array()
var source_mark := Vector3.ZERO
var contact_mark := Vector3.ZERO

func build(mountain: Node3D) -> Node3D:
	name = "SpiresNorthHoneyfall"
	_ribbon(mountain,WEST,0.)
	var other = new()
	other.name = "SpiresEastHoneyfall"
	other._ribbon(mountain,EAST,GORGE.SPAN)
	add_child(other)
	return self


func _ribbon(mountain:Node3D,path:Array,offset:float) -> void:
	var run := PackedVector2Array()
	for p:Vector2 in path:
		run.append(GORGE.WEST+GORGE.AXIS*(p.x+offset)+GORGE.SIDE*p.y)
	source_mark = _at_ground(mountain,run[0],0.10)
	contact_mark = _at_ground(mountain,run[-1],0.08)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rails: Array[PackedVector3Array] = []
	var along := PackedFloat32Array()
	var steps := 0
	var previous := source_mark
	var travel := 0.0
	for i in run.size()-1:
		var a: Vector2 = run[i]
		var b: Vector2 = run[i+1]
		var n := ceili(a.distance_to(b) / 0.46)
		for j in range(0 if i==0 else 1,n+1):
			var t := float(j)/n
			var p := a.lerp(b,t)
			var center := _at_ground(mountain,p,0.155)
			travel += center.distance_to(previous)
			previous = center
			samples.append(center)
			along.append(travel)
			var row := PackedVector3Array()
			var u := float(steps)
			var width := (1.14+.19*sin(u*.64)+.09*sin(u*1.82)) * lerpf(.14,1.0,smoothstep(0.,2.5,u))
			if i==run.size()-2: width = lerpf(1.1,2.12,t)*(1.0-.72*pow(t,3.))
			for k in 5:
				var across := float(k)*.5-1.0
				var pitch := (0.04*sin(u*.91+float(k)*1.65))*absf(across)
				# Independent cross-samples keep the ribbon on its actual face.
				row.append(_at_ground(mountain,p+Vector2(width*across,pitch),
					.10 + .055*(1.0-absf(across))))
			rails.append(row)
			steps+=1
	for i in rails.size()-1:
		for k in 4:
			for cell in [Vector2i(i,k),Vector2i(i+1,k),Vector2i(i,k+1),
					Vector2i(i,k+1),Vector2i(i+1,k),Vector2i(i+1,k+1)]:
				st.set_uv(Vector2(float(cell.y)*.25, along[cell.x]))
				st.add_vertex(rails[cell.x][cell.y])
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = "SpiresGroundedHoneyRibbon"
	mesh.mesh = st.commit()
	if not _shared:
		var sh := Shader.new()
		sh.code = SHADER_CODE
		_shared = ShaderMaterial.new()
		_shared.shader = sh
	mesh.material_override = _shared
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

func _at_ground(mountain: Node3D,p: Vector2, lift: float) -> Vector3:
	return Vector3(p.x,mountain.land_face_y(p.x,p.y)+lift,p.y)
