shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
// Comic burst of light (kind 0) or a ring of starlit dust on the ground (kind 1). k runs 0 to 1.
uniform float k = 0.0;
uniform int kind = 0;
uniform float turn = 0.0;
uniform vec3 col : source_color = vec3(1.0, 0.90, 0.48);
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), a = atan(p.y, p.x) + turn; float al;
	vec3 c;
	if (kind == 0) {
		float sp = abs(fract(a / 6.28318 * 11.0) - 0.5) * 2.0; float wob = 0.10 * sin(floor(a / 6.28318 * 11.0) * 2.7);
		float e = (0.34 + (0.52 + wob) * pow(sp, 1.7)) * smoothstep(0.0, 0.25, k); float in_ = smoothstep(0.35, 1.0, k) * 1.05;
		al = step(r, e) * step(in_ * e, r); c = r > e - 0.040 || r < in_ * e + 0.02 * step(0.36, k) ? vec3(0.055, 0.039, 0.078) : r < e * 0.62 ? vec3(1.0) : col;
	} else {
		float e = 0.20 + 0.75 * (1.0 - pow(1.0 - k, 3.0)); float w = 0.20 * (1.0 - k) + 0.015; float b = 0.035 * sin(a * 17.0) + 0.02 * sin(a * 31.0 + 1.0);
		float d = abs(r - e - b) - w; al = step(d, 0.0) * step(k, 0.97); c = d > -0.022 ? vec3(0.055, 0.039, 0.078) : d > -w * 0.55 ? col : vec3(1.0, 0.97, 0.86);
	}
	if (al < 0.5) discard;
	ALBEDO = c;
}
