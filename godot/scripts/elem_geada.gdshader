shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Geada que cresce no chão, com veios de cristal e brilhos que piscam.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float k = 1.0;                // quanto cresceu
uniform float a = 1.0;
uniform vec2 raz = vec2(1.0, 1.0);
uniform vec2 seme = vec2(0.0);
void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	vec2 p = d * raz + seme;
	float r = length(d);
	float n = texture(ruido, p * 0.42).r;
	float m = texture(ruido, p.yx * 1.10 + 0.3).r;
	float fino = texture(ruido, p * 2.7 + 0.7).r;
	float veio = 0.55 * smoothstep(0.030, 0.0, abs(n - 0.5)) + 0.35 * smoothstep(0.035, 0.0, abs(m - 0.5)) + 0.8 * smoothstep(0.50, 0.75, fino) * smoothstep(0.35, 0.65, m);      // flores de geada, sem riscos fortes
	float raio = atan(d.y, d.x);
	float ponta = 0.10 * sin(raio * 9.0 + n * 8.0) + 0.24 * (m - 0.5);
	float al = smoothstep(k, k - 0.24, r + ponta) * smoothstep(1.0, 0.86, r);
	vec3 c = mix(vec3(0.42, 0.72, 0.92), vec3(0.93, 0.99, 1.0), clamp(veio * 0.8 + (n - 0.4) * 0.6, 0.0, 1.0));
	float pisca = smoothstep(0.80, 0.95, texture(ruido, p * 3.1).r) * (0.5 + 0.5 * sin(t * 4.0 + m * 40.0));
	c += pisca * 0.6;
	al *= (0.50 + 0.30 * clamp(veio, 0.0, 1.0)) * a;
	COLOR = vec4(min(c, vec3(1.0)) * al, al);
}
