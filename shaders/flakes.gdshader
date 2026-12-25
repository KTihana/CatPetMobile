shader_type spatial;
render_mode unshaded, shadows_disabled;
// Snow that lives inside a ball: every flake's path is squeezed to fit the ball at its own height.
#include "res://shaders/toon.gdshaderinc"
uniform float ball = 0.105; uniform vec3 mid = vec3(0.0, 0.155, 0.0); uniform float ground = 0.075; uniform float storm = 0.0;
void vertex() {
	vec4 c = INSTANCE_CUSTOM; float lo = ground - mid.y + 0.004, hi = ball * 0.90; float y = lo + mod(c.y * (hi - lo) - TIME * (0.010 + 0.010 * c.w) * (1.0 + storm * 6.0), hi - lo);
	float R = sqrt(max(ball * ball * 0.84 - y * y, 0.0)); float a = c.x * 6.2832 + TIME * (0.25 + 0.4 * c.z) * (1.0 + storm * 5.0); float r = R * sqrt(c.z) * (0.92 + 0.08 * sin(TIME + c.w * 9.0));
	VERTEX = VERTEX * (0.7 + 0.6 * c.w) + mid + vec3(cos(a) * r, y, sin(a) * r);
}
void fragment() { ALBEDO = vec3(1.0) * mix(vec3(1.0), scene_tint, 0.5); }
