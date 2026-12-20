extends Node3D
## Local town margins reuse the existing stone surface and draw.
## Snow relief is material-only, while a small native atlas handles compression.
const BOUNDS := Rect2(-89.0, -776.0, 18.0, 14.0)
const BANKS := [Vector4(-73.65,-770.05,3.45,1.40),Vector4(-81.4,-764.82,4.30,1.50)]
const ANGLES := [1.18, .055]
const MIX_CODE := """
uniform sampler2D powder_tracks : filter_linear, repeat_disable;
uniform vec4 atlas_bounds;
uniform vec4 bank_a;
uniform vec4 bank_b;
uniform vec2 bank_angles;
uniform sampler2D powder_micro : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool has_powder_micro = false;
uniform bool powder_crystals = true;
uniform bool powder_grains = true;
uniform bool powder_use_joints = true;
uniform bool powder_shoulders = true;
uniform bool has_paver_height = false;
uniform sampler2D paver_height : filter_linear_mipmap, repeat_enable;
// World-space cells keep facets pinned to the bank as the camera moves.
vec3 crystal_hash(vec2 c) {
	return fract(sin(vec3(dot(c,vec2(127.1,311.7)),dot(c,vec2(269.5,183.3)),
		dot(c,vec2(419.2,371.9))))*43758.5453);
}
vec2 bank_uv(vec2 p, vec4 b, float angle) {
	vec2 t = vec2(cos(angle),sin(angle));
	vec2 d = p-b.xy;
	return vec2(dot(d,t),dot(d,vec2(-t.y,t.x)))/b.zw;
}
float bank_cover(vec2 p, vec4 b, float angle) {
	vec2 u=bank_uv(p,b,angle);
	u.y+= .12*sin(u.x*7.4+.5) + .08*sin(u.x*13.2-.44);
	float shape=length(u) + .22*(noise2(p*2.5)-.5) + .105*(noise2(p*5.1)-.5);
	return 1.0-smoothstep(.28,1.0,shape);
}
float bank_amount(vec2 p) {
	float wall=bank_cover(p,bank_a,bank_angles.x);
	float street=bank_cover(p,bank_b,bank_angles.y);
	return max(wall,street);
}
"""
const OLD_MIX := "float powder = (1.-smoothstep(.34,.90,cover))*(.69+noise_w*.22);\n\tALBEDO = mix(base,vec3(.74,.80,.92),powder);\n\tROUGHNESS = .96;"
const NEW_MIX := """
	// Both stone and snow live on the existing opaque paver. Stone brightness
	// is a cheap local height proxy, never an excuse to whiten all the stone.
	vec2 p = UV/.54;
	float high_stone = smoothstep(.20,.53,dot(src,vec3(.31,.52,.17)));
	float bank = bank_amount(p) * smoothstep(.25,.84,cover);
	vec2 atlas_uv = (p-atlas_bounds.xy)/atlas_bounds.zw;
	vec2 pack = texture(powder_tracks,atlas_uv).rg;
	float deposited = bank*.76;
	float packed = smoothstep(.08,.79,pack.r)*bank;
	float rim = smoothstep(.02,.42,pack.g)*(1.0-smoothstep(.24,.75,pack.r))*bank;
	// Break up the leading edge at two physical scales, not with another layer.
	float grains = .58*(noise2(p*21.7)-.5)+.42*(noise2(p*8.4+vec2(7.2,3.8))-.5);
	float resolved = 1.0-smoothstep(.024,.075,max(length(dFdx(p)),length(dFdy(p))));
	float clump = powder_grains ? (.088*grains+ .031*(noise2(p*3.12)-.5))*resolved*bank : 0.0;
	float height_budget = deposited + .15*rim - .24*packed + clump;
	float powder = smoothstep(.03,.49,height_budget-high_stone*.34);
	float recess = 0.0;
	if (powder_use_joints && has_paver_height) {
		// Fit the snow line to the authored flagstone relief, not colour.
		float surface_height = texture(paver_height,UV).r;
		float relief_step = smoothstep(.17,.91,surface_height);
		recess = 1.0-smoothstep(.22,.60,surface_height);
		float pockets = .66*noise2(p*2.7+vec2(8.5,1.3))+.34*noise2(p*6.8);
		float snow_line = bank*(.48+.28*pockets) + .16*rim - .23*packed + clump;
		float burial = smoothstep(.035,.19,snow_line-(.085+.54*relief_step));
		float traced = smoothstep(.13,.40,bank)*recess*.64;
		powder = max(burial,traced);
	}
	// Dusted crowns survive beside powder-filled cracks. On thicker banks,
	// the leading small lobes can cover the whole stone.
	powder *= .77+.23*smoothstep(.42,.84,bank);
	float broad = noise2(p*.64+vec2(2.3,9.5));
	vec3 dust = mix(vec3(.70,.74,.80),vec3(.84,.86,.88),.39+.55*broad);
	vec3 compact = vec3(.65,.70,.77);
	dust = mix(dust,compact,packed*.63);
	dust += vec3(.055,.061,.073)*rim;
	if(powder_grains) dust += grains*resolved*.087*(1.0-packed*.75);
	vec3 wet_stone = base*mix(1.0,.87,packed*.50);
	// Keep the original thin frost outside our deposits. Its outer dither
	// never sees the new bright material, so no pale decal-like contour.
	float original_fringe = (1.-smoothstep(.34,.90,cover))*(.69+noise_w*.22);
	if (powder_use_joints && has_paver_height) {
		// Keep the far fringe but take the milky film off the active edge.
		original_fringe *= mix(1.0,.12,smoothstep(.055,.44,bank));
		wet_stone *= 1.0 - .10*smoothstep(.11,.50,bank)*recess*(1.0-powder);
	}
	if (powder_shoulders) {
		// Weathered gravel at the sparse outer stones, not a white trim.
		float tail = (1.0-smoothstep(.19,.65,cover)) * smoothstep(.04,.39,bank);
		float sandy = .67*noise2(p*2.6)+.33*noise2(p*7.4);
		vec3 edge_earth=mix(vec3(.32,.28,.25),vec3(.47,.40,.34),sandy);
		wet_stone=mix(wet_stone,edge_earth,tail*.69);
		original_fringe *= 1.0-tail*.81;
	}
	vec3 paved = mix(wet_stone,vec3(.74,.80,.92),original_fringe);
	ALBEDO = mix(paved,dust,powder);
	ROUGHNESS = mix(.92,mix(.94,.63,packed),powder);
	SPECULAR = mix(.22,mix(.23,.44,packed),powder);
	// A few centimetres of relief on the existing surface, not a raised floor.
	float relief = max(0.0,bank*.032 - packed*.022 + rim*.013+clump*.085);
	vec3 sample_n = cross(dFdx(vec3(p.x,relief,p.y)),dFdy(vec3(p.x,relief,p.y)));
	if (dot(sample_n,sample_n)>1e-13) {
		sample_n=normalize(sample_n);
		if (sample_n.y<0.) sample_n=-sample_n;
		vec2 grain = vec2(0.);
		float step_px = max(length(dFdx(p)),length(dFdy(p)));
		if(has_powder_micro && step_px<.14 && powder>.02){
			grain = (texture(powder_micro,p*1.34).rg*2.-1.)*(1.-smoothstep(.035,.14,step_px))*.18;
		}
		vec3 bump = vec3(clamp(sample_n.x+grain.x,-.31,.31),0.,clamp(sample_n.z-grain.y,-.31,.31)) * powder;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bump,0.)).xyz);
	}
	// Keep only a few resolved facets in fresh powder. The normal and
	// roughness feed the real scene lighting; there is no emissive glitter,
	// new surface, extra texture lookup, or screen-space shimmer.
	vec2 cells = p*22.0;
	float pixel_width = max(length(dFdx(cells)),length(dFdy(cells)));
	float stable = 1.0-smoothstep(.24,.64,pixel_width);
	float near_eye = 1.0-smoothstep(4.0,10.0,length(VERTEX));
	if (powder_crystals && stable>.01 && near_eye>.01 && powder>.12) {
		vec3 h=crystal_hash(floor(cells));
		vec2 point=.25+.5*h.xy;
		float radius=.07+.05*h.z;
		float coverage=1.0-smoothstep(max(.0,radius-pixel_width*.45),radius+pixel_width*.45,length(fract(cells)-point));
		float strength=coverage*stable*near_eye*powder*(1.0-packed*.85)*step(.77,h.z);
		vec3 facet=vec3((h.x-.5)*.23,0.,(h.y-.5)*.23);
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(facet,0.)).xyz*strength);
		ROUGHNESS=mix(ROUGHNESS,.17,strength*.95);
		SPECULAR=mix(SPECULAR,.78,strength);
	}
"""

var powder: SnowGround
var world_powder: SnowGround
var stone: MeshInstance3D
var old_material: ShaderMaterial
var mixed_material: ShaderMaterial
var bank_specs: Array = BANKS
var bank_turns: Array = ANGLES
var expected_height := 148.0

func build(town: Node3D, paving_name := "BentCloisterCourt", area := BOUNDS,
		banks: Array = BANKS, turns: Array = ANGLES, height := 148.0, node_name := "FrostbitePackedEdges") -> Node3D:
	name = node_name
	stone = town.get_node(paving_name) as MeshInstance3D
	old_material = stone.material_override as ShaderMaterial
	bank_specs = banks
	bank_turns = turns
	expected_height = height
	powder = SnowGround.new(area,true)
	add_child(powder)
	var shader := Shader.new()
	var old_code := old_material.shader.code
	assert(old_code.contains(OLD_MIX))
	shader.code=old_code.replace("void fragment(){",MIX_CODE+"\nvoid fragment(){").replace(OLD_MIX,NEW_MIX)
	mixed_material=ShaderMaterial.new()
	mixed_material.shader=shader
	mixed_material.set_shader_parameter("stone_tex",old_material.get_shader_parameter("stone_tex"))
	mixed_material.set_shader_parameter("powder_tracks",powder.texture)
	mixed_material.set_shader_parameter("atlas_bounds",Vector4(area.position.x,area.position.y,area.size.x,area.size.y))
	mixed_material.set_shader_parameter("bank_a",bank_specs[0])
	mixed_material.set_shader_parameter("bank_b",bank_specs[1])
	mixed_material.set_shader_parameter("bank_angles",Vector2(bank_turns[0],bank_turns[1]))
	var heightmap := Mats.painted("cobbles_h")
	if heightmap and old_material.get_shader_parameter("stone_tex") == Mats.painted("cobbles"):
		mixed_material.set_shader_parameter("paver_height",heightmap)
		mixed_material.set_shader_parameter("has_paver_height",true)
	var grain := Mats.painted("snow_n")
	if grain:
		mixed_material.set_shader_parameter("powder_micro",grain)
		mixed_material.set_shader_parameter("has_powder_micro",true)
	show_candidate(true)
	return self

func show_candidate(value: bool) -> void:
	stone.material_override = mixed_material if value else old_material

func _ready() -> void:
	add_to_group("regional_powder_patches")
	world_powder=get_tree().get_first_node_in_group("snowground") as SnowGround

func _process(_dt: float) -> void:
	if is_instance_valid(world_powder):
		powder.fill=world_powder.fill

func stamp_if_snow(at: Vector3, radius: float, strength: float, heap: float) -> void:
	if absf(at.y-expected_height)>2.0:
		return
	var xz := Vector2(at.x,at.z)
	for i in bank_specs.size():
		var b: Vector4 = bank_specs[i]
		var uv := (xz-Vector2(b.x,b.y)).rotated(-float(bank_turns[i]))/Vector2(b.z,b.w)
		uv.y += .12*sin(uv.x*7.4+.5)+.08*sin(uv.x*13.2-.44)
		var amount := 1.0-smoothstep(.37,.87,uv.length())
		if amount>.08:
			powder.stamp(at,radius,strength*amount,heap*amount)
			return
