// O PADRÃO de toda água das cavernas (escolha do Samuel, 30/12): a pincelada da cachoeira e a espuma dela. Queda, riacho e lagoa só mudam o sentido, a pressa e o tom.
// a velocidade é sempre a mesma na largura toda: se mudasse com x, a água viraria chiado depois de alguns minutos de jogo.
float h(vec2 q) { q = fract(q * vec2(0.1031, 0.1130)); q += dot(q, q.yx + 33.33); return fract((q.x + q.y) * q.x * 7.13); }
float n(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
// ac = px atravessado, al = px ao longo da corrente, v = px por segundo, br = quanto dos fios claros
vec3 agua(float ac, float al, float tt, float v, float fase, float br) {
	float a = n(vec2(ac * 0.085 + fase, (al - tt * v) * 0.014));
	float b = n(vec2(ac * 0.21 + fase * 2.0, (al - tt * v * 1.42) * 0.022));
	vec3 c = mix(vec3(0.125, 0.345, 0.420), vec3(0.285, 0.600, 0.675), smoothstep(0.30, 0.68, a));
	return mix(c, vec3(0.80, 0.955, 0.985), smoothstep(0.58, 0.76, b * 0.62 + a * 0.42) * br);
}
// es = quanto há de espuma naquele ponto (já com o recorte de rabisco); devolve o quanto cobre: x a de baixo, y a branca
float rabisco(vec2 q, float tt) { return 0.75 * (n(vec2(q.x * 0.10, q.y * 0.16 - tt * 2.6)) - 0.5) + 0.35 * (n(vec2(q.x * 0.27 + tt * 1.7, q.y * 0.3)) - 0.5); }
vec3 espuma(vec3 c, float es, float tom) {
	c = mix(c, vec3(0.62, 0.86, 0.91) * tom, smoothstep(0.16, 0.30, es) * 0.85);
	return mix(c, vec3(0.95, 1.0, 1.0) * tom, smoothstep(0.48, 0.60, es) * 0.95);
}
