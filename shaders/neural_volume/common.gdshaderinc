const float DENS_SCALE = 8.0;
const float OPTICAL_SCALE = 16.0;
vec3 pack_pair(vec2 v, vec2 scale_v) {
    ivec2 q = ivec2(floor(clamp(v / scale_v, vec2(0.0), vec2(1.0)) * 4095.0 + 0.5));
    return vec3(float(q.x / 16), float((q.x % 16)*16 + q.y / 256), float(q.y % 256)) / 255.0;
}
vec2 unpack_pair(vec3 c, vec2 scale_v) {
    ivec3 b = ivec3(floor(c * 255.0 + 0.5));
    return vec2(float(b.x*16 + b.y/16), float((b.y%16)*256 + b.z)) / 4095.0 * scale_v;
}
ivec2 atlas_xy(ivec3 p, ivec3 grid, int tiles) {
    return ivec2(p.x + (p.z % tiles)*grid.x, p.y + (p.z / tiles)*grid.y);
}
ivec3 volume_xyz(ivec2 p, ivec3 grid, int tiles) {
    return ivec3(p.x % grid.x, p.y % grid.y, (p.y/grid.y)*tiles + p.x/grid.x);
}
float field_noise(sampler3D tex, vec3 p, float frequency, float off) {
    vec3 q=p*frequency+off*vec3(7.43,13.17,19.23);
    // Array is [x,y,z]; Texture3D axes are [z,y,x]. Texel centers and
    // wrap exactly match scipy.ndimage.map_coordinates grid-wrap order 1.
    return texture(tex, (q.zyx+0.5)/64.0).r;
}
float density_field(sampler3D tex, vec3 xyz, float t, float wind, float angle, float seed, bool detail) {
    float x=xyz.x,y=xyz.y,z=xyz.z;
    float cx=cos(angle)*x+sin(angle)*z;
    float cz=-sin(angle)*x+cos(angle)*z;
    float bend=wind*y*.36+.12*sin(1.8*y-.9*t+seed)*smoothstep(0.0,.7,y);
    float cz0=.15*sin(y*1.43-t*.71+seed)*smoothstep(.1,1.1,y);
    float radius=.055+.19*y+.052*sin(y*3.9-t*1.8+seed)*smoothstep(.05,1.5,y);
    float qx=(cx-bend)*1.21, qz=cz-cz0, ny=y-.53*t;
    float wx=field_noise(tex,vec3(cx-wind*t*.18,ny,cz),1.45,seed);
    float wz=field_noise(tex,vec3(cx,ny,cz-wind*t*.13),1.45,seed+2.0);
    float warp=.12+.055*y;
    qx+=wx*warp*smoothstep(.08,.55,y);
    qz+=wz*warp*smoothstep(.08,.55,y);
    float radial=(qx*qx+qz*qz)/(radius*radius);
    float n1=field_noise(tex,vec3(cx-wind*t*.13,ny,cz),2.8,seed+4.0);
    float n2=field_noise(tex,vec3(cx-wind*t*.13,ny,cz),5.7,seed+6.0);
    float n3=detail?field_noise(tex,vec3(cx-wind*t*.13,ny,cz),11.5,seed+7.0):0.0;
    float n4=detail?field_noise(tex,vec3(cx-wind*t*.13,ny,cz),22.7,seed+5.0):0.0;
    float density=exp(-radial*1.32)*pow(max(.92+n1*.94+n2*.55+n3*.31+n4*.17-.30,0.0),1.6);
    density*=(1.0-.80*smoothstep(2.20,3.65,y))*(1.1+.26*sin(y*8.4-t*4.03+seed))*2.0;
    return density;
}
