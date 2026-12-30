shader_type canvas_item;
render_mode unshaded;

uniform float strength : hint_range(0.0,1.0) = 0.0;
uniform float warmth : hint_range(0.0,1.0) = 0.65;

// Only the existing seat texture is sampled. No screen-copy/backbuffer,
// temporal effect, lens warp, or duplicated 3D render.
float luma(vec3 c) {
	return dot(c,vec3(0.2126,0.7152,0.0722));
}

void fragment() {
	vec2 px=TEXTURE_PIXEL_SIZE;
	vec2 u=UV;
	vec3 rgb=texture(TEXTURE,u).rgb;
	float lum=luma(rgb);
	float dx=luma(texture(TEXTURE,clamp(u+vec2(px.x*1.2,0.0),vec2(0.0),vec2(1.0))).rgb)-luma(texture(TEXTURE,clamp(u-vec2(px.x*1.2,0.0),vec2(0.0),vec2(1.0))).rgb);
	float dy=luma(texture(TEXTURE,clamp(u+vec2(0.0,px.y*1.2),vec2(0.0),vec2(1.0))).rgb)-luma(texture(TEXTURE,clamp(u-vec2(0.0,px.y*1.2),vec2(0.0),vec2(1.0))).rgb);
	// Barely articulated ink contours and soft tonal steps; keep all
	// actual fur, cloth, antennae, background and skin color legible.
	float edge=smoothstep(0.095,0.30,length(vec2(dx,dy)));
	float band=floor(lum*7.0+0.5)/7.0;
	vec3 pigment=clamp(rgb+vec3((band-lum)*0.26),vec3(0.0),vec3(1.0));
	pigment=mix(pigment,vec3(lum),0.07);
	pigment*=vec3(1.0,0.992,1.0-0.032*warmth);
	pigment=mix(pigment,vec3(0.12,0.10,0.085),edge*0.22);
	// Quiet off-white paper edge, slightly organic at the left/right.
	// The existing letterbox and captions are layered above this card.
	float wav=0.00055*sin(u.y*141.0)+0.00038*sin(u.y*53.0+1.7);
	float side=min(u.x+wav,1.0-u.x-wav);
	float border=1.0-smoothstep(0.010,0.015,side);
	float rule=smoothstep(0.012,0.015,side)*(1.0-smoothstep(0.015,0.018,side));
	vec3 paper=vec3(0.84,0.79,0.68);
	pigment=mix(pigment,paper,border*0.92);
	pigment=mix(pigment,vec3(0.16,0.13,0.11),rule*0.62);
	COLOR=vec4(clamp(pigment,vec3(0.0),vec3(1.0)),strength*0.88);
}
