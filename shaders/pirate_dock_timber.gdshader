shader_type spatial;

uniform sampler2D grain_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_detail : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 shade : source_color;
uniform float relief : hint_range(0.0, 1.6) = 0.96;
// Legacy freight batches are unit cubes scaled by their instances.
// Glacier's box dimensions are baked into the mesh instead.
uniform vec3 box_dimensions = vec3(1.0);
uniform float alpine_wear : hint_range(0.,1.) = 0.0;

varying vec2 chart;
varying vec3 across_view;
varying vec3 along_view;
varying float whole_piece;
varying float sample_edge;
varying float up;
varying float end_face;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	size *= box_dimensions;
	vec3 cube = VERTEX / box_dimensions;
	vec3 g = size.y >= max(size.x,size.z) ? vec3(0.,1.,0.) : (size.z >= size.x ? vec3(0.,0.,1.) : vec3(1.,0.,0.));
	vec3 n = normalize(NORMAL);
	end_face = abs(dot(n,g));
	if (end_face > 0.9) {
		g = abs(n.y) > .8 ? vec3(0.,0.,1.) : vec3(0.,1.,0.);
	}
	vec3 side = normalize(cross(g,n));
	vec3 piece = cube * size;
	chart = vec2(dot(cube,side)+.5,dot(piece,g));
	sample_edge = abs(chart.x-.5)*2.0;
	across_view = normalize((MODELVIEW_MATRIX*vec4(side,0.)).xyz);
	along_view = normalize((MODELVIEW_MATRIX*vec4(g,0.)).xyz);
	// Choose a different crop for neighboring boards while retaining the same grain direction.
	whole_piece = fract(sin(dot(floor(MODEL_MATRIX[3].xz*9.0+vec2(MODEL_MATRIX[3].y*2.1)),vec2(16.13,54.69)))*43758.54);
	up = normalize(MODEL_NORMAL_MATRIX*n).y;
}

void fragment() {
	float run = fract(chart.y*.31+whole_piece);
	float stretch = 1.0-abs(2.0*run-1.0);
	vec2 uv = vec2(.141+floor(whole_piece*5.0)*.125+clamp(chart.x,0.,1.)*.09, .385+stretch*.314);
	vec3 grain = texture(grain_color,uv).rgb;
	vec2 grain_normal = texture(grain_detail,uv).rg*2.0-1.0;
	grain_normal.y *= run<.5 ? 1.0 : -1.0;
	float scale_fade = 1.0-smoothstep(.025,.077,max(length(dFdx(chart)),length(dFdy(chart))));
	float damp = smoothstep(.22,.73,whole_piece) * smoothstep(.32,.88,up);
	float salt = smoothstep(.84,.991,sample_edge)*smoothstep(.67,.94,up) * smoothstep(.39,.81,grain.r);
	vec3 timber = grain * shade.rgb * (1.21 + .26 * whole_piece);
	timber = mix(timber,timber*vec3(.72,.79,.87),damp*.55);
	float timber_value = dot(timber,vec3(.29,.58,.13));
	vec3 bleached = vec3(timber_value)*vec3(1.03,1.01,.96);
	timber = mix(timber,bleached,alpine_wear*.48);
	ALBEDO = mix(timber,vec3(.55,.51,.43),salt*(.19+alpine_wear*.13));
	NORMAL = normalize(NORMAL+(across_view*grain_normal.x+along_view*grain_normal.y)*relief*scale_fade*(1.0-end_face*.62));
	ROUGHNESS = mix(.90,.64,damp);
	SPECULAR = .28;
}
