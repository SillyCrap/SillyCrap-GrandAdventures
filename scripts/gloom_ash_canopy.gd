extends Node3D
## Camera-local darkness sampled by PetCamera. Owns just two actual
## narrow lights through the ash; ambient red/orange comes from the
## caldera, honey beacon and the existing lamps.
const GROUP := "gloom_ashen_ceiling"
const STORM_PARTICLES := preload("res://scripts/gloom_storm_particles.gd")
const CLOUDS := preload("res://scripts/gloom_cloud_deck.gd")
const AUDIENCE := preload("res://scripts/storm_audience.gd")
const POP := preload("res://scripts/gloom_penguin_pop.gd")
var _center := Vector3.ZERO
var _radius := 28.0
var _jade_flash: ShaderMaterial
var _bolts: Array[MeshInstance3D] = []
var _hits := PackedVector3Array()
var _paths: Array[PackedVector3Array] = []
var _air_bolt: MeshInstance3D
var _air_path := PackedVector3Array()
var _flash_count := 0
var _elapsed := 0.0
const DOLPHIN_CHANCE := 0.105
const DOLPHIN_REST := 305.0
var _dolphin_not_before := 103.0
var _bounce: OmniLight3D
var _next := 16.0
var _after := 0.0
var _active_bolt := -1
var _shafts: Array[MeshInstance3D] = []
var _shaft_lamps: Array[SpotLight3D] = []
var _shaft_landings := PackedVector3Array()
var _cloud_layers: Array[ShaderMaterial] = []
var _sun: DirectionalLight3D
var _storm_rng := RandomNumberGenerator.new()
const SHAFT := """
shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform vec3 ray_direction = vec3(0,-1,0);
uniform float ray_length = 34.;
uniform float beam_start = 0.62;
uniform float beam_end = 4.1;
uniform float phase = 0.0;
uniform vec3 sunlight = vec3(.96,.83,.63);
uniform float daylight = 1.0;
void vertex(){
	vec3 head=MODEL_MATRIX[3].xyz;
	vec3 eye=INV_VIEW_MATRIX[3].xyz;
	vec3 across=cross(ray_direction,eye-head);
	if(length(across)<0.004){across=cross(ray_direction,vec3(0.0,0.0,1.0));}
	across=normalize(across);
	float t=UV.y;
	vec3 w=head+ray_direction*(ray_length*t)+across*((UV.x-.5)*2.*mix(beam_start,beam_end,t));
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(w,1.));
}
void fragment(){
	float edge=1.-abs(UV.x*2.0-1.);
	float rim=pow(smoothstep(0.0,0.93,edge),2.34);
	float fade=smoothstep(0.0,0.17,UV.y)*(1.-smoothstep(.70,1.,UV.y));
	float ribbons=0.75+0.25*sin(UV.y*24.0+UV.x*6.0+phase-TIME*.74);
	ALBEDO=sunlight*rim*fade*ribbons*.36;
	ALPHA=rim*fade*.46*daylight;
}
"""


func build(center: Vector3, r: float) -> Node3D:
	name="GloomAshCeiling"
	_center=center
	_radius=r
	var shader:=Shader.new()
	shader.code=SHAFT
	_shaft(center+Vector3(-14.8,38.0,-2.7),center+Vector3(-9.1,0.35,4.8),0,shader)
	_shaft(center+Vector3(10.2,39.4,15.3),center+Vector3(14.5,0.25,7.6),1,shader)
	_cloud_layers=CLOUDS.build(self,center,r)
	_seed_jade_storm()
	return self


func _ready() -> void:
	add_to_group(GROUP)
	preload("res://scripts/after_build.gd").do(_bind_sun)


func _seed_jade_storm() -> void:
	_storm_rng.seed=5497
	var sh:=Shader.new()
	sh.code="""
shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
uniform float pulse = 0.0;
void fragment(){
	ALBEDO=COLOR.rgb*(0.89+pulse*0.52);
	ALPHA=COLOR.a*pulse;
}
"""
	_jade_flash=ShaderMaterial.new()
	_jade_flash.shader=sh
	_jade_flash.set_shader_parameter("pulse",0.0)
	for i in 3:
		var end := _center+Vector3(-15.5+14.2*i,0.92,12.85+3.7*cos(float(i)*1.48))
		var cloud := end+Vector3(-4.3+5.2*i,39.0+float(i)*1.0,-8.8+i*2.1)
		_hits.append(end)
		var mark := _make_bolt(cloud,end,i)
		_bolts.append(mark)
		_paths.append(mark.get_meta("central_arc"))
	_bounce=OmniLight3D.new()
	_bounce.name="JadeLightningLocalRockBounce"
	_bounce.light_color=Color(0.35,0.90,0.63)
	_bounce.light_energy=0.0
	_bounce.omni_range=13.5
	_bounce.omni_attenuation=1.26
	_bounce.shadow_enabled=false
	_bounce.visible=false
	add_child(_bounce)


func _process(dt:float) -> void:
	if _bolts.is_empty():
		return
	_update_sunshafts()
	_elapsed+=dt
	if _after > 0.0:
		_after=maxf(0.0,_after-dt)
		var life:=_after/0.34
		# One short fade, no strobe sequence or full-screen flash.
		var pulse:=minf(1.0,life*4.5)*smoothstep(0.0,0.91,1.0-life+0.68)
		_jade_flash.set_shader_parameter("pulse",pulse)
		_bounce.light_energy=pulse*2.75
		if _after <= 0.0:
			if is_instance_valid(_air_bolt):
				_air_bolt.queue_free()
				_air_bolt=null
			elif _active_bolt>=0:
				_bolts[_active_bolt].hide()
			_bounce.hide()
		return
	_next-=dt
	if _next>0.0:
		return
	_next=_storm_rng.randf_range(18.0,29.0)
	var audience := AUDIENCE.view_layers(self,_center)
	if audience == 0:
		return
	_flash_count+=1
	_active_bolt=(_active_bolt+1)%_bolts.size()
	_after=0.34
	var vista:=get_tree().get_first_node_in_group("gloom_cart_sky_penguins")
	var arc:=_paths[_active_bolt]
	var spill:=_hits[_active_bolt]+Vector3.UP*1.85
	var struck_dolphin:Node3D
	if vista!=null and _has_spectator():
		var d: int = -1
		if _elapsed>=_dolphin_not_before and _storm_rng.randf()<DOLPHIN_CHANCE:
			d=vista.storm_dolphin(vista.ash_source)
		if d>=0:
			var target:Vector3=vista.dolphin_positions[d]
			var head:Vector3=vista.ash_source.lerp(target,0.24)+Vector3.UP*27.0
			_air_bolt=_make_bolt(head,target,41+d)
			_air_bolt.show()
			arc=_air_bolt.get_meta("central_arc")
			struck_dolphin=vista.dolphin_on_lightning(arc)
			if struck_dolphin!=null:
				_dolphin_not_before=_elapsed+DOLPHIN_REST
				spill=target
		elif _flash_count%3==2:
			var bird: int=vista.storm_bird(vista.ash_source)
			if bird>=0:
				var point: Vector3=vista.bird_positions[bird]
				var cloud: Vector3=vista.ash_source.lerp(point,0.35)+Vector3.UP*18.5
				_air_bolt=_make_bolt(cloud,point,18+bird)
				_air_bolt.show()
				arc=_air_bolt.get_meta("central_arc")
	if is_instance_valid(_air_bolt):
		_air_bolt.layers = audience
	else:
		_bolts[_active_bolt].layers = audience
		_bolts[_active_bolt].show()
	_bounce.position=spill
	# The rock bounce lights shared meshes and cannot be masked per view.
	# Keep that light in solo, but not on remote views in couch co-op.
	var game := AUDIENCE.game(self)
	_bounce.visible = game == null or not game.local_split_menu_mode()
	if not is_instance_valid(_air_bolt) and _has_spectator():
		STORM_PARTICLES.ground_arc(self,spill,audience)
	if struck_dolphin!=null:
		var helper = load("res://scripts/gloom_dolphin_strike.gd")
		if helper!=null:
			helper.play(self,struck_dolphin,struck_dolphin.global_position,audience)
	elif vista!=null:
		var hit: Vector3=vista.intersect_lightning(arc)
		if hit.is_finite():
			POP.spawn(self,hit,audience)

func _has_spectator()->bool:
	return AUDIENCE.view_layers(self,_center) != 0


func _make_bolt(top:Vector3, bottom:Vector3, key:int)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := PackedVector3Array([top])
	for i in range(1,11):
		var t:=float(i)/11.0
		var bend:=sin(t*PI)*1.35
		var wander:=Vector3(_storm_rng.randf_range(-1.25,1.25)*bend,0,_storm_rng.randf_range(-1.42,1.42)*bend)
		trunk.append(top.lerp(bottom,t)+wander)
	trunk.append(bottom)
	for i in trunk.size()-1:
		var depth := float(i)/float(trunk.size()-1)
		_arc_section(st,trunk[i],trunk[i+1],lerpf(0.142,0.078,depth),Color(0.40,1.0,0.69,0.92))
	for i in [2,4,6,8]:
		var root:=trunk[i]
		var side:=1.0 if (i+key)%3==0 else -1.0
		var first:=root+Vector3(side*(2.1+float(i)*0.15),-1.93,side*1.22)
		var end:=first+Vector3(side*2.55,-(2.3+float(i)*0.14),-side*1.88)
		_arc_section(st,root,first,0.073,Color(0.32,0.93,0.59,0.69))
		_arc_section(st,first,end,0.050,Color(0.30,0.86,0.56,0.52))
	var m:=MeshInstance3D.new()
	m.name="JadeLightningFork%d"%key
	m.mesh=st.commit()
	m.material_override=_jade_flash
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible=false
	m.set_meta("central_arc",trunk)
	add_child(m)
	return m


func _arc_section(st:SurfaceTool,a:Vector3,b:Vector3,width:float,tint:Color)->void:
	var direction:=(b-a).normalized()
	var x:=direction.cross(Vector3.FORWARD).normalized()*width
	var y:=direction.cross(x)
	for glow in [false,true]:
		var factor:=2.7 if glow else 1.0
		var color:=Color(tint.r*0.64,tint.g*0.88,tint.b*0.78,tint.a*0.14) if glow else tint
		for i in 5:
			var p:=float(i)*TAU/5.0
			var q:=float(i+1)*TAU/5.0
			var u:=(x*cos(p)+y*sin(p))*factor
			var v:=(x*cos(q)+y*sin(q))*factor
			for at:Vector3 in [a+u,b+u,a+v,a+v,b+u,b+v]:
				st.set_color(color)
				st.add_vertex(at)


func cover_at(p: Vector3) -> float:
	var rel:=p-_center
	if rel.y < -6.0 or rel.y > 46.0:
		return 0.0
	var horizontal:=Vector2(rel.x,rel.z).length()
	var basin:=1.0-smoothstep(_radius*.56,_radius*1.42,horizontal)
	var low:=smoothstep(-5.0,2.0,rel.y)
	var roof:=1.0-smoothstep(22.0,46.0,rel.y)
	return basin*low*roof


func _shaft(high:Vector3, low:Vector3, k:int, shader:Shader) -> void:
	var node := MeshInstance3D.new()
	node.name="DaybreakThroughAsh%d"%k
	node.position=high
	var plane:=QuadMesh.new()
	plane.size=Vector2(2.0,2.0)
	node.mesh=plane
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("ray_direction",(low-high).normalized())
	mat.set_shader_parameter("ray_length",high.distance_to(low))
	mat.set_shader_parameter("beam_start",0.62+float(k)*0.31)
	mat.set_shader_parameter("beam_end",3.80+float(k)*0.52)
	mat.set_shader_parameter("phase",float(k)*4.34)
	node.material_override=mat
	node.extra_cull_margin=160.0
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var spot:=SpotLight3D.new()
	spot.name="NarrowAshOpening%d"%k
	spot.position=high
	spot.light_color=Color(0.96,0.83,0.63)
	spot.light_energy=1.22 if k==0 else 1.02
	spot.light_volumetric_fog_energy=0.43
	spot.spot_range=high.distance_to(low)+9.0
	spot.spot_angle=13.0
	spot.spot_attenuation=0.63
	spot.basis=Basis.looking_at((low-high).normalized(),Vector3.FORWARD)
	add_child(spot)
	_shafts.append(node)
	_shaft_lamps.append(spot)
	_shaft_landings.append(low)


func _bind_sun() -> void:
	var main := get_tree().root.get_node_or_null("Main")
	if main != null:
		_sun = main.get("sun") as DirectionalLight3D


func _update_sunshafts() -> void:
	if not is_instance_valid(_sun):
		return
	# DirectionalLight3D casts along its local -Z. Align both shafts to
	# that single parallel direction and project the gaps up into each deck.
	var down := -_sun.global_basis.z.normalized()
	var rise := -down.y
	var strength := smoothstep(0.19,0.42,rise)*clampf(_sun.light_energy/0.82,0.0,1.0)
	var rise_safe := maxf(0.18,rise)
	var slope := Vector2(down.x,down.z)/rise_safe
	var breaks := PackedVector2Array()
	for i in _shafts.size():
		var beam := _shafts[i]
		var lamp := _shaft_lamps[i]
		var end := _shaft_landings[i]
		var start_height := _center.y+48.0-end.y
		var length_to_ground := start_height/rise_safe
		var head := end-down*length_to_ground
		beam.position = head
		beam.visible = strength > 0.02
		var material := beam.material_override as ShaderMaterial
		material.set_shader_parameter("ray_direction",down)
		material.set_shader_parameter("ray_length",length_to_ground)
		material.set_shader_parameter("sunlight",Vector3(_sun.light_color.r,_sun.light_color.g,_sun.light_color.b))
		material.set_shader_parameter("daylight",strength)
		lamp.position = head
		lamp.basis = Basis.looking_at(down,Vector3.UP)
		lamp.visible = beam.visible
		lamp.light_color = _sun.light_color
		lamp.light_energy = strength*(1.29-i*0.19)
		lamp.spot_range = length_to_ground+13.0
		lamp.spot_angle = rad_to_deg(atan(5.6/(length_to_ground+4.0)))
		breaks.append(Vector2(end.x,end.z)+slope*(end.y-_center.y))
	for mat in _cloud_layers:
		mat.set_shader_parameter("shaft_a",breaks[0])
		mat.set_shader_parameter("shaft_b",breaks[1])
		mat.set_shader_parameter("sun_slope",slope)
		mat.set_shader_parameter("sun_breaks",strength)
