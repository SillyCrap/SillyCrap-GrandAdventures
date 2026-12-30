shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;

uniform sampler2D atlas : source_color,filter_linear_mipmap,repeat_disable;
uniform int frame_index : hint_range(0,3) = 0;
uniform float ground_offset = 0.0;
uniform vec3 footing_normal = vec3(0.,1.,0.);
uniform vec3 footing_shift = vec3(0.);
varying flat float sector;

void vertex() {
    vec3 actor_at = MODEL_MATRIX[3].xyz + footing_shift;
    vec3 heading = MODEL_MATRIX[2].xyz;
    heading.y = 0.0;
    heading = normalize(heading);
    vec3 toward = INV_VIEW_MATRIX[3].xyz - actor_at;
    if (abs(PROJECTION_MATRIX[3][3] - 1.0) < 0.001) {
        toward = INV_VIEW_MATRIX[2].xyz;
    }
    toward.y = 0.0;
    if(length(toward) < 0.0001) {
        toward = INV_VIEW_MATRIX[2].xyz;
        toward.y = 0.0;
    }
    if (length(toward) < 0.0001) { toward = vec3(0.0,0.0,1.0); }
    toward = normalize(toward);
    vec3 right = normalize(cross(vec3(0.0,1.0,0.0),toward));
    // Per-camera calculation: opposite split viewports can see different rows
    // of the same world actor at exactly the same run-cycle time.
    float angle = atan(-dot(heading,right),dot(heading,toward));
    sector = mod(floor(angle / (PI * 0.25) + 0.5) + 8.0,8.0);
    // Fit the drawing's horizontal axis to the authentic slope in each view.
    // Keep the cylindrical billboard normal, so the front/back rows and
    // physical camera direction remain stable when a player orbits it.
    float rise = clamp(-dot(footing_normal,right)/max(.86,footing_normal.y),-.58,.58);
    right = normalize(right + vec3(0.,rise,0.));
    vec3 up = normalize(cross(toward,right));
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.0),vec4(up,0.0),vec4(toward,0.0),vec4(actor_at+up*ground_offset,1.0));
}

void fragment() {
    vec2 cell = vec2(float(frame_index),sector);
    vec2 safe_uv = clamp(UV, vec2(0.0015,0.0019), vec2(0.9985,0.9981));
    vec4 color = texture(atlas,(cell+safe_uv)/vec2(4.0,8.0));
    ALBEDO = color.rgb;
    ALPHA = color.a;
    ALPHA_SCISSOR_THRESHOLD = 0.20;
}
