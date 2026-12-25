shader_type spatial;
// Soft spotlight with brush streaks.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.5, 1.0);
uniform float power = 0.0;
void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float w = mix(0.98, 0.42, 1.0 - UV.y);
	float e = smoothstep(w, w * 0.55, abs(x));
	float s = 0.86 + 0.14 * step(0.0, sin(x / w * 21.0 + sin(UV.y * 5.0 + TIME) * 0.8));
	ALBEDO = tint.rgb * e * s * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.85, UV.y) * power;
}
