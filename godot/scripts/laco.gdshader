// Cordões que ligam as passivas. UV.x = comprimento andado; UV.y = 2 * ramo + (0 a 1 de lado a lado).
// Cor do vértice = cor do ramo; alfa = estado (0 fechada, 0,5 ao alcance, 1 aprendida).
// ramo: 0 fogo, 1 lava, 2 vento, 3 raio, 4 luz dourada
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
uniform float t = 0.0;
varying vec4 vc;
varying flat int ramo;
void vertex() { vc = COLOR; ramo = int(floor(UV.y / 2.0 + 0.001)); }

float h2(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float sino(float x, float w) { return exp(-x * x / (w * w)); }

void fragment() {
	float x = UV.x, y = (UV.y - 2.0 * float(ramo) - 0.5) * 52.0, l = abs(y);
	vec3 cor = ramo == 0 ? mix(vc.rgb, vec3(1.0, 0.42, 0.10), 0.62) : vc.rgb;
	float est = vc.a, viva = smoothstep(0.55, 0.95, est), aberta = smoothstep(0.1, 0.5, est);
	float px = max(0.6, fwidth(y) * 0.9);
	// dois fios torcidos
	float q = x * 0.135, s = sin(q), c = cos(q), raio = 3.5;
	vec3 madeira = mix(vec3(0.17, 0.16, 0.15), vec3(0.40, 0.28, 0.17), aberta);
	vec3 metal = ramo == 0 ? vec3(0.36, 0.24, 0.18) : (ramo == 1 ? vec3(0.45, 0.38, 0.31) : (ramo == 2 ? vec3(0.42, 0.62, 0.56) : (ramo == 3 ? vec3(0.47, 0.54, 0.66) : vec3(0.72, 0.49, 0.17))));
	vec3 base = mix(madeira, metal, viva);
	vec3 col = vec3(0.0);
	float al = 0.0;
	for (int k = 0; k < 2; k++) {               // primeiro o fio de trás, depois o da frente
		float lado = (k == 0) == (c > 0.0) ? -1.0 : 1.0;
		float d = (y - s * 4.95 * lado);
		float dentro = smoothstep(raio + 1.3 + px, raio + 1.3 - px, abs(d)), miolo = smoothstep(raio + px, raio - px, abs(d));
		float n = d / raio;
		float fundo = 0.5 + 0.5 * lado * c;       // 0 = passa por trás, 1 = passa pela frente
		float luz = 0.50 + 0.55 * sino(n + 0.30, 0.50) - 0.30 * smoothstep(0.1, 1.0, n);
		luz *= 0.55 + 0.55 * fundo;
		luz *= 0.90 + 0.20 * ruido(vec2(x * 0.5 + lado * 9.0, d * 0.9));
		vec3 f = mix(vec3(0.055, 0.035, 0.025), base * luz * 1.15 + mix(base, vec3(1.0), 0.45) * sino(n + 0.42, 0.17) * fundo * (0.10 + 0.42 * viva), miolo);
		f += cor * viva * miolo * (0.05 + 0.34 * (1.0 - fundo) * (1.0 - fundo));
		col = mix(col, f, dentro);
		al = mix(al, 1.0, dentro);
		if (k == 0) {                            // a seiva acesa entre os dois fios
			float nucleo = sino(y, 2.6) * mix(1.0, smoothstep(0.0, 0.45, abs(c)), dentro);
			float corre = 0.65 + 0.35 * sin(x * 0.11 - t * 3.4);
			col += mix(cor, vec3(1.0), 0.22) * nucleo * corre * viva * 1.0;
			col += cor * nucleo * aberta * (1.0 - viva) * (0.16 + 0.55 * pow(0.5 + 0.5 * sin(x * 0.045 - t * 2.4), 6.0));
		}
	}
	// luz em volta
	vec3 f = cor * (exp(-max(0.0, l - 7.0) / 5.5) * 0.34 * (1.0 - al) + 0.05 * al) * viva + cor * exp(-l / 5.0) * 0.10 * aberta * (1.0 - viva);
	float fim = smoothstep(26.0, 17.0, l);

	if (ramo == 0) {                            // línguas de fogo que correm pelo cordão
		float n = ruido(vec2(x * 0.075 - t * 2.4, y * 0.10 + 4.0)) * 0.6 + ruido(vec2(x * 0.19 - t * 4.6, y * 0.22)) * 0.4;
		float ch = smoothstep(0.0, 0.62, n * 1.45 - l / 18.0 - 0.10);
		f += mix(vec3(0.85, 0.13, 0.02), vec3(1.0, 0.58, 0.16), smoothstep(0.30, 1.0, ch)) * ch * mix(0.95, 0.22, al) * viva;
	} else if (ramo == 1) {                     // rachaduras de lava que batem com o coração do Titã
		float b = mod(t, 1.5), onda = sino(mod(x - t * 150.0, 225.0) - 112.0, 26.0);
		float bate = sino(b - 0.15, 0.13) + 0.7 * sino(b - 0.45, 0.15);
		float r = abs(ruido(vec2(x * 0.17, y * 0.20 + 3.0)) - 0.5);
		f += (vec3(1.0, 0.34, 0.05) * smoothstep(0.17, 0.0, r) * 0.55 + vec3(1.0, 0.72, 0.25) * smoothstep(0.05, 0.0, r) * 0.7) * al * (0.55 + 0.6 * bate + onda) * viva;
		f += vec3(1.0, 0.36, 0.10) * exp(-l / 8.0) * (0.35 * bate + 0.55 * onda) * viva;
	} else if (ramo == 2) {                     // fitas de vento
		for (int i = 0; i < 3; i++) {
			float k = float(i), yy = sin(x * (0.034 + 0.008 * k) - t * (2.2 + 0.5 * k) + k * 2.1) * (9.0 + 2.5 * k);
			float p = smoothstep(0.25, 1.0, sin(x * 0.026 - t * (2.9 + 0.6 * k) + k * 2.4));
			f += mix(cor, vec3(1.0), 0.45) * (sino(y - yy, 1.1 + 0.5 * p) * 0.95 + sino(y - yy, 4.0) * 0.20) * p * viva;
		}
	} else if (ramo == 3) {                     // raio que salta em volta da prata
		float g = floor(t * 14.0);
		float yy = (ruido(vec2(x * 0.11, g)) - 0.5) * 26.0 + (ruido(vec2(x * 0.33, g + 7.0)) - 0.5) * 11.0;
		float on = smoothstep(0.52, 0.66, ruido(vec2(x * 0.014 - t * 1.3, floor(t * 2.6) * 0.37)));
		f += (vec3(0.85, 0.94, 1.0) * exp(-abs(y - yy) / 0.9) + vec3(0.42, 0.66, 1.0) * exp(-abs(y - yy) / 4.5) * 0.55) * on * viva;
	} else {                                    // ouro com poeira de luz
		f += vec3(1.0, 0.92, 0.62) * al * sino(mod(x - t * 70.0, 170.0) - 85.0, 13.0) * 0.75 * viva;
		vec2 g = vec2(x * 0.085 - t * 0.9, y * 0.085), id = floor(g), u = fract(g) - 0.5;
		u -= (vec2(h2(id), h2(id + 3.7)) - 0.5) * 0.6;
		f += vec3(1.0, 0.84, 0.42) * exp(-dot(u, u) * 90.0) * step(0.55, h2(id + 1.3)) * (0.5 + 0.5 * sin(t * 4.0 + h2(id) * 30.0)) * viva;
	}
	// a gota de energia que vai de uma passiva para a outra
	float gota = mod(x - t * 62.0, 210.0) - 105.0;
	f += mix(cor, vec3(1.0), 0.6) * (0.85 * exp(-(gota * gota) / 42.0 - y * y / 12.0) + 0.30 * smoothstep(-60.0, 0.0, gota) * smoothstep(3.0, -3.0, gota) * exp(-y * y / 7.0)) * viva;

	COLOR = vec4(col + f * fim, al * mix(0.86, 1.0, aberta));
}
