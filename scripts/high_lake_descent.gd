extends Node3D
## Shore access scenery follows the collision heightfield. Stone relief stays
## shallow within the walking lane; larger rocks sit outside the clear width.
const LAND := preload("res://scripts/high_lake_landform.gd")
const PAINT := preload("res://scripts/visual/painted_mesh.gd")
const TALUS := preload("res://scripts/high_lake_escarpment.gd")
const POWDER_AREA := Rect2(-74.,-868.,54.,36.)
var _terrain
var powder: SnowGround
var weather: SnowGround

func build(terrain) -> Node3D:
	name = "RockyLakeshoreDescent"
	_terrain = terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = 172481
	var stone := PAINT.new()
	_gravel_skin()
	_snow_banks()
	var timber := PAINT.new()
	var slabs := 0
	var run := 0.
	var next := 2.4
	for i in LAND.LAKE_DESCENT.size()-1:
		var a: Vector3 = LAND.LAKE_DESCENT[i]
		var b: Vector3 = LAND.LAKE_DESCENT[i+1]
		var from := Vector2(a.x,a.z)
		var vector := Vector2(b.x,b.z)-from
		var side := vector.normalized().orthogonal()
		while next < run+vector.length()-.02:
			var mid := from+vector.normalized()*(next-run)
			var p := mid+side*rng.randf_range(-1.10,1.10)
			if _ground(p)>LAND.LAKE_Y+.45:
				var color := Color("#a8a298").lerp(Color("#d1d5d6"),rng.randf())
				_chip(stone,p,Vector2(rng.randf_range(.30,.64),rng.randf_range(.23,.47)),rng.randf()*TAU,rng.randf_range(.091,.132),color,rng)
				for j in 4:
					var q := mid+side*rng.randf_range(.65,1.43)*(-1. if j%2 else 1.)+vector.normalized()*rng.randf_range(-.46,.46)
					if _ground(q)>LAND.LAKE_Y+.30:
						var size := rng.randf_range(.042,.14)
						_chip(stone,q,Vector2(size,size*.75),rng.randf()*TAU,size*.43+.053,color.darkened(.20),rng)
				slabs += 1
			next += rng.randf_range(.65,2.24)
		run += vector.length()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	finish.albedo_texture = preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
	finish.normal_enabled = true
	finish.normal_texture = preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
	finish.normal_scale = .65
	finish.uv1_triplanar = true
	finish.uv1_scale = Vector3.ONE*.92
	finish.roughness = .89
	stone.install(self,"SetIntoTheTrail",finish)
	for i in 5:
		var p: Vector2 = [Vector2(-55.4,-855.2),Vector2(-43.8,-862.4),Vector2(-40.2,-855.1),
			Vector2(-34.3,-861.3),Vector2(-25.9,-855.8)][i]
		if LAND.sample(p,LAND.LAKE_DESCENT).x>=2.75 and _ground(p)>LAND.LAKE_Y+.52:
			TALUS.seat_rock(self,terrain,p,"rocks_c" if i%2 else "rocks_d",
				rng.randf_range(.91,1.69),rng.randf()*TAU,.74)
	_sign(timber)
	timber.install(self,"LakeTrailWaymark",null,true)
	set_meta("tread_count",slabs)
	set_meta("length_m",run)
	return self

func _gravel_skin() -> void:
	# Follow the same triangle surface as player contact. This narrower
	# ribbon gives the rocky spur a dirt tread, not the bridge flagstones.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 11
	var centers := PackedVector2Array()
	for i in LAND.LAKE_DESCENT.size()-1:
		var a: Vector3 = LAND.LAKE_DESCENT[i]
		var b: Vector3 = LAND.LAKE_DESCENT[i+1]
		var steps := ceili(a.distance_to(b)*3.8)
		for j in steps:
			var q := a.lerp(b,float(j)/steps)
			centers.append(Vector2(q.x,q.z))
	var end: Vector3 = LAND.LAKE_DESCENT.back()
	centers.append(Vector2(end.x,end.z))
	for i in centers.size():
		var mid := centers[i]
		var side := (centers[mini(i+1,centers.size()-1)]-centers[maxi(i-1,0)]).normalized().orthogonal()
		var width := 1.64+.24*sin(i*.086)+.13*sin(i*.317)
		for j in COLS:
			var side_fraction := float(j)/float(COLS-1)*2.-1.
			var p := mid+side*side_fraction*width
			var y := _ground(p)
			var fade := (1.-smoothstep(.43,1.,absf(side_fraction)))
			fade*=smoothstep(0.,13.,float(i))*(1.-smoothstep(float(centers.size()-14),float(centers.size()-1),float(i)))
			fade*=smoothstep(LAND.LAKE_Y+.22,LAND.LAKE_Y+.70,y)
			st.set_color(Color(1.,1.,1.,fade*.92))
			st.set_uv(p*.66)
			st.add_vertex(Vector3(p.x,y+.053,p.y))
	for i in centers.size()-1:
		for j in COLS-1:
			var a := i*COLS+j
			for n: int in [a,a+COLS,a+1,a+1,a+COLS,a+COLS+1]:
				st.add_index(n)
	st.generate_normals()
	st.generate_tangents()
	var skin := MeshInstance3D.new()
	skin.name = "FeatheredRockAndGravelTread"
	skin.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color("#aeaaa6")
	mat.albedo_texture = preload("res://assets/shared/world_detail/stony_dirt_path_color.webp")
	mat.normal_enabled = true
	mat.normal_texture = preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp")
	mat.normal_scale = .8
	mat.roughness = .91
	skin.material_override = mat
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skin)

var snow_material: ShaderMaterial
var _base_snow_material: ShaderMaterial

func _snow_banks() -> void:
	powder=SnowGround.new(POWDER_AREA,true)
	powder.name="TrailsideFootprints"
	add_child(powder)
	const NX:=160
	const NZ:=104
	var coverage:=Image.create(NX,NZ,false,Image.FORMAT_R8)
	for j in NZ:
		for i in NX:
			var px:=(Vector2(i,j)+Vector2(.5,.5))/Vector2(NX,NZ)
			var p:=POWDER_AREA.position+POWDER_AREA.size*px
			coverage.set_pixel(i,j,Color(_snow_cover(p,_ground(p)),0.,0.))
	var holder:Node=_terrain.get_node_or_null("Land")
	if holder:
		apply_snow_to_terrain(holder,ImageTexture.create_from_image(coverage))
	else:
		set_meta("trail_snow_coverage",ImageTexture.create_from_image(coverage))

func apply_snow_to_terrain(holder:Node,coverage:Texture2D) -> void:
	# Replace the material on the existing ground triangles. No loose shell,
	# double lighting, or gap between the powder and the cliff surface.
	var cells:Array[MeshInstance3D]=[]
	var base:ShaderMaterial
	var area:=AABB(Vector3(POWDER_AREA.position.x,140.,POWDER_AREA.position.y),
		Vector3(POWDER_AREA.size.x,50.,POWDER_AREA.size.y))
	for child:Node in holder.get_children():
		if child is not MeshInstance3D:continue
		var cell:=child as MeshInstance3D
		if not area.intersects(cell.transform*cell.get_aabb()) or cell.material_override is not ShaderMaterial:continue
		if base==null:base=cell.material_override
		if cell.material_override==base:cells.append(cell)
	if base==null:return
	_base_snow_material=base
	const TOKEN:="RIM_TINT = 0.23;"
	if not base.shader.code.contains(TOKEN):return
	var shader:=Shader.new()
	shader.code=base.shader.code.replace("void fragment() {",SNOW_UNIFORMS+"\nvoid fragment() {").replace(TOKEN,SNOW_SURFACE+"\n"+TOKEN)
	snow_material=base.duplicate() as ShaderMaterial
	snow_material.shader=shader
	for spec in base.shader.get_shader_uniform_list():
		var key:StringName=spec.name
		snow_material.set_shader_parameter(key,base.get_shader_parameter(key))
	snow_material.set_shader_parameter("lake_powder_bounds",Vector4(POWDER_AREA.position.x,POWDER_AREA.position.y,POWDER_AREA.size.x,POWDER_AREA.size.y))
	snow_material.set_shader_parameter("lake_powder_tracks",powder.texture)
	snow_material.set_shader_parameter("lake_powder_mask",coverage)
	snow_material.set_shader_parameter("lake_powder_scan",preload("res://assets/shared/world_detail/snow_02_color.webp"))
	for cell:MeshInstance3D in cells:cell.material_override=snow_material

const SNOW_UNIFORMS:="""
uniform vec4 lake_powder_bounds;
uniform sampler2D lake_powder_tracks: filter_linear, repeat_disable;
uniform sampler2D lake_powder_mask: filter_linear, repeat_disable;
uniform sampler2D lake_powder_scan: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
"""

const SNOW_SURFACE:="""
	vec2 lp_uv = (wpos.xz - lake_powder_bounds.xy) / lake_powder_bounds.zw;
	if (marks && all(greaterThan(lp_uv,vec2(0.0))) && all(lessThan(lp_uv,vec2(1.0)))) {
		float bank = texture(lake_powder_mask,lp_uv).r;
		if (bank > 0.008) {
			vec2 track = texture(lake_powder_tracks,lp_uv).rg;
			float core = smoothstep(.035,.68,track.r);
			float rim = smoothstep(.025,.44,track.g)*(1.0-core);
			float micro = texture(lake_powder_scan,wpos.xz*1.08).r;
			float windrow = vn(wpos.xz*vec2(.46,.85)+vec2(1.8,3.2));
			float breakup = vn(wpos.xz*2.2);
			vec3 drift = mix(vec3(.45,.53,.66),vec3(.69,.74,.81),smoothstep(.10,.90,windrow));
			drift *= .78 + .34*micro + .10*breakup;
			vec3 packed = drift*vec3(.67,.77,.87);
			drift = mix(drift,packed,core*.96) + rim*.052;
			ALBEDO = mix(ALBEDO,drift,min(bank*1.23,1.0));
			ROUGHNESS = mix(ROUGHNESS,mix(.94,.64,core),bank);
			SPECULAR = mix(SPECULAR,.24+.065*core,bank);
			float relief = (.076*(micro-.5)+.062*(windrow-.5)+.044*rim-.086*core)*bank;
			float resolve_relief=1.0-smoothstep(.062,.238,meters_per_pixel);
			NORMAL = ground_relief(VERTEX,NORMAL,relief,resolve_relief*(handheld_materials ? .53 : .77));
		}
	}
"""

func _snow_cover(p:Vector2,y:float) -> float:
	if not POWDER_AREA.has_point(p):return 0.
	var route:=LAND.sample(p,LAND.LAKE_DESCENT)
	var edge:=route.x+.24*sin(p.x*1.66+p.y*.58)+.12*sin(p.y*2.53-p.x*1.24)
	var side:=smoothstep(1.48,2.19,edge)*(1.-smoothstep(5.35,7.65,edge))
	var dry:=smoothstep(LAND.LAKE_Y+.36,LAND.LAKE_Y+.94,y)
	return side*dry*smoothstep(.06,.23,route.z)*(1.-smoothstep(.91,1.,route.z))

func _ready() -> void:
	add_to_group("regional_powder_patches")
	weather=get_tree().get_first_node_in_group("snowground") as SnowGround

func _process(_dt:float) -> void:
	if is_instance_valid(weather):powder.fill=weather.fill
	if is_instance_valid(snow_material):
		var mobile:Variant=_base_snow_material.get_shader_parameter("handheld_materials")
		if snow_material.get_shader_parameter("handheld_materials")!=mobile:
			snow_material.set_shader_parameter("handheld_materials",mobile)

func stamp_if_snow(at:Vector3,radius:float,strength:float,heap:float) -> void:
	var p:=Vector2(at.x,at.z)
	if not POWDER_AREA.has_point(p):return
	var y:=_ground(p)
	if absf(y-at.y)>.30:return
	var snow:=_snow_cover(p,y)
	if snow>.14:powder.stamp(at,radius,strength*snow,heap*snow)

func _ground(p: Vector2) -> float:
	return _terrain.land_face_y(p.x,p.y)

func _chip(batch, p:Vector2, radii:Vector2, yaw:float, relief:float, tint:Color, rng:RandomNumberGenerator) -> void:
	var core := Vector3(p.x,_ground(p)+relief,p.y)
	var lip := PackedVector3Array()
	var heel := PackedVector3Array()
	var count := rng.randi_range(5,8)
	for i in count:
		var a := TAU*float(i)/count
		var spoke := (Vector2(cos(a),sin(a))*radii).rotated(yaw)*rng.randf_range(.76,1.19)
		var q := p+spoke
		heel.append(Vector3(q.x,_ground(q)-.042,q.y))
		q = p+spoke*.84
		lip.append(Vector3(q.x,_ground(q)+relief*.7,q.y))
	for i in count:
		var j := (i+1)%count
		batch.tri(core,lip[i],lip[j],tint)
		batch.quad(lip[j],lip[i],heel[i],heel[j],tint.darkened(.21))

func _sign(frame) -> void:
	var p := Vector2(-64.2,-839.75)
	var foot := Vector3(p.x,_ground(p),p.y)
	frame.beam(foot-Vector3.UP*.12,foot+Vector3.UP*1.36,.13,.14,Color("#79583d"))
	var mark := foot+Vector3.UP*1.15
	frame.box(mark,Vector3(1.18,.34,.095),Color("#584231"))
	frame.box(mark+Vector3.UP*.194,Vector3(1.14,.045,.13),Color("#e2e7e9"))
	var label := Label3D.new()
	label.text = "LAKE TRAIL →"
	label.font_size = 54
	label.pixel_size = .0022
	label.outline_size = 0
	label.modulate = Color("#f1e4bd")
	label.position = mark+Vector3.BACK*.052
	add_child(label)
