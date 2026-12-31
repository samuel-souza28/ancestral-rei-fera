shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Água pintada que corre: a pintura do ícone ondula, a espuma do alto se agita e reflexos passam por ela. Cor do vértice: r = semente, a = presença.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float forca = 1.0;
uniform vec2 corre = vec2(-0.45, 0.65);      // para onde os riscos da água andam
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	float s = vc.r * 7.0;
	vec2 n = UV * vec2(0.9, 0.8);
	float a = texture(ruido, n + corre * t * 0.55 + s).r - 0.5;
	float b = texture(ruido, n.yx * 1.7 + corre.yx * t * 0.95 - s).r - 0.5;
	float c1 = texture(ruido, n * 2.6 + corre * t * 1.7 + s * 0.5).r - 0.5;
	float alto = smoothstep(0.75, 0.05, UV.y);
	vec2 q = UV + (vec2(a, b) * 0.060 + vec2(c1, a) * 0.045 * alto + vec2(0.010 * sin(UV.y * 14.0 + t * 9.0 + s), 0.0)) * forca;
	vec4 c = texture(TEXTURE, clamp(q, 0.003, 0.997));
	float brilha = smoothstep(0.10, 0.34, a * 0.8 + c1 * 0.7);
	c.rgb += vec3(0.30, 0.42, 0.46) * brilha * (0.25 + c.g) * 0.75;
	c.a *= vc.a;
	COLOR = vec4(min(c.rgb, vec3(1.0)) * c.a, c.a);
}
