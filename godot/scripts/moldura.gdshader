// Molduras vivas das cinco maestrias e o aro do Jin (tipo 5: âmbar que respira). O quadro tem 1,5 vez a célula da arte; p em px da arte (buraco = 160).
// tipo: 0 Ignis (labaredas), 1 Titã (coração de lava), 2 Éter (asas e vento), 3 Lobo (raios da lua), 4 Rei Fera (sol e juba)
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
uniform sampler2D arte : filter_linear_mipmap, repeat_disable;
uniform sampler2D runas : filter_linear_mipmap, repeat_disable;
uniform int tipo = 0;
uniform float t = 0.0;
uniform float forca = 1.0;

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return ruido(p) * 0.55 + ruido(p * 2.1 + 7.3) * 0.30 + ruido(p * 4.3 + 3.1) * 0.15; }
float sino(float x, float w) { return exp(-x * x / (w * w)); }
vec2 gira(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c); }
float ponto(vec2 p, float r) { return exp(-dot(p, p) / (r * r)); }
// cintilar em cruz
float estrela(vec2 p, float r) { vec2 a = abs(p) / r; return exp(-dot(a, a) * 5.0) + exp(-a.x * 14.0 - a.y * 1.8) * 0.8 + exp(-a.y * 14.0 - a.x * 1.8) * 0.8; }
// raio que corre em arco, do ângulo a0 ao a1 (medidos do alto, para os dois lados)
float raio(vec2 p, float R, float a0, float a1, float sem, float cabeca) {
	float a = atan(abs(p.x), -p.y), d = length(p);
	float u = (a - a0) / (a1 - a0);
	if (u < 0.0 || u > 1.0) return 0.0;
	float q = floor(t * 16.0) + sem * 31.0 + (p.x > 0.0 ? 57.0 : 0.0);
	float n = (ruido(vec2(a * 9.0, q)) - 0.5) * 46.0 + (ruido(vec2(a * 26.0, q + 9.0)) - 0.5) * 22.0;
	n *= smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u);
	n *= smoothstep(3.14159, 2.80, a);          // os dois lados se encontram embaixo
	float k = abs(d - R - n);
	return (exp(-k / 2.6) * 1.3 + exp(-k / 13.0) * 0.42) * smoothstep(cabeca, cabeca - 0.06, u) * smoothstep(0.0, 0.05, u) * smoothstep(1.0, 0.95, u);
}

void fragment() {
	vec2 p = (UV - 0.5) * 960.0;
	float d = length(p), a = atan(p.x, -p.y);
	float fora = smoothstep(150.0, 168.0, d);
	float F = forca, viva = smoothstep(0.34, 1.0, forca);
	vec2 q = p;
	vec3 cor_runa;
	vec3 tras = vec3(0.0), frente = vec3(0.0);
	float opaca = 0.0;                          // quanto a aura cobre o fundo
	float borda = smoothstep(478.0, 400.0, d);
	float bate = 0.0;

	if (tipo == 2) {                            // as asas batem presas no anel
		float lado = sign(p.x), ba = sin(t * 2.3) * 0.75 + sin(t * 4.6 + 0.6) * 0.25;
		vec2 e = vec2(p.x * lado - 205.0, p.y - 26.0);
		float k = smoothstep(18.0, 62.0, e.x) * smoothstep(-190.0, -140.0, e.y) * smoothstep(60.0, 20.0, e.y);
		e = gira(e, 0.21 * ba * k * F);
		q = vec2((e.x + 205.0) * lado, e.y + 26.0);
	} else if (tipo == 4) {                     // a juba ondula; a coroa e as garras ficam firmes
		float k = smoothstep(232.0, 300.0, d) * smoothstep(-0.80, -0.55, p.y / d) * smoothstep(0.62, 0.40, p.y / d);
		k += smoothstep(238.0, 300.0, d) * smoothstep(0.90, 0.97, p.y / d) * 0.7;
		float w = sin(d * 0.045 - t * 2.6 + a * 3.0) * 0.034 + sin(d * 0.08 - t * 4.1 + a * 7.0) * 0.012;
		q = gira(p, w * k * F * 1.5);
	}
	vec2 uv = q / 640.0 + 0.5;
	bool dentro = uv.x > 0.004 && uv.x < 0.996 && uv.y > 0.004 && uv.y < 0.996;
	vec2 cel = vec2((clamp(uv.x, 0.004, 0.996) + float(tipo)) / 6.0, clamp(uv.y, 0.004, 0.996));
	vec4 m = texture(arte, cel);
	float ru = texture(runas, cel).a;
	if (!dentro) { m.a = 0.0; ru = 0.0; }
	float quente = smoothstep(0.22, 0.62, m.r - m.b) * smoothstep(0.55, 0.95, m.r) * m.a;

	if (tipo == 0) {
		cor_runa = vec3(1.0, 0.56, 0.16);
		// labaredas que nascem do anel e sobem
		vec2 s = vec2(p.x, p.y + 0.0);
		float alto = 0.5 - 0.5 * p.y / d;           // 1 no alto, 0 embaixo
		float n = fbm(vec2(s.x * 0.020 + 3.0, s.y * 0.013 + t * 1.9));
		float n2 = fbm(vec2(s.x * 0.043, s.y * 0.026 + t * 3.1) + n);
		float alcance = mix(34.0, 118.0, alto * alto) * (0.55 + 0.45 * F);
		float x = (d - 236.0) / alcance;
		float ch = smoothstep(0.0, 0.42, (n * 0.6 + n2 * 0.62) * 1.25 - x * 0.62 - 0.16) * fora;
		ch *= 0.35 + 0.65 * F;
		tras = mix(vec3(0.75, 0.10, 0.02), mix(vec3(1.0, 0.42, 0.05), vec3(1.0, 0.86, 0.42), smoothstep(0.78, 1.0, ch) * 0.8), smoothstep(0.16, 0.80, ch)) * ch;
		opaca = ch * 0.75;
		tras += vec3(0.9, 0.22, 0.03) * exp(-max(0.0, d - 240.0) / 60.0) * 0.30 * F * fora;
		bate = 0.55 + 0.45 * fbm(vec2(a * 3.0, t * 1.3));
		frente += vec3(1.0, 0.45, 0.10) * quente * bate * 0.9 * F;
		for (int i = 0; i < 9; i++) {               // brasas soltas
			float f = float(i), v = fract(t * (0.24 + 0.14 * h1(f + 2.0)) + h1(f)), g = floor(t * (0.24 + 0.14 * h1(f + 2.0)) + h1(f));
			float an = (h1(f * 3.1 + g) - 0.5) * 4.4;
			vec2 o = vec2(sin(an), -cos(an)) * 262.0 + vec2(sin(t * 2.0 + f * 2.0) * 14.0, -v * 190.0);
			frente += (vec3(1.0, 0.55, 0.14) * ponto(p - o, 11.0) * 0.7 + vec3(1.0, 0.9, 0.6) * ponto(p - o, 4.4)) * sin(v * PI) * F * fora;
		}
	} else if (tipo == 1) {
		cor_runa = vec3(1.0, 0.66, 0.20);
		float b = mod(t, 1.5);
		bate = sino(b - 0.15, 0.13) + 0.7 * sino(b - 0.45, 0.15);
		// a onda da batida sai do coração e atravessa as pedras
		float onda = sino(d - 150.0 - max(0.0, b - 0.10) * 330.0, 34.0) * smoothstep(1.3, 0.5, b);
		frente += vec3(1.0, 0.52, 0.10) * quente * (0.12 + 0.85 * bate + 1.0 * onda) * F;
		frente += vec3(1.0, 0.60, 0.20) * onda * m.a * 0.26 * F;
		tras = vec3(1.0, 0.50, 0.12) * exp(-max(0.0, d - 250.0) / 46.0) * (0.12 + 0.40 * bate) * F * fora;
		for (int i = 0; i < 9; i++) {               // lascas de pedra que flutuam em volta
			float f = float(i), an = f * 0.698 + t * 0.16 + h1(f) * 0.5;
			float R = 336.0 + 22.0 * sin(t * 0.9 + f * 2.0) + 16.0 * bate;
			vec2 e = gira(p - vec2(sin(an), -cos(an)) * R, t * (0.4 + h1(f + 5.0) * 0.5) * (h1(f + 8.0) > 0.5 ? 1.0 : -1.0) + f);
			float tam = 9.0 + 9.0 * h1(f + 3.0);
			float g = max(abs(e.x) * 0.9 + abs(e.y) * 0.55, abs(e.y) * 1.05 + e.x * 0.2) - tam;
			float dd = smoothstep(1.6, -1.6, g), mi = smoothstep(-1.4, -4.0, g);
			float luz = e.x * 0.5 < e.y * 0.9 ? 0.72 : 1.08;
			vec3 pedra = mix(vec3(0.13, 0.10, 0.08), vec3(0.53, 0.47, 0.40) * luz, mi) + vec3(0.9, 0.42, 0.08) * bate * 0.35 * F;
			dd *= smoothstep(0.1, 0.5, F);
			tras = mix(tras, pedra * mix(0.6, 1.0, F), dd);
			opaca = max(opaca, dd);
		}
	} else if (tipo == 2) {
		cor_runa = vec3(0.55, 1.0, 0.86);
		// fitas de vento que giram em volta
		for (int i = 0; i < 4; i++) {
			float f = float(i), v = t * (0.75 + 0.16 * f) * (i == 3 ? -1.0 : 1.0) + f * 1.7;
			float an = mod(a - v, TAU) / TAU;            // 1 = cabeça da fita
			float R = 268.0 + f * 24.0 + 13.0 * sin(a * 2.0 + t * 0.8 + f * 2.1);
			float c = i == 3 ? 1.0 - an : an;
			float larg = mix(1.5, 6.5, c);
			float w = sino(d - R, larg) * smoothstep(0.52, 0.97, c) * smoothstep(1.0, 0.985, c);
			w += sino(d - R, larg * 4.0) * smoothstep(0.60, 1.0, c) * smoothstep(1.0, 0.96, c) * 0.22;
			tras += mix(vec3(0.35, 0.95, 0.85), vec3(0.95, 1.0, 1.0), c * c) * w * 0.75 * F;
		}
		tras += vec3(0.20, 0.75, 0.72) * exp(-max(0.0, d - 245.0) / 50.0) * (0.20 + 0.06 * sin(t * 1.4)) * F * fora;
		for (int i = 0; i < 8; i++) {               // estrelas que acendem e apagam
			float f = float(i), v = t * 0.42 + h1(f + 4.0), g = floor(v);
			float an = h1(f * 5.3 + g) * TAU, R = 250.0 + 120.0 * h1(f * 2.7 + g);
			frente += vec3(0.80, 1.0, 0.98) * estrela(p - vec2(sin(an), -cos(an)) * R, 24.0) * pow(sin(fract(v) * PI), 3.0) * F;
		}
	} else if (tipo == 3) {
		cor_runa = vec3(0.68, 0.86, 1.0);
		vec3 az = vec3(0.50, 0.74, 1.0);
		// a lua carrega e solta os raios pelos dois lados: até os lobos e depois até embaixo
		float b = mod(t, 3.2);
		float carga = smoothstep(0.0, 0.9, b) * smoothstep(1.9, 1.0, b);
		float solta = smoothstep(0.90, 0.95, b) * smoothstep(1.95, 1.45, b) * (0.65 + 0.35 * h1(floor(t * 18.0)));
		float r1 = raio(p, 262.0, 0.24, 1.32, 1.0, (b - 0.92) * 6.0);
		float r2 = raio(p, 262.0, 1.78, 3.32, 2.0, (b - 1.12) * 5.0);
		float r3 = raio(p, 288.0, 0.30, 1.22, 3.0, (b - 1.0) * 6.0) * 0.6;
		frente += (az * 1.1 + vec3(0.25, 0.2, 0.1)) * (r1 + r2 + r3) * solta * F;
		// faísca pequena entre um raio e outro
		float g = floor(t * 1.7), g0 = 0.3 + 2.2 * h1(g);
		frente += az * raio(p, 276.0, g0, g0 + 0.36, g, 2.0) * smoothstep(0.30, 0.05, fract(t * 1.7)) * 0.8 * F * (1.0 - solta);
		float lua = smoothstep(66.0, 48.0, length(p - vec2(0.0, -232.0))) * smoothstep(-168.0, -186.0, p.y) * smoothstep(34.0, 38.0, length(p - vec2(0.0, -250.0))) * m.a * smoothstep(0.42, 0.72, m.g);
		frente += vec3(0.62, 0.80, 1.0) * lua * (0.25 + 0.75 * carga) * F;
		tras = az * ponto(p - vec2(0.0, -262.0), 95.0) * (0.22 + 0.45 * carga) * F;
		tras += az * exp(-max(0.0, d - 245.0) / 46.0) * (0.15 + 0.35 * solta) * F * fora;
		vec2 o = vec2(abs(p.x) - 260.0, p.y + 18.0);   // os olhos dos lobos
		float olho = 0.45 + 0.55 * max(solta, 0.5 + 0.5 * sin(t * 1.3));
		frente += (vec3(0.80, 0.94, 1.0) * ponto(o * vec2(0.8, 1.6), 6.5) * 1.3 + az * ponto(o, 22.0) * 0.55) * olho * F;
	} else if (tipo == 5) {
		cor_runa = vec3(1.0, 0.80, 0.34);
		float resp = 0.5 + 0.5 * sin(t * 1.5);
		vec2 o = abs(p.x) > abs(p.y) ? vec2(abs(p.x), p.y) : vec2(abs(p.y), p.x);   // as quatro pedras
		o.x -= 178.6;
		float an = a - t * 0.7, volta = pow(0.5 + 0.5 * cos(an * 1.0), 8.0);
		float pedra = smoothstep(1.0, 0.7, abs(o.x) / 32.0 + abs(o.y) / 21.0);
		frente += vec3(1.0, 0.56, 0.12) * pedra * (0.14 + 0.38 * resp + 0.5 * volta);
		frente += vec3(1.0, 0.86, 0.52) * estrela(o, 46.0) * (0.10 + 0.75 * volta);
		tras = vec3(1.0, 0.62, 0.18) * (exp(-max(0.0, d - 192.0) / 38.0) * (0.20 + 0.14 * resp) + ponto(o, 58.0) * (0.25 + 0.3 * resp)) * fora;
		frente += vec3(1.0, 0.90, 0.60) * m.a * sino(mod(an + 0.6, TAU) - 0.6, 0.30) * smoothstep(0.3, 0.8, m.r) * 0.35;
		for (int i = 0; i < 6; i++) {               // pólen de âmbar
			float k = float(i), u = fract(t * 0.13 + h1(k)), aa = k * 1.047 + t * 0.25 + u;
			frente += vec3(1.0, 0.78, 0.34) * ponto(p - vec2(sin(aa), -cos(aa)) * (205.0 + 75.0 * u), 6.0) * sin(u * PI) * 0.9;
		}
	} else {
		cor_runa = vec3(1.0, 0.86, 0.36);
		// raios de sol que giram por trás
		float g1 = pow(0.5 + 0.5 * cos(a * 12.0 + t * 0.36), 7.0), g2 = pow(0.5 + 0.5 * cos(a * 7.0 - t * 0.27 + 1.0), 9.0);
		float longe = exp(-max(0.0, d - 270.0) / (62.0 + 18.0 * sin(t * 1.3 + a * 3.0)));
		tras = vec3(1.0, 0.72, 0.24) * ((g1 * 0.75 + g2 * 0.6) * longe + exp(-max(0.0, d - 250.0) / 55.0) * 0.26) * F * fora;
		// o brilho que varre o ouro
		float v = mod(t, 3.6) / 1.5;
		float f = (p.x + p.y * 0.55) - mix(-480.0, 480.0, v);
		frente += vec3(1.0, 0.90, 0.58) * sino(f, 44.0) * m.a * smoothstep(0.30, 0.75, m.r) * 0.62 * F;
		for (int i = 0; i < 6; i++) {               // as pontas e joias da coroa cintilam, uma de cada vez
			vec2 o = i == 0 ? vec2(0, -283) : (i == 1 ? vec2(-100, -258) : (i == 2 ? vec2(100, -258) : (i == 3 ? vec2(0, -206) : (i == 4 ? vec2(-43, -204) : vec2(43, -204)))));
			float s = pow(max(0.0, sin(t * 1.15 + float(i) * 2.5)), 14.0);
			frente += vec3(1.0, 0.95, 0.74) * estrela(p - o, 30.0) * s * 1.1 * F;
		}
		for (int i = 0; i < 8; i++) {               // poeira de ouro
			float k = float(i), u = fract(t * 0.16 + h1(k)), an = h1(k * 2.3 + floor(t * 0.16 + h1(k))) * TAU;
			vec2 o = vec2(sin(an + u * 0.5), -cos(an + u * 0.5)) * (255.0 + 130.0 * u);
			frente += vec3(1.0, 0.84, 0.42) * ponto(p - o, 6.0) * sin(u * PI) * F;
		}
	}

	// a moldura: dormindo, quase sem cor
	float cinza = dot(m.rgb, vec3(0.30, 0.59, 0.11));
	vec3 arte_c = mix(mix(vec3(cinza), m.rgb, 0.45) * 0.62, m.rgb, viva);
	vec3 c = tras * borda;
	float al = opaca * borda;
	c = mix(c, arte_c, m.a);
	al = mix(al, 1.0, m.a);
	// as runas acendem: uma luz corre pelo anel e desperta letra por letra
	float corre = pow(0.5 + 0.5 * cos(a - t * 1.1), 6.0);
	float acesa = mix(0.22 + 0.5 * corre, 0.78 + 0.12 * sin(t * 2.0) + 0.45 * corre + 0.35 * bate, viva) * F;
	float miolo = smoothstep(0.55, 0.95, ru);
	c *= 1.0 - (tipo == 0 ? 0.25 : 0.72) * smoothstep(0.03, 0.42, ru) * min(1.0, acesa);   // sulco escuro em volta, para a letra ler no metal claro
	c = mix(c, cor_runa * min(1.05, 0.62 + 0.45 * acesa), miolo * min(1.0, acesa * 1.2));
	c += cor_runa * ru * (1.0 - miolo) * acesa * (tipo == 0 ? 0.55 : 0.26) + vec3(1.0, 0.95, 0.85) * miolo * max(0.0, acesa - 0.8) * 0.7;
	c += frente * borda;
	COLOR = vec4(c, al) * COLOR.a;
}
