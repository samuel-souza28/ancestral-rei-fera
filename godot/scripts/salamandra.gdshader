shader_type canvas_item;
// incha a garganta (saliva) ou o peito (bafo) sem recortar o desenho: aumenta o que está perto do ponto. Medidas em px da folha.
uniform vec2 centro = vec2(0.0);
uniform float raio = 60.0;
uniform float forca = 0.0;
uniform vec4 tinta : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float fundo = 0.0;          // 0 fora d'água; 1 lá no fundo do lago
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 d = p - centro;
	float k = clamp(1.0 - dot(d, d) / (raio * raio), 0.0, 1.0);
	p -= d * forca * k * k;
	vec4 c = texture(TEXTURE, p * TEXTURE_PIXEL_SIZE);
	c.rgb = mix(c.rgb, tinta.rgb, tinta.a * k);
	c.rgb = mix(c.rgb, vec3(0.05, 0.24, 0.32) + c.rgb * vec3(0.16, 0.36, 0.40), fundo);
	COLOR = c * COLOR;
}
