shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Tornado: um funil de ar em três dimensões. UV.x = volta, UV.y = altura (0 chão, 1 boca). O ar gira, sobe, se rasga em fios e o funil serpenteia.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float k = 1.0;            // presença
uniform float alt = 215.0;
uniform float casca = 1.0;        // 1 = funil de dentro, 1.3 = véu solto por fora
varying float vfr;
varying float vr;
void vertex() {
	float a = UV.x * TAU, h = UV.y;
	float bo = texture(ruido, vec2(h * 0.7 - t * 0.35, t * 0.12)).r - 0.5;
	float on = texture(ruido, vec2(UV.x + t * 0.5, h * 1.6 - t * 0.6)).r - 0.5;
	float r = (4.0 + 46.0 * pow(h, 0.85) + 72.0 * pow(h, 2.2)) * (1.0 + 0.45 * bo + 0.22 * on) * mix(0.25, 1.0, k) * casca;
	vec2 c = vec2(sin(h * 3.6 - t * 3.1) * 17.0 + sin(h * 7.0 + t * 4.7) * 5.0, cos(h * 3.0 - t * 2.6) * 7.0) * h;
	vfr = sin(a);
	vr = cos(a);
	VERTEX = vec2(cos(a) * r + c.x, sin(a) * r * 0.36 + c.y - h * alt * mix(0.35, 1.0, k));
}
void fragment() {
	float h = UV.y;
	float g = UV.x;
	float rot = t * mix(1.75, 0.80, h);                       // embaixo gira mais depressa
	float f1 = texture(ruido, vec2(g * 1.0 - rot + h * 0.55, h * 2.9 - t * 0.35)).r;
	float f2 = texture(ruido, vec2(g * 2.0 - rot * 2.0 + h * 1.30, h * 6.3 - t * 0.55)).r;
	float f3 = texture(ruido, vec2(g * 1.0 - rot * 1.0 - 0.2, h * 13.0 - t * 0.9)).r;
	float fio = f1 * 0.50 + f2 * 0.32 + f3 * 0.30;
	float d = smoothstep(0.44, 0.63, fio);
	float frente = smoothstep(-0.25, 0.5, vfr);
	float beira = pow(abs(vr), 5.0);
	vec3 esc = vec3(0.15, 0.27, 0.29), cla = vec3(0.90, 1.0, 0.98);
	vec3 c = mix(esc, vec3(0.55, 0.80, 0.77), smoothstep(0.30, 0.55, fio));
	c = mix(c, cla, d * (0.55 + 0.45 * frente));
	c *= mix(0.66, 1.0, frente) * (0.90 + 0.22 * (-vr));     // luz do alto à esquerda
	float al = mix(0.36, 0.95, d) * mix(0.55, 0.92, frente) + beira * 0.25 * d;
	al *= mix(1.0, smoothstep(0.50, 0.72, fio) * 0.55, step(1.05, casca));       // o véu de fora é só fiapos
	al *= smoothstep(0.0, 0.14, h + (f2 - 0.5) * 0.10) * smoothstep(1.0, 0.80, h + (f1 - 0.5) * 0.5);
	al *= k;
	COLOR = vec4(c * al, al);
}
