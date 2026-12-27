shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/neural_volume/common.gdshaderinc"
#include "res://shaders/neural_volume/reconstruct.gdshaderinc"
uniform sampler2D source_tex : filter_nearest, repeat_disable;
uniform bool vertical;
void fragment(){
    ivec2 p=ivec2(UV*vec2(120.0,180.0));
    float sum=0.0;
    for(int j=-5;j<=5;j++){
        ivec2 q=vertical?ivec2(p.x,reflect_idx(p.y+j,180)):ivec2(reflect_idx(p.x+j,120),p.y);
        float a=vertical?unpack_pair(texelFetch(source_tex,q,0).rgb,vec2(1.0)).x:coarse_at(source_tex,q).x;
        sum+=gauss_weight(j)*a;
    }
    COLOR=vec4(pack_pair(vec2(sum,0.0),vec2(1.0)),1.0);
}
