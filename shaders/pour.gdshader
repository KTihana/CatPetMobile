shader_type spatial;
// Poured water, milk or cocoa: one ink-edged rope of paint with light bands running down it. UV.x round it, UV.y metres fallen.
render_mode unshaded, cull_back;
uniform vec3 col : source_color = vec3(0.42, 0.75, 0.90);
uniform vec3 hi : source_color = vec3(0.90, 0.98, 1.0);
uniform vec3 low : source_color = vec3(0.24, 0.50, 0.74);
global uniform vec3 toon_light;
global uniform vec3 scene_tint;
void fragment() {
	float side = dot(NORMAL, normalize(vec3(-0.5, 0.35, 0.8)));
	float run = sin((UV.y * 7.0 - TIME * 3.4) * 6.2831 + sin(UV.x * 6.2831) * 1.3);
	vec3 c = mix(low, col, smoothstep(0.18, 0.26, side + run * 0.10));
	c = mix(c, hi, smoothstep(0.80, 0.86, side + run * 0.13));
	ALBEDO = c * clamp(toon_light, vec3(0.45), vec3(1.05)) * scene_tint;
}
