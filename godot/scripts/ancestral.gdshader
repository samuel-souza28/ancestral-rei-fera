shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Feras Ancestrais: o vídeo tem fundo preto. O brilho vira luz e também a cobertura, então o cenário aparece através do corpo (fantasma).
uniform float corpo = 0.80;        // quanto o corpo cobre o que está atrás
uniform float brilho = 1.0;
uniform float t = 0.0;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float m = max(c.r, max(c.g, c.b));
	float f = 1.0;
	f *= vc.a * (0.96 + 0.04 * sin(t * 5.0 + UV.y * 9.0));
	COLOR = vec4(c * vc.rgb * brilho * f, smoothstep(0.03, 0.62, m) * corpo * f);
}
