shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Black pen line round a shape: the shape again, pushed out along smooth normals.
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/cinch.gdshaderinc"
uniform float width = 0.0042;                // share of the screen's height
uniform bool packed = true;                  // smooth normals packed in UV2, or just use the normals
uniform float most = 0.040;                  // never thicker than this in the world
uniform float grow = 0.0;
uniform float drape = 0.0;                   // hanging things settle on the floor instead of sinking in
vec3 un_oct(vec2 e) { e = e * 2.0 - 1.0; vec3 v = vec3(e, 1.0 - abs(e.x) - abs(e.y)); if (v.z < 0.0) v.xy = (1.0 - abs(v.yx)) * vec2(v.x >= 0.0 ? 1.0 : -1.0, v.y >= 0.0 ? 1.0 : -1.0); return normalize(v); }
void vertex() {
	VERTEX = cinch(VERTEX, 1.0); if (drape > 0.5) VERTEX.y = settle(VERTEX.y);
	vec3 n = packed ? un_oct(UV2) : normalize(NORMAL);
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float size = (PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : -v.z) / abs(PROJECTION_MATRIX[1][1]) * 2.0;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float hand = 1.0 + 0.12 * sin(w.x * 9.0 + w.y * 13.0 + w.z * 11.0);
	VERTEX += n * (min(width * size, most) * COLOR.g * hand + grow) / max(sc, vec3(0.0001));
	if (drape > 0.5) {                       // cloth folded inside out in an armpit would show this shell's black inside: there it steps back behind the body
		vec3 ray = (vec4(w - CAMERA_POSITION_WORLD, 0.0) * MODEL_MATRIX).xyz / max(dot(sc, sc) / 3.0, 0.0001);
		VERTEX += ray * 0.05 * smoothstep(0.04, 0.20, -dot(normalize(NORMAL), normalize(ray)));
	}
}
void fragment() { ALBEDO = INK * 1.0; }
