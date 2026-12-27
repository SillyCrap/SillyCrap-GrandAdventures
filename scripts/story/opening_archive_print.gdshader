shader_type canvas_item;
render_mode unshaded;

// A printed engraving from the real animated archive image, not a replacement
// animation. Stable screen-space ink dots, contour lines and warm paper.
uniform float panel_inset : hint_range(0.0, 0.12) = 0.035;
uniform float tear : hint_range(0.0, 1.0) = 0.0;
uniform float change_ink : hint_range(0.0, 1.0) = 0.0;
uniform vec2 panel_aspect = vec2(800.0, 450.0);
float luma(vec3 rgb) { return dot(rgb, vec3(0.2126, 0.7152, 0.0722)); }
void fragment() {
    vec2 uv = UV;
    vec3 paper = vec3(0.94, 0.88, 0.73);
    vec3 ink = mix(vec3(0.105, 0.135, 0.137), vec3(0.16, 0.08, 0.15), change_ink);
    vec3 mid = mix(vec3(0.68, 0.51, 0.34), vec3(0.48, 0.31, 0.41), change_ink);
    vec2 p = TEXTURE_PIXEL_SIZE * 1.25;
    vec3 raw = texture(TEXTURE, uv).rgb;
    float y = luma(raw);
    float edge = max(abs(luma(texture(TEXTURE, uv + vec2(p.x, 0.0)).rgb) - luma(texture(TEXTURE, uv - vec2(p.x, 0.0)).rgb)),
                     abs(luma(texture(TEXTURE, uv + vec2(0.0, p.y)).rgb) - luma(texture(TEXTURE, uv - vec2(0.0, p.y)).rgb)));
    float tone = smoothstep(0.08, 0.88, sqrt(max(0.0,y)));
    float band = floor(tone * 6.99) / 6.0;
    vec3 printed = band < 0.5 ? mix(ink, mid, band * 2.0) : mix(mid, paper, (band - 0.5) * 2.0);
    // Retain a little of the photographed colour for recognisable coat/gear.
    printed = mix(printed, raw * 0.62 + paper * 0.27, 0.15);
    vec2 coord = uv * panel_aspect;
    vec2 grid = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * coord;
    float dot_distance = length(fract(grid / 5.5) - 0.5);
    float radius = mix(0.08, 0.35, 1.0 - tone);
    float dots = 1.0 - smoothstep(radius - 0.085, radius + 0.085, dot_distance);
    printed = mix(printed, ink, dots * 0.46 * sin(tone * 3.14159265));
    printed = mix(printed, ink, smoothstep(0.075, 0.28, edge) * 0.73);
    float grain = fract(sin(dot(floor(coord), vec2(27.619, 13.427))) * 9371.13) - 0.5;
    printed += grain * 0.035;
    float edge_dist = min(min(uv.x, 1.0-uv.x), min(uv.y, 1.0-uv.y));
    if (edge_dist < panel_inset) {
        printed = paper + grain * 0.045;
    } else if (edge_dist < panel_inset + 0.0045) {
        printed = ink;
    }
    float jag = abs(fract(uv.y * 11.0) - 0.5) * 0.10 + sin(uv.y * 47.0) * 0.015;
    float torn = tear > 0.0 ? step(tear * 1.12 - jag, uv.x) : 1.0;
    if (tear > 0.0 && abs(uv.x - (tear * 1.12 - jag)) < 0.012) printed = paper;
    COLOR = vec4(printed, torn);
}
