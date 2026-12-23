shader_type canvas_item;
render_mode blend_add, unshaded;
#include "res://scripts/tree_hole.gdshaderinc"
// gemas de âmbar das árvores novas: brilho que respira
varying flat vec4 pc;
void vertex() { pc = COLOR; TH_VERTEX }
void fragment() {
	float p = 0.5 + 0.5 * sin(TIME * (1.25 + pc.r * 0.4) + pc.r * 6.283);
	COLOR = vec4(texture(TEXTURE, UV).rgb * (0.10 + 0.42 * p), 1.0);
}
