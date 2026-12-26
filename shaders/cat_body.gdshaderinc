// What clothes do to the body: the skin draws in under cloth, and a collar pinches the fur. Shared by the coat and its ink line.
#include "res://shaders/cinch.gdshaderinc"
uniform sampler2D cover_map : filter_nearest, repeat_disable;       // where each point sits: along the spine, up the neck, down the arm, how much it counts
uniform vec4 cover = vec4(0.0);              // hem, sleeve, neck, how far the skin draws in (0: nothing worn)
uniform vec3 cover_len = vec3(0.8, 0.2, 0.2);        // metres of spine, neck and arm bone
float under_cloth(vec2 uv) {
	if (cover.w <= 0.0) return 0.0;
	vec4 m = textureLod(cover_map, uv, 0.0);
	float e = min((m.r * 1.6 - cover.x) * cover_len.x, min((cover.z - (m.g * 2.5 - 1.0)) * cover_len.y, (cover.y - (m.b * 4.0 - 1.0)) * cover_len.z));
	return smoothstep(0.004, 0.038, e) * m.a;
}
varying float hid;                           // 1 well under the cloth: not drawn at all, garments are closed all round
// Godot lets only vertex(), fragment() and light() set a varying: each vertex() does  hid = under_cloth(UV);  and hands it over
vec3 dressed(vec3 v, vec3 n, float under, float head) { return cinch(v - normalize(n) * cover.w * under, 1.0 - smoothstep(0.25, 0.75, head)); }
