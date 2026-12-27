shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/neural_volume/common.gdshaderinc"
uniform sampler2D last_tex : filter_nearest, repeat_disable;
uniform ivec3 grid;
uniform int tiles;
uniform int step_size;
uniform int light_side;
void fragment() {
    ivec2 p=ivec2(UV*vec2(float(grid.x*tiles),float(grid.y*((grid.z+tiles-1)/tiles))));
    ivec3 i=volume_xyz(p,grid,tiles);
    vec2 val=unpack_pair(texelFetch(last_tex,p,0).rgb,vec2(DENS_SCALE,OPTICAL_SCALE));
    int nx=i.x-step_size*light_side;
    if(nx>=0 && nx<grid.x) {
        ivec2 q=atlas_xy(ivec3(nx,i.y,i.z),grid,tiles);
        val.y+=unpack_pair(texelFetch(last_tex,q,0).rgb,vec2(DENS_SCALE,OPTICAL_SCALE)).y;
    }
    COLOR=vec4(pack_pair(val,vec2(DENS_SCALE,OPTICAL_SCALE)),1.0);
}
