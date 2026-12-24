shader_type spatial;
render_mode unshaded, cull_back;
// Three flat steps of light, taken from the shared palette. UV.x = palette row.
uniform sampler2D ramps : filter_nearest, repeat_disable;
global uniform vec3 scene_tint;
uniform vec3 mul = vec3(1.0);
uniform float flash = 0.0;
void fragment() {
	int r = int(UV.x + 0.5);
	float d = dot(normalize(NORMAL), normalize(vec3(-0.42, 0.78, 0.46)));
	float w = fwidth(d) * 0.7 + 0.002;
	vec3 lit = texelFetch(ramps, ivec2(r, 0), 0).rgb, base = texelFetch(ramps, ivec2(r, 1), 0).rgb, dark = texelFetch(ramps, ivec2(r, 2), 0).rgb;
	vec3 c = mix(dark, base, smoothstep(-0.30 - w, -0.30 + w, d));
	c = mix(c, lit, smoothstep(0.34 - w, 0.34 + w, d)) * mul;
	c *= (r == 34) ? vec3(1.0) : scene_tint;       // row 34 glows in the dark
	ALBEDO = mix(c, vec3(1.0), flash);
}
