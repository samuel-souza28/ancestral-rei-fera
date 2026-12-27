// Sombra deitada do prédio: a silhueta já vem borrada e pequena de tools/reino_sombras.py.
shader_type canvas_item;
render_mode unshaded;
uniform float forca = 0.42;
void fragment() {
	COLOR = vec4(0.04, 0.05, 0.10, texture(TEXTURE, UV).r * forca * COLOR.a);
}
