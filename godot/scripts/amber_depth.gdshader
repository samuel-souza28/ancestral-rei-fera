// Mapa de profundidade das árvores para a luz do âmbar à noite: cada silhueta escreve a altura (y)
// do pé da sua árvore em dois canais (r = parte alta, g = parte baixa). Desenhado em ordem de y,
// então em cada ponto fica a árvore mais da frente.
shader_type canvas_item;
render_mode blend_disabled, unshaded;
varying flat vec4 pc;
void vertex() { pc = COLOR; }
void fragment() {
	if (texture(TEXTURE, UV).a < 0.5) discard;
	COLOR = vec4(pc.r, pc.g, 0.0, 1.0);
}
