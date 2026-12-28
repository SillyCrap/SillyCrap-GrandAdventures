extends Node3D
## Thaw pockets along existing eastern approaches. One local powder atlas;
## the original terrain and lake retain ownership of collision and contact.
const LAND:=preload("res://scripts/high_lake_landform.gd")
const AREA:=Rect2(83.,-830.,32.,69.)
const SNOW_POCKETS:=[Vector4(95.,-775.,3.5,3.5),Vector4(99.4,-785.2,3.3,3.4),
	Vector4(92.1,-802.3,3.1,4.4),Vector4(96.3,-818.6,3.9,3.4),
	Vector4(104.9,-793.9,3.1,3.5),Vector4(105.0,-798.8,1.8,2.15),
	Vector4(110.15,-796.1,2.7,2.20)]
const MUD_POCKETS:=[Vector4(103.2,-776.5,2.8,2.1),Vector4(92.,-781.3,2.3,1.7),Vector4(89.4,-792.1,2.6,3.6),
	Vector4(97.9,-808.9,3.35,2.4),Vector4(101.2,-823.2,2.9,3.0),Vector4(108.3,-791.3,2.25,1.64)]
var powder:SnowGround
var weather:SnowGround
var land
var earth:ShaderMaterial

func build(terrain)->Node3D:
	name="HighLakeShoreThawGround"
	land=terrain
	powder=SnowGround.new(AREA,true)
	powder.name="LakeshoreFootTrackAtlas"
	add_child(powder)
	var p:=Shader.new()
	p.code=SnowGround.SHADER.replace("render_mode diffuse_burley, specular_schlick_ggx;","render_mode diffuse_burley, specular_schlick_ggx, blend_mix, cull_disabled;")
	p.code=p.code.replace("VERTEX.y += height_at(world_pos.xz, trail_at(world_pos.xz));","VERTEX.y += height_at(world_pos.xz, trail_at(world_pos.xz)) * COLOR.a;")
	p.code=p.code.replace("ALBEDO = mix(flag, snow_col, dust);","ALBEDO = snow_col; ALPHA = smoothstep(.04,.77,COLOR.a)*(.99-t.r*.07);")
	powder.material.shader=p
	powder.material.set_shader_parameter("trail",powder.texture)
	powder.material.set_shader_parameter("bounds",Vector4(AREA.position.x,AREA.position.y,AREA.size.x,AREA.size.y))
	powder.material.set_shader_parameter("depth",.082)
	powder.material.set_shader_parameter("stone",Mats.stone_texture())
	powder.material.set_shader_parameter("packed_col",Color(.53,.58,.63))
	powder.material.render_priority=1
	var grain:=Mats.painted("snow_n")
	powder.material.set_shader_parameter("has_powder_normal",grain!=null)
	if grain:powder.material.set_shader_parameter("powder_normal",grain)
	earth=ShaderMaterial.new()
	earth.shader=preload("res://shaders/stump_swamp.gdshader")
	earth.set_shader_parameter("mud_scan",preload("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
	earth.set_shader_parameter("mud_normal",preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp"))
	earth.set_shader_parameter("mud_roughness",preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp"))
	earth.render_priority=2
	var mud:=0
	for i in SNOW_POCKETS.size():
		_skin(SNOW_POCKETS[i],i,true)
	for i in MUD_POCKETS.size():
		var row:Vector4=MUD_POCKETS[i]
		if land.land_face_y(row.x,row.y)>LAND.LAKE_Y+.33:
			_skin(row,i,false)
			mud+=1
	set_meta("thawed_mud_patches",mud)
	_grass()
	return self

func _skin(spot:Vector4,key:int,snow:bool)->void:
	const N:=28
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in N+1:
		for i in N+1:
			var u:=Vector2(float(i),float(j))/float(N)*2.5-Vector2.ONE*1.25
			var pt:=Vector2(spot.x,spot.y)+u.rotated(sin(key*1.86)*.26)*Vector2(spot.z,spot.w)
			var y:float=land.land_face_y(pt.x,pt.y)
			var rip:=.072*sin(pt.x*2.4+pt.y*1.72)+.042*cos(pt.x*3.1-pt.y*3.72)
			var opacity:float=(1.-smoothstep(.43,1.04,u.length()+rip))*smoothstep(LAND.LAKE_Y+.11,LAND.LAKE_Y+.33,y)
			# The feathered skins are visuals only; retain the sampled collision grade.
			st.set_color(Color(.11,.0,.0,opacity))
			st.set_uv(pt)
			st.add_vertex(Vector3(pt.x,y+(.019 if snow else .039),pt.y))
	for j in N:
		for i in N:
			var a:=j*(N+1)+i
			for k:int in [a,a+1,a+N+1,a+1,a+N+2,a+N+1]:st.add_index(k)
	st.generate_normals()
	var mesh:=MeshInstance3D.new()
	mesh.name=("PackableShoreDrift" if snow else "ExposedThawMud")+str(key)
	mesh.mesh=st.commit()
	mesh.material_override=powder.material if snow else earth
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.extra_cull_margin=.23
	add_child(mesh)

func _grass()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new()
	rng.seed=572906
	var clumps:=0
	for key in MUD_POCKETS.size():
		var v:Vector4=MUD_POCKETS[key]
		for i in 13:
			var a:=rng.randf()*TAU
			var pt:=Vector2(v.x,v.y)+Vector2(cos(a)*v.z,sin(a)*v.w)*rng.randf_range(.66,1.36)
			var y:float=land.land_face_y(pt.x,pt.y)
			if y<LAND.LAKE_Y+.32 or LAND.footway(pt).x<.62 or _in_snow(pt,y)>.35:continue
			clumps+=1
			for j in rng.randi_range(10,22):
				var seed:=pt+Vector2(rng.randf_range(-.29,.29),rng.randf_range(-.25,.25))
				var z:float=land.land_face_y(seed.x,seed.y)
				var foot:=Vector3(seed.x,z-.013,seed.y)
				var h:=rng.randf_range(.16,.55)
				var yaw:=rng.randf()*TAU
				var right:=Vector3(cos(yaw),0.,sin(yaw))*rng.randf_range(.009,.023)
				var bend:=Vector3(-right.z,0.,right.x)*rng.randf_range(2.1,5.8)
				var stem:=foot+Vector3.UP*h*.58+bend*.32
				var tip:=foot+Vector3.UP*h+bend
				var tint:=Color("#827750").lerp(Color("#535f3b"),rng.randf())
				for vtx:Vector3 in [foot-right,foot+right,stem-right*.64,foot+right,stem+right*.64,stem-right*.64,stem-right*.64,stem+right*.64,tip]:
					st.set_color(tint.lerp(Color("#ba9c65"),clampf((vtx.y-foot.y)/h,0.,1.)*.52))
					st.add_vertex(vtx)
	st.generate_normals()
	var bunch:=MeshInstance3D.new()
	bunch.name="WinterSedgeAndGrassTufts"
	bunch.mesh=st.commit()
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.96
	bunch.material_override=mat
	bunch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bunch)
	set_meta("sedge_clumps",clumps)

func _in_snow(pt:Vector2,height:float)->float:
	if not AREA.has_point(pt) or absf(height-land.land_face_y(pt.x,pt.y))>.32 or height<LAND.LAKE_Y+.23:return 0.
	for i in SNOW_POCKETS.size():
		var v:Vector4=SNOW_POCKETS[i]
		var q:=(pt-Vector2(v.x,v.y))/Vector2(v.z,v.w)
		q=q.rotated(-sin(i*1.86)*.26)
		var edge:=q.length()+.072*sin(pt.x*2.4+pt.y*1.72)+.042*cos(pt.x*3.1-pt.y*3.72)
		if edge<.92:return 1.-smoothstep(.43,1.04,edge)
	return 0.

func _ready()->void:
	add_to_group("regional_powder_patches")
	weather=get_tree().get_first_node_in_group("snowground") as SnowGround

func _process(_dt:float)->void:
	if is_instance_valid(weather):powder.fill=weather.fill

func stamp_if_snow(at:Vector3,radius:float,strength:float,heap:float)->void:
	var in_snow:=_in_snow(Vector2(at.x,at.z),at.y)
	if in_snow>.12:powder.stamp(at,radius,strength*in_snow,heap*in_snow)
