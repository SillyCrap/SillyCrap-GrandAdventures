shader_type sky;
// Conventional downsampled CC0 Snowy Hillside HDR panorama, NOT neural.
// Explicit Blender Z-up equirectangular orientation, established by
// comparing held-out camera sky rays against the authorized source.
uniform sampler2D panorama : filter_linear, repeat_enable;
void sky(){
	vec3 d=normalize(EYEDIR);
	float u=fract(0.5+atan(d.z,d.x)/(2.0*PI));
	float v=clamp(acos(clamp(d.y,-1.0,1.0))/PI,0.5/512.0,1.0-0.5/512.0);
	COLOR=texture(panorama,vec2(u,v)).rgb*0.62;
}
