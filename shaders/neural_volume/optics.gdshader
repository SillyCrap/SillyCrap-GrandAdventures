shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/neural_volume/common.gdshaderinc"
uniform sampler2D density_tex : filter_nearest, repeat_disable;
uniform ivec3 grid;
uniform int tiles;
void fragment(){
    ivec2 p=ivec2(UV*vec2(float(grid.x),float(grid.y*2)));
    int layer=p.y/grid.y;
    p.y=p.y%grid.y;
    float ds=2.36/float(grid.z);
    float opacity=0.0,sun=0.0,depth=0.0,trans=1.0;
    for(int i=0;i<64;i++){
        if(i>=grid.z)break;
        vec2 rho=unpack_pair(texelFetch(density_tex,atlas_xy(ivec3(p,i),grid,tiles),0).rgb,vec2(DENS_SCALE,OPTICAL_SCALE));
        float ext=rho.x*ds*1.52;
        float atten=exp(-ext);
        float weight=trans*(1.0-atten);
        trans*=atten;
        opacity+=weight;
        sun+=weight*exp(-rho.y);
        depth+=weight*(-1.0+2.0*float(i)/float(grid.z-1));
    }
    depth/=max(opacity,.01);
    vec2 result=layer==0?vec2(opacity,sun):vec2((depth+1.0)*.5,0.0);
    COLOR=vec4(pack_pair(result,vec2(1.0)),1.0);
}
