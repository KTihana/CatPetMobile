shader_type spatial;
// Painted bath water you can see through: drifting ink-light rings over a clear blue.
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D paint : source_color, filter_linear_mipmap;
global uniform vec3 toon_light;
uniform float clear = 0.62;
varying vec3 wp;
void vertex() { VERTEX.y += 0.006 * sin(TIME * 2.1 + VERTEX.x * 9.0) + 0.005 * sin(TIME * 1.7 + VERTEX.z * 11.0); wp = VERTEX; }
void fragment() {
	vec3 c = texture(paint, UV).rgb;
	float r = sin(wp.x * 14.0 + sin(wp.z * 9.0 + TIME) * 1.6 + TIME * 0.8) * sin(wp.z * 16.0 + sin(wp.x * 7.0 - TIME * 0.7) * 1.4);
	c = mix(c, vec3(0.93, 0.99, 1.0), smoothstep(0.80, 0.86, r));
	ALBEDO = c * clamp(toon_light, vec3(0.4), vec3(1.1));
	ALPHA = clear;
}
