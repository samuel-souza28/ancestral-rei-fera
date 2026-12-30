shader_type canvas_item;
// lagoa das cavernas: água escura; UV.x = 0 no meio e 1 na margem. As luzes de perto (foco: x, y, força) descem em reflexos partidos pelas ondas.
uniform float t = 0.0;
uniform vec3 foco[6];
uniform vec3 tinta[6];
varying vec2 w;
void vertex() { w = VERTEX; }
void fragment() {
	float m = UV.x;
	float o1 = sin(w.y * 0.115 + sin(w.x * 0.021 + t * 0.55) * 2.2 - t * 0.9);
	float o2 = sin(w.y * 0.23 - w.x * 0.016 + sin(w.x * 0.047 - t * 0.4) * 1.6 + t * 1.2);
	vec3 cor = mix(vec3(0.020, 0.075, 0.115), vec3(0.055, 0.175, 0.215), smoothstep(0.35, 1.0, m));
	float fio = smoothstep(0.80, 1.0, o1 * 0.62 + o2 * 0.42);
	cor += vec3(0.07, 0.17, 0.19) * fio * (0.35 + 0.65 * smoothstep(0.2, 0.9, sin(w.x * 0.013 + w.y * 0.009 + t * 0.2)));
	for (int i = 0; i < 6; i++) {
		float dy = w.y - foco[i].y;
		float dx = (w.x - foco[i].x + o1 * 7.0 + o2 * 4.0) / (24.0 + dy * 0.16);
		float r = exp(-dx * dx) * smoothstep(-14.0, 22.0, dy) * exp(-max(dy, 0.0) / 120.0) * foco[i].z;
		cor += tinta[i] * r * (0.16 + 0.80 * smoothstep(-0.1, 0.75, o1 * 0.55 + o2 * 0.5));
	}
	float b = m + 0.012 * sin(t * 1.1 + w.x * 0.05) + 0.010 * sin(w.y * 0.07 - t * 0.8);          // ondinha que bate na margem
	cor += vec3(0.16, 0.32, 0.34) * (1.0 - smoothstep(0.0, 0.016, abs(b - 0.925))) * 0.75;
	cor += vec3(0.10, 0.22, 0.24) * (1.0 - smoothstep(0.0, 0.012, abs(b - 0.86))) * 0.45;
	COLOR = vec4(cor, 1.0);
}
