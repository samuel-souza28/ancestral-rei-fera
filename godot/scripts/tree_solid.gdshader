// Tronco e raízes das árvores: nunca abrem o furo do Jin (ele fica atrás da madeira de verdade).
// Como tree_plain, a cor do nó não entra (o alfa dela só carrega o nível do furo da copa).
shader_type canvas_item;
void fragment() {
	COLOR = texture(TEXTURE, UV);
}
