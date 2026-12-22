extends Node3D
## Shore access scenery follows the collision heightfield. Stone relief stays
## shallow within the walking lane; larger rocks sit outside the clear width.
const LAND := preload("res://scripts/high_lake_landform.gd")
const PAINT := preload("res://scripts/visual/painted_mesh.gd")
const TALUS := preload("res://scripts/high_lake_escarpment.gd")
const MARKET_PLAN:=preload("res://scripts/high_lake_market_plan.gd")
const NORTH_SNOW:=Rect2(-79.5,-869.5,26.0,32.0)
const SOUTH_SNOW:=Rect2(-59.0,-797.4,34.5,31.5)
const POWDER_AREA := Rect2(-81.,-877.,66.,112.)
var _market_tracks:Array=[]
var _market_crossings:Array[Vector3]=[]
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
		var p: Vector2 = [Vector2(-55.4,-855.2),Vector2(-46.6,-864.1),Vector2(-40.1,-853.0),
			Vector2(-34.3,-871.8),Vector2(-20.9,-862.2)][i]
		if LAND.sample(p,LAND.LAKE_DESCENT).x>=2.75 and _ground(p)>LAND.LAKE_Y+.52:
			TALUS.seat_rock(self,terrain,p,"rocks_c" if i%2 else "rocks_d",
				rng.randf_range(.91,1.69),rng.randf()*TAU,.74)
	_sign(timber)
	timber.install(self,"LakeTrailWaymark",null,true)
	set_meta("tread_count",slabs)
	set_meta("length_m",run)
	set_meta("switchback_count",_traverse_reversals())
	return self

func _traverse_reversals() -> int:
	# Count only substantial traverses. A short approach bend or a
	# sidestep at the lake lip isn't another switchback.
	var stretches:Array[float]=[]
	var run:=0.
	for i in LAND.LAKE_DESCENT.size()-1:
		var delta:float=LAND.LAKE_DESCENT[i+1].x-LAND.LAKE_DESCENT[i].x
		if absf(delta)<.06:continue
		if run*delta<0.:
			if absf(run)>=4.8:stretches.append(run)
			run=0.
		run+=delta
	if absf(run)>=4.8:stretches.append(run)
	var turns:=0
	for j in stretches.size()-1:
		if stretches[j]*stretches[j+1]<0.:turns+=1
	return turns

func _gravel_skin() -> void:
	# Follow the same triangle surface as player contact. This narrower
	# ribbon gives the rocky spur a dirt tread, not the bridge flagstones.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 11
	var centers := PackedVector2Array()
	var curved:Array[Vector3]=MARKET_PLAN.rounded_join(LAND.LAKE_DESCENT,.88)
	for i in curved.size()-1:
		var a: Vector3 = curved[i]
		var b: Vector3 = curved[i+1]
		var steps := ceili(a.distance_to(b)*3.8)
		for j in steps:
			var q := a.lerp(b,float(j)/steps)
			centers.append(Vector2(q.x,q.z))
	var end: Vector3 = curved.back()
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
	_market_tracks=[MARKET_PLAN.sidewalk(0),MARKET_PLAN.sidewalk(4)]
	_market_crossings=MARKET_PLAN.water_crossings()
	const NX:=179
	const NZ:=290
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
	# Include the cliff backs behind either terrace, which rise above the
	# narrow footprint atlas. The shader itself keeps flat pathways clear.
	var area:=AABB(Vector3(-122.,137.,-899.),Vector3(104.,81.,148.))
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
	shader.code=base.shader.code.replace("void fragment() {",SNOW_UNIFORMS+CLIFF_UNIFORMS+"\nvoid fragment() {").replace(TOKEN,CLIFF_SURFACE+SNOW_SURFACE+"\n"+TOKEN)
	snow_material=base.duplicate() as ShaderMaterial
	snow_material.shader=shader
	for spec in base.shader.get_shader_uniform_list():
		var key:StringName=spec.name
		snow_material.set_shader_parameter(key,base.get_shader_parameter(key))
	snow_material.set_shader_parameter("lake_powder_bounds",Vector4(POWDER_AREA.position.x,POWDER_AREA.position.y,POWDER_AREA.size.x,POWDER_AREA.size.y))
	snow_material.set_shader_parameter("lake_powder_tracks",powder.texture)
	snow_material.set_shader_parameter("lake_powder_mask",coverage)
	snow_material.set_shader_parameter("lake_powder_scan",preload("res://assets/shared/world_detail/snow_02_color.webp"))
	snow_material.set_shader_parameter("market_cliff_scan",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
	snow_material.set_shader_parameter("market_cliff_relief",preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp"))
	for cell:MeshInstance3D in cells:cell.material_override=snow_material

const CLIFF_UNIFORMS:="""
uniform sampler2D market_cliff_scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D market_cliff_relief : filter_linear_mipmap, repeat_enable;
"""

const CLIFF_SURFACE:="""
	// Scan projection follows world-space planes, never the stretched UVs
	// of the steep heightfield. Treat the dark, steep belts as bare rock;
	// retain snow on the caps, the market bench and the pedestrian paths.
	float market_n = smoothstep(-904.,-888.,wpos.z)*(1.-smoothstep(-847.,-834.,wpos.z));
	float market_s = smoothstep(-805.,-790.,wpos.z)*(1.-smoothstep(-768.,-751.,wpos.z));
	float market_back = smoothstep(-119.,-103.,wpos.x)*(1.-smoothstep(-57.,-44.,wpos.x));
	float market_steep = 1.-smoothstep(.32,.70,mix(wnorm.y,face_up,.42));
	float market_blend = max(market_n,market_s)*market_back*market_steep*smoothstep(155.2,159.1,wpos.y);
	if (market_blend > .008) {
		vec3 weights = pow(max(abs(wnorm),vec3(.0001)),vec3(3.0));
		weights /= dot(weights,vec3(1.0));
		vec3 p = wpos;
		// Shift the scanned rock in two nonperiodic domains so long faces
		// don't repeat at identical heights. One close projection per axis.
		float shale_ribbon=vn(vec2(p.z*.081+p.x*.063,p.y*.185));
		float eroded_fold=vn(vec2(p.x*.137-p.z*.072,p.y*.091)+vec2(4.8,2.6));
		vec2 offset=vec2(shale_ribbon-.5,eroded_fold-.5)*1.17;
		vec2 uvx=vec2(p.z+p.y*.154,p.y-p.z*.086)*.221+offset;
		vec2 uvy=p.xz*.231+offset.yx*.62;
		vec2 uvz=vec2(p.x-p.y*.172,p.y+p.x*.073)*.228-offset*.81;
		vec3 color_x=texture(market_cliff_scan,uvx).rgb;
		vec3 color_y=texture(market_cliff_scan,uvy).rgb;
		vec3 color_z=texture(market_cliff_scan,uvz).rgb;
		vec3 cliff = color_x*weights.x+color_y*weights.y+color_z*weights.z;
		float band = vn(vec2(p.x*.109+p.z*.086,p.y*.34));
		float weather = vn(p.xz*.13+p.y*.18);
		float beds = (p.y+p.x*.19-p.z*.10)*.21+vn(p.xz*.098)*2.06+eroded_fold*.68;
		float joint = (1.-smoothstep(.035,.17,abs(fract(beds)-.5)))*smoothstep(.36,.77,band*.54+weather*.46);
		float seams = 1.-smoothstep(.03,.16,abs(fract(p.z*.18+p.x*.17+vn(vec2(p.y*.13,p.z*.09))*1.39)-.5));
		seams *= smoothstep(.35,.79,vn(vec2(p.y*.42,p.z*.095))*weather);
		float face_var = vn(vec2(p.z*.113+p.x*.097,p.y*.158));
		float mineral_fold=smoothstep(.25,.79,shale_ribbon*.52+eroded_fold*.48);
		cliff *= (.81+band*.22+weather*.16+face_var*.29)*mix(vec3(.78,.82,.86),vec3(1.18,1.11,1.02),mineral_fold);
		cliff *= 1.-(.095*joint+.08*seams);
		// Granite varies between dark wet ribs, warm sunlit cracks and
		// chalky shallow ledges, not repetitive tiled gray.
		cliff = cliff*vec3(1.23,1.18,1.13)+vec3(.035,.029,.024)*(0.6+face_var*.65);
		float actual_face=mix(wnorm.y,face_up,.42);
		float frost = smoothstep(.39,.78,actual_face+weather*.22+face_var*.14);
		float snow_streak=smoothstep(.62,.87,eroded_fold*.61+band*.39)*smoothstep(.20,.48,actual_face);
		frost=max(frost,snow_streak*.42);
		cliff = mix(cliff,ALBEDO,frost*.78);
		ALBEDO=mix(ALBEDO,cliff,market_blend*.88);
		ROUGHNESS=mix(ROUGHNESS,.81+.14*frost,market_blend);
		float near_detail = 1.-smoothstep(.065,.36,meters_per_pixel);
		if (near_detail > .03) {
			float relief_x=texture(market_cliff_relief,uvx*.78).r;
			float relief_z=texture(market_cliff_relief,uvz*.78).r;
			float relief=(relief_x*weights.x+relief_z*weights.z)*.116-.028*joint-.022*seams;
			NORMAL=ground_relief(VERTEX,NORMAL,relief,market_blend*near_detail*(handheld_materials ? .57 : .88));
		}
	}
"""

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
	var noise_edge:=.24*sin(p.x*1.66+p.y*.58)+.12*sin(p.y*2.53-p.x*1.24)
	var value:=0.
	if LAND.DESCENT_BOUNDS.grow(2.2).has_point(p):
		var route:=LAND.sample(p,LAND.LAKE_DESCENT)
		var edge:=route.x+noise_edge
		var side:=smoothstep(1.48,2.19,edge)*(1.-smoothstep(5.35,7.65,edge))
		var dry:=smoothstep(LAND.LAKE_Y+.36,LAND.LAKE_Y+.94,y)
		value=side*dry*smoothstep(.06,.23,route.z)*(1.-smoothstep(.91,1.,route.z))
	var slot:=-1
	if SOUTH_SNOW.has_point(p):slot=0
	elif NORTH_SNOW.has_point(p):slot=1
	if slot>=0 and _market_tracks.size()==2:
		var lead:=_sidewalk_nearest(p,_market_tracks[slot])
		var lateral:=lead.x+noise_edge*.57
		var rim:=smoothstep(.83,1.23,lateral)*(1.-smoothstep(2.15,3.22,lateral))
		rim*=smoothstep(.015,.095,lead.y)*(1.-smoothstep(.915,1.,lead.y))
		if slot==1:
			for bridge:Vector3 in _market_crossings:
				var off:=p-Vector2(bridge.x,bridge.z)
				if off.length_squared()<2.6:rim*=smoothstep(.72,1.61,off.length())
		value=maxf(value,rim*.94)
	return value

func _sidewalk_nearest(p:Vector2,route:Array) -> Vector2:
	var best:=Vector2(INF,0.)
	for i in route.size()-1:
		var a:Vector3=route[i]
		var b:Vector3=route[i+1]
		var x:=Vector2(a.x,a.z)
		var v:=Vector2(b.x,b.z)-x
		var t:=clampf((p-x).dot(v)/v.length_squared(),0.,1.)
		var d:=p.distance_squared_to(x+v*t)
		if d<best.x:best=Vector2(d,(float(i)+t)/float(route.size()-1))
	return Vector2(sqrt(best.x),best.y)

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
