shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/neural_volume/common.gdshaderinc"
uniform sampler3D noise_tex : filter_linear, repeat_enable;
uniform ivec3 grid;
uniform int tiles;
uniform float t;
uniform float wind;
uniform float angle;
uniform float seed;
uniform bool detail;
void fragment() {
    ivec2 p=ivec2(UV*vec2(float(grid.x*tiles),float(grid.y*((grid.z+tiles-1)/tiles))));
    ivec3 i=volume_xyz(p,grid,tiles);
    if(i.z>=grid.z){COLOR=vec4(0.0,0.0,0.0,1.0);}
    else {
        vec3 q=vec3(-1.22+2.44*float(i.x)/float(grid.x-1),3.65-3.625*float(i.y)/float(grid.y-1),-1.18+2.36*float(i.z)/float(grid.z-1));
        float rho=density_field(noise_tex,q,t,wind,angle,seed,detail);
        COLOR=vec4(pack_pair(vec2(rho,rho*(2.44/float(grid.x))*1.12),vec2(DENS_SCALE,OPTICAL_SCALE)),1.0);
    }
}
