extends RefCounted
## Fractured, stylized cavern rock. Broad folds, split edges and stains are
## authored in continuous world space. A shared 128² relief tile only adds
## the irregular fine-scale slopes, so no repeating tile supplies the shape.

static var _shader: Shader
static var _packed: Texture2D
static var _materials: Dictionary = {}

const PALETTES := {
	# dark, light, stain; strength of real vertex tint, self fill, worn floor
	"amber": [Color(.113,.094,.077),Color(.327,.254,.183),Color(.42,.249,.101),0.0,.048,0.0],
	"amber_shelves": [Color(.109,.094,.075),Color(.301,.233,.173),Color(.43,.249,.115),0.54,.042,0.0],
	"jade": [Color(.086,.102,.102),Color(.257,.274,.248),Color(.135,.293,.225),0.0,.075,0.0],
	"jade_floor": [Color(.126,.110,.087),Color(.269,.231,.174),Color(.143,.222,.153),0.0,.112,1.0],
	"jade_piers": [Color(.087,.100,.100),Color(.259,.279,.251),Color(.118,.267,.209),0.48,.06,0.0],
	"jade_shell": [Color(.105,.114,.103),Color(.261,.268,.240),Color(.146,.284,.219),0.0,.081,0.0],
	"wet_jade": [Color(.091,.110,.090),Color(.259,.253,.182),Color(.317,.229,.091),0.0,.084,0.37],
	"ash": [Color(.073,.068,.075),Color(.203,.153,.129),Color(.331,.135,.074),0.0,.098,0.0],
	"ash_floor": [Color(.078,.068,.066),Color(.190,.141,.104),Color(.280,.139,.091),0.0,.108,1.0],
}
const HIGH_NORMAL := "res://assets/textures/painted/rock_n.png"


static func profile(id: String) -> ShaderMaterial:
	if _materials.has(id):
		return _materials[id]
	var result := local_profile(id,-58.5 if id.begins_with("amber") else -205.0)
	_materials[id] = result
	return result


## Rooms with a different elevation or tint must not edit the shared profile.
## Keep the normal-map quality binding even when the material is private.
static func local_profile(id: String, datum: float) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = STONE
	var result := ShaderMaterial.new()
	result.shader = _shader
	var color: Array = PALETTES.get("amber" if id == "amber_mouth" else id,PALETTES["jade"])
	result.set_shader_parameter("stone_dark",_rgb(color[0]))
	result.set_shader_parameter("stone_light",_rgb(color[1]))
	result.set_shader_parameter("stain",_rgb(color[2]))
	result.set_shader_parameter("vertex_mix",color[3])
	result.set_shader_parameter("ambient_fill",color[4])
	result.set_shader_parameter("worn_floor",color[5])
	result.set_shader_parameter("amber",id.begins_with("amber"))
	result.set_shader_parameter("mouth",id == "amber_mouth")
	result.set_shader_parameter("glazed",id == "wet_jade")
	result.set_shader_parameter("datum",datum)
	result.set_shader_parameter("relief_map",_relief())
	# Existing High/Ultra texture route supplies a second micro-normal scale.
	# The ordinary quality branch never samples this extra texture.
	var detail: int = SaveGame.get_setting("texture_detail")
	GameGraphics.register_texture_detail(result,&"micro_normal",null,
		PackedStringArray([HIGH_NORMAL,HIGH_NORMAL]),detail,&"use_micro")
	return result


static func _rgb(color: Color) -> Vector3:
	return Vector3(color.r,color.g,color.b)


static func _relief() -> Texture2D:
	if _packed:
		return _packed
	const N := 128
	var h := PackedFloat32Array()
	var grit := PackedFloat32Array()
	h.resize(N*N)
	grit.resize(N*N)
	# Bake seamless derivative samples from irregular chip cells, not a grid
	# of sinusoidal scratches. CPU-side once; nothing procedural per stalk.
	var cells:=FastNoiseLite.new()
	cells.seed=78127
	cells.noise_type=FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB
	cells.fractal_type=FastNoiseLite.FRACTAL_NONE
	cells.frequency=.101
	var chipped:=cells.get_seamless_image(N,N,false,false,.22)
	var f:=FastNoiseLite.new()
	f.seed=39021
	f.frequency=.23
	f.fractal_octaves=2
	var pore:=f.get_seamless_image(N,N,false,false,.21)
	for y in N:
		for x in N:
			var chip:=chipped.get_pixel(x,y).r
			var grain:=pore.get_pixel(x,y).r
			var i:=y*N+x
			h[i]=.49+.19*smoothstep(.17,.62,chip)+.062*grain
			grit[i]=grain
	var atlas := Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var dx := h[y*N+(x+1)%N]-h[y*N+(x+N-1)%N]
			var dy := h[((y+1)%N)*N+x]-h[((y+N-1)%N)*N+x]
			atlas.set_pixel(x,y,Color(clampf(0.5+dx*2.21,0.0,1.0),
				clampf(0.5+dy*2.21,0.0,1.0),h[y*N+x],grit[y*N+x]))
	atlas.generate_mipmaps()
	_packed = ImageTexture.create_from_image(atlas)
	return _packed


const STONE := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform vec3 stone_dark = vec3(.086,.102,.102);
uniform vec3 stone_light = vec3(.26,.28,.25);
uniform vec3 stain = vec3(.14,.30,.22);
uniform float vertex_mix = 0.0;
uniform float ambient_fill = .06;
uniform float worn_floor = 0.0;
uniform bool amber = false;
uniform bool mouth = false;
uniform bool glazed = false;
uniform float datum = -205.0;
uniform sampler2D relief_map : repeat_enable,filter_linear_mipmap;
uniform sampler2D micro_normal : hint_normal,repeat_enable,filter_linear_mipmap;
uniform bool use_micro = false;
varying highp vec3 wp;
varying vec3 wn;
float hash21(highp vec2 p) {
	p=fract(p*vec2(.10741,.12169)); p+=dot(p,p.yx+27.31);
	return fract((p.x+p.y)*p.x);
}
float land(highp vec2 p) {
	highp vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+1.),f.x),f.y);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
vec3 project_gradient(vec2 a,vec2 b,vec2 c,vec3 weight) {
	return vec3(0.,a.y,a.x)*weight.x
		+vec3(b.x,0.,b.y)*weight.y+vec3(c.x,c.y,0.)*weight.z;
}
void fragment(){
	vec3 geo=normalize(wn)*(FRONT_FACING?1.0:-1.0);
	vec3 weights=pow(abs(geo),vec3(4.2));
	weights/=max(dot(weights,vec3(1.)),.001);
	highp vec3 q=wp;
	// A succession of angled beds breaks into small benches, not repeating
	// lines. Streak and weather patches are unrelated in period/angle.
	float mass=land(vec2(q.x*.18+q.z*.113,q.y*.212-q.z*.081));
	float shear=land(vec2(q.x*.24-q.z*.22,q.y*.40+q.x*.11)+5.19);
	float broken=land(vec2(q.x*.60+q.z*.44,q.y*.64-q.z*.24)+19.17);
	highp float fold_y=q.y-datum;
	if (mouth) {
		// Keep local folds short near daylight. Recover the chamber
		// coordinate field before the last passage joint.
		fold_y -= 27.*(1.-smoothstep(148.,153.,-q.z));
	}
	float bank=land(vec2(q.x*.09+q.z*.12,fold_y*.33)+31.1);
	highp float bed=fold_y*(1.15+.66*mass)+q.x*.193-q.z*.382
		+bank*1.39+shear*1.14+broken*.65;
	float strike=fract(bed);
	float aa=clamp(fwidth(bed),.031,.27);
	float continuity=smoothstep(.35,.78,broken*.61+bank*.39);
	float break_seam=(1.-smoothstep(.018,.09+aa,min(strike,1.-strike)))*continuity;
	float ledge=(smoothstep(.085,.30,strike)-smoothstep(.52,.91,strike))
		*(.11+continuity*.89);
	highp float crack=q.x*.61+q.y*.24+q.z*.46+shear*1.37+broken*.55;
	float ochre=(1.-smoothstep(.050,.20+fwidth(crack),abs(fract(crack)-.53)))
		*smoothstep(.49,.82,mass*.73+broken*.27);
	float dust=smoothstep(.18,.86,shear*.61+broken*.39);
	float overhang=1.-smoothstep(.20,.84,abs(geo.y));
	float damp=(.62*mass+.38*shear)*(.63+(.37*(1.-abs(geo.y))));
	damp=smoothstep(.37,.82,damp);
	if(glazed){
		damp=max(damp,smoothstep(.28,.68,broken)*.63);
	}
	highp vec3 drift=q+vec3(mass-.5,shear-.5,broken-.5)*1.48;
	vec4 x=texture(relief_map,drift.zy*vec2(.42,.62)+vec2(.17,.39));
	vec4 y=texture(relief_map,drift.xz*vec2(.57,.47)+vec2(.41,.23));
	vec4 z=texture(relief_map,drift.xy*vec2(.39,.59)+vec2(.64,.28));
	vec2 flecks=x.ba*weights.x+y.ba*weights.y+z.ba*weights.z;
	highp vec3 dx=dFdx(wp),dy=dFdy(wp);
	float meters=max(length(dx),length(dy));
	float close=1.-smoothstep(.09,.40,meters);
	vec3 pigment=mix(stone_dark,stone_light,smoothstep(.07,.95,mass*.51+dust*.37+broken*.12));
	pigment=mix(pigment,pigment*clamp(COLOR.rgb/.29,vec3(.64),vec3(1.27)),vertex_mix);
	pigment*=.88+.19*ledge + .19*broken -break_seam*(.26-.11*worn_floor);
	pigment*=1.0+(flecks.x-.53)*(.15+.29*close)
		+(flecks.y-.5)*.17*close;
	float stain_weight=ochre*overhang*(amber?.48:.49)*(1.-worn_floor)
		+ (amber?.18:.09)*damp*dust;
	ALBEDO=mix(pigment,stain,stain_weight)*(1.-damp*.12);
	EMISSION=ALBEDO*ambient_fill;
	if (mouth) {
		// A pocket of indirect light just before the skylight. Match the
		// unlit passage at the last ring, including the normal detail.
		float core = smoothstep(136.,146.,-q.z)*(1.-smoothstep(149.,153.,-q.z));
		core *= 1.-smoothstep(-29.,-24.,q.y);
		float pitting = clamp(.31*mass+.36*dust+.25*broken+.19*ledge-.22*break_seam,0.,1.);
		float vein = smoothstep(.47,.76,broken+.22*ochre-.22*break_seam);
		EMISSION += vec3(1.,.496,.139)*core*(.13+.49*pitting+.26*vein);
	}
	// True signed slopes from baked channels, plus light working across the
	// larger bed strata. No displacement of walk planes or wall edges.
	vec3 small=project_gradient(x.rg*2.-1.,y.rg*2.-1.,z.rg*2.-1.,weights);
	small-=geo*dot(geo,small);
	float height=.068*ledge-.054*break_seam-.043*ochre+.160*mass+.083*broken;
	vec3 r1=cross(dy,geo), r2=cross(geo,dx);
	float det=dot(dx,r1);
	vec3 raised=sign(det)*(r1*dFdx(height)+r2*dFdy(height))/max(abs(det),.000001);
	raised*=min(1.,.43/max(length(raised),.001));
	if(use_micro && close>.01){
		vec3 fine=drift*1.38+vec3(.47,.24,.63);
		vec2 mx=(texture(micro_normal,fine.zy).rg*2.-1.)*vec2(1.,-1.);
		vec2 my=(texture(micro_normal,fine.xz).rg*2.-1.)*vec2(1.,-1.);
		vec2 mz=(texture(micro_normal,fine.xy).rg*2.-1.)*vec2(1.,-1.);
		vec3 grit=project_gradient(mx,my,mz,weights);
		grit-=geo*dot(geo,grit);
		small+=grit*(.36*close);
	}
	float strength=(.24+.24*close)*mix(1.,.58,worn_floor);
	NORMAL=normalize(NORMAL-(VIEW_MATRIX*vec4(raised+small*strength,0.)).xyz);
	ROUGHNESS=clamp(.94-.22*damp-.18*(glazed?damp:0.)+.055*break_seam,.54,.99);
	SPECULAR=.22+.105*damp;
}
"""
