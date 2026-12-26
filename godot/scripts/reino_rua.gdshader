// Ruas do Reino Nobre por cima do gramado pintado por código. O mapa (assets/reino/ruas.png, 8 px por ponto) guarda a distância até a beirada
// da rua (R) e da terra (G) e o pé das casas (B); a beirada é quebrada por ruído e pelas próprias pedras, para não haver linha reta.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D mapa : filter_linear;
uniform sampler2D rua : filter_linear, repeat_enable;
uniform sampler2D terra : filter_linear, repeat_enable;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform vec2 origem;
uniform vec2 tam;
varying vec2 w;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - origem; }

void fragment() {
	vec3 m = texture(mapa, w / tam).rgb;
	float n = texture(ruido, w / 620.0).r - 0.5;
	float n2 = texture(ruido, w / 171.0 + 0.37).r - 0.5;
	float g = texture(ruido, w / 2300.0).r - 0.5;
	float d = (m.r * 255.0 - 128.0) / 0.6;
	float dt = (m.g * 255.0 - 128.0) / 0.6;
	// calçamento em perspectiva: fileiras a 45 graus, chão achatado e a frente de cada pedra descendo sobre a junta (tools/reino_calca.py)
	vec2 q = vec2(w.x, w.y / 0.60);
	vec2 q2 = vec2(w.x, (w.y - 3.2) / 0.60);
	vec3 pe = texture(rua, vec2(q.x + q.y, q.y - q.x) * 0.70710678 / 720.0).rgb;
	vec3 ci = texture(rua, vec2(q2.x + q2.y, q2.y - q2.x) * 0.70710678 / 720.0).rgb;
	float ha = clamp((dot(pe, vec3(0.333)) - 0.345) / 0.10, 0.0, 1.0);
	float hb = clamp((dot(ci, vec3(0.333)) - 0.345) / 0.10, 0.0, 1.0);
	pe = mix(pe, ci * 0.50, hb * (1.0 - ha)) * (1.0 + 0.10 * (ha - hb));
	vec3 te = texture(terra, w / vec2(512.0, 320.0)).rgb * 0.86;
	float lu = dot(pe, vec3(0.333)) - 0.50;
	float kr = smoothstep(-3.0, 4.0, d + n * 34.0 + n2 * 14.0 + lu * 46.0);
	float kt = max(smoothstep(-8.0, 12.0, d + 30.0 + n * 78.0 + n2 * 30.0), smoothstep(-8.0, 10.0, dt + n * 62.0 + n2 * 30.0));
	float beira = 1.0 - 0.34 * smoothstep(20.0, 0.0, d + n * 34.0) * kr;
	pe *= (1.0 + 0.16 * g) * beira;
	te *= 1.0 + 0.18 * g;
	vec3 c = mix(te, pe, kr);
	float a = max(kr, kt);
	float s = m.b * 0.72;                       // o chão escurece junto da parede
	COLOR = vec4(c * (1.0 - s) * a, a + s * (1.0 - a));
	COLOR.rgb /= max(COLOR.a, 0.001);
}
