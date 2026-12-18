extends Node3D
## Three narrow remnant drifts on the field's margins. Only the local powder
## skin and its tiny native SnowGround atlas respond; not the walking mesh.
const BOUNDS := Rect2(181.0,-644.0,16.0,25.0)
const POCKETS := [
	Vector4(184.45,-627.85,1.17,.81), # outer shoulder, away from the raised deck
	Vector4(194.07,-640.43,.62,.88), # open furrow margin, never inside the crop plot
	Vector4(193.94,-621.63,1.04,.73), # shade behind the drying yard
]
const LOCAL_MASK := """
vec3 frost_pocket(vec2 at,vec4 p,float theta,float seed) {
	vec2 rel=at-p.xy;
	vec2 r=mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*rel;
	float warp=(vnoise(at*2.41+seed)-.5)*.32+(vnoise(at*5.4-seed)-.5)*.09;
	float rim=length(r/p.zw)+warp;
	return vec3(1.-smoothstep(.40,1.0,rim),rim,warp);
}
float farm_drift(vec2 at) {
	float a=frost_pocket(at,vec4(184.45,-627.85,1.17,.81),-.19,2.78).x;
	float b=frost_pocket(at,vec4(194.07,-640.43,.62,.88),.28,7.16).x;
	float c=frost_pocket(at,vec4(193.94,-621.63,1.04,.73),.34,13.23).x;
	return max(a,max(b,c));
}
"""
var powder: SnowGround
var _world_snow: SnowGround
var _height_y: PackedFloat32Array


func build(terrain) -> Node3D:
	name="AlfsShadedPowder"
	powder=SnowGround.new(BOUNDS,true)
	powder.name="FarmPowderAtlas"
	add_child(powder)
	var code:=SnowGround.SHADER.replace("render_mode diffuse_burley, specular_schlick_ggx;",
		"render_mode diffuse_burley, specular_schlick_ggx, blend_mix, cull_back;")
	code=code.replace("// leftover snow",LOCAL_MASK+"\n// leftover snow")
	code=code.replace("return (depth * (1.0 - t.r) + t.g * 0.09 + lumps * fresh_lift) * open_ + 0.004;",
		"return (depth * (1.0 - t.r*.88) + t.g * .046 + lumps * fresh_lift*.24) * farm_drift(xz) + .003;")
	code=code.replace("ALBEDO = mix(flag, snow_col, dust);","ALBEDO = snow_col;\n\tALPHA = smoothstep(.035,.72,farm_drift(xz)) * (.98-t.r*.10);")
	var shader:=Shader.new()
	shader.code=code
	powder.material.shader=shader
	powder.material.render_priority=2
	# Rebind after replacing the shared shader so no transient material variant
	# can reset the child atlas or its projection parameters.
	powder.material.set_shader_parameter("trail",powder.texture)
	powder.material.set_shader_parameter("bounds",Vector4(BOUNDS.position.x,BOUNDS.position.y,BOUNDS.size.x,BOUNDS.size.y))
	powder.material.set_shader_parameter("depth",.065)
	powder.material.set_shader_parameter("stone",Mats.stone_texture())
	powder.material.set_shader_parameter("fresh",Color(.76,.80,.86))
	powder.material.set_shader_parameter("packed_col",Color(.55,.62,.73))
	var grain:=Mats.painted("snow_n")
	powder.material.set_shader_parameter("has_powder_normal",grain!=null)
	if grain:
		powder.material.set_shader_parameter("powder_normal",grain)
	for i in POCKETS.size():
		var spot: Vector4=POCKETS[i]
		_height_y.append(terrain.ground_y(spot.x,spot.y))
		_skin(terrain,spot,i)
	return self


func _ready() -> void:
	add_to_group("regional_powder_patches")
	_world_snow=get_tree().get_first_node_in_group("snowground") as SnowGround


func _process(_dt:float) -> void:
	if is_instance_valid(_world_snow):
		powder.fill=_world_snow.fill


func _skin(terrain,spot:Vector4,i:int) -> void:
	const N:=20
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in N+1:
		for col in N+1:
			var x:=spot.x+lerpf(-1.55,1.55,float(col)/N)*spot.z
			var z:=spot.y+lerpf(-1.55,1.55,float(row)/N)*spot.w
			# Sit just above the farm's existing .099 m visual mulch skin;
			# the original terrain collision remains exactly where it was.
			st.add_vertex(Vector3(x,terrain.ground_y(x,z)+.108,z))
	for row in N:
		for col in N:
			var a:=row*(N+1)+col
			for j in [a,a+1,a+N+1,a+1,a+N+2,a+N+1]:
				st.add_index(j)
	st.generate_normals()
	var mesh:=MeshInstance3D.new()
	mesh.name="ShadedPocket%d"%i
	mesh.mesh=st.commit()
	mesh.material_override=powder.material
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.extra_cull_margin=.20
	add_child(mesh)


func amount_at(at:Vector3) -> float:
	if not BOUNDS.has_point(Vector2(at.x,at.z)):
		return 0.
	var p:=Vector2(at.x,at.z)
	var strongest:=0.
	for i in POCKETS.size():
		var spot: Vector4=POCKETS[i]
		if absf(at.y-_height_y[i])>1.7:
			continue
		var twist: float=[-.19,.28,.34][i]
		var q: Vector2=(p-Vector2(spot.x,spot.y)).rotated(twist)/Vector2(spot.z,spot.w)
		# Conservative rim matches the barely-there visual without pretending
		# the edge dust is deep snow. No footstep on the crop beds.
		strongest=maxf(strongest,1.-smoothstep(.30,.86,q.length()))
	return strongest


func stamp_if_snow(at:Vector3,radius:float,strength:float,heap:float) -> void:
	var in_snow:=amount_at(at)
	if in_snow>.095:
		powder.stamp(at,radius,strength*in_snow,heap*in_snow)
