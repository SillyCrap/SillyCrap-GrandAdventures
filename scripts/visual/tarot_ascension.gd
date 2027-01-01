extends Node3D
## In-world light and clouds. The source AnimationPlayer doubles as the clock
## so spectators can join partway through, pause or seek without new RPCs.
const FALL := preload("res://scripts/visual/tarot_ragdoll.gd")
const REVEAL := FALL.CLOUD+.36
const DEPARTURE:=preload("res://assets/sfx/tarot/jade_departure.ogg")
const DURATION := FALL.DURATION
const PUFFS := 13
const WAKE := 20
const SPARKS := 36
const PETALS := 24
const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D billows : repeat_enable;
uniform float age;
uniform float strength;
void vertex() {
	vec3 sizes = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*sizes.x,INV_VIEW_MATRIX[1]*sizes.y,INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	vec2 detail = texture(billows,UV*0.79+vec2(COLOR.r,age*0.048)).rg;
	float radius = length(p)+(detail.r-0.5)*0.37+(detail.g-0.5)*0.18;
	float rim = smoothstep(0.46,0.78,radius);
	vec3 glow = mix(vec3(0.024,0.33,0.21),vec3(0.89,1.09,0.91),clamp(0.55-p.y*0.57+detail.y*0.35,0.0,1.0));
	// Green channel selects the high cloud bank. Low, jade-tinted mist
	// has its own envelope, including the impact before the beam opens.
	vec3 low = mix(vec3(0.012,0.3,0.17),vec3(0.32,1.04,0.67),rim);
	ALBEDO = mix(low,glow+rim*vec3(0.13,0.37,0.24),COLOR.g);
	ALPHA = (1.0-smoothstep(0.58,0.99,radius))*COLOR.a*mix(1.0,strength,COLOR.g);
}"""
const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float age;
uniform float strength;
void fragment() {
	float beam = pow(0.5+0.5*cos(UV.x*75.398+age*1.7),6.0);
	float hair = pow(0.5+0.5*cos(UV.x*182.212-age*1.3),12.0);
	float edge = smoothstep(0.0,0.15,UV.y)*(1.0-smoothstep(0.82,1.0,UV.y));
	ALBEDO = mix(vec3(0.018,0.94,0.46),vec3(1.0,0.98,0.74),beam * beam);
	ALPHA = edge*strength*(0.065+0.20*beam+0.07*hair);
}"""

# The brief vacuum is a depth-tested world quad. Its distortion is measured
# in fractions of the shorter viewport edge, never in desktop pixels.
const AIR_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float front;
uniform float pressure;
uniform float extent;
varying float near_fade;
void vertex() {
	near_fade = smoothstep(0.5, 2.4, -MODELVIEW_MATRIX[3].z);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= extent;
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * extent;
	float d = length(p);
	float azimuth = atan(p.y, p.x + 0.00001);
	float wobble = sin(azimuth * 5.0 + front * 7.0) * 0.009 + sin(azimuth * 11.0 - front * 4.0) * 0.005;
	float x = (d - front * (1.0 + wobble)) / (0.046 + 0.042 * front);
	float envelope = exp(-x*x);
	float wake = exp(-pow(abs(x + 1.65), 2.0) * 1.8);
	float weight = abs(pressure) * near_fade * smoothstep(0.0, 0.085, d);
	vec2 axis = p / max(d, 0.001);
	vec2 shift = axis * (min(VIEWPORT_SIZE.x, VIEWPORT_SIZE.y) / VIEWPORT_SIZE);
	vec2 offset = shift * (0.029 * x * envelope - 0.008 * wake) * pressure * near_fade;
	vec3 refracted = textureLod(scene, clamp(SCREEN_UV + offset, vec2(0.002), vec2(0.998)), 0.0).rgb;
	float crest = exp(-16.0 * x*x);
	vec3 jade = vec3(0.035, 1.0, 0.53);
	ALBEDO = refracted * (1.0 - 0.48 * wake) + jade * (crest * 0.49 + envelope * 0.085 + wake * 0.14);
	ALPHA = clamp(weight * (0.89 * envelope + 0.64 * wake), 0.0, 1.0);
}"""

var air:MeshInstance3D
var refraction:ShaderMaterial
var heard:=false
var actor:Node3D
var player:AnimationPlayer
var crown:MultiMesh
var dust:MultiMesh
var petals:MultiMesh
var ring:MeshInstance3D
var crest:MeshInstance3D
var light:ShaderMaterial
var vapor:ShaderMaterial
var gold:StandardMaterial3D
var robes:Array[StandardMaterial3D]=[]

func begin(body:Node3D, clock:AnimationPlayer) -> void:
	name="TarotAscension"
	actor=body
	player=clock
	var puff:=QuadMesh.new()
	puff.size=Vector2(2.,2.)
	vapor=_shader(CLOUD_SHADER)
	vapor.set_shader_parameter("billows",preload("res://assets/textures/weather/smoke_billow.png"))
	puff.material=vapor
	crown=_batch(puff,PUFFS+WAKE)
	crown.visible_instance_count=PUFFS
	crown.custom_aabb=AABB(Vector3(-5.,-.6,-5.),Vector3(10.,6.2,10.))
	for i in PUFFS:crown.set_instance_color(i,Color(fposmod(i*.618,1.),1.,1.))
	var shaft:=CylinderMesh.new()
	shaft.top_radius=.62
	shaft.bottom_radius=1.29
	shaft.height=4.2
	shaft.cap_top=false
	shaft.cap_bottom=false
	light=_shader(BEAM_SHADER)
	shaft.material=light
	_show_mesh(shaft,2.1)
	gold=StandardMaterial3D.new()
	gold.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.vertex_color_use_as_albedo=true
	gold.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	gold.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var halo:=TorusMesh.new()
	halo.inner_radius=.977
	halo.outer_radius=1.
	halo.rings=56
	halo.ring_segments=6
	halo.material=gold
	ring=_show_mesh(halo,.08)
	crest=_show_mesh(halo,FALL.HEIGHT)
	var spark:=SphereMesh.new()
	spark.radial_segments=5
	spark.rings=3
	spark.material=gold
	dust=_batch(spark,SPARKS)
	petals=_batch(_petal(),PETALS)
	var lens:=QuadMesh.new()
	lens.size=Vector2(8.6,8.6)
	refraction=_shader(AIR_SHADER)
	lens.material=refraction
	air=_show_mesh(lens,FALL.HEIGHT-.35)
	air.hide()
	_sample(clock.current_animation_position)

# A single folded petal repeated in two staggered whorls. The rim and
# central vein catch the light while the translucent faces leave the fall
# visible. One shared draw for both rings, even in five-seat play.
func _petal() -> ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across:=[-1.,-.91,-.045,.045,.91,1.]
	for row in 10:
		for column in 5:
			for corner:int in [0,1,2,2,1,3]:
				var t:=(row+(corner>>1))*.1
				var u:float=across[column+(corner&1)]
				var width:=.021+.211*sin(PI*t)*(.73+.42*t)
				var y:=.13*t*t+.075*absf(u)*sin(PI*t)
				var edge:=column==0 or column==4
				var shine:=.86 if edge else (.54 if column==2 else .12)
				var tint:=Color(.015,.86,.33).lerp(Color(1.,.93,.62),smoothstep(.48,.98,t))
				tint.a=shine*smoothstep(.0,.25,t)
				tool.set_color(tint)
				tool.add_vertex(Vector3(u*width,y,t))
	var mesh:=tool.commit()
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo=true
	mesh.surface_set_material(0,mat)
	return mesh

func _bloom(t:float, close:float) -> void:
	var lift:=smoothstep(FALL.LIFT,FALL.CLOUD,t)
	var gather:=smoothstep(1.72,2.46,t)
	for i in PETALS:
		var inner:=i>=PETALS/2
		var sign_:=-1. if inner else 1.
		var angle:=(i+(.5 if inner else 0.))*TAU/(PETALS/2)+sign_*(.32*t+.6*lift)
		var start:=.57+(.16 if inner else 0.)+.041*cos(i*2.4)
		var open:=smoothstep(start,start+.49,t)
		var turn:=Basis(Vector3.UP,angle)
		var pitch:=lerpf(.96,.09 if not inner else .45,open)+gather*.69
		var length:=maxf(.002,open*(.92 if inner else 1.29)*(1.-close))
		var axes:=(turn*Basis(Vector3.RIGHT,-pitch)).scaled(Vector3.ONE*length)
		var p:=turn*Vector3(0.,.085+lift*2.96,.19*(1.-gather))
		petals.set_instance_transform(i,Transform3D(axes,p))
		petals.set_instance_color(i,Color(1.,1.,1.,open*(1.-close)))

func _shader(code:String) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=code
	return mat

func _show_mesh(shape:Mesh, y:float) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=shape
	mesh.position.y=y
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	return mesh

func _batch(shape:Mesh, count:int) -> MultiMesh:
	var node:=MultiMeshInstance3D.new()
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=shape
	batch.instance_count=count
	node.multimesh=batch
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return batch

# Radius, height, half-width and opacity of the low mist. A small puff
# marks the fall. The second ring draws in, then races out as the air
# snaps back. Use the lens clock, including after a remote seek.
static func _wake_sample(t:float, i:int) -> Vector4:
	var seed:=sin(i*2.4)
	var dt:=t-FALL.CLOUD
	if t<1.20:
		var u:=clampf((t-.54-.035*seed)/.61,0.,1.)
		var spread:=1.-(1.-u)*(1.-u)
		return Vector4(.36+spread*(1.18+.13*seed),.06+.10*sin(PI*u),
			.21+.21*spread,.27*smoothstep(.0,.16,u)*(1.-smoothstep(.22,1.,u)))
	var pull:=smoothstep(-.47,0.,dt)
	var burst:=clampf(dt/(DURATION-FALL.CLOUD),0.,1.)
	var wave:=1.-(1.-burst)*(1.-burst)
	var radius:=lerpf(2.54,.32,pull)+3.36*wave
	var height:=.09+.14*pull+.15*sin(PI*wave)-.10*wave
	var density:=smoothstep(-.54,-.28,dt)*(1.-smoothstep(.20,.69,dt))
	# Thin the centre when all twenty billows pass through the same point.
	var width:=.15+radius*.126
	return Vector4(radius*(1.+.058*seed),height+.04*seed,width,density*(.12+.31*smoothstep(.3,1.7,radius)))

func _wake(t:float) -> void:
	if (t>=1.20 and t<=FALL.CLOUD-.54) or t<.50:
		crown.visible_instance_count=PUFFS
		return
	crown.visible_instance_count=PUFFS+WAKE
	for i in WAKE:
		var puff:=_wake_sample(t,i)
		var angle:=TAU*i/WAKE+.20*t+.022*sin(i*4.3)
		var p:=Vector3(cos(angle)*puff.x,puff.y,sin(angle)*puff.x)
		var axes:=Basis.from_scale(Vector3(puff.z,puff.z*(.33+.06*cos(i*1.7)),1.))
		crown.set_instance_transform(PUFFS+i,Transform3D(axes,p))
		crown.set_instance_color(PUFFS+i,Color(fposmod(i*.618,1.),0.,1.,puff.w))

# The sound has 0.84 s of intake before the low pressure transient. The
# spatial SFX pool carries the decay after the encounter frees this node.
func _departure(t:float) -> void:
	var dt:=t-FALL.CLOUD
	if not heard and dt>=-.84:
		heard=true
		var sfx:=get_node_or_null("/root/Sfx")
		# Do not replay a boom after a spectator arrives late or seeks.
		if dt<-.67 and is_instance_valid(sfx) and sfx.has_method("play_stream"):
			sfx.play_stream(DEPARTURE,global_position+Vector3.UP*2.6,-2.,1.,"SFX",33.,7.)
	var pull:=smoothstep(-.47,0.,dt)
	var burst:=clampf(dt/(DURATION-FALL.CLOUD),0.,1.)
	var wave:=1.-(1.-burst)*(1.-burst)
	air.visible=dt>-.47 and dt<DURATION-FALL.CLOUD
	if air.visible:
		var front:=lerpf(.59,.075,pull)+.78*wave
		var strength:=-.66*sin(PI*pull) if dt<0. else smoothstep(.0,.045,dt)*(1.-smoothstep(.12,.72,dt))
		refraction.set_shader_parameter("front",front)
		refraction.set_shader_parameter("extent",minf(1.,front+.20))
		refraction.set_shader_parameter("pressure",strength)
	# Leave a second, lower wake in the dust when the summit is off camera.
	var surge:=smoothstep(-.35,.0,dt)*(1.-smoothstep(.18,.65,dt))
	for i in SPARKS:
		var u:=fposmod(t*(.36+.06*sin(i*2.))+i*.618,1.)
		var a:=i*2.4+u*3.4+pull*.66
		var radius:=(1.32-u*.62+cos(i*1.6)*.23)*(1.-.90*pull)+wave*(2.0+u*1.86)
		var y:=lerpf(.11+u*3.81,2.64+(u-.5)*.48,pull)
		y+=wave*(u*2.48-2.47)
		var p:=Vector3(cos(a)*radius,y,sin(a)*radius)
		var stretch:=1.+surge*2.45
		var size:=Vector3(.044,.115*stretch,.044)*maxf(.001,sin(PI*u))
		var arc:=Basis(Vector3.UP,a*-1.)*Basis(Vector3.BACK,-1.42*surge)
		dust.set_instance_transform(i,Transform3D(arc*Basis.from_scale(size),p))
		dust.set_instance_color(i,Color(.17,1.,.65).lerp(Color(1.,1.,.91),u*u))

func _process(_dt:float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(actor):
		queue_free()
		return
	_sample(player.current_animation_position)

func _sample(t:float) -> void:
	if t>=DURATION-.001:
		actor.hide()
		air.hide()
		hide()
		set_process(false)
		return
	visible=t>.45
	actor.visible=t<FALL.CLOUD
	if not visible:
		air.hide()
		for mat in robes:
			mat.emission_energy_multiplier=0.
			mat.albedo_color.a=1.
		return
	var rise:=smoothstep(.64,1.27,t)
	var close:=smoothstep(FALL.CLOUD,DURATION,t)
	var flash:=smoothstep(1.88,2.35,t)*(1.-smoothstep(2.43,2.79,t))
	_bloom(t,close)
	var level:=(1.-close)*(.64*rise+.36*flash)
	light.set_shader_parameter("age",t)
	light.set_shader_parameter("strength",level*(1.+flash))
	vapor.set_shader_parameter("age",t)
	vapor.set_shader_parameter("strength",rise*(1.-close))
	var pulse:=smoothstep(.45,.68,t)*(1.-smoothstep(.68,1.10,t))
	var sanctify:=smoothstep(1.62,2.45,t)*(1.-close)
	gold.albedo_color=Color(.15,1.22,.58).lerp(Color(1.35,1.17,.74),sanctify)
	gold.albedo_color.a=minf(1.,pulse+level)
	ring.scale=Vector3.ONE*(.43+smoothstep(.46,1.14,t)*1.05+.85*close)
	crest.scale=Vector3.ONE*(.32+.80*rise-.67*close)
	crest.position.y=FALL.HEIGHT-.25+.18*sin(t*3.2)
	for i in PUFFS:
		var a:=i*TAU/PUFFS+t*.16
		var dist:=(1.02+.22*sin(i*2.42))*(1.-.68*flash+.88*close)
		var p:=Vector3(cos(a)*dist,FALL.HEIGHT+.54+.24*sin(a*3.+t*.6),sin(a)*dist)
		var scale_:=Vector3(1.06,.74,1.)*(.92+.16*cos(i*4.57)+.24*flash)
		crown.set_instance_transform(i,Transform3D(Basis.from_scale(scale_),p))
	_wake(t)
	_departure(t)
	# Only the local duplicate fades. The deck, source mesh and materials
	# used by another seat or a later attempt are untouched.
	if t>1.90 and robes.is_empty():
		for mesh:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
			if mesh.mesh==null:continue
			for i in mesh.mesh.get_surface_count():
				var source:=mesh.get_active_material(i) as StandardMaterial3D
				if not source:continue
				var copy:=source.duplicate() as StandardMaterial3D
				copy.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				copy.emission_enabled=true
				mesh.set_surface_override_material(i,copy)
				robes.append(copy)
	for mat in robes:
		mat.emission=Color(.025,1.,.34).lerp(Color(1.,.93,.67),smoothstep(2.28,FALL.CLOUD,t))
		mat.emission_energy_multiplier=flash*1.65
		mat.albedo_color.a=1.-smoothstep(2.02,FALL.CLOUD,t)
