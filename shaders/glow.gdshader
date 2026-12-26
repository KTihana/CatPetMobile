shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// The soft glow round a lamp that is on: always facing you, a little in front of the lamp, in three gentle steps.
uniform vec3 tint : source_color = vec3(1.0, 0.7, 0.3); uniform float size = 0.9; uniform float power = 0.4;
varying vec2 p;
void vertex() {
	p = VERTEX.xy * 2.0; vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float k = 1.0 - 0.22 / max(length(c), 0.5);
	VERTEX = (c + vec3(VERTEX.xy * size * 1.4, 0.0)) * k; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float d = length(p) + 0.018 * sin(atan(p.y, p.x) * 5.0 + 1.0); float w = 0.07;
	float k = 0.20 * smoothstep(1.0, 1.0 - w, d) + 0.26 * smoothstep(0.70, 0.70 - w, d) + 0.34 * smoothstep(0.42, 0.42 - w, d) + 0.20 * exp(-9.0 * d * d);
	ALBEDO = tint * k * power;
}
