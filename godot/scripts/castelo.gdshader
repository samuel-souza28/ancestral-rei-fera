// Castelo do reino: as bandeiras das torres tremulam presas ao mastro; o resto da arte fica parado.
shader_type canvas_item;
uniform float vento = 0.4;

vec2 tremula(vec2 p, vec4 r, float fase, float forca) {      // r: x do mastro, y de cima, largura, altura (na arte de 512)
	vec2 q = (p - r.xy) / r.zw;
	if (q.x < 0.0 || q.x > 1.25 || q.y < -0.45 || q.y > 1.45) return vec2(0.0);
	float v = 2.6 + 2.4 * vento;
	float solta = smoothstep(0.04, 0.55, q.x);
	float o = sin(q.x * 6.5 - TIME * v * 1.7 + fase) + 0.45 * sin(q.x * 11.0 - TIME * v * 2.6 + fase * 2.0);
	float puxa = 0.10 + 0.07 * sin(TIME * v * 0.8 + fase);
	return vec2(q.x * puxa * r.z * 0.6, o * r.w * 0.17) * solta * forca;
}

void fragment() {
	vec2 p = UV * 512.0;
	vec2 d = tremula(p, vec4(290.5, 30.0, 34.0, 18.0), 0.0, 1.0)
		+ tremula(p, vec4(177.0, 89.0, 29.0, 17.0), 1.9, 1.0)
		+ tremula(p, vec4(352.5, 122.0, 29.0, 17.0), 3.7, 1.0);
	vec4 c = texture(TEXTURE, (p + d) / 512.0);
	// bandeiras de dentro do pátio: só o pano azul se mexe, a pedra em volta não
	vec2 e = tremula(p, vec4(214.0, 311.0, 27.0, 18.0), 0.8, 0.9) + tremula(p, vec4(377.0, 280.0, 28.0, 18.0), 2.6, 0.9);
	if (e != vec2(0.0)) {
		vec4 n = texture(TEXTURE, (p + e) / 512.0);
		float azul = smoothstep(0.10, 0.22, n.b - n.r);
		float antes = smoothstep(0.10, 0.22, c.b - c.r);
		c = mix(c, n, max(azul, antes * 0.75));
	}
	COLOR = c;
}
