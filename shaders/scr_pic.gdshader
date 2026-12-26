shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// A lit picture: desktop, tablet, the arcade sign. Its own light, so night does not dim it.
#include "res://shaders/toon.gdshaderinc"
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float glass = 1.0;                   // strength of the slanting reflections
uniform float power = 1.0;
uniform float hum = 0.0;                     // the uneasy flicker of an old tube
uniform vec4 rim = vec4(0.0);                // rgb = light creeping in from the edges, a = how much
void fragment() {
	vec3 c = texture(pic, UV).rgb * power; float f = 1.0 - hum * (0.05 + 0.05 * sin(TIME * 31.0) * step(0.93, fract(sin(floor(TIME * 9.0)) * 43.7)) + 0.03 * sin(TIME * 2.1)); c *= f;
	float l = UV.x * 1.6 + UV.y; float w = fwidth(l) + 0.0005; c += glass * (0.055 * (1.0 - smoothstep(0.10 - w, 0.10 + w, abs(l - 1.90))) + 0.040 * (1.0 - smoothstep(0.022 - w, 0.022 + w, abs(l - 2.07))));
	vec2 b = 0.5 - abs(UV - 0.5); c = mix(c, rim.rgb, rim.a * (1.0 - smoothstep(0.0, 0.25, min(b.x, b.y)))); ALBEDO = c;
}
