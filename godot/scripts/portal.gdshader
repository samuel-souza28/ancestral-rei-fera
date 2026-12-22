// Luz do portal somada à pedra. Mapa: R sulcos do piso, G clarão nas lajes e pedras, B distância do meio (/1,6).
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float k = 0.4;          // 0,38 parado .. 1 com o Jin no meio
uniform float carga = 0.0;      // 0..1 enquanto carrega o teleporte
uniform float atras = 0.0;      // 1: só as pedras altas do fundo (ficam na ordem de desenho do Jin)
uniform vec2 meio = vec2(269.2, 286.4);   // em pontos da textura

void fragment() {
	vec4 m = texture(TEXTURE, UV);
	float q = m.b * 1.6;
	vec2 d = (UV / TEXTURE_PIXEL_SIZE - meio) / vec2(1.0, 0.6);
	float ang = atan(d.y, d.x);
	float t = TIME;
	// ondas calmas que nascem no meio e correm para fora; aceleram na carga
	float onda = 0.5 + 0.5 * sin(q * 8.0 - t * 1.7);
	float rapida = pow(0.5 + 0.5 * sin(q * 11.0 - t * 9.0), 3.0);
	// dois brilhos que dão a volta pelos canais, em sentidos opostos
	float volta = pow(0.5 + 0.5 * cos(ang - t * 0.9), 10.0) * smoothstep(0.52, 0.58, q) * (1.0 - smoothstep(0.72, 0.80, q))
		+ pow(0.5 + 0.5 * cos(ang + t * 1.3 + 2.0), 8.0) * (1.0 - smoothstep(0.34, 0.42, q));
	float cintila = 0.92 + 0.08 * sin(t * 5.3 + ang * 3.0) * sin(t * 3.1);
	float s = m.r * (0.34 + 0.40 * onda + 0.55 * volta + carga * (0.45 + 0.6 * rapida)) * cintila;
	float g = m.g * (0.42 + 0.26 * onda + 0.75 * carga);
	vec3 azul = vec3(0.22, 0.62, 1.0);
	vec3 claro = vec3(0.70, 0.92, 1.0);
	vec3 ouro = vec3(1.0, 0.86, 0.52);
	vec3 c = mix(azul, claro, clamp(s * 0.9, 0.0, 1.0)) * s + ouro * m.r * volta * 0.30 + azul * g * 0.62;
	float ver = 1.0;
	if (atras > 0.5) {
		ver = smoothstep(0.97, 1.03, q) * (1.0 - smoothstep(0.42, 0.50, UV.y));
	}
	COLOR = vec4(c * k * 1.25 * ver, 1.0);
}
