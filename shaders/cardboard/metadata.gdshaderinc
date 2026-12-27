// g0: inputs 162, outputs 128, weight groups 41, bias 41
// g1: inputs 128, outputs 128, weight groups 32, bias 32
// g2: inputs 128, outputs 96, weight groups 32, bias 32
// g3: inputs 96, outputs 34, weight groups 24, bias 24
// c0: inputs 41, outputs 96, weight groups 11, bias 11
// c1: inputs 96, outputs 96, weight groups 24, bias 24
// c2: inputs 96, outputs 3, weight groups 24, bias 24
vec3 box_min(int k) {
    if(k==0)return vec3(-0.965000093,-0.4125561416,-0.1819768399);
    if(k==1)return vec3(0.1599999815,-0.3938298821,-0.05376631394);
    return vec3(-1.718823314,0.09406074136,-0.0380371809);
}
vec3 box_max(int k) {
    if(k==0)return vec3(0.1620703489,0.6533607244,1.025634646);
    if(k==1)return vec3(1.937719584,1.346407771,0.3799544871);
    return vec3(-0.5794621706,1.401390076,2.132751226);
}
vec3 photo_center(int k) {
    if(k==0)return vec3(-0.4000000358,0.1000000089,0.4697548449);
    if(k==1)return vec3(1.049999952,0.4799999595,0.1656637639);
    return vec3(-1.149999976,0.75,1.050000072);
}
vec3 photo_dir(int k) {
    if(k==0)return vec3(-0.6028224826,-0.7367830276,0.3061955273);
    if(k==1)return vec3(-0.6028224826,-0.7367830276,0.3061955273);
    return vec3(-0.6028224826,-0.7367830276,0.3061955273);
}
float photo_scale(int k) {
    if(k==0)return 1.917613029;
    if(k==1)return 2.678136826;
    return 2.97364378;
}
vec4 photo_crop(int k) {
    if(k==0)return vec4(0.1015625,0.1276041667,0.8958333333,0.8697916667);
    if(k==1)return vec4(0.03385416667,0.28125,0.9635416667,0.7161458333);
    return vec4(0.203125,0.0546875,0.7942708333,0.9427083333);
}
