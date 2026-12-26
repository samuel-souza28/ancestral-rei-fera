// A oficina acesa à noite, somada por cima da escuridão. Monta a cena de uma vez: parede, o dono na frente dela e a bigorna (ou o toco) na frente do dono,
// para a luz da parede não atravessar ninguém. TEXTURE: a arte do térreo já quente; alfa = quanta luz chega ali.
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform sampler2D dono : filter_linear;
uniform sampler2D frente : filter_linear;
uniform vec4 quadro;                  // pedaço da folha do dono, em uv: canto e tamanho
uniform vec2 pe;                      // onde ele pisa
uniform vec4 caixa;                   // canto (a partir do pé) e tamanho do desenho dele
uniform vec4 caixa_f = vec4(0.0);     // o mesmo para o que fica na frente
uniform vec2 jin = vec2(-99999.0);
uniform float na_frente = 0.0;        // o Jin está na frente da oficina: o corpo dele tapa a luz
uniform float furo = 0.0;             // está atrás: o mesmo furo macio da parede
uniform float forca = 0.0;
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 a = texture(TEXTURE, UV);
	vec3 c = a.rgb;
	vec2 q = (w - pe - caixa.xy) / caixa.zw;
	vec2 t = vec2(textureSize(dono, 0));
	vec2 s = quadro.xy + clamp(q * quadro.zw, 0.5 / t, quadro.zw - 0.5 / t);
	vec4 d = texture(dono, s);
	float m = d.a * step(0.0, q.x) * step(0.0, q.y) * step(q.x, 1.0) * step(q.y, 1.0);
	if (caixa_f.z > 0.0) {
		vec2 f = (w - pe - caixa_f.xy) / caixa_f.zw;
		m *= 1.0 - texture(frente, clamp(f, 0.0, 1.0)).a * step(0.0, f.x) * step(0.0, f.y) * step(f.x, 1.0) * step(f.y, 1.0);
	}
	c = mix(c, d.rgb * vec3(1.0, 0.80, 0.56), m);
	float corpo = min(length((w - jin + vec2(0.0, 90.0)) / vec2(29.0)), length((w - jin + vec2(0.0, 38.0)) / vec2(27.0, 46.0)));
	float k = mix(1.0, smoothstep(0.82, 1.22, corpo), na_frente);
	k *= 1.0 - 0.86 * furo * (1.0 - smoothstep(0.55, 1.0, length((w - jin + vec2(0.0, 52.0)) / vec2(118.0, 132.0))));
	COLOR = vec4(c * a.a * forca * k, 1.0);
}
