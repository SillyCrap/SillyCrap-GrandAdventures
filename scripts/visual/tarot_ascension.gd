extends Node3D
## In-world light and clouds. The source AnimationPlayer doubles as the clock
## so spectators can join partway through, pause or seek without new RPCs.
const FALL := preload("res://scripts/visual/tarot_ragdoll.gd")
const REVEAL := FALL.CLOUD+.06
const DURATION := FALL.DURATION
const PUFFS := 13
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
	vec3 glow = mix(vec3(0.64,0.51,0.74),vec3(1.16,1.04,0.92),clamp(0.55-p.y*0.57+detail.y*0.35,0.0,1.0));
	ALBEDO = glow+rim*vec3(0.39,0.27,0.11);
	ALPHA = (1.0-smoothstep(0.58,0.99,radius))*strength;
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
	ALBEDO = mix(vec3(1.0,0.65,0.24),vec3(1.0,0.97,0.86),beam);
	ALPHA = edge*strength*(0.065+0.20*beam+0.07*hair);
}"""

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
	crown=_batch(puff,PUFFS)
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
				var tint:=Color(.62,.29,.97).lerp(Color(1.,.89,.51),smoothstep(.0,.69,t))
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

func _process(_dt:float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(actor):
		queue_free()
		return
	_sample(player.current_animation_position)

func _sample(t:float) -> void:
	if t>=DURATION-.001:
		actor.hide()
		hide()
		set_process(false)
		return
	visible=t>.45
	if not visible:return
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
	gold.albedo_color=Color(1.4,1.17,.62,minf(1.,pulse+level))
	ring.scale=Vector3.ONE*(.43+smoothstep(.46,1.14,t)*1.05-.90*close)
	crest.scale=Vector3.ONE*(.32+.80*rise-.25*close)
	crest.position.y=FALL.HEIGHT-.25+.18*sin(t*3.2)
	for i in PUFFS:
		var a:=i*TAU/PUFFS+t*.16
		var dist:=(1.02+.22*sin(i*2.42))*(1.-.56*flash)
		var p:=Vector3(cos(a)*dist,FALL.HEIGHT+.54+.24*sin(a*3.+t*.6),sin(a)*dist)
		var scale_:=Vector3(1.06,.74,1.)*(.92+.16*cos(i*4.57)+.24*flash)
		crown.set_instance_transform(i,Transform3D(Basis.from_scale(scale_),p))
	for i in SPARKS:
		# The rising sparks reverse into a short shower at the hand-off.
		var travel:=t-2.*maxf(0.,t-FALL.CLOUD)
		var u:=fposmod(travel*(.36+.06*sin(i*2.))+i*.618,1.)
		var a:=i*2.4+u*3.4
		var radius:=((1.32-u*.62)+cos(i*1.6)*.23)*(1.-.66*flash*u)
		var p:=Vector3(cos(a)*radius,.11+u*3.81,sin(a)*radius)
		var scale_:=Vector3(.043,.111,.043)*maxf(.001,sin(PI*u))
		dust.set_instance_transform(i,Transform3D(Basis.from_scale(scale_),p))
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
				copy.emission=Color(1.,.84,.54)
				mesh.set_surface_override_material(i,copy)
				robes.append(copy)
	for mat in robes:
		mat.emission_energy_multiplier=flash*1.35
		mat.albedo_color.a=1.-smoothstep(2.02,FALL.CLOUD,t)
	actor.visible=t<FALL.CLOUD
