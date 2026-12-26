shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled;
// Thin amber glass: an inked rim, a warm tint, two streaks of shine.
#include "res://shaders/toon.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.36);
uniform float power = 1.0;
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float w = fwidth(f) + 0.001; float rim = 1.0 - smoothstep(0.30 - w, 0.30 + w, f); vec3 n = NORMAL;
	float sw = fwidth(n.x) + 0.001; float s = (1.0 - smoothstep(0.075 - sw, 0.075 + sw, abs(n.x + 0.58))) * step(-0.35, n.y) * step(n.y, 0.55); s = max(s, 0.8 * (1.0 - smoothstep(0.03 - sw, 0.03 + sw, abs(n.x + 0.36))) * step(0.0, n.y) * step(n.y, 0.45));
	ALBEDO = mix(mix(tint * mix(scene_tint, vec3(1.0), power), vec3(1.0), s), INK, rim); ALPHA = max(max(rim * 0.95, s * 0.90), mix(0.16, 0.34, power) + 0.25 * (1.0 - f));
}
