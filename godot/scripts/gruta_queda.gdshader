shader_type canvas_item;
// queda d'água que sai de um túnel na parede (assets/cavernas/buraco.webp, por baixo). UV em px do mundo: x a partir do meio, y a partir do alto; larg = meia largura, alto = altura até o pé.
#include "res://scripts/gruta_agua_padrao.gdshaderinc"
uniform float t = 0.0;
uniform float larg = 40.0;
uniform float alto = 206.0;
uniform float fase = 0.0;
varying vec2 p;
void vertex() { p = UV; }
void fragment() {
	vec4 o = vec4(0.0);
	float v = clamp((p.y - 82.0) / (alto - 82.0), 0.0, 1.0);
	float vem = smoothstep(42.0, 88.0, p.y);                                                       // dentro do túnel: estreita no fundo, aberta na borda
	float w = larg * (mix(0.30, 0.84, vem) + 0.05 * v + 0.24 * v * v * v * v);
	float bo = w + 5.0 * v * (n(vec2(sign(p.x) * 3.0 + fase, p.y * 0.05 - t * 5.0)) - 0.5) - abs(p.x);
	float x = clamp(abs(p.x) / w, 0.0, 1.0);
	float corpo = smoothstep(0.0, 2.2, bo) * smoothstep(40.0, 47.0, p.y + 3.0 * (1.0 - x * x)) * smoothstep(alto + 9.0, alto - 1.0, p.y);
	float longe = max(0.0, 84.0 - p.y);
	vec3 c = agua(p.x * larg * 0.89 / w, p.y - longe * longe * 0.045 + 60.0 * v * v, t, 330.0, fase, 0.9);
	c = mix(c, vec3(0.075, 0.215, 0.285), smoothstep(6.0, 0.0, bo) * 0.75);
	float rx = larg * 0.80 + 17.0;                                                                 // os degraus do túnel (os anéis de tools/arte_gruta_buraco.py)
	float luz = 1.0;
	float dobra = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 an = i == 0 ? vec3(1.0, 30.0, 50.0) : (i == 1 ? vec3(0.80, 22.8, 47.0) : (i == 2 ? vec3(0.60, 16.2, 44.0) : vec3(0.40, 9.6, 41.6)));
		float e = (length(vec2(p.x / (rx * an.x), (p.y - an.z) / an.y)) - 1.0) * an.y;             // px para fora do anel
		luz *= mix(0.62, 1.0, smoothstep(-5.0, 1.5, e));                                           // cada degrau para dentro escurece mais
		dobra = max(dobra, smoothstep(2.6, 0.0, abs(e - 2.0)) * step(an.z, p.y) * (1.0 - 0.17 * float(i)));      // e a água brilha ao passar na quina
	}
	c = c * luz + vec3(0.24, 0.34, 0.36) * dobra * (1.0 - 0.6 * x * x) * mix(0.55, 1.0, vem);
	o = vec4(c * 0.80, corpo);
	vec2 q = vec2(p.x / (larg + 20.0), (p.y - alto - 2.0) / 17.0);
	float es = 1.0 - length(q) + rabisco(p, t);
	o.rgb = espuma(mix(vec3(0.62, 0.86, 0.91) * 0.80, o.rgb, step(0.01, o.a)), es, 0.80);
	o.a = max(o.a, smoothstep(0.16, 0.30, es) * 0.9);
	COLOR = o;
}
