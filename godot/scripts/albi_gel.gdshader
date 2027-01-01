shader_type canvas_item;
// A Albi derretida por cima do minério: cúpula de gosma com fios que escorrem, mastiga, tinge e se junta de novo na forma de gota.
// A conta é toda em pixels do mundo, com a origem no chão, para ficar macia em qualquer tamanho de tela.
uniform vec2 quad = vec2(200.0, 190.0);
uniform float a = 46.0;            // meia largura
uniform float h = 62.0;            // altura
uniform float cobre = 1.0;         // 0 só a pontinha no alto, 1 chegou ao chão
uniform float forma = 0.0;         // 0 cúpula, 1 gota (o corpo dela)
uniform float denso = 0.0;         // 0 deixa ver o minério, 1 corpo cheio
uniform float tinta = 0.0;
uniform vec3 cor = vec3(1.0);
uniform vec2 gema = vec2(0.0, 30.0);
uniform float onda = 1.0;
uniform float tremor = 0.0;
uniform float t = 0.0;
uniform float ferve = 0.0;

float smin(float x, float y, float k) { float q = clamp(0.5 + 0.5 * (y - x) / k, 0.0, 1.0); return mix(y, x, q) - k * q * (1.0 - q); }

float largura(float v) {
	float cup = sqrt(max(0.0, 1.0 - pow(max(v, 0.0), 2.3)));
	float vv = max(v, 0.0);
	float got = 0.90 * exp(-pow(vv / 0.66, 3.8)) + 0.15 * (1.0 - vv);
	return mix(cup, got, forma) + 0.10 * smoothstep(0.16, 0.0, v);
}

float campo(vec2 p) {
	float v = p.y / h;
	float ang = p.y * 0.085;
	float w = a * largura(v) * (1.0 + onda * (0.030 * sin(ang * 1.7 - t * 7.0) + 0.022 * sin(ang * 3.1 + t * 9.3 + sign(p.x) * 1.3)) + tremor * 0.06 * sin(p.y * 0.19 + t * 31.0));
	float lado = (w - abs(p.x)) * 0.86;
	float xn = clamp(p.x / (a * 1.1), -1.0, 1.0);
	float chao = -0.25 * a * (pow(max(0.0, 1.0 - xn * xn), 0.62) - 0.30);
	float fio = 0.5 + 0.5 * sin(p.x * 0.21 + 1.3) * sin(p.x * 0.083 + 4.0);
	float u = clamp(cobre * 1.75 - 0.52 * abs(xn) - 0.34 * (1.0 - fio) * (1.0 - cobre * 0.4), 0.0, 1.0);
	float base = mix(h * 0.66, chao, u * u * (3.0 - 2.0 * u));
	float d = smin(lado, (h * (1.0 + onda * 0.012 * sin(t * 6.0)) - p.y) * 0.9, 9.0);
	return smin(d, p.y - base, mix(9.0, 6.0, cobre));
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * quad.x, (0.86 - UV.y) * quad.y);
	float d = campo(p);
	float e = clamp(d / (min(a, h) * 0.62), 0.0, 1.0);
	float bo = smoothstep(-0.7, 0.7, d);
	vec3 borda = vec3(0.74, 0.79, 0.90);
	vec3 meio = vec3(0.965, 0.965, 0.955);
	vec3 c = mix(borda, meio, smoothstep(0.02, 0.62, e));
	float v = clamp(p.y / h, 0.0, 1.0);
	c = mix(c, vec3(0.70, 0.76, 0.88), (1.0 - smoothstep(0.0, 0.34, v)) * 0.50);          // mais azul perto do chão
	vec3 tom = mix(vec3(dot(c, vec3(0.33))), c, 0.35) * mix(cor, vec3(1.0), 0.22) * 1.12;
	c = mix(c, tom, tinta * (0.45 + 0.55 * e));
	float al = mix(0.95, mix(0.40, 0.90, denso), smoothstep(0.02, 0.50, e));
	// a gema dela boia lá dentro
	vec2 g = p - gema;
	g = mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92)) * g;
	float gd = length(g / vec2(9.6, 7.8));
	float gm = 1.0 - smoothstep(0.90, 1.04, gd);
	c = mix(c, mix(vec3(1.0, 0.985, 0.92), vec3(0.95, 0.83, 0.60), smoothstep(-0.9, 1.0, dot(g / 9.0, vec2(0.45, -0.75)))), gm * 0.92);
	c = mix(c, vec3(0.72, 0.60, 0.45), smoothstep(0.10, 0.0, abs(gd - 0.97)) * 0.55);
	al = max(al, gm * 0.96);
	// bolhas subindo enquanto mastiga
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		float u = fract(t * (0.42 + 0.07 * fract(fi * 0.37)) + fi * 0.618);
		vec2 bc = vec2((fract(fi * 0.754 + floor(t * 0.42 + fi * 0.618) * 0.31) - 0.5) * a * 1.25 + 2.5 * sin(t * 5.0 + fi), u * h * 0.84 + 3.0);
		float r = mix(1.5, 3.6, fract(fi * 0.53)) * (0.6 + 0.6 * u);
		float q = length(p - bc);
		float anel = smoothstep(1.1, 0.2, abs(q - r)) * 0.75 + smoothstep(0.9, 0.1, length(p - bc - vec2(-0.35, 0.4) * r)) * 0.9;
		c += anel * 0.40 * ferve * step(2.0, d);
		al = min(1.0, al + anel * 0.5 * ferve * step(2.0, d));
	}
	// brilhos: o grande, no alto à esquerda, e o pequeno embaixo dele
	vec2 b1 = (p - vec2(-0.44 * a * largura(0.60), 0.64 * h)) / vec2(0.16 * a, 0.105 * h);
	b1 = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80)) * b1;
	vec2 b2 = (p - vec2(-0.66 * a * largura(0.42), 0.43 * h)) / vec2(0.065 * a, 0.052 * h);
	float br = (1.0 - smoothstep(0.72, 1.05, length(b1))) + (1.0 - smoothstep(0.7, 1.1, length(b2)));
	br *= smoothstep(0.35, 0.75, cobre);
	c = mix(c, vec3(1.0), clamp(br, 0.0, 1.0) * 0.95);
	al = max(al, clamp(br, 0.0, 1.0) * 0.96);
	c = mix(c, vec3(1.0), smoothstep(2.6, 1.4, d) * smoothstep(0.6, 1.4, d) * 0.55);      // fio claro por dentro da beirada
	c = mix(c, mix(vec3(0.34, 0.36, 0.60), cor * 0.45, tinta * 0.5), 1.0 - smoothstep(0.5, 1.5, d));
	COLOR = vec4(c, al * bo) * COLOR.a;
	COLOR.rgb = c;
}
