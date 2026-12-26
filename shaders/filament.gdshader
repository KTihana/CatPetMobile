shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
// The hot wire of an old bulb: drawn on a small card that always faces you, with a stepped glow round it.
#include "res://shaders/toon.gdshaderinc"
uniform float power = 1.0;
uniform vec3 hot : source_color = vec3(1.0, 0.86, 0.45);
uniform vec3 warm : source_color = vec3(1.0, 0.50, 0.14);
varying float turn;
void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz)); vec3 c = MODEL_MATRIX[3].xyz; vec3 f = CAMERA_POSITION_WORLD - c; f.y = 0.0; f = normalize(f + vec3(0.00001)); vec3 r = vec3(f.z, 0.0, -f.x); vec3 up = MODEL_MATRIX[1].xyz / sc;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(r * sc.x, 0.0), vec4(up * sc.x, 0.0), vec4(f * sc.x, 0.0), vec4(c, 1.0));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.0, -1.45); float w = length(fwidth(p)) * 0.7;
	float d = 9.0; float y = clamp(p.y, -0.42, 0.36);                 // five tall loops of wire
	float x = 0.25 * asin(sin((y + 0.42) * TAU * 3.2)) / 1.5708; d = min(d, length(vec2(p.x - x, p.y - y)) * 0.62); d = min(d, max(abs(p.x) - 0.006, abs(p.y - 0.52) - 0.17));
	float g = length(p * vec2(1.25, 0.95)); float on = power * (0.96 + 0.04 * sin(TIME * 7.0) * sin(TIME * 3.1));
	float wire = 1.0 - smoothstep(0.022 - w, 0.022 + w, d); float halo = 1.0 - smoothstep(0.075 - w, 0.075 + w, d);
	float a = (0.40 * (1.0 - smoothstep(0.42 - w, 0.42 + w, g)) + 0.30 * (1.0 - smoothstep(0.56 - w, 0.56 + w, g))) * on;
	vec3 c = mix(warm, hot, halo * 0.8); a = mix(a, max(a, 0.85 * on), halo); c = mix(c, mix(INK * 3.0, vec3(1.0, 0.97, 0.80), on), wire); ALBEDO = c; ALPHA = max(a, wire * 0.95);
}
