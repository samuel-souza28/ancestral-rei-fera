// Camadas paradas das árvores (folhagem de baixo, tronco, raízes, copa parada do âmbar) com o furo do Jin.
shader_type canvas_item;
#include "res://scripts/tree_hole.gdshaderinc"
void vertex() { TH_VERTEX }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.a *= th_keep();
	COLOR = c;
}
