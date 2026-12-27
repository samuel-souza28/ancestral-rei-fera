// Ondas do pano. modo 0: pendurado na vara (balança mais embaixo); 1: preso no mastro (a onda corre para a ponta); 2: varal. Devolve de onde ler o pano e, em z, a luz da dobra.
vec3 onda_pano(vec2 u, int modo, float preso, float fase, float tempo) {
	float raj = 0.65 + 0.35 * sin(tempo * 0.6 + fase * 0.3);
	if (modo == 1) {
		float k = smoothstep(preso, 1.0, u.x);
		float o = u.x * 9.0 - tempo * 4.6 + fase;
		return vec3(u.x, u.y + sin(o) * 0.030 * k * raj, cos(o) * 0.13 * k);
	}
	float k = smoothstep(preso, 1.0, u.y);
	if (modo == 2) k = smoothstep(preso, 0.45, u.y) * 0.45;
	float o = tempo * 1.7 + fase + u.y * 3.2 + (modo == 2 ? u.x * 9.0 : 0.0);
	float x = u.x + (sin(o) * 0.030 + sin(tempo * 2.9 + fase * 2.0 + u.y * 6.0) * 0.010) * k * raj;
	return vec3(x, u.y, sin(x * 7.0 + o) * 0.07 * k);
}
float dentro_pano(vec2 u) { return step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0); }
