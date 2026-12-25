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
// bota de cristal: os pixels da bota antiga marcados no atlas (alfa ímpar) somem do desenho do Jin
uniform bool bota_on = false;
uniform sampler2D bota_tex : filter_nearest;
uniform vec4 bota;            // canto do recorte no atlas (xy) e na célula (zw)
uniform vec2 bota_wh;
uniform vec2 jin_off;
uniform vec2 jin_tam;         // tamanho da folha do Jin: as peças por cima dele usam o mesmo material e não são cortadas
// conjunto da mesma cor: 0 = cor da peça; 1 âmbar, 2 gelo, 3 noite
uniform int tema = 0;
vec3 pinta_tema(vec3 c) {
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b));
	float s = (mx - mn) / max(mx, 0.02);
	bool couro = c.r > c.b * 1.25 && c.r < 0.60 && l < 0.42 && s < 0.78;      // couro e correias ficam
	vec3 e, m, k;
	if (tema == 1) { e = vec3(0.13, 0.05, 0.02); m = vec3(0.86, 0.42, 0.08); k = vec3(1.0, 0.93, 0.66); }
	else if (tema == 2) { e = vec3(0.03, 0.07, 0.17); m = vec3(0.17, 0.55, 0.88); k = vec3(0.90, 1.0, 1.0); }
	else if (tema == 4) { e = vec3(0.15, 0.02, 0.03); m = vec3(0.80, 0.13, 0.08); k = vec3(1.0, 0.80, 0.42); }
	else { e = vec3(0.09, 0.03, 0.20); m = vec3(0.47, 0.24, 0.88); k = vec3(0.95, 0.88, 1.0); }
	vec3 o = l < 0.46 ? mix(e, m, smoothstep(0.02, 0.46, l)) : mix(m, k, smoothstep(0.46, 0.95, l));
	return mix(c, o, couro ? 0.12 : 0.92);
}
varying float ly;
varying float lx;
varying vec2 wpos;
void vertex() { ly = VERTEX.y; lx = VERTEX.x; wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
bool hill_cov(vec2 p) {
	if (p.x < 0.0 || p.y < 0.0 || p.x >= hill_size.x || p.y >= hill_size.y) return false;
	vec4 t = texture(hill_tex, (p + 0.5) / hill_size);
	float b = floor(t.r * 255.0 + 0.5) + floor(t.g * 255.0 + 0.5) * 256.0 - 1.0;
	return b > hill_feet || (hill_front && t.b > 0.5);
}
void fragment() {
	vec4 c = COLOR;   // no fragment, COLOR já vem com a textura vezes a cor do nó
	if (bota_on && distance(1.0 / TEXTURE_PIXEL_SIZE, jin_tam) < 1.0) {
		vec2 bp = floor(vec2(lx, ly) - jin_off - bota.zw);
		if (bp.x >= 0.0 && bp.y >= 0.0 && bp.x < bota_wh.x && bp.y < bota_wh.y) {
			float ba = floor(texelFetch(bota_tex, ivec2(bota.xy + bp), 0).a * 255.0 + 0.5);
			if (mod(ba, 2.0) > 0.5) c.a = 0.0;
		}
	}
	if (tema > 0) c.rgb = pinta_tema(c.rgb);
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
