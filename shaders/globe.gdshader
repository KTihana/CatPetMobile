shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled;
// Clear glass ball: only an ink rim, a tint and two streaks of shine.
#include "res://shaders/toon.gdshaderinc"
varying vec3 vn;
void vertex() { vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	vec3 n = normalize(vn); float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float w = fwidth(f) + 0.001; float rim = 1.0 - smoothstep(0.24 - w, 0.24 + w, f);
	float r = length(n.xy), a = atan(n.y, n.x); float s = (1.0 - smoothstep(0.050, 0.060, abs(r - 0.74))) * (1.0 - smoothstep(0.42, 0.46, abs(a - 2.35))); s = max(s, (1.0 - smoothstep(0.040, 0.050, abs(r - 0.74))) * (1.0 - smoothstep(0.08, 0.11, abs(a - 1.66)))); s = max(s, 0.5 * (1.0 - smoothstep(0.025, 0.035, abs(r - 0.76))) * (1.0 - smoothstep(0.30, 0.34, abs(a + 0.80))));
	ALBEDO = mix(mix(vec3(0.62, 0.82, 1.0) * scene_tint, vec3(1.0), s), INK, rim); ALPHA = max(max(rim * 0.96, s * 0.95), 0.10 + 0.22 * (1.0 - f));
}
