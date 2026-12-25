shader_type spatial;
render_mode ambient_light_disabled, cull_back, specular_disabled;
// Older palette models. UV.x = palette row: light, base, dark.
#include "res://shaders/toon.gdshaderinc"
uniform sampler2D ramps : filter_nearest, repeat_disable;
uniform vec3 mul = vec3(1.0);
uniform float flash = 0.0;
varying vec3 base; varying vec3 high; varying vec3 dark; varying float glow;
void fragment() {
	int r = int(UV.x + 0.5); glow = r == 34 ? 1.0 : 0.0;
	base = mix(lin_(texelFetch(ramps, ivec2(r, 1), 0).rgb) * mul, vec3(1.0), flash); high = mix(lin_(texelFetch(ramps, ivec2(r, 0), 0).rgb) * mul, vec3(1.0), flash);
	dark = mix(shade_of(base), base, glow); ALBEDO = base; EMISSION = dark;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float s = smoothstep(0.35, 0.65, ATTENUATION); float d = dot(NORMAL, LIGHT);
		float m = min(aa(d, 0.04), s), h = min(aa(d, 0.70), s);
		SPECULAR_LIGHT += step_up(mix(mix(mix(dark, lit_of(base), m), lit_of(high), h), max(dark, base), glow), dark);
	}
	if (!LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += beam_step(base, smoothstep(0.30, 0.60, ATTENUATION) * smoothstep(0.0, 0.12, dot(NORMAL, LIGHT)));
}
