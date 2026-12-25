shader_type canvas_item;
render_mode blend_add;
// Aura das peças de âmbar, por cima delas: épica = brilho lilás suave; lendária = chama dourada em volta, veios pulsando e um reflexo que corre a pedra
uniform vec4 reg;              // recorte da peça no atlas (uv: x0, y0, x1, y1)
uniform bool lenda = false;
uniform float t = 0.0;
uniform float forca = 1.0;
uniform int tom = 0;           // 0 âmbar, 1 gelo (Botas de Cristal), 2 noite (Colar da Noite)
varying vec4 vc;
void vertex() { vc = COLOR; }
float al(sampler2D s, vec2 uv) {
	if (uv.x < reg.x || uv.y < reg.y || uv.x > reg.z || uv.y > reg.w) return 0.0;
	return smoothstep(0.55, 0.85, textureLod(s, uv, 0.0).a);       // a sombra de contato não brilha
}
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 e = TEXTURE_PIXEL_SIZE;
	vec2 px = UV / e;
	vec2 uv = UV;
	float n = 0.5;
	if (lenda) {
		n = ruido(vec2(px.x * 0.13, px.y * 0.10 + t * 2.6)) * 0.65 + ruido(vec2(px.x * 0.27 + 9.0, px.y * 0.21 + t * 4.2)) * 0.35;
		uv += vec2((n - 0.5) * 5.0, n * 7.0) * e;                   // a chama sobe
	}
	float eu = al(TEXTURE, UV);
	float halo = 0.0;
	float perto = 0.0;
	for (int k = 0; k < 12; k++) {
		float a = float(k) * 0.5235988;
		vec2 d = vec2(cos(a), sin(a)) * e;
		float p = al(TEXTURE, uv + d * 3.0);
		perto += p;
		halo += p * 0.45 + al(TEXTURE, uv + d * 7.0) * 0.33;
		if (lenda) halo += al(TEXTURE, uv + d * 11.5) * 0.30;
	}
	halo /= 12.0;
	perto /= 12.0;
	vec4 c = textureLod(TEXTURE, UV, 0.0);
	float veio = eu * smoothstep(0.34, 0.62, c.r - c.b);
	if (tom == 3) veio = eu * smoothstep(0.30, 0.42, c.g - c.b) * smoothstep(0.80, 0.95, c.r);      // vermelho não é veio: só a brasa e a gema
	vec3 o;
	if (lenda) {
		float pulso = 0.72 + 0.28 * sin(t * 2.6 - px.y * 0.09);
		float f = halo * (0.45 + 1.0 * n) * (1.0 - eu);
		o = mix(vec3(1.0, 0.36, 0.05), vec3(1.0, 0.80, 0.34), smoothstep(0.12, 0.62, f)) * f * 1.0;
		o += vec3(1.0, 0.86, 0.50) * smoothstep(0.30, 0.75, perto) * (1.0 - eu) * 0.22;
		o += vec3(1.0, 0.60, 0.18) * veio * pulso * 0.75;
		float s = fract((px.x - reg.x / e.x + (px.y - reg.y / e.y) * 0.7) / 210.0 - t * 0.33);
		o += vec3(1.0, 0.90, 0.62) * eu * (1.0 - smoothstep(0.0, 0.035, abs(s - 0.5))) * 0.38;
	} else {
		float pulso = 0.80 + 0.20 * sin(t * 1.5);
		o = vec3(0.60, 0.36, 1.0) * halo * (1.0 - eu) * 0.95 * pulso;
		o += vec3(1.0, 0.55, 0.20) * veio * 0.26 * pulso;
	}
	if (tom == 3) o *= vec3(1.0, 0.62, 0.45);                       // brasa do dragão
	else if (tom > 0) {
		float b = max(o.r, max(o.g, o.b));                          // a mesma aura na cor da peça, sem tingir a prata e o couro
		float vivo = eu * (tom == 1 ? smoothstep(0.30, 0.62, c.b - c.r) : smoothstep(0.24, 0.55, c.b - c.g));
		vec3 fria = tom == 1 ? mix(vec3(0.08, 0.42, 1.0), vec3(0.62, 0.95, 1.0), clamp(b, 0.0, 1.0)) : mix(vec3(0.34, 0.10, 1.0), vec3(0.84, 0.66, 1.0), clamp(b, 0.0, 1.0));
		o = fria * b * (tom == 1 ? 0.85 : 0.95) * (1.0 - eu * 0.35);
		o += (tom == 1 ? vec3(0.40, 0.86, 1.0) : vec3(0.66, 0.40, 1.0)) * vivo * (lenda ? (tom == 1 ? 0.20 : 0.36) : 0.14) * (0.75 + 0.25 * sin(t * 2.2 - px.y * 0.12));
	}
	COLOR = vec4(o * forca * vc.a, 1.0);
}
