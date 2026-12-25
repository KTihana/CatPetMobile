shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The glow of a whole row of bulbs on the wall. The pools melt into one shape with three flat steps.
uniform vec4 spots[20];           // x, y, radius, unused
uniform vec3 tints[20];
uniform int count = 0; uniform float power = 1.0;
varying vec2 p;
void vertex() { p = VERTEX.xy; }
void fragment() {
	float s = 0.0; vec3 c = vec3(0.0);
	for (int i = 0; i < count; i++) { float d = length(p - spots[i].xy) / spots[i].z; float k = exp(-3.2 * d * d); s += k; c += tints[i] * k; }
	c /= max(s, 0.0001); s += 0.012 * sin(p.x * 9.0 + sin(p.y * 7.0)); float w = fwidth(s) * 0.8 + 0.0005;
	float k = 0.30 * smoothstep(0.10 - w, 0.10 + w, s) + 0.32 * smoothstep(0.34 - w, 0.34 + w, s) + 0.38 * smoothstep(0.72 - w, 0.72 + w, s);
	ALBEDO = c * k * power * (0.95 + 0.05 * sin(TIME * 1.7));
}
