extends Node3D
## Two distinct catchments. Control points are measured from the nearest
## rope head pad in the gorge survey frame. Sample the actual triangles.
const GORGE := preload("res://scripts/visual/spires_gorge.gd")
const WEST := [Vector2(17.9,-27.8),Vector2(20.6,-25.),Vector2(21.9,-22.4),
	Vector2(23.4,-18.6),Vector2(26.5,-13.8)]
const EAST := [Vector2(17.2,-28.0),Vector2(18.9,-24.),Vector2(19.5,-22.),
	Vector2(20.6,-18.6),Vector2(24.0,-15.5)]
static var _shared: ShaderMaterial
const SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_burley, depth_draw_always;
#include "res://shaders/world_honey_optics.gdshaderinc"
uniform sampler2D honey_scene : hint_screen_texture, filter_linear, repeat_disable;
void fragment() {
	float lane = UV.x;
	float run = UV.y;
	float film = smoothstep(0.0,.19,lane)*(1.0-smoothstep(.81,1.0,lane));
	float slow = honey_fold(vec2(lane*3.4,run*.72),TIME*.59);
	float crease = pow(.5+.5*sin(lane*29.0+sin(run*.43)*1.3),7.0);
	float glint = crease*(.32+.68*slow);
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float rim = pow(1.0-abs(dot(n,normalize(VIEW))),2.4);
	float optical = .25+film*(.62+.71*slow);
	float clear = honey_transmission(optical,rim)*(.82-.19*film);
	ALBEDO = honey_body(optical,glint*.56+rim*.74)*(1.0-clear);
	EMISSION = vec3(.88,.43,.073)*(.060+film*.060+glint*.077)
		+honey_cream_light(rim*.092+glint*.145)
		+textureLod(honey_scene,SCREEN_UV,0.0).rgb*honey_filter(optical)*clear;
	ROUGHNESS = mix(.30,.078,glint*.64+rim*.25);
	SPECULAR = .57;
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
		var n := ceili(a.distance_to(b) / 0.30)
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
	# At the steep drop the rock runs nearly parallel to the view from
	# the bridge. Peel a curtain off the channel into the basin, then
	# reunite it with the grounded run at the toe. Same mesh and shader.
	var drop := source_mark.y-contact_mark.y
	var strip := PackedVector3Array()
	for i in samples.size():
		var a := samples[i]
		var f := clampf((source_mark.y-a.y)/drop,0.,1.)
		var arc := sqrt(maxf(0.,4.*f*(1.-f)))
		var row := PackedVector3Array()
		for k in 9:
			var lane := float(k)/8.
			var flare := (.72+.38*f)+lane*(4.08+.23*sin(f*9.))
			var bow := .43*sin(lane*PI)+.16*sin(lane*18.+f*4.)
			row.append(a+Vector3(flare,0.,.25+lane*1.73+bow)*arc)
		if i>0:
			for k in 8:
				for j in [0,9,1,1,9,10]:
					var index:int=k+j%9
					st.set_uv(Vector2(index/8.,along[i if j>=9 else i-1]))
					st.add_vertex(row[index] if j>=9 else strip[index])
		strip=row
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
