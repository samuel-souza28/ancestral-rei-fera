shader_type canvas_item;
// mapa visto de cima: sombra das nuvens passando bem de leve e o escuro da noite do jogo
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float noite = 0.0;
uniform float fechado = 0.0;     // salas: sem nuvem nem noite

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float n = texture(ruido, UV * vec2(1.1, 0.7) + TIME * vec2(0.006, 0.0022)).r;
	c *= 1.0 - (1.0 - fechado) * 0.20 * smoothstep(0.52, 0.72, n) * (1.0 - noite);
	c = mix(c, c * vec3(0.46, 0.56, 0.86), noite * 0.85 * (1.0 - fechado));
	COLOR = vec4(c, COLOR.a);
}
