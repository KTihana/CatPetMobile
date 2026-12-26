shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The cat's own pen line: like ink.gdshader, but it follows the body where clothes press on it.
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/cat_body.gdshaderinc"
uniform float width = 0.0046; uniform float most = 0.040;
void vertex() {
	vec3 n = normalize(NORMAL);
	hid = under_cloth(UV); VERTEX = dressed(VERTEX, n, hid, CUSTOM0.w);
	float sc = length(MODEL_MATRIX[1].xyz);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float size = (PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : -v.z) / abs(PROJECTION_MATRIX[1][1]) * 2.0;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float hand = 1.0 + 0.12 * sin(w.x * 9.0 + w.y * 13.0 + w.z * 11.0);
	VERTEX += n * min(width * size, most) * COLOR.g * hand / max(sc, 0.0001);
}
void fragment() { if (hid > 0.20) discard; ALBEDO = INK; }
