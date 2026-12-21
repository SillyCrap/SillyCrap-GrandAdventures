extends RefCounted
## A pair of real openings in the carved chamber roof defines the light
## shafts. Forward+ scatters those lights in two shaped local volumes; the
## same silhouette and drifting dust are drawn with soft ray cards on mobile/GL.

const SLOTS := [Vector3(-8.8,-4.3,2.04),Vector3(13.7,7.55,1.76)]
const LANDINGS := [Vector3(0.2,7.44,-1.52),Vector3(9.1,0.12,12.05)]
const TINTS := [Color(1.0,0.88,0.66),Color(0.83,0.89,1.0)]
static var _roof_slots: Array[Vector3] = []


# Shared dimensions of the concept's ledges: polar angle, lip (in metres),
# and elevation over the cavern floor. The near-south approach stays dry.
const HONEY_LEDGE := [Vector3(0.38,23.5,7.2),Vector3(1.04,25.7,6.1),
	Vector3(2.89,23.0,7.8),Vector3(4.18,24.9,7.0),Vector3(5.40,23.4,8.3)]


static func honey_angle(index: int) -> float:
	return HONEY_LEDGE[index].x


static func honey_landing(index: int) -> Vector3:
	var d: Vector3 = HONEY_LEDGE[index]
	return Vector3(cos(d.x)*d.y,d.z,sin(d.x)*d.y)


static func honey_slot(index: int) -> Vector3:
	var d: Vector3 = HONEY_LEDGE[index]
	var r := d.y+1.19
	return Vector3(cos(d.x)*r,sin(d.x)*r,1.53 + float(index % 2)*0.24)


static func roof_slots() -> Array[Vector3]:
	if _roof_slots.is_empty():
		for s: Vector3 in SLOTS:
			_roof_slots.append(s)
		for i in 5:
			_roof_slots.append(honey_slot(i))
	return _roof_slots

const SHAFT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 shaft_axis = vec3(0,-1,0);
uniform float shaft_length = 12.0;
uniform float radius_start = 1.0;
uniform float radius_end = 4.4;
uniform vec3 tint : source_color = vec3(1.0,0.87,0.59);
uniform float intensity = 0.23;
uniform float seed = 0.0;
varying float camera_depth;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(73.91,176.45)))*46311.49);
}
float grain(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void vertex() {
	vec3 start = MODEL_MATRIX[3].xyz;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 across = cross(shaft_axis,eye-start);
	if (dot(across,across)<0.005) { across=cross(shaft_axis,vec3(1.0,0.0,0.0)); }
	across=normalize(across);
	float t=UV.y;
	vec3 world=start+shaft_axis*(shaft_length*t)+across*((UV.x-0.5)*2.0*mix(radius_start,radius_end,t));
	vec4 trans = VIEW_MATRIX * vec4(world,1.0);
	camera_depth = -trans.z;
	POSITION = PROJECTION_MATRIX * trans;
}
void fragment() {
	float x=abs(UV.x-0.5)*2.0;
	float t=UV.y;
	float core=exp(-3.7*x*x)*(1.0-smoothstep(0.64,0.985,x));
	float ends=smoothstep(0.0,0.075,t)*(1.0-smoothstep(0.82,0.985,t));
	float depth_drift=grain(vec2(UV.x*4.4+seed+TIME*0.036,t*8.0-TIME*0.14));
	float shear=sin(t*5.0+seed)*0.16 + depth_drift*0.19;
	float pulse=grain(vec2((UV.x+shear)*8.7+seed,t*3.9-TIME*0.075));
	float ribbons=mix(0.69,0.99,pulse);
	float upper_slices=0.79+0.21*grain(vec2(UV.x*13.0+seed,t*1.4+TIME*0.08));
	float close=smoothstep(0.45,2.75,camera_depth);
	ALBEDO=tint;
	ALPHA=intensity*core*ends*close*mix(1.0,0.32,t)*(0.68+depth_drift*0.32)*ribbons*upper_slices;
}
"""


const SHAFT_FOG_SHADER := """
shader_type fog;
uniform vec3 axis = vec3(0.0,-1.0,0.0);
uniform vec3 light_tint : source_color = vec3(1.0,0.94,0.80);
uniform float span = 12.0;
uniform float radius0 = 1.15;
uniform float radius1 = 3.4;
uniform float density = 0.038;
uniform float phase = 0.0;
void fog() {
	vec3 relative = WORLD_POSITION - OBJECT_POSITION;
	float across_axis = dot(relative, axis);
	float t = clamp(across_axis / span + 0.5, 0.0, 1.0);
	vec3 offset = relative - axis * across_axis;
	float rad = length(offset) / mix(radius0, radius1, t);
	float rim = 1.0 - smoothstep(0.27, 0.98, rad);
	float ends = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.72, 1.0, t));
	// A couple of broad moving density folds, not full-screen turbulence.
	float strata = sin(WORLD_POSITION.x * 0.92 + WORLD_POSITION.z * 0.66 + phase + TIME * 0.075);
	strata *= sin(WORLD_POSITION.y * 1.12 - WORLD_POSITION.z * 0.41 + TIME * 0.064);
	DENSITY = density * rim * ends * mix(1.0, 0.46, t) * (0.83 + 0.17 * strata);
	ALBEDO = light_tint;
	EMISSION = light_tint * 0.006 * rim * ends;
}
"""


static func _forward_fog() -> bool:
	return RenderingServer.get_current_rendering_method() == &"forward_plus"


## Use the individual player's duplicated camera environment, never the world
## environment: the other split-screen player may be outside or in the Bog.
static func apply_camera_fog(env: Environment, observer: Vector3, cave_blend: float) -> void:
	var rel := observer - Valley.CAVE
	_configure_camera_fog(env, rel, cave_blend, _forward_fog())


static func _configure_camera_fog(env: Environment, rel: Vector3, cave_blend: float,
		supported: bool) -> void:
	if not supported:
		return
	var in_court := cave_blend > 0.42 and rel.y > -2.5 and rel.y < 20.0 \
		and Vector2(rel.x,rel.z).length_squared() < 30.0 * 30.0
	# A detached camera's resource may be reused when it returns to the bog.
	if env.volumetric_fog_enabled == in_court:
		return
	if in_court:
		env.volumetric_fog_density = 0.0
		env.volumetric_fog_length = 47.0
		env.volumetric_fog_detail_spread = 1.75
		env.volumetric_fog_anisotropy = 0.36
		env.volumetric_fog_ambient_inject = 0.0
		env.volumetric_fog_gi_inject = 0.0
		env.volumetric_fog_sky_affect = 0.0
		env.volumetric_fog_temporal_reprojection_enabled = true
		env.volumetric_fog_temporal_reprojection_amount = 0.86
	env.volumetric_fog_enabled = in_court


## Split every small roof triangle against the authored circle. Exact
## feathered rock sleeves cover the angular rim; there is no opaque cone.
static func cut_roof_triangle(st: SurfaceTool, points: Array[Vector3], center: Vector3) -> void:
	var polygon: Array[Vector3] = points
	for slot: Vector3 in roof_slots():
		var aperture := Vector2(center.x+slot.x,center.z+slot.y)
		var near := false
		for p in polygon:
			if absf(p.x-aperture.x) < slot.z+2.9 and absf(p.z-aperture.y) < slot.z+2.9:
				near=true
				break
		if not near:
			continue
		var next: Array[Vector3] = []
		for i in polygon.size():
			var a: Vector3 = polygon[i]
			var b: Vector3 = polygon[(i+1)%polygon.size()]
			var da := Vector2(a.x,a.z).distance_to(aperture)-slot.z
			var db := Vector2(b.x,b.z).distance_to(aperture)-slot.z
			if da >= 0.0:
				next.append(a)
			if (da >= 0.0) != (db >= 0.0):
				next.append(a.lerp(b,clampf(da/(da-db),0.0,1.0)))
		polygon=next
		if polygon.size()<3:
			return
	for i in range(1,polygon.size()-1):
		for j: Vector3 in [polygon[0],polygon[i],polygon[i+1]]:
			st.set_uv(Vector2(j.x+j.y*0.36,j.z+j.y*0.4)*0.27)
			st.add_vertex(j)


static func install(chamber: Node3D, center: Vector3) -> void:
	var rig := Node3D.new()
	rig.name="QueenChamberLocalLighting"
	chamber.add_child(rig)
	var material := Shader.new()
	material.code=SHAFT_SHADER
	var volumetric := _forward_fog()
	var fog_shader: Shader
	if volumetric:
		fog_shader = Shader.new()
		fog_shader.code = SHAFT_FOG_SHADER
	for i in SLOTS.size():
		var slot: Vector3 = SLOTS[i]
		var local := Vector2(slot.x,slot.y)
		var r := local.length()
		var world_slot := center+Vector3(slot.x,Valley.chamber_roof_height(r),slot.y)
		var land: Vector3 = center+LANDINGS[i]
		var ceiling := world_slot-Vector3.UP*0.78
		var tint: Color = TINTS[i]
		_sleeve(rig,world_slot,slot.z,i,tint)
		_spot(rig,ceiling,land,tint,9.60 if i==0 else 6.35,22.0 if i==0 else 17.0,"RoofFissureSpot_%d"%i,true)
		var near := slot.z * 0.85
		var far := 4.9 if i == 0 else 4.05
		var ray_start := ceiling + Vector3.UP * 0.22
		if volumetric:
			_fog_volume(rig,fog_shader,ray_start,land,near,far,tint,i)
		_shaft(rig,material,ray_start,land,near,far,tint,i,volumetric)
		_dust(rig,ceiling.lerp(land,0.38),tint,i)
		_roof_mist(rig,ceiling-Vector3.UP*0.57,tint,slot.z,i)
	# Daylight reflected from the comb dais and the shallow east pool.
	# Restrict the bounce to the sleeper, leaving the entrance in shadow.
	_spot(rig,center+Vector3(8.4,12.7,11.5),center+Vector3(4.35,3.45,4.8),
		Color(1.0,0.86,0.64),5.6,34.0,"TurtleShellBounce",false)
	# Very local edge spill from wax lanterns keeps the path readable, with
	# unlit rock between it and the colder spot on the eastern shore.
	_spot(rig,center+Vector3(1.8,4.0,12.6),center+Vector3(0.65,0.24,11.15),
		Color(1.0,0.57,0.27),2.25,24.0,"NearBoardwalkLamp",false)
	_spot(rig,center+Vector3(7.3,11.3,-8.90),center+Vector3(5.1,7.37,-8.75),
		Color(1.0,0.60,0.30),1.85,21.0,"SpiralLandingLamp",false)


static func install_honey_origin(parent: Node3D, center: Vector3, outlet: Vector3, seed: int) -> void:
	var s := honey_slot(seed)
	var local := Vector2(s.x,s.y)
	var y := Valley.chamber_roof_height(local.length())
	var mouth := center+Vector3(s.x,y,s.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k in 15:
		var a := TAU*k/15.0; var b := TAU*(k+1)/15.0
		var a0 := _neck_vertex(mouth,s.z,a,0.12,seed)
		var b0 := _neck_vertex(mouth,s.z,b,0.12,seed)
		var a1 := _neck_vertex(mouth,s.z,a,0.75,seed)
		var b1 := _neck_vertex(mouth,s.z,b,0.75,seed)
		for v: Vector3 in [a0,a1,b0,b0,a1,b1]:
			st.add_vertex(v)
	st.generate_normals()
	var liner := MeshInstance3D.new()
	liner.name="HoneyRoofFissure_%d"%seed
	liner.mesh=st.commit()
	var rock := StandardMaterial3D.new()
	rock.cull_mode=BaseMaterial3D.CULL_DISABLED; rock.albedo_color=Color(0.20,0.145,0.092)
	rock.albedo_texture=Mats.stone_texture(); rock.roughness=0.91
	liner.material_override=rock
	liner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(liner)
	if seed in [0,2,4]:
		_roof_mist(parent,mouth-Vector3.UP*1.01,Color(0.91,0.73,0.50),s.z,seed+7)
	# Each strand starts inside the recess. Stop at the irregular shelf, then
	# the separate lower sheet takes over at the waxed lip.
	for j in (2 if seed%2==0 else 3):
		var lateral := Vector3(-local.y,0,local.x).normalized()*float(j-1)*0.23
		var top := mouth+Vector3.UP*(1.2+float(j)*0.21)+lateral
		var foot := outlet+Vector3.UP*0.13+lateral
		var d := top-foot
		var length := maxf(0.8,d.length())
		var radius := 0.23 if j==1 else 0.105+float(j)*0.019
		var cylinder := CylinderMesh.new()
		cylinder.height=length; cylinder.top_radius=radius; cylinder.bottom_radius=radius*1.14
		cylinder.radial_segments=10; cylinder.rings=26; cylinder.cap_top=false
		var honey := MeshInstance3D.new()
		honey.name="RecessedHoneyFeeder_%d_%d" % [seed,j]
		honey.mesh=cylinder
		Valley.CHAMBER_HONEY.set_stream(honey,length,float(seed*3+j)*1.83)
		honey.position=(top+foot)*0.5
		honey.basis=Basis(Quaternion(Vector3.UP,d.normalized()))
		parent.add_child(honey)
	var radial := Vector3(local.x,0.0,local.y).normalized()
	var wax_lip := outlet - radial * 1.45 - Vector3.UP * 0.20
	Valley.CHAMBER_HONEY.dress_wax_edges(parent,mouth,wax_lip,radial,s.z,seed)
	Valley.CHAMBER_HONEY.install_lip_bounce(parent,wax_lip,radial,seed)


static func _spot(rig: Node3D, from: Vector3, to: Vector3, tint: Color, energy: float,
		aperture: float, label: String, shadows: bool) -> void:
	var light := SpotLight3D.new()
	light.name=label
	var d := (to-from).normalized()
	var up := Vector3.UP if absf(d.dot(Vector3.UP))<0.96 else Vector3.RIGHT
	light.transform=Transform3D(Basis.looking_at(d,up),from)
	light.light_color=tint; light.light_energy=energy
	light.light_cull_mask=3
	light.set_meta("lit_characters",true)
	light.spot_range=from.distance_to(to)+4.5
	light.spot_angle=aperture
	light.spot_angle_attenuation=0.73
	light.spot_attenuation=0.56
	light.light_volumetric_fog_energy = 1.12 if shadows else 0.0
	light.shadow_enabled=shadows
	light.shadow_bias=0.10
	rig.add_child(light)


static func _fog_volume(rig: Node3D, shader: Shader, from: Vector3, to: Vector3,
		near: float, far: float, tint: Color, i: int) -> void:
	var delta := to - from
	var depth := delta.length()
	var direction := delta / depth
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("axis", direction)
	material.set_shader_parameter("span", depth)
	material.set_shader_parameter("radius0", near)
	material.set_shader_parameter("radius1", far * 0.81)
	material.set_shader_parameter("light_tint", tint)
	material.set_shader_parameter("density", 0.033 if i == 0 else 0.026)
	material.set_shader_parameter("phase", float(i) * 4.77)
	var fog := FogVolume.new()
	fog.name = "LocalizedFissureFog_%d" % i
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fog.size = Vector3(far * 1.74, far * 1.74, depth)
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.94 else Vector3.RIGHT
	fog.transform = Transform3D(Basis.looking_at(direction, up), (from + to) * 0.5)
	fog.material = material
	rig.add_child(fog)


static func _shaft(rig: Node3D, shader: Shader, from: Vector3, to: Vector3,
		near: float, far: float, tint: Color, i: int, volumetric: bool) -> void:
	var quad := QuadMesh.new()
	quad.size=Vector2(2.0,2.0)
	var finish := ShaderMaterial.new()
	finish.shader=shader
	finish.set_shader_parameter("shaft_axis",(to-from).normalized())
	finish.set_shader_parameter("shaft_length",from.distance_to(to))
	finish.set_shader_parameter("radius_start",near)
	finish.set_shader_parameter("radius_end",far)
	finish.set_shader_parameter("tint",tint)
	var strength := 0.82 if i == 0 else 0.43
	finish.set_shader_parameter("intensity", strength * (0.43 if volumetric else 1.0))
	finish.set_shader_parameter("seed",float(i)*5.13)
	var wi := MeshInstance3D.new()
	wi.name="VisibleFissureRays_%d"%i
	wi.position=from
	wi.mesh=quad
	wi.material_override=finish
	wi.extra_cull_margin=from.distance_to(to)+6.0
	wi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(wi)


static func _sleeve(rig: Node3D, opening: Vector3, r: float, seed: int, tint: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 17:
		var a := float(i)*TAU/17.0
		var b := float(i+1)*TAU/17.0
		var lo_a := _neck_vertex(opening,r,a,0.0,seed)
		var lo_b := _neck_vertex(opening,r,b,0.0,seed)
		var hi_a := _neck_vertex(opening,r,a,1.0,seed)
		var hi_b := _neck_vertex(opening,r,b,1.0,seed)
		for p: Vector3 in [lo_a,hi_a,lo_b,lo_b,hi_a,hi_b]:
			st.add_vertex(p)
	st.generate_normals()
	var wall := MeshInstance3D.new()
	wall.name="CarvedRoofFissure_%d"%seed
	wall.mesh=st.commit()
	var rock:= StandardMaterial3D.new()
	rock.cull_mode=BaseMaterial3D.CULL_DISABLED; rock.albedo_color=Color(0.23,0.21,0.18)
	rock.roughness=0.89; rock.albedo_texture=Mats.stone_texture()
	rock.emission_enabled=true; rock.emission=tint.darkened(0.77); rock.emission_energy_multiplier=0.38
	wall.material_override=rock
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(wall)
	var card := CylinderMesh.new()
	card.top_radius=r*0.71; card.bottom_radius=card.top_radius; card.height=0.06
	card.radial_segments=17
	var mat := StandardMaterial3D.new()
	mat.emission_enabled=true; mat.emission=tint; mat.emission_energy_multiplier=1.9
	mat.albedo_color=tint
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var sky := MeshInstance3D.new()
	sky.name="PaleLightInsideFissure_%d"%seed
	sky.mesh=card; sky.material_override=mat
	sky.position=opening+Vector3.UP*3.85
	sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(sky)


static func _neck_vertex(c: Vector3, radius: float, a: float, t: float, seed: int) -> Vector3:
	var r := radius * lerpf(1.41,0.70,t)*(0.85+sin(a*5.0+seed)*0.072+cos(a*2.0-seed*1.2)*0.06)
	return c+Vector3(cos(a)*r,lerpf(-1.85,5.2,t)+sin(a*3.0+seed)*0.29,sin(a)*r)


static func _dust(rig: Node3D, origin: Vector3, tint: Color, i: int) -> void:
	var particle := CPUParticles3D.new()
	particle.name="FissureDust_%d"%i
	particle.position=origin
	particle.amount=15; particle.lifetime=9.4; particle.preprocess=7.0
	particle.randomness=0.5
	particle.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	particle.emission_box_extents=Vector3(1.13,3.35,1.1)
	particle.direction=Vector3(0.23,-0.28,0.09)
	particle.spread=37.0; particle.gravity=Vector3(0.002,-0.009,0.001)
	particle.initial_velocity_min=0.04; particle.initial_velocity_max=0.18
	particle.scale_amount_min=0.46; particle.scale_amount_max=1.31
	var q := QuadMesh.new(); q.size=Vector2(0.034,0.034)
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color(tint.r,tint.g,tint.b,0.34)
	mat.albedo_texture=WindFx.puff_texture()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	q.material=mat; particle.mesh=q
	rig.add_child(particle)

static var _high_vapor_material: StandardMaterial3D


## Sparse high vapor uses a fully soft footprint (never a square plane or a
## global fog bank). The real beam remains readable below the emitter.
static func _roof_mist(parent: Node3D, at: Vector3, tint: Color, radius: float, seed: int) -> void:
	var p:=CPUParticles3D.new()
	p.name="SoftRoofVapor_%d"%seed
	p.position=at
	p.amount=11 if seed < 3 else 7
	p.lifetime=6.8
	p.preprocess=3.4
	p.randomness=0.39
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents=Vector3(radius*0.78,0.36,radius*0.67)
	p.direction=Vector3(0.54,-0.36,0.21) if seed%2==0 else Vector3(-0.26,-0.31,0.45)
	p.spread=33.0
	p.initial_velocity_min=0.055
	p.initial_velocity_max=0.23
	p.gravity=Vector3(0.010,-0.014,0.003)
	p.scale_amount_min=0.58
	p.scale_amount_max=1.62
	var q:=QuadMesh.new()
	q.size=Vector2(radius*1.75,radius*0.76)
	if _high_vapor_material==null:
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo=true
		mat.albedo_texture=WindFx.puff_texture()
		_high_vapor_material=mat
	q.material=_high_vapor_material
	p.mesh=q
	var g:=Gradient.new()
	var airy:=tint.lightened(0.20)
	g.set_color(0,Color(airy.r,airy.g,airy.b,0.0))
	g.add_point(0.25,Color(airy.r,airy.g,airy.b,0.18 if seed < 3 else 0.126))
	g.add_point(0.53,Color(airy.r,airy.g,airy.b,0.11 if seed < 3 else 0.084))
	g.set_color(g.get_point_count()-1,Color(airy.r,airy.g,airy.b,0.0))
	p.color_ramp=g
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
