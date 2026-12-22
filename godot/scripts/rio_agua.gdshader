// Água nova do rio do Bosque (tools/rio): contorno liso por distância, fundo de areia e seixos visto através da água,
// cor pela profundidade, correnteza no sentido do rio, luz dançando no raso e espuma nas margens e pedras.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D contorno : filter_linear, repeat_disable;    // 257 x 257, 2 px: distância à margem
uniform sampler2D rio : filter_linear, repeat_disable;         // 65 x 65, 8 px: ao longo/512, de través/512, profundidade, corredeira
uniform sampler2D fundo : filter_linear, repeat_enable;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform vec2 origem;
uniform float relogio = 0.0;
uniform float noite = 0.0;
uniform vec4 faixa = vec4(250.0, 480.0, 2120.0, 2400.0);       // onde se funde ao rio antigo
varying vec2 p;

void vertex() { p = VERTEX; }

void fragment() {
	float sd = (texture(contorno, (p * 0.5 + 0.5) / 257.0).r * 255.0 - 128.0) / 2.6;
	if (sd < -1.0) discard;
	vec4 r = texture(rio, (p / 8.0 + 0.5) / 65.0);
	vec2 w = origem + p;
	float s = r.x * 512.0, c = r.y * 512.0;
	float prof = r.z, rap = r.w;
	float t = relogio;

	// correnteza: dois ruídos alongados que descem o rio em velocidades diferentes
	float vel = 26.0 + 46.0 * rap;
	vec3 n1 = texture(ruido, vec2((s - t * 30.0) / 512.0, c / 128.0)).rgb;
	vec3 n2 = texture(ruido, vec2((s - t * 47.0) / 512.0 + 0.37, c / 128.0 + n1.r * 0.10 + 0.5)).rgb;
	float onda = n1.r * 0.55 + n2.g * 0.45;

	// fundo com refração
	vec2 rf = (vec2(n1.g, n2.r) - 0.5) * (3.0 + 9.0 * prof);
	vec3 chao = texture(fundo, (w + rf) / 512.0).rgb;
	float ab = 1.0 - exp(-prof * 3.4);
	vec3 raso = vec3(0.33, 0.55, 0.50), meio = vec3(0.115, 0.335, 0.375), funda = vec3(0.045, 0.165, 0.235);
	vec3 agua = mix(meio, funda, smoothstep(0.35, 0.95, prof));
	vec3 col = mix(chao * mix(vec3(0.92, 0.98, 0.92), raso * 1.55, smoothstep(0.03, 0.30, prof)), agua, ab);
	col *= 0.90 + 0.20 * onda;

	// luz dançando no fundo raso (cáusticas)
	vec2 q = w / 330.0;
	float k1 = texture(ruido, q + vec2(t * 0.021, -t * 0.013)).b;
	float k2 = texture(ruido, q * 1.13 + vec2(-t * 0.017, t * 0.019) + 0.4).b;
	float cau = 1.0 - abs(k1 + k2 - 1.0) * 4.2;
	col += vec3(0.62, 0.78, 0.60) * smoothstep(0.15, 1.0, cau) * (1.0 - smoothstep(0.08, 0.55, prof)) * 0.17;

	// fios de luz na superfície, no sentido da água
	float fio = smoothstep(0.66, 0.78, n2.r * 0.5 + n1.b * 0.5) * smoothstep(0.30, 0.62, n1.r);
	col = mix(col, vec3(0.52, 0.78, 0.80), fio * (0.20 + 0.18 * rap) * smoothstep(3.0, 12.0, sd));
	// corredeira na passagem
	float cor = smoothstep(0.60, 0.72, n2.b * 0.6 + n2.r * 0.4) * rap;
	col = mix(col, vec3(0.86, 0.95, 0.93), cor * 0.42);

	// margem: areia molhada, linha de espuma que respira e um segundo fio mais fraco
	float bal = sin(t * 1.3 + s * 0.021 + n1.g * 5.0);
	float e = sd + (n2.b - 0.5) * 5.0 + bal * 0.9;
	float esp = smoothstep(0.2, 1.4, e) * (1.0 - smoothstep(2.0, 4.2, e));
	float esp2 = smoothstep(0.0, 1.5, e - 7.5 - bal * 1.6) * (1.0 - smoothstep(1.5, 3.4, e - 7.5 - bal * 1.6)) * smoothstep(0.42, 0.6, n1.b);
	float da = 1.0 - 0.55 * noite;
	col = mix(col, vec3(0.84, 0.94, 0.92), esp * 0.74 * da);
	col = mix(col, vec3(0.70, 0.88, 0.88), esp2 * 0.36 * da);

	col = mix(col, col * vec3(0.55, 0.55, 0.62), min(0.68, noite * 0.62));
	float dentro = smoothstep(faixa.x, faixa.y, w.x) * (1.0 - smoothstep(faixa.z, faixa.w, w.x));
	COLOR = vec4(col, smoothstep(-0.7, 0.9, sd) * dentro);
}
