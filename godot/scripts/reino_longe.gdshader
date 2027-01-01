shader_type canvas_item;
// o Reino dos Pequebites visto do mirante: janelas piscam, a lava corre, as quedas caem, a névoa passa e o Sol de Âmbar acende à noite
uniform sampler2D brilha : filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float anda = 0.0;
uniform float noite = 0.5;

float faixa(vec2 p, vec2 a, vec2 b, float l) {
	vec2 ab = b - a;
	float k = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return smoothstep(l, l * 0.35, length((p - a - ab * k) * vec2(2.33, 1.0)));
}

void fragment() {
	// três distâncias: o que está perto (embaixo e nas pontas) anda mais que o fundo
	float perto = clamp(0.35 + 0.75 * UV.y + 0.5 * pow(abs(UV.x - 0.5) * 2.0, 3.0), 0.0, 1.6);
	vec2 uv = vec2(0.5 + (UV.x - 0.5) * 0.90 + anda * perto, 0.04 + UV.y * 0.955);
	// lava: o desenho escorre
	vec3 b0 = texture(brilha, uv).rgb;
	float quente = smoothstep(0.35, 0.8, b0.r);
	float n1 = texture(ruido, uv * vec2(5.0, 9.0) - vec2(0.0, t * 0.055)).r;
	float lava = quente * smoothstep(0.55, 0.62, uv.x) * smoothstep(0.55, 0.60, uv.y) * smoothstep(0.80, 0.74, uv.x);
	vec2 d = vec2((n1 - 0.5) * 0.010, (n1 - 0.5) * 0.014) * lava;
	vec3 c = texture(TEXTURE, uv + d).rgb;
	vec3 b = texture(brilha, uv + d).rgb;
	// janelas e fogos: cada pedacinho no seu tempo
	vec2 q = floor(uv * vec2(150.0, 66.0));
	float h = fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453);
	float pisca = 0.80 + 0.20 * sin(t * (1.2 + 3.0 * h) + h * 40.0);
	pisca *= 1.0 - 0.55 * smoothstep(0.93, 1.0, sin(t * 0.23 + h * 90.0));
	c += b * (0.30 + 0.45 * noite) * pisca;
	c += b * lava * (0.55 * n1 + 0.25 * sin(t * 1.7 + uv.y * 40.0));
	// as duas quedas d'água
	float q1 = max(faixa(uv, vec2(0.078, 0.35), vec2(0.088, 0.58), 0.030), faixa(uv, vec2(0.142, 0.66), vec2(0.156, 0.90), 0.034));
	float fio = texture(ruido, vec2(uv.x * 22.0, uv.y * 2.2 - t * 0.42)).r;
	c += vec3(0.55, 0.75, 0.90) * q1 * smoothstep(0.45, 0.80, fio) * 0.42;
	// o Sol de Âmbar
	float s = length((uv - vec2(0.50, 0.02)) * vec2(2.33, 1.0));
	float pulso = 0.92 + 0.08 * sin(t * 0.7);
	c += vec3(1.0, 0.70, 0.30) * (0.10 + 0.55 * noite) * exp(-s * s * 7.0) * pulso;
	c += vec3(1.0, 0.82, 0.50) * (0.12 + 0.30 * noite) * exp(-s * s * 60.0) * pulso;
	// névoa em duas camadas, que passa devagar
	float m1 = texture(ruido, uv * vec2(1.3, 1.0) + vec2(t * 0.006, 0.0)).r;
	float m2 = texture(ruido, uv * vec2(2.4, 1.7) - vec2(t * 0.011, 0.3)).r;
	float nev = smoothstep(0.42, 0.95, uv.y) * smoothstep(0.35, 0.85, m1 * 0.6 + m2 * 0.5);
	c = mix(c, vec3(0.42, 0.50, 0.60), nev * 0.46);
	c *= 0.90 + 0.16 * noite;
	COLOR = vec4(c, COLOR.a);
}
