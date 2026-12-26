// Água das três bacias da fonte. TEXTURE é a própria pedra: o fundo aparece torcido pela onda. mapa: R água, G beirada (espuma), B qual bacia.
shader_type canvas_item;
uniform sampler2D mapa : filter_linear;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform vec2 jin = vec2(-99999.0);
uniform float forca = 1.0;
uniform float noite = 0.0;
const vec2 T = vec2(727.0, 636.0);
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }

float anel(vec2 q, vec2 c, float s) {              // rodas que se abrem de onde a queda bate
	float d = length(q - c);
	return sin(d * 0.36 - TIME * 7.0 + s) * exp(-d * 0.026) * smoothstep(2.0, 14.0, d);
}

float altura(vec2 q, float grande) {
	float a = texture(ruido, q / 300.0 + vec2(TIME * 0.020, TIME * 0.013)).r;
	float b = texture(ruido, q / 171.0 - vec2(TIME * 0.026, TIME * 0.018)).r;
	float h = (a + b - 1.0) * 1.3;
	if (grande > 0.5) {
		h += 0.34 * (anel(q, vec2(542.0, 756.0), 0.0) + anel(q, vec2(490.0, 911.0), 1.7) + anel(q, vec2(364.0, 975.0), 3.1) + anel(q, vec2(238.0, 911.0), 4.4) + anel(q, vec2(186.0, 756.0), 5.6));
	} else {
		h += 0.30 * sin(length(q - vec2(364.0, 400.0)) * 0.42 - TIME * 6.0);
	}
	return h;
}

void fragment() {
	vec4 m = texture(mapa, UV);
	vec2 p = UV * T;
	float grande = 1.0 - smoothstep(0.15, 0.35, m.b);
	vec2 q = vec2(p.x, p.y / 0.4643);               // chão da bacia visto de cima
	float h = altura(q, grande);
	vec2 g = vec2(altura(q + vec2(4.0, 0.0), grande) - h, altura(q + vec2(0.0, 4.0), grande) - h);
	vec3 pedra = texture(TEXTURE, UV + g * vec2(15.0, 8.0) / T).rgb;
	// luz dançando no fundo
	float c1 = texture(ruido, q / 118.0 + vec2(TIME * 0.045, -TIME * 0.020)).r;
	float c2 = texture(ruido, q / 118.0 + vec2(-TIME * 0.032, TIME * 0.041) + 0.43).r;
	float teia = pow(clamp(1.0 - abs(c1 - c2) * 6.5, 0.0, 1.0), 3.0);
	vec3 claro = vec3(0.36, 0.80, 0.90);
	vec3 fundo = vec3(0.05, 0.36, 0.56);
	float meio = smoothstep(290.0, 90.0, length(q - vec2(364.0, 800.0))) * grande;
	vec3 c = mix(pedra * claro * 1.12, fundo, 0.44 - 0.12 * meio + 0.06 * h);
	c += vec3(0.42, 0.72, 0.72) * teia * (0.34 + 0.16 * meio) * (1.0 - 0.5 * noite);
	// céu refletido na crista das ondas
	float crista = smoothstep(0.10, 0.42, -g.y * 1.6 + g.x * 0.7);
	c = mix(c, vec3(0.78, 0.95, 1.0), crista * 0.55);
	float faisca = smoothstep(0.80, 0.97, texture(ruido, q / 61.0 + vec2(TIME * 0.11, TIME * 0.07)).r + 0.22 * h) * smoothstep(0.45, 0.8, c1);
	c += vec3(0.9, 0.98, 1.0) * faisca * 0.8;
	// espuma rala na beirada
	float es = m.g * (0.45 + 0.75 * texture(ruido, q / 83.0 + vec2(TIME * 0.03, 0.0)).r) + 0.10 * h;
	c = mix(c, vec3(0.90, 0.98, 1.0), smoothstep(0.52, 0.86, es) * 0.62);
	vec2 d = (w - jin + vec2(0.0, 52.0)) / vec2(118.0, 132.0);
	COLOR = vec4(c, m.r * 0.97 * mix(1.0, smoothstep(0.55, 1.0, length(d)), 1.0 - forca));
}
