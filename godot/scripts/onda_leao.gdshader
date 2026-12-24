shader_type canvas_item;
render_mode blend_add;
// Onda do rugido: anéis de luz dourada correndo pelo chão, com fiapos de poeira acesa
uniform float u = 0.0;          // 0..1
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 v = p / max(r, 0.001);
	float n = ruido(v * 5.0 + vec2(u * 3.0, r * 4.0)) * 0.6 + ruido(v * 11.0 - vec2(r * 6.0, u * 4.0)) * 0.4;
	float s = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = u * 1.25 - float(i) * 0.13;
		if (k <= 0.0) continue;
		float R = 0.12 + 0.84 * (1.0 - pow(1.0 - min(k, 1.0), 2.4));
		float d = r - R - (n - 0.5) * 0.05;
		float forte = (1.0 - smoothstep(0.55, 1.0, k)) * (1.0 - 0.28 * float(i));
		s += (exp(-d * d * 2600.0) * 0.95 + step(d, 0.0) * exp(d * 11.0) * (0.10 + 0.32 * n)) * forte;
	}
	s *= 1.0 - smoothstep(0.90, 1.0, r);
	COLOR = vec4(mix(vec3(1.0, 0.42, 0.08), vec3(1.0, 0.90, 0.62), clamp(s, 0.0, 1.0)) * s, 1.0);
}
