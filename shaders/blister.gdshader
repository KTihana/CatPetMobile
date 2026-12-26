shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Clear plastic: the bubble of a toy pack, half a capsule. A pen line on its edges, slanting streaks of shine, a breath of colour.
#include "res://shaders/toon.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.80, 0.93, 1.0, 1.0);
uniform float body = 0.04;                 // how much of the tint you see
uniform float streak = 9.0;                // streaks per metre of the model
uniform float round_ = 0.0;                // 1: a ball, inked by its outline; 0: a moulded box, inked along UV.y = 0 and 1
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float w = fwidth(f) + 0.001;
	float line = round_ > 0.5 ? 1.0 - smoothstep(0.20 - w, 0.20 + w, f) : 0.0;
	float e = fwidth(UV.y) + 0.0005; float rim = 0.0;
	if (round_ < 0.5) { line = 1.0 - smoothstep(0.05, 0.05 + e, UV.y); rim = 1.0 - smoothstep(0.012, 0.012 + e, abs(UV.y - 0.60)); }
	float q = at.x * 0.9 + at.y; float k = abs(fract(q * streak) - 0.5); float v = fwidth(q * streak) + 0.001;
	float s = 0.0;
	if (round_ < 0.5) { float a = fract(q * streak); float b = fract(q * streak + 0.28); s = max((1.0 - smoothstep(0.10 - v, 0.10 + v, abs(a - 0.5))), 0.8 * (1.0 - smoothstep(0.025 - v, 0.025 + v, abs(b - 0.5)))) * step(0.62, UV.y) * 0.26; }
	else { vec3 n = normalize(NORMAL); float r = length(n.xy), t = atan(n.y, n.x); s = (1.0 - smoothstep(0.05, 0.06, abs(r - 0.70))) * (1.0 - smoothstep(0.42, 0.46, abs(t - 2.3))) * 0.95; }
	vec3 c = mix(tint.rgb * scene_tint, vec3(1.0), max(s, rim)); ALBEDO = mix(c, INK, line);
	ALPHA = max(max(line * 0.95, max(s, rim * 0.55)), body + mix(0.16, 0.30, round_) * (1.0 - f) * (1.0 - body));
}
