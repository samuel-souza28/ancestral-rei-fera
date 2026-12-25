// Labareda do Dragão: uma aura de fogo e luz em forma de cachecol, transparente, toda por código (sem pintura). Véu macio, fios de luz
// que correm e se cruzam, bordas que viram chama. vida 1 = inteiro, 0 = apagado (some da franja para o pescoço; volta ao contrário).
shader_type canvas_item;
render_mode blend_premul_alpha;
uniform float shade = 0.0;
uniform float wet_y = 1e9;
// colina: o Jin no chão perto dela some atrás da pedra cuja base fica mais ao sul que os pés (drawPlayerHillOccluded)
uniform bool hill_on = false;
uniform sampler2D hill_tex : filter_nearest;
uniform vec2 hill_origin;
uniform vec2 hill_size;
uniform float hill_feet;
uniform bool hill_front = false;
// conjunto da mesma cor: 0 = cor da peça; 1 âmbar, 2 gelo, 3 noite
uniform int tema = 0;
vec3 pinta_tema(vec3 c) {
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b));
	float s = (mx - mn) / max(mx, 0.02);
	bool couro = c.r > c.b * 1.25 && c.r < 0.60 && l < 0.42 && s < 0.78;      // couro e correias ficam
	vec3 e, m, k;
	if (tema == 1) { e = vec3(0.13, 0.05, 0.02); m = vec3(0.86, 0.42, 0.08); k = vec3(1.0, 0.93, 0.66); }
	else if (tema == 2) { e = vec3(0.03, 0.07, 0.17); m = vec3(0.17, 0.55, 0.88); k = vec3(0.90, 1.0, 1.0); }
	else if (tema == 4) { e = vec3(0.15, 0.02, 0.03); m = vec3(0.80, 0.13, 0.08); k = vec3(1.0, 0.80, 0.42); }
	else { e = vec3(0.09, 0.03, 0.20); m = vec3(0.47, 0.24, 0.88); k = vec3(0.95, 0.88, 1.0); }
	vec3 o = l < 0.46 ? mix(e, m, smoothstep(0.02, 0.46, l)) : mix(m, k, smoothstep(0.46, 0.95, l));
	return mix(c, o, couro ? 0.12 : 0.92);
}
uniform float vida = 1.0;
uniform bool volta = false;     // renascendo: a beirada é labareda, não cinza
uniform bool ponta = false;     // ponta solta (UV.y vai do pescoço à franja) ou volta do pescoço (recorte no atlas)
uniform sampler2D volta_tex : filter_linear_mipmap;      // 8 direções, célula de 84 x 60 pontos do Jin
uniform vec4 anel;              // cordão da gola (px da folha do Jin), direção, escala
uniform vec4 canto;             // recorte no atlas (x, y) e onde ele cai na folha (x, y)
uniform float tempo = 0.0;
uniform sampler2D ruido : repeat_enable, filter_linear;
varying float ly;
varying float lx;
varying vec2 wpos;
varying vec4 vc;
void vertex() { vc = COLOR; ly = VERTEX.y; lx = VERTEX.x; wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
bool hill_cov(vec2 p) {
	if (p.x < 0.0 || p.y < 0.0 || p.x >= hill_size.x || p.y >= hill_size.y) return false;
	vec4 t = texture(hill_tex, (p + 0.5) / hill_size);
	float b = floor(t.r * 255.0 + 0.5) + floor(t.g * 255.0 + 0.5) * 256.0 - 1.0;
	return b > hill_feet || (hill_front && t.b > 0.5);
}
vec4 celula(vec2 p) {                                              // p em pontos do Jin a partir do cordão: u, altura e força
	vec2 c = clamp((p - vec2(-42.0, -44.0)) / vec2(84.0, 60.0), vec2(0.004), vec2(0.996));
	return textureLod(volta_tex, (c + vec2(mod(anel.z, 4.0), floor(anel.z / 4.0))) * vec2(0.25, 0.5), 1.0);
}
// a aura: x atravessa a fita (0 a 1), y corre por ela em "larguras". Um véu macio, fios de luz que se cruzam e bordas que viram fogo
vec4 aura(float x, float y, float solta) {
	float a = texture(ruido, vec2(x * 0.17 + 0.10, y * 0.095 - tempo * 0.21)).r;
	float b = texture(ruido, vec2(x * 0.31 + 0.55, y * 0.21 - tempo * 0.43)).r;
	float n = clamp((a * 0.62 + b * 0.38 - 0.5) * 2.2 + 0.5, 0.0, 1.0);
	float xx = x + (a - 0.5) * 0.34 + (b - 0.5) * 0.16;
	float d = abs(xx * 2.0 - 1.0);
	float veu = smoothstep(1.02, 0.25, d + (n - 0.5) * (0.35 + 0.55 * solta));                   // o corpo: luz macia, mais solta perto do fim
	veu *= 0.40 + 0.60 * n;
	float fios = 0.0, nucleo = 0.0;
	for (int k = 0; k < 4; k++) {
		float q = float(k);
		float c = 0.5 + (0.30 - 0.04 * q) * sin(y * (0.62 + 0.17 * q) - tempo * (1.9 + 0.45 * q) + q * 1.9) + (b - 0.5) * 0.14;
		float e = abs(xx - c);
		float br = 0.55 + 0.45 * sin(y * 0.9 - tempo * 3.1 + q * 2.3);                              // a luz viaja pelo fio
		fios += exp(-e * e * 95.0) * br;
		nucleo += exp(-e * e * 900.0) * br;
	}
	float borda = smoothstep(0.42, 0.80, d) * smoothstep(1.06, 0.84, d + (n - 0.5) * 0.5);        // contorno de chama
	vec3 cor = vec3(0.78, 0.10, 0.02) * veu * 0.62;
	cor += vec3(1.0, 0.34, 0.05) * (fios * 0.34 + borda * n * 0.55);
	cor += vec3(1.0, 0.80, 0.40) * (nucleo * 0.42 + smoothstep(0.70, 1.0, n) * veu * 0.30);
	return vec4(cor, clamp(veu * 0.30 + fios * 0.10 + borda * n * 0.10, 0.0, 0.46));               // pouca cobertura: dá para ver através
}
void fragment() {
	vec4 c;
	float corte = 1.0;
	vec2 u;
	if (ponta) {
		u = UV;
		float solta = smoothstep(0.35, 1.0, u.y);
		c = aura(u.x, u.y * 9.0, solta);
		float r = texture(ruido, vec2(u.x * 0.42, u.y * 1.5 - tempo * 0.40)).r;
		c *= smoothstep(0.0, 0.05, u.y) * (1.0 - smoothstep(-0.16, 0.10, (u.y - 0.88) * 1.1 + (r - 0.5) * 0.7)) * smoothstep(1.0, 0.94, u.y);      // a ponta se desfaz em luz
		c *= smoothstep(0.0, 0.08, u.x) * smoothstep(1.0, 0.92, u.x);
	} else {
		corte = texture(TEXTURE, UV).a;
		vec2 p = (UV / TEXTURE_PIXEL_SIZE - canto.xy + canto.zw - anel.xy) / anel.w;
		vec4 f = celula(p);
		float h = f.g * 2.0 - 0.4;
		float s = anel.z > 0.5 && anel.z < 3.5 ? -1.0 : 1.0;
		u = vec2(f.r, 1.0 - clamp(h, 0.0, 1.0));
		float n = texture(ruido, vec2(p.x * 0.016, p.y * 0.012 + tempo * 0.34)).r;                  // as línguas sobem de verdade, seja qual for a direção
		float lam = smoothstep(0.35, 0.75, n) * 0.55;
		c = aura(clamp(h, -0.4, 1.6) / (1.0 + lam) * 0.86 + 0.07, f.r * 3.6 * s, 0.30) * 1.45;
		c.a = min(c.a, 0.50);
		c *= f.a;
		float ha = f.b * (0.80 + 0.20 * sin(tempo * 2.4)) * (0.7 + 0.6 * n);                     // halo de aura em volta do pescoço
		c += vec4(vec3(0.62, 0.17, 0.03) * ha * 0.62, ha * 0.05);
	}
	if (tema > 0) c.rgb = pinta_tema(c.rgb / max(c.a * 1.6, 0.05)) * c.a * 1.6;
	if (vida < 0.999) {
		float r = texture(ruido, ponta ? vec2(u.x * 0.21, u.y * 1.3 - tempo * 0.10) : vec2(u.x * 0.45, u.y * 0.30 + tempo * 0.10)).r;
		float lugar = (ponta ? u.y : 0.5 + 0.35 * (1.0 - u.y)) + (r - 0.5) * (ponta ? 0.34 : 1.1);
		float f = vida * 1.45 - 0.22 - lugar;                                                // > 0 ainda arde
		float brasa = smoothstep(-0.02, 0.06, f) * (1.0 - smoothstep(0.06, volta ? 0.40 : 0.24, f));
		c *= smoothstep(-0.03, 0.10, f);
		c.rgb += mix(vec3(0.9, 0.22, 0.04), vec3(1.0, 0.66, 0.26), volta ? 0.7 : 0.3) * brasa * c.a * 1.8;      // a beirada que se apaga brilha antes de sumir
	}
	if (hill_on) {
		vec2 p = floor(wpos - hill_origin);
		bool on = hill_cov(p);
		if (!on && hill_cov(p - vec2(1.0, 0.0)) && (hill_cov(p + vec2(1.0, 0.0)) || hill_cov(p + vec2(2.0, 0.0)))) on = true;
		if (!on && hill_cov(p - vec2(0.0, 1.0)) && hill_cov(p + vec2(0.0, 1.0))) on = true;
		if (on) corte = 0.0;
	}
	if (ly >= wet_y) c.rgb *= vec3(0.45, 0.75, 0.9);
	COLOR = c * vec4(vec3(1.0 - shade * 0.25), 1.0) * vc * corte;                             // luz própria: quase não escurece na sombra
}
