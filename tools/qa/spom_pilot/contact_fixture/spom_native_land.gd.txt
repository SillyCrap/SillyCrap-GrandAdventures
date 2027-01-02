extends RefCounted
## Actual land_rock shader variant: retains the native terrain's texture array
## layers, normals, roughness, snow, climate, moss/lichen, tint and geometry.
## The rock/close alpha channels contain authored height (no synthetic map).
## Technique: silhouette POM, Amose05 CC0
## https://godotshaders.com/shader/improved-spom-with-outline-detection-and-self-shadowing/
const RELIEF := """
uniform int spom_quality=0;
uniform bool spom_silhouette=false;
uniform float spom_depth_m: hint_range(0.0,0.24)=0.14;
uniform float spom_ultra_depth_m: hint_range(0.0,0.30)=0.22;
uniform float spom_edge_limit: hint_range(0.0,0.60)=0.36;
uniform int spom_contact_steps: hint_range(0,3)=3;
uniform float spom_reference_plane: hint_range(0.0,1.0)=0.45;
uniform bool spom_shadow_enabled=false;
uniform int spom_shadow_steps: hint_range(1,8)=6;
uniform float spom_shadow_strength: hint_range(0.0,0.5)=0.34;
uniform float spom_shadow_bias: hint_range(0.0,0.15)=0.045;
uniform vec3 spom_key_light_world=vec3(0.0,1.0,0.0);
vec3 spom_light_vector(){return spom_key_light_world;}
float spom_sun_gate(){return step(.25,dot(spom_key_light_world,spom_key_light_world));}

// Sample exact layer zero of the existing close-rock height (alpha). The
// native shader's near detail coordinates are preserved; no extra texture.
float spom_native_height(highp vec3 p, vec3 w, highp vec3 dx, highp vec3 dy) {
    float h=0.0; float weight=0.0;
    if(w.x>0.04){h+=textureGrad(close,vec3(p.z,-p.y,0.0),vec2(dx.z,-dx.y),vec2(dy.z,-dy.y)).a*w.x; weight+=w.x;}
    if(w.y>0.04){h+=textureGrad(close,vec3(p.xz,0.0),dx.xz,dy.xz).a*w.y; weight+=w.y;}
    if(w.z>0.04){h+=textureGrad(close,vec3(p.x,-p.y,0.0),vec2(dx.x,-dx.y),vec2(dy.x,-dy.y)).a*w.z; weight+=w.z;}
    return h/max(weight,0.001);
}
highp vec3 spom_native_ray(highp vec3 p,vec3 w,vec3 n,vec3 v,float facing,float strength,
                          highp vec3 dx,highp vec3 dy,float height0,out float hit_depth) {
    // At steep view angles use more samples; the original UVs are world metres.
    int cap=spom_quality==2?20:10;
    int steps_count=int(mix(float(cap),5.0,facing));
    float inc=1.0/float(steps_count);
    bool stronger=spom_quality==2;
    float depth=stronger?spom_ultra_depth_m:spom_depth_m;
    vec3 travel=(v-n*facing)*(depth*1.15*strength/max(facing,stronger?0.22:0.26));
    // Bound texture travel at very shallow viewpoints; prevents large lateral
    // swimming while retaining a stronger moderate-grazing recession.
    if(stronger){
        float travel_len=length(travel);
        travel*=min(1.0,0.78/max(travel_len,0.0001));
        travel*=mix(0.73,1.0,smoothstep(0.025,0.12,facing));
    }
    highp vec3 entry=p+travel*(stronger?spom_reference_plane:0.);
    float prev=1.0-(stronger?spom_native_height(entry,w,dx,dy):height0);
    float hit=0.0;
    for(int i=1;i<=20;i++) {
        if(i>steps_count || prev<=0.0){break;}
        float d=float(i)*inc;
        float next=1.0-spom_native_height(entry-travel*d,w,dx,dy)-d;
        hit=d;
        if(next<=0.0){
            hit=d-inc+inc*clamp(prev/max(prev-next,0.0001),0.0,1.0);
            if(stronger&&spom_contact_steps>0){
                float lo=d-inc,hi=d;
                for(int j=0;j<3;j++){
                    if(j>=spom_contact_steps)break;
                    float mid=.5*(lo+hi);
                    float residual=1.-spom_native_height(entry-travel*mid,w,dx,dy)-mid;
                    if(residual>0.)lo=mid;else hi=mid;
                }
                hit=.5*(lo+hi);
            }
            break;
        }
        prev=next;
    }
    hit_depth=hit;
    return entry-travel*hit;
}
float spom_native_light_occlusion(highp vec3 point,vec3 w,vec3 n,float hit_depth,float strength,highp vec3 dx,highp vec3 dy){
    vec3 l=normalize(spom_light_vector());
    float facing=dot(n,l);
    if(facing<.12||hit_depth<.06)return 0.;
    vec3 lateral=(l-n*facing)*(spom_ultra_depth_m*1.15*strength/max(facing,.22));
    lateral*=min(1.,.78/max(length(lateral),.0001));
    float occ=0.;
    int count=clamp(spom_shadow_steps,1,8);
    for(int i=1;i<=8;i++){
        if(i>count)break;
        float f=float(i)/float(count);
        float rise=hit_depth*f;
        float ray_depth=hit_depth-rise;
        float surface_depth=1.-spom_native_height(point+lateral*rise,w,dx,dy);
        float block=smoothstep(spom_shadow_bias,spom_shadow_bias+.075,ray_depth-surface_depth);
        occ=max(occ,block*(1.-.45*f));
    }
    return occ;
}
"""
const NEAR_OLD := "if (near > 0.01) { vec4 c = wrapped(close, close_n, q * (kind > 0.9 ? 1.9 : 1.15), w, kind > 0.7 ? 1.0 : 0.0, lean2, more2); col *= mix(vec3(1.0), c.rgb * 2.0, near * 0.85); lean = lean * (1.0 - 0.3 * near) + lean2 * near * 0.85; high = mix(high, c.a, 0.6 * near); open_ *= mix(1.0, more2.y, near); rough = mix(rough, more2.x, near * 0.7); }"
const NEAR_NEW := """
    // Same baseline near layer, but ray-shift only the exposed stone's detail.
    // Keep height for the native snow, dirt, moss and lichen masks unshifted.
    highp vec3 spom_p=q*1.15;
    highp vec3 spom_dx=dFdx(spom_p),spom_dy=dFdy(spom_p);
    vec3 spom_view=normalize(CAMERA_POSITION_WORLD-at);
    float spom_facing=clamp(dot(n,spom_view),0.0,1.0);
    float curvature=length(fwidth(n))/max(length(fwidth(at)),0.001);
    float spom_strength=(1.0-smoothstep(9.0,24.0,distance(CAMERA_POSITION_WORLD,at)))*
        (1.0-smoothstep(0.020,0.065,far));
    bool spom_active=spom_quality>0 && kind<0.7 && own.y<2.0 && near>0.01 && spom_strength>0.005;
    float spom_base_height=1.0;
    float spom_contact_depth=0.;
    highp vec3 spom_contact_point=spom_p;
    if (near > 0.01) {
        highp vec3 stone_lookup=q*(kind>0.9?1.9:1.15);
        float original_h=0.0;
        if(spom_active){
            spom_base_height=spom_native_height(spom_p,w,spom_dx,spom_dy);
            original_h=spom_base_height;
            stone_lookup=spom_native_ray(spom_p,w,n,spom_view,spom_facing,spom_strength,spom_dx,spom_dy,original_h,spom_contact_depth);
            spom_contact_point=stone_lookup;
        }
        vec4 c=wrapped(close,close_n,stone_lookup,w,kind>0.7?1.0:0.0,lean2,more2);
        col*=mix(vec3(1.0),c.rgb*2.0,near*0.85);
        lean=lean*(1.0-0.3*near)+lean2*near*0.85;
        // Baseline masks still use original height rather than view-dependent height.
        high=mix(high,spom_active?original_h:c.a,0.6*near);
        open_*=mix(1.0,more2.y,near);
        rough=mix(rough,more2.x,near*0.7);
    }
"""
const EDGE_ANCHOR := "vec3 nn = normalize(n + lean * 0.95"
const CONTACT_INJECT := """
    // Preserve original snow/moss masks; sunlight is neutral at night,
    // under overcast, or when initialized outside the day-cycle authority.
    float spom_occ=0.;
    float spom_sun=spom_sun_gate();
    if(spom_active&&spom_quality==2&&spom_shadow_enabled&&white<.95&&moss<.8&&spom_sun>.005){
        spom_occ=spom_native_light_occlusion(spom_contact_point,w,n,spom_contact_depth,spom_strength,spom_dx,spom_dy)*spom_strength*(1.-white)*(1.-moss)*spom_sun;
    }
    AO=1.-spom_occ*spom_shadow_strength;
    AO_LIGHT_AFFECT=.30;
    """
const EDGE_INJECT := """
    // Explicitly approved closed decorative rock only. Restrict recession to
    // genuine geometric ridges (native UV.y), curved grazing silhouettes,
    // bare non-mossy faces. Do not cut snow, paths or interiors.
    if(spom_active && spom_silhouette && white<0.025 && moss<0.15){
        float grazing=1.0-smoothstep(0.035,0.21,spom_facing);
        float ridge=smoothstep(-0.03,0.36,edge);
        float curved=smoothstep(0.10,0.75,curvature);
        float edge_limit=spom_quality==2?min(spom_edge_limit*1.30,0.48):spom_edge_limit;
        float threshold=edge_limit*grazing*ridge*curved*spom_strength;
        if(spom_base_height<threshold){discard;}
    }
    """
static func quality_policy(texture_quality: int, renderer: String, handheld: bool, material_light: bool=false) -> int:
    if renderer!="forward_plus" or handheld or material_light:
        return 0
    return clampi(texture_quality,0,2)

static var _native_shaders := {}
static var _native_mutex := Mutex.new()

static func build_shader(base:Shader,silhouette:bool,global_quality:bool)->Shader:
    if base==null:return null
    var src:=base.code
    if src.count("void fragment() {")!=1 or src.count(NEAR_OLD)!=1 or src.count(EDGE_ANCHOR)!=1:return null
    var sh:=Shader.new()
    var variant=src.replace("void fragment() {",RELIEF+"\nvoid fragment() {").replace(NEAR_OLD,NEAR_NEW)
    variant=variant.replace(EDGE_ANCHOR,CONTACT_INJECT+(EDGE_INJECT if silhouette else "")+EDGE_ANCHOR)
    if global_quality:
        variant=variant.replace("spom_quality","stiffles_spom_quality").replace("uniform int stiffles_spom_quality=0;","global uniform int stiffles_spom_quality;")
        variant=variant.replace("uniform vec3 spom_key_light_world=vec3(0.0,1.0,0.0);","global uniform vec4 alpine_cloud_sun_weather;")
        variant=variant.replace("vec3 spom_light_vector(){return spom_key_light_world;}","vec3 spom_light_vector(){return alpine_cloud_sun_weather.xyz;}")
        variant=variant.replace("float spom_sun_gate(){return step(.25,dot(spom_key_light_world,spom_key_light_world));}","float spom_sun_gate(){vec3 d=alpine_cloud_sun_weather.xyz;return step(.25,dot(d,d))*smoothstep(.10,.28,d.y)*(1.-smoothstep(.55,.95,alpine_cloud_sun_weather.w));}")
    sh.code=variant
    return sh

static func _shared_shader(base:Shader,silhouette:bool,global_quality:bool)->Shader:
    var key:="%s:%s:%s"%[base.get_instance_id(),silhouette,global_quality]
    _native_mutex.lock()
    var existing=_native_shaders.get(key)
    _native_mutex.unlock()
    if existing is Shader:return existing
    var created:=build_shader(base,silhouette,global_quality)
    if created==null:return null
    _native_mutex.lock()
    if not _native_shaders.has(key):_native_shaders[key]=created
    var result:Shader=_native_shaders[key]
    _native_mutex.unlock()
    return result

static func make_variant(base: ShaderMaterial, quality: int, silhouette: bool, global_quality:bool=false) -> ShaderMaterial:
    if base==null or base.shader==null or quality<=0:
        return base
    var shader:=_shared_shader(base.shader,silhouette,global_quality)
    if shader==null:return base
    var result:=base.duplicate() as ShaderMaterial
    result.shader=shader
    for property in base.shader.get_shader_uniform_list():
        result.set_shader_parameter(property.name,base.get_shader_parameter(property.name))
    if not global_quality: result.set_shader_parameter("spom_quality",clampi(quality,1,2))
    result.set_shader_parameter("spom_depth_m",0.14)
    result.set_shader_parameter("spom_ultra_depth_m",0.22)
    result.set_shader_parameter("spom_edge_limit",0.36)
    result.set_shader_parameter("spom_silhouette",silhouette)
    result.set_shader_parameter("spom_contact_steps",3)
    result.set_shader_parameter("spom_reference_plane",.45)
    result.set_shader_parameter("spom_shadow_steps",6)
    result.set_shader_parameter("spom_shadow_bias",.045)
    result.set_shader_parameter("spom_shadow_strength",.34)
    result.set_shader_parameter("spom_shadow_enabled",global_quality)
    return result
