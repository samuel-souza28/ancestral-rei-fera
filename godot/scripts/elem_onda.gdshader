shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Onda Gigante: uma superfície de água de verdade. Cada ponto da malha sabe onde está ao longo da onda (UV.x) e no corte dela (UV.y: 0 = costas, 1 = pé da frente).
// O corte passa por três formas: inchada, enrolada (com o tubo) e quebrada. Tudo é calculado aqui, no vértice.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform sampler2D giro : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float sobe = 0.0;       // altura geral
uniform float enrola = 0.0;     // 0 a 1.4: começa no meio e corre para as pontas
uniform float quebra = 0.0;     // idem
uniform float some = 0.0;
uniform float alt = 128.0;
uniform float meia = 158.0;     // meia largura
uniform vec2 dir = vec2(1.0, 0.0);
uniform vec2 lado = vec2(0.0, 0.72);
uniform float pe = 0.0;         // quanto este pedaço está deslocado na fila de profundidade
varying float vh;
varying float vluz;
varying float vC;
varying float vQ;
varying float venv;
const float CR = 0.40;
const vec2 EN[10] = vec2[10](vec2(0.0, 1.0), vec2(34.0, 1.09), vec2(72.0, 0.95), vec2(94.0, 0.60), vec2(70.0, 0.68), vec2(34.0, 0.76), vec2(8.0, 0.52), vec2(12.0, 0.22), vec2(50.0, 0.05), vec2(98.0, 0.0));
const vec2 BQ[10] = vec2[10](vec2(0.0, 0.50), vec2(38.0, 0.60), vec2(84.0, 0.52), vec2(122.0, 0.24), vec2(134.0, 0.20), vec2(140.0, 0.17), vec2(146.0, 0.13), vec2(152.0, 0.09), vec2(160.0, 0.04), vec2(172.0, 0.0));
vec2 cat(vec2 a, vec2 b, vec2 c, vec2 d, float u) { return 0.5 * (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - d) * u * u + (3.0 * b - a - 3.0 * c + d) * u * u * u); }
vec2 corte(float v, float C, float Q) {
	if (v < CR) {
		float w = v / CR;
		return vec2(mix(-112.0, 0.0, w), pow(0.5 - 0.5 * cos(w * PI), 1.15) * mix(1.0, 0.50, Q));
	}
	float w = (v - CR) / (1.0 - CR);
	vec2 inch = vec2(mix(0.0, 105.0, w), 0.5 + 0.5 * cos(w * PI));
	float f = clamp(w * 9.0, 0.0, 8.9999);
	int i = int(f);
	int a = max(i - 1, 0), d = min(i + 2, 9);
	vec2 en = cat(EN[a], EN[i], EN[i + 1], EN[d], fract(f));
	vec2 qu = cat(BQ[a], BQ[i], BQ[i + 1], BQ[d], fract(f));
	return mix(mix(inch, en, C), qu, Q);
}
void vertex() {
	float s = UV.x, v = UV.y;
	float m = abs(s - 0.5) * 2.0;
	float n = texture(ruido, vec2(s * 0.8 + 0.1, t * 0.10)).r - 0.5;
	venv = pow(max(0.0, 1.0 - m * m * m), 0.75) * (0.93 + 0.14 * sin(s * 9.0 + t * 1.6));
	float C = smoothstep(0.0, 1.0, clamp(enrola - m * 0.42 + n * 0.30, 0.0, 1.0));
	float Q = smoothstep(0.0, 1.0, clamp(quebra - m * 0.42 + n * 0.30, 0.0, 1.0));
	vec2 p = corte(v, C, Q), q = corte(min(v + 0.012, 1.0), C, Q), r = corte(max(v - 0.012, 0.0), C, Q);
	float H = alt * sobe * venv * (1.0 + 0.16 * n);
	float treme = 5.0 * sin(s * 21.0 + t * 7.0 + v * 9.0) * smoothstep(0.1, 0.4, v) * (0.35 + Q);
	float x = p.x * mix(0.72, 1.0, venv) - m * m * 46.0 + treme * 0.6;      // as pontas ficam para trás, em arco
	float z = max(0.0, p.y * H + treme * 0.5 * smoothstep(0.05, 0.3, p.y));
	vec2 tg = normalize(vec2(q.x - r.x, (q.y - r.y) * max(H, 1.0)) + vec2(0.0001));
	vec2 nm = vec2(-tg.y, tg.x);                                         // para fora da água
	vluz = nm.y * 0.62 + nm.x * (dir.x * -0.45 + dir.y * 0.30);
	vh = p.y;
	vC = C;
	vQ = Q;
	VERTEX = dir * x + lado * (s - 0.5) * 2.0 * meia + vec2(0.0, -z - pe);
}
void fragment() {
	float s = UV.x, v = UV.y;
	float w = clamp((v - CR) / (1.0 - CR), 0.0, 1.0);
	float corre = t * mix(0.55, 1.10, step(CR, v));                      // a água é puxada para cima na frente e escorre nas costas
	vec2 q = vec2(s * 2.6 + v * 0.25, v * 1.7 + (v < CR ? -corre : corre) * 0.8);
	float n1 = texture(ruido, q * vec2(1.0, 0.55)).r;
	float n2 = texture(ruido, q * vec2(2.3, 1.10) + 0.37).r;
	float n3 = texture(ruido, vec2(s * 7.0, v * 3.2 + corre * 0.6)).r;
	float ys = abs(fract(v * 0.9 + corre * 0.22 + n1 * 0.10) * 2.0 - 1.0);
	vec3 risca = texture(giro, vec2(s * 0.9 + n1 * 0.05, 0.30 + 0.55 * ys)).rgb;
	float tubo = smoothstep(0.34, 0.48, w) * smoothstep(0.96, 0.74, w) * vC * (1.0 - vQ);
	vec3 c = mix(vec3(0.02, 0.12, 0.28), vec3(0.05, 0.40, 0.56), smoothstep(0.0, 0.95, vh));
	c = mix(c, risca * risca * 1.25 + risca * 0.12, 0.62);          // os riscos do ícone, mais fundos
	float fino = smoothstep(0.55, 1.0, vh) * step(CR, v) * (1.0 - tubo);     // perto da crista a água é fina e a luz atravessa
	c = mix(c, vec3(0.38, 0.90, 0.90), fino * (0.16 + 0.22 * vC));
	c *= 0.62 + 0.58 * clamp(vluz + 0.25, 0.0, 1.0);
	c *= 1.0 - 0.50 * tubo;
	c += vec3(0.22, 0.34, 0.36) * smoothstep(0.62, 0.80, n2) * (1.0 - tubo) * 0.40;      // reflexos que correm
	// espuma: dedos que escorrem da crista para a ponta do beiço, renda nas costas, borbulho no pé da frente; depois da quebra, tudo ferve
	float dedo = texture(ruido, vec2(s * 5.2 + n1 * 0.12, v * 0.55 - t * 0.30)).r * 0.62 + texture(ruido, vec2(s * 12.0, v * 1.3 - t * 0.55)).r * 0.38;
	float renda = max(smoothstep(0.10, 0.0, abs(n1 - 0.5)), 0.8 * smoothstep(0.09, 0.0, abs(n2 - 0.5)));
	float crista = smoothstep(0.075, 0.0, abs(v - CR - 0.015)) * (0.55 + 0.50 * vC);
	float ponta = smoothstep(0.05, 0.33, w) * smoothstep(0.43, 0.35, w) * vC;             // cresce do alto para a beirada que cai
	float pes = smoothstep(0.84, 0.97, w) * 0.80;
	float cost = smoothstep(CR - 0.24, CR, v) * step(v, CR) * (0.40 + 0.50 * vC);
	float es = smoothstep(0.02, 0.16, crista + ponta * 1.12 + 0.30 * vC * smoothstep(0.0, 0.06, w) * smoothstep(0.30, 0.12, w) - dedo * 1.02);
	es = max(es, smoothstep(0.0, 0.18, pes - n3 * 0.95));
	es = max(es, renda * cost);
	float ferve = vQ * (0.40 + 0.42 * smoothstep(0.20, 0.60, v)) + vQ * renda * 0.45;
	es = max(es, smoothstep(0.0, 0.22, ferve - (n2 * 0.5 + n3 * 0.5) * 0.98));
	float vol = clamp(0.42 + vluz * 0.55 + (n3 - 0.5) * 1.5 + (dedo - 0.5) * 0.9, 0.0, 1.0);       // a espuma tem sombra e volume
	vec3 ce = mix(vec3(0.42, 0.68, 0.84), vec3(0.97, 1.0, 1.0), vol);
	c = mix(c, ce, es * 0.93);
	float nn = n1 * 0.45 + n2 * 0.35 + n3 * 0.35;
	float al = smoothstep(0.0, 0.20, v + (n2 - 0.5) * 0.10) * smoothstep(1.0, 0.95, v - (n3 - 0.5) * 0.04);
	al *= smoothstep(0.10, 0.42, venv + (n1 - 0.5) * 0.25);
	al *= smoothstep(some - 0.02, some + 0.16, 0.10 + nn * 0.95 + 0.02);
	al *= 1.0 - smoothstep(0.12, 0.40, vQ) * (1.0 - smoothstep(0.75, 0.98, vQ)) * smoothstep(0.335, 0.37, w) * smoothstep(0.86, 0.74, w);      // o tubo some enquanto desaba
	al *= 1.0 - vC * smoothstep(0.90, 0.72, venv) * smoothstep(0.335, 0.37, w) * smoothstep(0.86, 0.74, w);
	al *= mix(0.93, 1.0, es) * smoothstep(0.02, 0.18, sobe);
	COLOR = vec4(min(c, vec3(1.0)) * al, al);
}
