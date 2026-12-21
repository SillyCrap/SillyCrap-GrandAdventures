shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;

// Permanent core. Vapor can roll across it, but there can be no window
// through to the skyline under the turtle, even when clouds are moving.
uniform vec2 radii = vec2(107.0,89.0);
uniform float core = .71;
uniform vec3 air : source_color = vec3(.72,.80,.87);
uniform vec3 sunward = vec3(-.53,.72,-.44);
varying vec2 bank_local;
varying vec3 world;

float cloud_hash(vec2 p) {
	p=fract(p*vec2(.1031,.11369));
	p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x);
}

float cloud_noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(cloud_hash(i),cloud_hash(i+vec2(1.0,0.0)),f.x),
		mix(cloud_hash(i+vec2(0.0,1.0)),cloud_hash(i+1.0),f.x),f.y);
}

float cloud_billows(vec2 p) {
	return cloud_noise(p)*.59+cloud_noise(p*2.04+6.24)*.26+
		cloud_noise(p*4.17+2.42)*.15;
}

void vertex() {
	bank_local=VERTEX.xz/radii;
	vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	vec2 scale=at.xz*vec2(.068,.081);
	float rounds=cloud_noise(scale)*.69+cloud_noise(scale*.53)*.31;
	float r=length(bank_local);
	// The corrugation catches light as hills, not as a circular flat plate.
	// Its core only moves in color, so the footing cannot sink on a gust.
	VERTEX.y+=(rounds-.48)*5.9-11.3*smoothstep(.51,1.08,r);
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	float r=length(bank_local);
	vec2 p=world.xz*vec2(.058,.076)+vec2(.027,.019)*TIME;
	vec2 warp=vec2(cloud_noise(p*.62-1.4),cloud_noise(p*.61+6.7));
	vec2 q=p+warp*.91;
	float mound=cloud_billows(q);
	float wash=cloud_billows(q*.59+vec2(4.0,-9.2));
	float fringe=(mound-.5)*.19*smoothstep(core,.91,r);
	float opacity=1.0-smoothstep(core,1.07,r+fringe);
	if (opacity<.006) { discard; }
	vec2 key=normalize(sunward.xz+vec2(.0001))*mix(.37,.53,sunward.y);
	float relief=cloud_billows(q-key)-cloud_billows(q+key);
	float top=clamp(.55+relief*1.77+(wash-.5)*.36,0.0,1.0);
	vec3 hollow=mix(vec3(.34,.45,.57),air,.54);
	vec3 bright=mix(vec3(.74,.80,.87),air,.43);
	ALBEDO=mix(hollow,bright,smoothstep(.10,.92,top));
	ALPHA=opacity;
}
