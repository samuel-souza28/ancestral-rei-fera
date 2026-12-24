shader_type canvas_item;
render_mode blend_add;
// Aura do corpo inteiro, atrás do Jin: ouro = Ressonância do Leão (luz que sobe em labaredas); cristal = Anel da Proteção (facetas de gelo)
uniform vec4 reg;
uniform float ouro = 0.0;
uniform float cristal = 0.0;
uniform float golpe = 0.0;      // o cristal acende quando devolve um golpe
uniform float t = 0.0;
varying vec4 vc;
void vertex() { vc = COLOR; }
float al(sampler2D s, vec2 uv) {
	if (uv.x < reg.x || uv.y < reg.y || uv.x > reg.z || uv.y > reg.w) return 0.0;
	return smoothstep(0.3, 0.8, textureLod(s, uv, 0.0).a);
}
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 e = TEXTURE_PIXEL_SIZE;
	vec2 px = (UV - reg.xy) / e;
	float n = ruido(vec2(px.x * 0.055, px.y * 0.040 + t * 1.5)) * 0.65 + ruido(vec2(px.x * 0.12 + 7.0, px.y * 0.09 + t * 2.6)) * 0.35;
	vec2 uo = UV + vec2((n - 0.5) * 12.0, n * 16.0 * ouro) * e;
	float a1 = 0.0, a2 = 0.0, a3 = 0.0;
	for (int k = 0; k < 12; k++) {
		float a = float(k) * 0.5235988;
		vec2 d = vec2(cos(a), sin(a)) * e;
		a1 += al(TEXTURE, uo + d * 5.0);
		a2 += al(TEXTURE, uo + d * 13.0);
		a3 += al(TEXTURE, uo + d * 23.0);
	}
	a1 /= 12.0; a2 /= 12.0; a3 /= 12.0;
	vec3 o = vec3(0.0);
	float f = (a1 * 0.45 + a2 * 0.40 + a3 * 0.30) * (0.55 + 0.75 * n);
	o += mix(vec3(1.0, 0.42, 0.06), vec3(1.0, 0.86, 0.46), smoothstep(0.15, 0.75, f)) * f * 0.95 * ouro * (0.9 + 0.1 * sin(t * 2.2));
	if (cristal > 0.0) {
		vec2 q = px / 15.0;
		vec2 i = floor(q), fr = fract(q);
		float d1 = 9.0, d2 = 9.0, id = 0.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float dd = length(g + vec2(h(i + g), h(i + g + 5.1)) - fr);
			if (dd < d1) { d2 = d1; d1 = dd; id = h(i + g + 2.7); } else if (dd < d2) { d2 = dd; }
		}
		float casca = smoothstep(0.02, 0.30, a2) * 0.55 + a1 * 0.45;
		float faceta = 0.30 + 0.70 * pow(0.5 + 0.5 * sin(t * 1.6 + id * 6.2831853), 3.0);
		float risco = 1.0 - smoothstep(0.02, 0.10, d2 - d1);
		vec3 c = mix(vec3(0.10, 0.52, 0.86), vec3(0.72, 0.96, 1.0), faceta);
		o += c * casca * (0.34 * faceta + 0.42 * risco + 0.12) * cristal * (1.0 + 2.2 * golpe);
	}
	COLOR = vec4(o * vc.a, 1.0);
}
