// Sombra deitada do prédio: a silhueta borrada, sem cor.
shader_type canvas_item;
render_mode unshaded;
uniform float forca = 0.42;
void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE * 9.0;
	float a = texture(TEXTURE, UV).a * 0.28;
	a += (texture(TEXTURE, UV + vec2(p.x, 0.0)).a + texture(TEXTURE, UV - vec2(p.x, 0.0)).a) * 0.18;
	a += (texture(TEXTURE, UV + vec2(0.0, p.y * 2.0)).a + texture(TEXTURE, UV - vec2(0.0, p.y * 2.0)).a) * 0.18;
	COLOR = vec4(0.04, 0.05, 0.10, a * forca * COLOR.a);
}
