shader_type canvas_item;
render_mode blend_mix, unshaded;
// Paper tooth over everything, so the whole picture reads as one drawing.
uniform sampler2D grain : repeat_enable, filter_linear;
void fragment() { float g = texture(grain, FRAGCOORD.xy / 512.0).r - 0.5; COLOR = vec4(vec3(step(0.0, g)), abs(g) * 0.13); }
