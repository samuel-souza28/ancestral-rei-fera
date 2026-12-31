shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Nevasca sobre a tela toda: três camadas de flocos ao vento, riscos de vento e um véu frio. As coordenadas são do mundo, então a neve não "gruda" na câmera.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float a = 1.0;
uniform vec2 origem = vec2(0.0);
uniform vec2 tam = vec2(1300.0, 700.0);
float floco(vec2 p, float esc, vec2 vento, float raio) {
	p = p / esc + vento * t;
	vec2 c = floor(p);
	vec2 f = fract(p) - 0.5;
	vec2 h = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5);
	f -= (h - 0.5) * 0.62 + 0.10 * vec2(sin(t * 3.0 + h.x * 20.0), cos(t * 2.3 + h.y * 20.0));
	vec2 dv = normalize(vento);
	float ao = dot(f, dv), at = dot(f, vec2(-dv.y, dv.x));
	float r = raio * (0.5 + 0.7 * h.x);
	return smoothstep(r, r * 0.25, length(vec2(ao * 0.55, at))) * step(0.25, h.y);
}
void fragment() {
	vec2 p = origem + UV * tam;
	float f = floco(p, 34.0, vec2(5.2, -3.0), 0.085) * 0.60;
	f += floco(p + 91.0, 62.0, vec2(4.6, -2.3), 0.080) * 0.85;
	f += floco(p + 37.0, 120.0, vec2(3.9, -1.7), 0.075) * 0.95;
	vec2 w = vec2(p.x * 0.87 - p.y * 0.0 + p.y * -0.5, p.x * 0.5 + p.y * 0.87);
	float v = texture(ruido, vec2(w.x * 0.0011 + t * 0.85, w.y * 0.0072 + 0.05 * sin(t * 1.3))).r;
	float v2 = texture(ruido, vec2(w.x * 0.0022 + t * 1.45, w.y * 0.0130)).r;
	float vento = smoothstep(0.55, 0.85, v * 0.65 + v2 * 0.45) * 0.42;
	float al = clamp(f + vento + 0.10, 0.0, 0.92) * a;
	vec3 c = mix(vec3(0.62, 0.80, 0.97), vec3(1.0), clamp(f * 1.6, 0.0, 1.0));
	COLOR = vec4(c * al, al);
}
