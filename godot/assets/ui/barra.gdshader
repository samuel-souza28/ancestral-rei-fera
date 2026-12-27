shader_type canvas_item;
// Uma barra só para tudo (progresso, XP, cartões pequenos): forma por distância (SDF), borda lisa por fwidth.
// O retângulo desenhado tem "pad" de folga em volta para o brilho e as faíscas da missão pronta.

uniform vec2 tam = vec2(200.0, 32.0);        // tamanho do retângulo desenhado, em pixels
uniform float pad = 10.0;
uniform float borda = 1.6;                   // espessura da moldura dourada
uniform float valor : hint_range(0.0, 1.0) = 0.5;
uniform float extra : hint_range(0.0, 1.0) = 0.0;   // até onde vai a parte listrada (fim, de 0 a 1)
uniform vec3 claro : source_color = vec3(1.0, 0.86, 0.45);
uniform vec3 meio : source_color = vec3(0.95, 0.66, 0.18);
uniform vec3 escuro : source_color = vec3(0.62, 0.36, 0.08);
uniform float pronta = 0.0;                  // 0 a 1: brilho dourado pulsando e faíscas
uniform float clarao = 0.0;                  // 0 a 1: clarão curto na ponta
uniform float semente = 0.0;

float capsula(vec2 q, float L, float r, float cy) {
	float rr = min(r, max(L, 0.0) * 0.5);
	if (L <= 0.0) return 1e4;
	return length(q - vec2(clamp(q.x, rr, L - rr), cy)) - rr;
}

float cobre(float d) {                       // borda suave do tamanho de um pixel na tela
	float aa = max(fwidth(d), 1e-3);
	return clamp(0.5 - d / aa, 0.0, 1.0);
}

float h1(float n) { return fract(sin(n * 127.1 + semente * 3.7) * 43758.5453); }

void fragment() {
	vec2 p = UV * tam;
	vec2 q = p - vec2(pad);
	float W = tam.x - 2.0 * pad;
	float H = tam.y - 2.0 * pad;
	float r = H * 0.5;
	// trilho inteiro e o miolo, dentro da moldura
	float dT = capsula(q, W, r, r);
	vec2 qi = q - vec2(borda);
	float Wi = W - 2.0 * borda;
	float Hi = H - 2.0 * borda;
	float ri = Hi * 0.5;
	float dI = capsula(qi, Wi, ri, ri);
	float Lf = valor * Wi;
	float Lp = max(extra, valor) * Wi;
	float dF = capsula(qi, Lf, ri, ri);
	float dP = capsula(qi, Lp, ri, ri);
	float mT = cobre(dT);
	float mI = cobre(dI);
	float mF = cobre(dF) * mI;
	float mP = cobre(dP) * mI * (1.0 - mF);
	float ty = clamp(qi.y / max(Hi, 1.0), 0.0, 1.0);
	float pulso = 0.5 + 0.5 * sin(TIME * 3.2);

	// moldura dourada com relevo: clara em cima, escura embaixo, fio de luz no alto
	float tb = clamp(q.y / max(H, 1.0), 0.0, 1.0);
	vec3 ouro = mix(vec3(0.96, 0.80, 0.44), vec3(0.42, 0.27, 0.10), smoothstep(0.1, 0.95, tb));
	ouro += vec3(0.25, 0.2, 0.1) * (1.0 - smoothstep(0.0, 0.18, tb));
	// fundo escuro com sombra interna em cima
	vec3 fundo = mix(vec3(0.015, 0.011, 0.008), vec3(0.075, 0.058, 0.042), smoothstep(0.0, 1.0, ty));
	fundo *= 0.55 + 0.45 * smoothstep(0.0, 0.45, ty);
	vec3 cor = mix(ouro, fundo, mI);

	// parte listrada: o que a missão vai dar
	if (mP > 0.0) {
		float s = fract((qi.x - (qi.y - ri) * 0.9) / max(Hi * 1.25, 4.0) - TIME * 0.22);
		float l = smoothstep(0.02, 0.18, s) * (1.0 - smoothstep(0.42, 0.58, s));
		float pul = 0.85 + 0.15 * sin(TIME * 2.4);
		vec3 base = mix(fundo, claro, 0.30 * pul);
		vec3 lis = mix(base, mix(claro, vec3(1.0), 0.15), 0.42 * l * pul);
		lis += claro * 0.10 * (1.0 - smoothstep(0.0, 0.35, ty));
		cor = mix(cor, lis, mP);
	}
	// parte cheia: líquido claro em cima, cor no meio, escuro embaixo
	if (mF > 0.0) {
		vec3 liq = mix(claro, meio, smoothstep(0.05, 0.5, ty));
		liq = mix(liq, escuro, smoothstep(0.55, 1.0, ty));
		float corre = sin(qi.x * 0.09 - TIME * 1.4 + sin(qi.x * 0.031 + TIME * 0.6) * 2.2);
		liq *= 1.0 + 0.07 * corre;                                       // luz correndo devagar por dentro
		float fio = exp(-pow((ty - 0.2) / 0.075, 2.0));                  // linha de luz no alto
		float pontas = smoothstep(0.0, ri * 1.2, qi.x) * smoothstep(0.0, ri * 1.2, Lf - qi.x);
		liq += vec3(1.0) * 0.32 * fio * pontas;
		// reflexo macio a cada 3,5 s, preso dentro da barra
		float fase = mod(TIME + semente, 3.5) / 1.3;
		if (fase < 1.0) {
			float cx = mix(-Hi * 2.0, Lf + Hi * 2.0, fase);
			float u = qi.x + (qi.y - ri) * 0.7 - cx;
			liq += vec3(1.0) * 0.26 * exp(-u * u / (2.0 * Hi * Hi * 0.9));
		}
		// partículas de luz subindo, poucas
		for (int i = 0; i < 5; i++) {
			float fi = float(i);
			float vel = 0.18 + 0.22 * h1(fi + 1.0);
			float k = fract(TIME * vel + h1(fi + 7.0));
			vec2 c = vec2(h1(fi + 3.0) * Lf, Hi * (1.0 - k));
			float dd = length(qi - c);
			liq += claro * 0.55 * exp(-dd * dd / 1.6) * sin(k * 3.14159);
		}
		liq += vec3(1.0, 0.86, 0.45) * 0.22 * pronta * pulso;           // missão pronta: dourado pulsando
		cor = mix(cor, liq, mF);
	}
	// brilho macio na ponta da parte cheia, sem passar da moldura
	float dx = qi.x - Lf;
	float gp = exp(-dx * dx / (2.0 * pow(Hi * 0.55, 2.0))) * step(0.001, valor);
	cor += claro * (0.30 + 0.9 * clarao) * gp * mI;
	cor = mix(cor, vec3(1.0), 0.35 * clarao * mF);

	float a = mT;
	// fora da barra: só o halo e as faíscas da missão pronta, e o clarão
	if (pronta > 0.0 || clarao > 0.0) {
		float fora = 1.0 - mT;
		float halo = exp(-max(dT, 0.0) / max(pad * 0.45, 1.0)) * fora;
		vec3 dour = vec3(1.0, 0.80, 0.35);
		float ah = halo * (0.30 * pronta * (0.55 + 0.45 * pulso) + 0.5 * clarao);
		float fa = 0.0;
		if (pronta > 0.0) {
			for (int i = 0; i < 6; i++) {
				float fi = float(i);
				float k = fract(TIME * (0.45 + 0.3 * h1(fi + 11.0)) + h1(fi + 5.0));
				vec2 c = vec2(h1(fi + 2.0) * W, -k * pad * 0.95);
				float dd = length(q - c);
				fa += exp(-dd * dd / 1.4) * sin(k * 3.14159) * fora;
			}
		}
		fa *= pronta;
		cor = mix(cor, dour + vec3(0.35) * clamp(fa, 0.0, 1.0), fora);
		a = max(a, clamp(ah + fa, 0.0, 1.0));
	}
	COLOR = vec4(cor, a);
}
