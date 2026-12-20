// drawJinShade da v508: o Jin escurece na cor das sombras (8,14,13) conforme está na sombra das árvores.
// Dentro d'água (zona 3), a parte abaixo da linha da água (WET_LINE_UP = 17 px acima do pé) recebe
// a tinta azul rgba(34,104,136,.68) por cima (drawPlayer da v508). wet_y é a linha em coordenadas do
// próprio sprite, para valer também no reflexo espelhado.
shader_type canvas_item;
uniform float shade = 0.0;
uniform float wet_y = 1e9;
// colina: o Jin no chão perto dela some atrás da pedra cuja base fica mais ao sul que os pés (drawPlayerHillOccluded)
uniform bool hill_on = false;
uniform sampler2D hill_tex : filter_nearest;
uniform vec2 hill_origin;
uniform vec2 hill_size;
uniform float hill_feet;
uniform bool hill_front = false;
varying float ly;
varying vec2 wpos;
void vertex() { ly = VERTEX.y; wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
bool hill_cov(vec2 p) {
	if (p.x < 0.0 || p.y < 0.0 || p.x >= hill_size.x || p.y >= hill_size.y) return false;
	vec4 t = texture(hill_tex, (p + 0.5) / hill_size);
	float b = floor(t.r * 255.0 + 0.5) + floor(t.g * 255.0 + 0.5) * 256.0 - 1.0;
	return b > hill_feet || (hill_front && t.b > 0.5);
}
void fragment() {
	vec4 c = COLOR;   // no fragment, COLOR já vem com a textura vezes a cor do nó
	if (hill_on) {
		vec2 p = floor(wpos - hill_origin);
		bool on = hill_cov(p);
		// frestas de 1 a 2 px entre peças não deixam aparecer fiapo do Jin
		if (!on && hill_cov(p - vec2(1.0, 0.0)) && (hill_cov(p + vec2(1.0, 0.0)) || hill_cov(p + vec2(2.0, 0.0)))) on = true;
		if (!on && hill_cov(p - vec2(0.0, 1.0)) && hill_cov(p + vec2(0.0, 1.0))) on = true;
		if (on) c.a = 0.0;
	}
	if (ly >= wet_y) c.rgb = mix(c.rgb, vec3(34.0, 104.0, 136.0) / 255.0, 0.68);
	c.rgb = mix(c.rgb, vec3(8.0, 14.0, 13.0) / 255.0, shade);
	COLOR = c;
}
