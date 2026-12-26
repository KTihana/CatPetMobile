shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Light hanging in the air, with specks of dust drifting through it.
#include "res://shaders/toon.gdshaderinc"
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float edge = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	float a = edge * smoothstep(1.0, 0.35, UV.y) * smoothstep(0.0, 0.05, UV.y);
	vec2 g = UV * vec2(9.0, 22.0) + vec2(sin(TIME * 0.21 + UV.y * 5.0) * 0.5, TIME * -0.16); vec2 i = floor(g), f = fract(g) - 0.5;
	vec2 o = vec2(h1(i), h1(i + 7.0)) * 0.7 - 0.35; float r = 0.05 + 0.05 * h1(i + 3.0);
	float d = (1.0 - smoothstep(r * 0.6, r, length((f - o) * vec2(1.0, 0.8)))) * step(0.72, h1(i + 11.0)) * (0.5 + 0.5 * sin(TIME * 1.3 + h1(i) * 20.0));
	ALBEDO = toon_beam * moon_rest() * mix(0.45, 0.80, smoothstep(0.55, 0.95, toon_light.r)) * (0.30 * a * (0.8 + 0.2 * sin(UV.x * 34.0)) + 0.55 * d * edge * (1.0 - UV.y));
}
