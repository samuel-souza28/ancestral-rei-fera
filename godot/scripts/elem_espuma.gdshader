shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Lençol de espuma que a onda deixa no chão: avança, para, recua um pouco e seca em rendas.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float de = 0.0;         // onde começa e onde vai a beirada (0 a 1, no sentido da onda)
uniform float ate = 0.0;
uniform float seca = 0.0;
uniform float k = 1.0;
void fragment() {
	vec2 p = UV * vec2(1.25, 1.0);
	float n = texture(ruido, p * 0.9 + vec2(-t * 0.05, 0.0)).r;
	float m = texture(ruido, p.yx * 2.3 + vec2(0.3, -t * 0.09)).r;
	float o = texture(ruido, p * 4.6 + 0.6).r;
	float meio = abs(UV.y - 0.5) * 2.0;
	float beira = ate - meio * meio * 0.16 + (n - 0.5) * 0.13 + 0.018 * sin(UV.y * 40.0 + t * 5.0);
	float dentro = smoothstep(0.0, 0.012, beira - UV.x) * smoothstep(de - 0.10, de + 0.10, UV.x + (m - 0.5) * 0.1) * smoothstep(1.0, 0.74, meio + (n - 0.5) * 0.3) * smoothstep(0.02, 0.16, UV.x) * smoothstep(1.0, 0.93, UV.x);
	float linha = smoothstep(0.075, 0.0, beira - UV.x);
	float renda = smoothstep(0.13, 0.0, abs(n - 0.5)) + smoothstep(0.10, 0.0, abs(m - 0.5)) * 0.8 + (o - 0.5) * 0.9;
	float frente = smoothstep(0.34, 0.02, beira - UV.x);             // cheia perto da beirada, em rendas para trás
	float cheia = mix(mix(0.05, 0.95, frente), -0.40, seca);
	float es = clamp(smoothstep(0.0, 0.5, renda + cheia - 0.45) + linha * (1.0 - seca * 0.8), 0.0, 1.0);
	float mol = 0.40 * (1.0 - smoothstep(0.55, 1.0, seca));               // chão molhado
	vec3 c = mix(vec3(0.16, 0.42, 0.52), vec3(0.95, 1.0, 1.0), es);
	float al = dentro * k * max(mol, es * 0.92 * (1.0 - smoothstep(0.75, 1.0, seca)));
	COLOR = vec4(c * al, al);
}
