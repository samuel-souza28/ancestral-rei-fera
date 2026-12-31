shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// O ar dos poderes de Vento. Cor do vértice: r = semente, a = presença. modo 0 = lâmina (meia-lua de ar), 1 = esteira (cone de fios que correm para trás), 2 = bolha.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform int modo = 0;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	float s = vc.r * 7.0;
	vec2 d = (UV - 0.5) * 2.0;
	vec3 c = vec3(1.0);
	float al = 0.0;
	if (modo == 0) {
		vec2 q = d + vec2(0.95, 0.0);
		float r = length(q), an = atan(q.y, q.x);
		float ab = an / 0.52;
		float R = 1.78 + 0.02 * sin(t * 30.0 + an * 9.0);
		float corpo = pow(max(0.0, 1.0 - ab * ab), 0.85);
		float fio = texture(ruido, vec2(an * 0.55 + s, r * 2.6 + t * 1.9)).r * 0.55 + texture(ruido, vec2(an * 1.6 - s, r * 5.5 + t * 2.6)).r * 0.45;
		float den = R - 0.42 * corpo;                          // miolo da lâmina
		float lam = smoothstep(den, R - 0.02, r) * smoothstep(R + 0.015, R - 0.015, r) * step(abs(ab), 1.0);
		float cauda = smoothstep(R - 1.15 * corpo, R - 0.1, r) * smoothstep(R, R - 0.05, r) * smoothstep(0.52, 0.74, fio) * corpo;
		float gume = smoothstep(R - 0.10, R - 0.02, r) * smoothstep(R + 0.012, R - 0.012, r) * corpo;
		al = max(lam * (0.28 + 0.60 * smoothstep(0.35, 0.65, fio)), cauda * 0.62);
		al = max(al, gume) * smoothstep(0.02, 0.16, corpo) * step(abs(ab), 0.985);
		c = mix(vec3(0.42, 0.88, 0.80), vec3(0.97, 1.0, 1.0), clamp(gume + fio * 0.6 * lam, 0.0, 1.0));
	} else if (modo == 1) {
		float x = UV.x;                                        // 1 = junto da flecha, 0 = longe
		float ab = mix(1.0, 0.30, pow(x, 0.7));
		float y = d.y / ab;
		float f1 = texture(ruido, vec2(x * 0.45 + t * 2.3 + s, y * 0.42 + s)).r;
		float f2 = texture(ruido, vec2(x * 0.90 + t * 3.6, y * 1.10 - s)).r;
		float fio = smoothstep(0.52, 0.74, f1 * 0.6 + f2 * 0.45);
		al = fio * smoothstep(1.0, 0.55, abs(y)) * smoothstep(0.0, 0.55, x) * 0.85;
		al += smoothstep(0.22, 0.0, abs(y)) * smoothstep(0.35, 1.0, x) * 0.30;
		al *= smoothstep(1.0, 0.78, x + (f2 - 0.5) * 0.12);                  // nasce suave, sem corte
		c = mix(vec3(0.55, 0.93, 0.86), vec3(1.0), fio);
	} else {
		float on = texture(ruido, vec2(atan(d.y, d.x) / TAU * 2.0 + t * 0.10, t * 0.16)).r - 0.5;
		float r = length(d) / (0.93 + on * 0.055);
		float z = sqrt(max(0.0, 1.0 - r * r));
		float lon = atan(d.x, z + 0.0001) / PI, lat = d.y;
		float f1 = texture(ruido, vec2(lon * 0.55 + lat * 0.35 - t * 0.42, lat * 1.5 + 0.08 * sin(lon * 6.0 + t))).r;
		float f2 = texture(ruido, vec2(lon * 1.10 - lat * 0.25 - t * 0.75, lat * 3.4)).r;
		float fio = smoothstep(0.50, 0.72, f1 * 0.62 + f2 * 0.42);
		float rim = pow(1.0 - z, 2.6);
		float dentro = smoothstep(1.0, 0.975, r);
		float br = smoothstep(0.17, 0.05, length(d - vec2(-0.46, -0.52))) + 0.6 * smoothstep(0.10, 0.02, length(d - vec2(-0.28, -0.68)));
		float baixo = smoothstep(0.10, 0.0, abs(length(d - vec2(0.0, -0.10)) - 0.90)) * smoothstep(0.2, 0.9, d.y);
		vec3 filme = 0.5 + 0.5 * cos(TAU * (vec3(0.0, 0.33, 0.67) + rim * 0.9 + f1 * 0.7 + t * 0.06));       // película que muda de cor, bem de leve
		c = mix(vec3(0.60, 0.95, 0.90), vec3(1.0), clamp(fio * 0.8 + br, 0.0, 1.0));
		c = mix(c, c * (0.75 + 0.5 * filme), 0.55 * rim);
		al = dentro * clamp(0.05 + rim * 0.88 + fio * (0.16 + 0.34 * (1.0 - z)) + br * 0.9 + baixo * 0.35, 0.0, 0.96);
	}
	al *= vc.a;
	COLOR = vec4(c * al, al);
}
