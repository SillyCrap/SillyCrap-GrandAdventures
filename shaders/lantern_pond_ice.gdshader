shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec2 half_extent = vec2(2.1, 2.8);
global uniform float window_dusk;
varying vec2 pond_at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031,.11369,.13787));
	q += dot(q, q.yzx+23.33);
	return fract((q.x+q.y)*q.z);
}
float grit(vec2 p) {
	vec2 n=floor(p), t=fract(p);
	t=t*t*(3.0-2.0*t);
	return mix(mix(hash(n),hash(n+vec2(1,0)),t.x),
		mix(hash(n+vec2(0,1)),hash(n+1.0),t.x),t.y);
}
float cut(vec2 p, vec2 a, vec2 b) {
	vec2 d=b-a;
	return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.0,1.0));
}
float fractures(vec2 p) {
	float a=cut(p,vec2(-1.03,-.47),vec2(-.60,-.32));
	a=min(a,cut(p,vec2(-.60,-.32),vec2(-.26,-.37)));
	a=min(a,cut(p,vec2(-.26,-.37),vec2(.07,-.22)));
	a=min(a,cut(p,vec2(.07,-.22),vec2(.19,-.02)));
	a=min(a,cut(p,vec2(.19,-.02),vec2(.46,.10)));
	a=min(a,cut(p,vec2(.46,.10),vec2(.63,.37)));
	a=min(a,cut(p,vec2(.63,.37),vec2(.98,.48)));
	a=min(a,cut(p,vec2(-.26,-.37),vec2(-.12,-.65)));
	a=min(a,cut(p,vec2(-.12,-.65),vec2(-.18,-.91)));
	a=min(a,cut(p,vec2(-.60,-.32),vec2(-.73,-.03)));
	a=min(a,cut(p,vec2(-.73,-.03),vec2(-.61,.19)));
	a=min(a,cut(p,vec2(.19,-.02),vec2(-.18,.21)));
	a=min(a,cut(p,vec2(-.18,.21),vec2(-.36,.51)));
	a=min(a,cut(p,vec2(-.36,.51),vec2(-.77,.72)));
	a=min(a,cut(p,vec2(.46,.10),vec2(.67,-.13)));
	a=min(a,cut(p,vec2(.67,-.13),vec2(.95,-.24)));
	return a;
}
void vertex() { pond_at=VERTEX.xz; }
void fragment() {
	vec2 p=pond_at/half_extent;
	float edge=COLOR.r;
	float mist=grit(pond_at*3.8)+grit(pond_at*12.3)*.46;
	float pixel=max(length(dFdx(p)),length(dFdy(p)));
	vec3 sight=(INV_VIEW_MATRIX * vec4(VIEW,0.0)).xyz;
	// Near-vertical views see mottled dark water and sediment beneath
	// the frozen cap. The lower stratum shifts beneath the surface cracks.
	vec2 bottom=pond_at-sight.xz*.29/max(.46,abs(sight.y));
	float deep=grit(bottom*.85+vec2(3.5,-2.8))*.70+grit(bottom*3.6)*.30;
	vec3 liquid=mix(vec3(.029,.082,.109),vec3(.071,.174,.190),deep);
	liquid=mix(liquid,vec3(.117,.233,.249),smoothstep(.49,.86,edge)*.49);
	float ice_field=grit(pond_at*1.93+vec2(-4.0,1.0));
	float slate=smoothstep(.32,.77,ice_field);
	float white=(smoothstep(.66,1.02,edge+(mist-.74)*.136)
		+ smoothstep(.79,1.02,mist)*slate*.17);
	float rim=smoothstep(.865,.981,edge+(mist-.65)*.068);
	float cloud=clamp(white+rim*.53,0.0,1.0);
	vec2 q=p+(vec2(grit(p*15.7),grit(p*17.3+4.2))-.5)*.029;
	float crack=fractures(q);
	float line=1.0-smoothstep(.0016,.0049+pixel*.41,crack);
	line*=1.0-smoothstep(.009,.033,pixel);
	float inner=1.0-smoothstep(.005,.020,fractures(q-sight.xz*.015));
	float cloud_crack=1.0-smoothstep(.006,.033,crack);
	// Small air bubbles are captured under the cap, not moving droplets.
	vec2 grid=bottom*16.0;
	vec2 cell=floor(grid);
	vec2 dot_at=fract(grid)-(.23+vec2(hash(cell+3.1),hash(cell-4.3))*.54);
	float r=length(dot_at);
	float bubbles=(1.0-smoothstep(.056,.124,r))*smoothstep(.83,.985,hash(cell))
		*(1.0-smoothstep(.035,.14,max(length(dFdx(grid)),length(dFdy(grid)))));
	float sheen=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.65);
	vec3 blue_ice=mix(liquid,vec3(.31,.46,.56),.24*sheen+.077*slate+inner*.092);
	blue_ice+=vec3(.20,.30,.31)*bubbles*(1.0-cloud)*.43;
	blue_ice=mix(blue_ice,vec3(.32,.55,.64),cloud_crack*.21);
	blue_ice=mix(blue_ice,vec3(.52,.64,.72),line*(.36+mist*.12)*(1.0-rim*.6));
	vec3 powder=mix(vec3(.49,.59,.65),vec3(.79,.84,.87),mist*.62);
	vec3 tint=mix(blue_ice,powder,cloud);
	ALBEDO=tint*mix(vec3(1.0),vec3(.90,.94,1.04),window_dusk*.73);
	ROUGHNESS=mix(.17+slate*.085,.90,cloud);
	SPECULAR=mix(.57,.22,cloud);
}
