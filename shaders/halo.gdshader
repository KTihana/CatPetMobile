shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The glow of a whole row of bulbs on the wall. The pools melt into one shape with a soft edge.
uniform vec4 spots[20];           // x, y, radius, unused
uniform vec3 tints[20];
uniform int count = 0; uniform float power = 1.0; uniform float right = 99.0;      // where the wall ends (balcony)
varying vec2 p;
void vertex() { p = VERTEX.xy; }
void fragment() {
	float s = 0.0; vec3 c = vec3(0.0);
	for (int i = 0; i < count; i++) { float d = length(p - spots[i].xy) / spots[i].z; float k = exp(-3.2 * d * d); s += k; c += tints[i] * k; }
	if (p.x > right) discard;
	c /= max(s, 0.0001); s += 0.02 * sin(p.x * 9.0 + sin(p.y * 7.0)) * min(s, 1.0);
	float k = 1.0 - exp(-1.35 * max(s, 0.0)); k = k * k * (1.6 - 0.6 * k);
	k += (fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.018 * smoothstep(0.0, 0.05, k);      // a grain, so the dark steps of the screen do not show
	ALBEDO = c * k * power * (0.95 + 0.05 * sin(TIME * 1.7));
}
