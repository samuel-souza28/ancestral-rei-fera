shader_type canvas_item;
// fundo desfocado por uma foto da tela tirada uma vez ao abrir a janela (BackdropSnap): a foto já vem
// reduzida, então 9 amostras nela bastam; nada de copiar e gerar mipmaps da tela a cada quadro.
uniform sampler2D snap : filter_linear, repeat_disable;
uniform float radius = 1.0;   // em pixels da foto reduzida

void fragment() {
	vec2 px = radius / vec2(textureSize(snap, 0));
	vec4 c = vec4(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			c += texture(snap, clamp(UV + vec2(float(x), float(y)) * px, vec2(0.0), vec2(1.0)));
		}
	}
	COLOR = vec4(c.rgb / 9.0, 1.0);
}
