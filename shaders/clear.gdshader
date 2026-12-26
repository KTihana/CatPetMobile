shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A flat pane of clear glass with an inked edge.
#include "res://shaders/toon.gdshaderinc"
uniform vec2 dim = vec2(0.3, 0.3);
uniform vec3 tint : source_color = vec3(0.80, 0.76, 1.0);
void fragment() {
	vec2 p = UV * dim; vec2 b = min(p, dim - p); float e = min(b.x, b.y); float w = fwidth(e) + 0.00005; float s = p.x + p.y * 0.6; float sw = fwidth(s) + 0.00005; float n = dim.x + dim.y * 0.6;
	float st = max(1.0 - smoothstep(0.018 - sw, 0.018 + sw, abs(s - n * 0.42)), 1.0 - smoothstep(0.005 - sw, 0.005 + sw, abs(s - n * 0.42 - 0.034))); float ln = 1.0 - smoothstep(0.0022 - w, 0.0022 + w, e); float hi = 1.0 - smoothstep(0.0050 - w, 0.0050 + w, e);
	ALBEDO = mix(mix(mix(tint * scene_tint, vec3(1.0), st), vec3(0.95, 0.92, 1.0), hi), INK, ln); ALPHA = max(max(0.10, st * 0.30), max(hi * 0.65, ln * 0.95));
}
