shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A comet's ribbon: flat bands of light between two brush-ink edges, thinning to a dry tail.
uniform vec3 col_a : source_color = vec3(1.0, 0.93, 0.62);
uniform vec3 col_b : source_color = vec3(0.96, 0.52, 0.66);
uniform vec3 col_c : source_color = vec3(0.48, 0.40, 0.86);
void fragment() {
	float v = abs(UV.y - 0.5) * 2.0, u = UV.x;
	float n = sin(u * 60.0 - TIME * 26.0) * 0.05 + sin(u * 23.0 - TIME * 17.0) * 0.07;
	if (u > 0.72 + 0.26 * fract(sin(floor(UV.y * 9.0) * 71.3) * 43.7)) discard;
	vec3 c = u + n < 0.30 ? col_a : u + n < 0.62 ? col_b : col_c;
	c = mix(c, vec3(1.0), step(v, 0.30 + n) * step(u, 0.55) * 0.75);
	ALBEDO = mix(c, vec3(0.055, 0.039, 0.078), step(0.80 - n * 0.6, v));
}
