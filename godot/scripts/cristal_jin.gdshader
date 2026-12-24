shader_type canvas_item;
// A duplicata: o mesmo desenho do Jin talhado em cristal (facetas presas ao corpo, arestas claras e um reflexo que passa)
uniform vec2 grade = vec2(1.0);
uniform float t = 0.0;
uniform float forma = 1.0;      // 0 a 1: os cristais se juntam de baixo para cima
// bota de cristal: os pixels da bota antiga marcados no atlas (alfa ímpar) somem do desenho do Jin
uniform bool bota_on = false;
uniform sampler2D bota_tex : filter_nearest;
uniform vec4 bota;            // canto do recorte no atlas (xy) e na célula (zw)
uniform vec2 bota_wh;
uniform vec2 jin_off;
uniform vec2 jin_tam;         // tamanho da folha do Jin: as peças por cima dele usam o mesmo material e não são cortadas
varying vec4 vc;
varying vec2 lo;
void vertex() { vc = COLOR; lo = VERTEX; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (bota_on && distance(1.0 / TEXTURE_PIXEL_SIZE, jin_tam) < 1.0) {
		vec2 bp = floor(lo - jin_off - bota.zw);
		if (bp.x >= 0.0 && bp.y >= 0.0 && bp.x < bota_wh.x && bp.y < bota_wh.y) {
			float ba = floor(texelFetch(bota_tex, ivec2(bota.xy + bp), 0).a * 255.0 + 0.5);
			if (mod(ba, 2.0) > 0.5) c.a = 0.0;
		}
	}
	vec2 cel = fract(UV * grade);
	vec2 px = cel / (TEXTURE_PIXEL_SIZE * grade);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec2 q = px / 17.0;
	vec2 i = floor(q), f = fract(q);
	float d1 = 9.0, d2 = 9.0, id = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + vec2(h(i + g), h(i + g + 5.1)) - f);
		if (d < d1) { d2 = d1; d1 = d; id = h(i + g + 2.7); } else if (d < d2) { d2 = d; }
	}
	float k = clamp(l * 1.12 + (id - 0.5) * 0.26, 0.0, 1.0);
	vec3 o = mix(vec3(0.03, 0.12, 0.30), vec3(0.16, 0.55, 0.84), smoothstep(0.02, 0.42, k));
	o = mix(o, vec3(0.80, 0.97, 1.0), smoothstep(0.38, 0.92, k));
	float aresta = 1.0 - smoothstep(0.015, 0.075, d2 - d1);
	o += vec3(0.35, 0.65, 0.75) * aresta * smoothstep(0.10, 0.35, l) * 0.55;
	float s = fract((cel.x + cel.y * 0.8) * 0.9 - t * 0.35);
	o += vec3(0.7, 0.9, 1.0) * (1.0 - smoothstep(0.0, 0.05, abs(s - 0.5))) * 0.40;
	float corte = step(1.0 - forma * 1.08 + (id - 0.5) * 0.12, cel.y);
	o += vec3(0.6, 0.9, 1.0) * (1.0 - smoothstep(0.0, 0.07, abs(cel.y - (1.0 - forma * 1.08)))) * step(forma, 0.999);
	COLOR = vec4(o, c.a * 0.94 * corte) * vc;
}
