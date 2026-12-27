shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/neural_volume/common.gdshaderinc"
#include "res://shaders/neural_volume/reconstruct.gdshaderinc"
uniform sampler2D optical_tex : filter_nearest, repeat_disable;
uniform bool honey;
void fragment() {
    ivec2 p=clamp(ivec2(UV*vec2(120.0,180.0)),ivec2(0),ivec2(119,179));
    vec2 a=unpack_pair(texelFetch(optical_tex,p,0).rgb,vec2(1.0));
    COLOR=vec4(smoke_rgb(a,vec2(p),honey),1.0);
}
