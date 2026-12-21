// Copa parada do âmbar (folhas + parte de cima do tronco num desenho só): o furo do Jin abre só nas
// folhas; onde a máscara diz madeira (trunk_mask = 1) a árvore fica inteira.
shader_type canvas_item;
#include "res://scripts/tree_hole.gdshaderinc"
uniform sampler2D trunk_mask : filter_linear;
void vertex() { TH_VERTEX }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float madeira = texture(trunk_mask, UV).r;
	c.a *= mix(th_keep(), 1.0, madeira);
	COLOR = c;
}
