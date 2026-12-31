shader_type canvas_item;
render_mode blend_mix, unshaded;
// Bosque de Cogumelos: pó de esporos que paira no andar inteiro, em véus que se arrastam e se desfazem. No mundo (não gruda na tela).
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform vec2 canto = vec2(0.0);      // ponto do mundo no alto à esquerda do retângulo
uniform vec2 tam = vec2(1600.0, 900.0);
uniform vec2 jin = vec2(0.0);
uniform float forca = 1.0;
void fragment() {
	vec2 w = canto + UV * tam;
	vec2 q = w * vec2(0.00085, 0.00150);
	float a = texture(ruido, q + vec2(t * 0.0060, -t * 0.0022)).r;
	float b = texture(ruido, q * 2.3 + vec2(-t * 0.0090, t * 0.0040) + a * 0.16).r;
	float n = smoothstep(0.40, 0.86, a * 0.62 + b * 0.38);
	float perto = 1.0 - 0.62 * exp(-dot(w - jin, w - jin) / 30000.0);      // abre em volta do Jin
	float gr = texture(ruido, w * vec2(0.021, 0.027) + vec2(t * 0.02, t * 0.05)).r;       // grãos finos dentro do véu
	vec3 cor = mix(vec3(0.16, 0.34, 0.31), vec3(0.36, 0.62, 0.50), b);
	cor += vec3(0.30, 0.44, 0.30) * smoothstep(0.74, 0.90, gr) * n;
	COLOR = vec4(cor, n * 0.30 * perto * forca);
}
