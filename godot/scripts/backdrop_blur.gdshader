shader_type canvas_item;
// backdrop-filter: blur(2px) do mapa: o fundo lido num nível menor da cadeia de mipmaps, em 9 amostras
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float radius = 2.0;
uniform float lod = 1.0;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * radius;
	vec4 c = vec4(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			c += textureLod(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * px, lod);
		}
	}
	COLOR = vec4(c.rgb / 9.0, 1.0);
}
