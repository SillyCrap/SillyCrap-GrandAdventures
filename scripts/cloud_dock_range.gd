extends RefCounted
## NOT IN THE GAME ANY MORE: Cloud Dock looks out over real rock now (scripts/world/lower_slopes.gd). tools/bake_spires_parallax.gd still draws with SHADE and _add.
## Cloud Dock-only photographic vistas, traced and graded to the local fog.
## The original 3D meshes remain a per-camera fallback. No collisions.
const EYE := Vector3(58.4,0,-87.4)
const AHEAD := Vector3(.838,0,.546)
const NEAR_PEAKS := [
	Vector4(-67,-2,56,33),Vector4(-42,4,83,33),Vector4(-24,10,68,26),
	Vector4(-5,5,90,34),Vector4(14,11,78,31),Vector4(32,15,62,32),
	Vector4(50,12,69,30),Vector4(65,7,54,34)
]
const FAR_PEAKS := [
	Vector4(-79,8,68,28),Vector4(-52,18,107,22),Vector4(-31,14,83,25),
	Vector4(-8,22,100,30),Vector4(17,19,86,31),Vector4(39,25,94,27),
	Vector4(59,14,68,22),Vector4(82,13,59,30)
]
const EAST_PEAKS := [
	Vector4(-80,10,57,31),Vector4(-56,18,67,33),Vector4(-27,15,86,26),
	Vector4(-6,22,77,35),Vector4(18,18,97,25),Vector4(40,22,83,29),
	Vector4(64,15,66,25),Vector4(84,26,71,37)
]

static func install(level: Node3D, want_cards := true, streamed := false) -> Node3D:
	var old := level.get_node_or_null("CloudDockDistantRanges") as Node3D
	if old:
		return old
	var parent := Node3D.new()
	parent.name = "CloudDockDistantRanges"
	level.add_child(parent)
	var shader := Shader.new()
	shader.code = SHADE
	var forward := AHEAD.normalized()
	var right := forward.cross(Vector3.UP)
	var west := EYE+forward*247.0-right*149.0
	var east := EYE+forward*256.0+right*159.0
	var near := EYE+forward*175.0-right*105.0
	_add(parent,shader,"FarWest",west,forward,right,FAR_PEAKS,105.0,.73,321)
	_add(parent,shader,"FarEast",east,forward,right,EAST_PEAKS,110.0,.80,87)
	_add(parent,shader,"NearRavine",near,forward,right,NEAR_PEAKS,77.0,.47,196)
	if want_cards and not OS.has_feature("android") and not OS.has_feature("ios"):
		_install_cards(level,parent,forward,right,[
			["FarWest",west,222.0,56.0],
			["FarEast",east,232.0,60.0],
			["NearRavine",near,166.0,46.0],
		], streamed)
	return parent


static func _install_cards(level:Node3D, geometry:Node3D, forward:Vector3,right:Vector3, layers:Array, streamed:bool) -> void:
	var textures:Array[Texture2D]=[]
	var paths := PackedStringArray()
	var backup_materials: Array[ShaderMaterial] = []
	for row:Array in layers:
		var path := "res://assets/scenery/cloud_dock_parallax/%sPhoto.webp" % row[0]
		if not ResourceLoader.exists(path):
			return
		paths.append(path)
		if not streamed:
			var tex:=load(path) as Texture2D
			if tex==null:
				return
			textures.append(tex)
	var cards:=Node3D.new()
	cards.name="CloudDockImageParallax"
	cards.visible = not streamed
	level.add_child(cards)
	var shader:=Shader.new()
	shader.code=CARD_SHADE
	for i in layers.size():
		var row:Array=layers[i]
		var m:=MeshInstance3D.new()
		m.name=str(row[0])
		var quad:=QuadMesh.new()
		quad.size=Vector2(float(row[2]),float(row[2])*2.0/3.0)
		m.mesh=quad
		m.transform=Transform3D(Basis(right,Vector3.UP,-forward),row[1]+forward*14.0+Vector3.UP*float(row[3]))
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new()
		mat.shader=shader
		if not streamed:
			mat.set_shader_parameter("ridge_image",textures[i])
		mat.set_shader_parameter("aerial", [.35,.44,.17][i])
		mat.set_shader_parameter("drift_seed", [1.81,3.26,7.53][i])
		m.material_override=mat
		cards.add_child(m)
		var fallback:=geometry.get_node(str(row[0])) as MeshInstance3D
		var surface := fallback.material_override as ShaderMaterial
		surface.set_shader_parameter("has_card",not streamed)
		backup_materials.append(surface)
		# Leave the textured 3D fallback available for off-axis views.
		surface.set_shader_parameter("bake_rock",preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
		surface.set_shader_parameter("match_cards",true)
	if streamed:
		var loader = preload("res://scripts/photo_vista_residency.gd").for_level(level)
		# Existing maximum card visibility is 65m around (69,-68)
		# and 26..99m elevation. Prefetch far outside that envelope.
		var enter := AABB(Vector3(-38.,10.,-175.),Vector3(214.,114.,214.))
		var keep := enter.grow(26.)
		if not loader or not loader.register(cards,paths,enter,keep,backup_materials):
			cards.queue_free()


static func _add(parent:Node3D, shader:Shader, label:String, center:Vector3, forward:Vector3, right:Vector3,
		peaks:Array, half_width:float, haze:float, key:int) -> void:
	const W := 109
	const D := 25
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed=key
	noise.frequency=.091
	noise.fractal_octaves=4
	for row in D:
		var depth := -18.0+67.0*float(row)/(D-1)
		for i in W:
			var x:=lerpf(-half_width,half_width,float(i)/(W-1))
			# Taper at both edges and where the original faces reach the fog floor.
			var mask:=1.0-smoothstep(.80,1.0,absf(x)/half_width)
			var y:=depth
			var shoulder:float=exp(-pow((y-10.0)/24.0,2.0))*lerpf(17.0,29.0,1.0-absf(x)/half_width)
			var h:=shoulder
			for peak:Vector4 in peaks:
				var dx:=x-peak.x+(y-peak.y)*.29
				var dz:=y-peak.y
				var channel:=noise.get_noise_2d(x*.98+y*.27,depth*.72)
				var across_fall:=absf(dx+channel*2.5)/peak.w
				var near_fall:=absf(dz)*(1.0/44.0 if dz<0.0 else 1.0/39.0)
				var footprint:=pow(pow(across_fall,1.13)+pow(near_fall,1.31),.85)
				var tooth:=maxf(0.0,1.0-footprint)
				var rock_top:=shoulder+pow(tooth,.80)*maxf(peak.z-shoulder,0.0)
				var dist:=maxf(0.0,4.6-absf(h-rock_top))/4.6
				h=maxf(h,rock_top)+dist*dist*1.15
			var relief:=noise.get_noise_2d(x,y)*7.2
			var fold:=noise.get_noise_2d(x*.74+y*.18,y*.29)*3.85
			var height:float=-7.0+(h+relief+fold)*mask
			face.add_vertex(center+right*x+forward*depth+Vector3.UP*height)
	for row in D-1:
		for i in W-1:
			var a:=row*W+i
			face.add_index(a);face.add_index(a+W);face.add_index(a+1)
			face.add_index(a+1);face.add_index(a+W);face.add_index(a+W+1)
	face.generate_normals()
	var mesher:=MeshInstance3D.new()
	mesher.name=label
	mesher.mesh=face.commit()
	mesher.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish:=ShaderMaterial.new()
	finish.shader=shader
	finish.set_shader_parameter("haze",haze)
	mesher.material_override=finish
	parent.add_child(mesher)


# Same per-camera gate in both materials. Use only the 3D scenery for
# oblique views further to the side; the cutout shouldn't look like a wall.
const CAMERA_BLEND := """
vec2 dock_blend(vec3 eye) {
	vec2 local=eye.xz-vec2(69.,-68.);
	float orbit=length(local);
	float gate=(1.-smoothstep(44.,82.,orbit))*smoothstep(23.,31.,eye.y)*(1.-smoothstep(92.,148.,eye.y));
	float card=(1.-smoothstep(37.,65.,orbit))*smoothstep(26.,33.,eye.y)*(1.-smoothstep(69.,99.,eye.y));
	float lateral=abs(dot(local,vec2(.546,-.838)));
	float front=dot(local,vec2(.838,.546));
	card*= (1.-smoothstep(19.,43.,lateral))*(1.-smoothstep(20.,43.,front));
	return vec2(gate,card);
}
"""


const SHADE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float haze = .5;
uniform bool bake_card = false;
uniform bool has_card = false;
uniform float photo_residency = 1.;
uniform bool match_cards = false;
uniform sampler2D bake_rock : source_color, filter_linear_mipmap, repeat_enable;
varying highp vec3 place;
varying vec3 slope;
""" + CAMERA_BLEND + """
float hash2(vec2 p) {
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
		mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	place=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	slope=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
	vec2 blend=dock_blend(CAMERA_POSITION_WORLD);
	float gate=blend.x;
	float card_weight=blend.y*photo_residency;
	if (has_card && !bake_card && (gate*(1.-card_weight))<.004) { discard; }
	vec3 n = normalize(slope);
	n*=n.y<0.?-1.:1.;
	vec2 strike=vec2(dot(place.xz,vec2(.63,.77)) + .21*place.y,place.y);
	float wide=noise2(strike*vec2(.19,.12));
	float weathering=noise2(strike*vec2(.62,.43));
	float stone=wide*.56+weathering*.44;
	float valley=smoothstep(.27,.76,noise2(strike*vec2(.34,.074)));
	float flume=noise2(strike*vec2(.16,.051)+vec2(7.3,-2.));
	float shelter=mix(.44,.86,flume)*(.76+.24*clamp(n.y,0.,1.));
	float snow=smoothstep(.36,.74,shelter)
		*smoothstep(21.,55.,place.y+(wide-.49)*19.);
	snow*=.80+.20*smoothstep(.17,.65,n.y);
	float sun=clamp(dot(n,normalize(vec3(.72,.32,.56)))*.64+.65,.24,1.);
	vec3 granite=mix(vec3(.245,.28,.352),vec3(.58,.541,.489),stone);
	granite*=.57+.48*sun-.14*valley;
	if (bake_card || match_cards) {
		vec3 w=pow(abs(n),vec3(4.0));
		w/=max(dot(w,vec3(1.0)),.001);
		vec3 surface=texture(bake_rock,place.zy*.128).rgb*w.x
			+texture(bake_rock,place.xz*.128).rgb*w.y
			+texture(bake_rock,place.xy*.128).rgb*w.z;
		granite=mix(granite,surface*(.57+.62*sun)*(.82+.31*wide),bake_card ? .64 : .56);
		snow*=mix(.54,1.0,smoothstep(.28,.86,n.y+.16*flume));
	}
	vec3 snow_tint=mix(vec3(.49,.56,.69),vec3(.86,.84,.78),sun);
	vec3 body=mix(granite,snow_tint,snow*.85);
	vec3 air=mix(vec3(.57,.64,.72),vec3(.63,.68,.75),haze);
	float low=1.-smoothstep(2.,46.,place.y);
	ALBEDO=mix(body,air,clamp(haze*.61+low*.30,.23,.90));
	float base_mist = (match_cards && !bake_card) ? smoothstep(3.,32.,place.y) : smoothstep(-6.9,13.,place.y);
	ALPHA=(bake_card ? 1.0 : gate*(has_card ? 1.-card_weight : 1.))*base_mist;
}
"""


const CARD_SHADE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D ridge_image : source_color, filter_linear_mipmap, repeat_disable;
uniform float aerial = .25;
uniform float photo_residency = 1.;
uniform float drift_seed = 1.0;
varying float world_height;
""" + CAMERA_BLEND + """
float puff_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.-2.*f);
	vec4 n = fract(sin(vec4(i.x+i.y*57.,i.x+1.+i.y*57.,
		i.x+(i.y+1.)*57.,i.x+1.+(i.y+1.)*57.))*43758.5453);
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}
void vertex() {
	world_height=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
void fragment() {
	vec2 blend=dock_blend(CAMERA_POSITION_WORLD);
	if (blend.x*blend.y*photo_residency<.004) { discard; }
	vec2 uv = UV;
	vec4 ridge = texture(ridge_image,uv);
	float shade = dot(ridge.rgb,vec3(.2126,.7152,.0722));
	vec3 stone = mix(ridge.rgb, vec3(shade), .19)*vec3(1.025,1.02,1.01);
	float at_base = smoothstep(.49,.87,uv.y);
	vec3 mountain = mix(stone,vec3(.47,.57,.69), aerial + at_base*.22);
	float mountain_a = ridge.a*(1.-smoothstep(.60,.88,uv.y));

	// Fade out the source's cropped foot into local rolling cloud. It is
	// blended in the original card pass, never sent to the playable pier.
	vec2 p=vec2(uv.x*6.25+drift_seed+TIME*.018,uv.y*9.8);
	float billow=puff_noise(p)*.72+puff_noise(p*2.09)*.28;
	float lip=.63+.10*(billow-.5);
	float bank_a=smoothstep(lip-.055,lip+.045,uv.y)*
		(1.-smoothstep(.80,.96,uv.y))*mix(.35,.74,billow);
	vec3 bank=mix(vec3(.60,.69,.79),vec3(.83,.90,.94),billow);
	float coverage=bank_a+mountain_a*(1.-bank_a);
	float side=smoothstep(.014,.13,uv.x)*(1.-smoothstep(.87,.986,uv.x));
	ALBEDO=(bank*bank_a+mountain*mountain_a*(1.-bank_a))/max(coverage,.001);
	ALPHA=coverage*side*blend.x*blend.y*photo_residency*smoothstep(-4.,18.,world_height);
}
"""
