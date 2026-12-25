shader_type spatial;
// A soap bubble in ink: a thin dark rim, a rainbow film, a window of light.
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform float seed = 0.0;
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float ink = smoothstep(0.34, 0.27, f);
	vec3 film = 0.62 + 0.38 * cos(6.283 * (f * 1.3 + seed + vec3(0.0, 0.33, 0.67)));
	vec2 n = normalize(NORMAL).xy;
	float shine = smoothstep(0.20, 0.15, length((n - vec2(-0.42, 0.46)) * vec2(1.0, 1.5))) + 0.7 * smoothstep(0.09, 0.05, length(n - vec2(0.44, -0.46)));
	ALBEDO = mix(mix(film, vec3(1.0), shine), vec3(0.18, 0.12, 0.26), ink);
	ALPHA = max(max(ink * 0.92, shine), 0.16 + 0.34 * smoothstep(0.75, 0.35, f));
}
