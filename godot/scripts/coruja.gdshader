// Coruja dormindo: o peito enche devagar e a cabeça pende.
shader_type canvas_item;
uniform float resp = 0.0;    // 0..1
uniform vec2 meio = vec2(0.5, 0.33);
void fragment() {
	vec2 u = UV;
	float corpo = 1.0 - smoothstep(0.46, 0.54, u.y);
	float cab = 1.0 - smoothstep(0.14, 0.36, u.y);
	u.x = meio.x + (u.x - meio.x) * (1.0 - 0.035 * resp * corpo * smoothstep(0.10, 0.34, u.y));
	u.y += corpo * 0.007 * resp - cab * 0.012 * (1.0 - resp);
	COLOR = texture(TEXTURE, u);
}
