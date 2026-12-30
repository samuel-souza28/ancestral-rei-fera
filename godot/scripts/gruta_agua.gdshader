shader_type canvas_item;
// lagoa das cavernas: a mesma pincelada da cachoeira, parada, deitada e bem mais escura; UV.x = 0 no meio e 1 na margem.
// As luzes de perto (foco: x, y, força) descem em reflexos partidos pela água.
#include "res://scripts/gruta_agua_padrao.gdshaderinc"
uniform float t = 0.0;
uniform float claro = 1.0;
uniform vec3 foco[6];
uniform vec3 tinta[6];
varying vec2 w;
void vertex() { w = VERTEX; }
void fragment() {
	float m = UV.x;
	float o1 = sin(w.y * 0.115 + sin(w.x * 0.021 + t * 0.55) * 2.2 - t * 0.9);
	float y = w.y + 5.0 * sin(w.x * 0.024 + t * 0.5) + 2.5 * sin(w.x * 0.061 - t * 0.7);          // a pincelada ondula
	vec3 c = agua(y, w.x, t, 9.0, 3.0, 0.50);
	float tom = mix(0.27, 0.38, smoothstep(0.30, 1.0, m));                                       // o fundo é mais escuro no meio
	vec3 cor = c * tom;
	for (int i = 0; i < 6; i++) {
		float dy = w.y - foco[i].y;
		float dx = (w.x - foco[i].x + o1 * 9.0) / (24.0 + dy * 0.16);
		float r = exp(-dx * dx) * smoothstep(-14.0, 22.0, dy) * exp(-max(dy, 0.0) / 120.0) * foco[i].z;
		cor += tinta[i] * r * (0.10 + 1.5 * c.g * c.g);
	}
	float es = 0.42 - abs(m - 0.955 + 0.012 * sin(t * 1.1 + w.x * 0.05)) / 0.040 + rabisco(w, t * 0.28) * 1.5;      // espuma rala que bate na margem
	cor = espuma(cor, es, 0.40);
	COLOR = vec4(cor * claro, 1.0);
}
