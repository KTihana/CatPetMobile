shader_type spatial;
render_mode ambient_light_disabled, cull_back, specular_disabled;
// Painted models: gouache texture, three toon bands, pen hatching in the deepest shade, rim and gloss.
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/cinch.gdshaderinc"
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// the picture's alpha: 1 matt, 0.5 glazed, 0.1 lit from inside
uniform float glow_up = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform float drape = 0.0;                   // hanging things settle on the floor instead of sinking in
varying vec3 pool; varying float ao; varying float rimk; varying vec3 base; varying vec3 dark; varying float gloss; varying float glow;
void vertex() { VERTEX = cinch(VERTEX, 1.0); if (drape > 0.5) VERTEX.y = settle(VERTEX.y); ao = COLOR.r; rimk = COLOR.b; }
void fragment() {
	vec4 px = texture(paint, UV); gloss = clamp(1.0 - abs(px.a - 0.5) * 4.0, 0.0, 1.0) + clamp((1.0 - px.a) * 1.4, 0.0, 0.6) * step(0.55, px.a); glow = (1.0 - smoothstep(0.12, 0.35, px.a)) * glow_up;
	base = mix(px.rgb * tint.rgb, vec3(1.0), flash); ALBEDO = base; ROUGHNESS = 1.0;
	base *= 1.0 - 0.22 * (1.0 - glow_up) * (1.0 - smoothstep(0.12, 0.35, px.a)); ALBEDO = base;          // a lamp that is off is a little duller
	dark = shade_of(base) * mix(0.72, 1.0, smoothstep(0.25, 0.75, ao));
	dark = mix(dark, INK, hatch(FRAGCOORD.xy, 0.13) * (1.0 - smoothstep(0.35, 0.60, ao)));
	pool = lamps(VERTEX, NORMAL, INV_VIEW_MATRIX); dark = max(dark + pool_step(base, pool), dark * 0.4);
	dark = mix(dark, base, glow);
	float fr = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	EMISSION = dark + toon_rim * base * smoothstep(0.42, 0.50, fr) * rimk * 0.30;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float s = sun_edge(ATTENUATION);
		float d = dot(NORMAL, LIGHT) + (ao - 0.75) * 0.45;
		float m = min(aa(d, 0.06), s), h = min(aa(d, 0.62), s);
		vec3 L = lit_by(base, pool); vec3 H = L * vec3(1.20, 1.15, 1.04);
		vec3 want = mix(mix(dark, L, m), H, h);
		if (gloss > 0.0) { float sp = dot(NORMAL, normalize(LIGHT + VIEW)); want = mix(want, vec3(2.4), aa(sp, 0.988) * min(gloss * 1.6, 0.92) * s); }
		SPECULAR_LIGHT += step_up_(mix(want, max(want, dark), glow), dark);
	}
	if (!LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += beam_step(base, pool, beam_edge(ATTENUATION) * smoothstep(0.0, 0.12, dot(NORMAL, LIGHT)));
}
