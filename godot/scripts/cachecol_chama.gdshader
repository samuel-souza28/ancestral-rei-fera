shader_type canvas_item;
render_mode blend_premul_alpha;
// Chamas baixas que lambem as pontas do cachecol. UV.x corre pelo pano (0 pescoço, 1 franja), UV.y sobe do pano (0) à ponta da chama (1)
// elemento (elemental.gd): troca só as cores do fogo, nunca a forma. eA = pescoço, eB = franja; sombra, corpo e luz
uniform float elem = 0.0;
uniform vec3 eA[3];
uniform vec3 eB[3];
uniform vec2 eforca = vec2(1.0);
vec3 tinge(vec3 c, float u) {
	float f = max(c.r, max(c.g, c.b));
	if (elem < 0.5 || f < 0.0005) return c;
	float q = clamp((c.g / f - 0.12) / 0.74, 0.0, 1.0);          // no fogo, o verde diz o calor: vermelho fundo, laranja, amarelo claro
	vec3 a = q < 0.45 ? mix(eA[0], eA[1], q / 0.45) : mix(eA[1], eA[2], (q - 0.45) / 0.55);
	vec3 b = q < 0.45 ? mix(eB[0], eB[1], q / 0.45) : mix(eB[1], eB[2], (q - 0.45) / 0.55);
	return mix(a * eforca.x, b * eforca.y, u) * f;
}
uniform ivec2 estilo = ivec2(0);
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float forca = 1.0;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec2 u = UV;
	float a = texture(ruido, vec2(u.x * 2.30 + vc.r * 0.4, u.y * 0.16 + t * 0.42)).r;
	float b = texture(ruido, vec2(u.x * 5.20 - vc.r * 0.3, u.y * 0.26 + t * 0.78)).r;
	float n = a * 0.62 + b * 0.38;
	n = clamp((n - 0.5) * 2.3 + 0.42, 0.0, 1.0);
	float f = smoothstep(-0.04, 0.42, n - 0.10 - u.y * 0.88);                 // línguas finas, com vãos entre elas
	f *= smoothstep(0.0, 0.12, 1.0 - u.y) * vc.a * forca;
	f *= 0.62 * smoothstep(0.0, 0.22, u.y);                                   // nasce macia, sem linha na base
	float q = n - u.y * 0.88;                                                // miolo claro junto do pano, vermelho na ponta
	vec3 c = mix(vec3(0.84, 0.13, 0.02), vec3(1.0, 0.44, 0.06), smoothstep(0.12, 0.38, q));
	c = mix(c, vec3(1.0, 0.80, 0.34), smoothstep(0.42, 0.72, q));
	float eu = smoothstep(0.30, 0.70, u.x);
	c = tinge(c, eu);
	float al = 0.30;
	int es = eu < 0.5 ? estilo.x : estilo.y;
	if (elem > 0.5 && es > 0) {
		vec3 m = eu < 0.5 ? eA[1] : eB[1], k = eu < 0.5 ? eA[2] : eB[2];
		float beira = smoothstep(0.0, 0.10, u.y) * vc.a * forca * smoothstep(0.5, 0.62, abs(eu - 0.5) + (estilo.x == estilo.y ? 1.0 : 0.25));
		if (es == 1) {                                                    // respingos: gotas que pulam da beirada
			vec2 g = vec2(u.x * 15.0 + vc.r * 7.0, u.y * 1.7 - t * 1.5), i = floor(g);
			vec2 h = fract(sin(vec2(dot(i, vec2(127.1, 311.7)), dot(i, vec2(269.5, 183.3)))) * 43758.5);
			float r = length((fract(g) - 0.25 - h * 0.5) * vec2(1.0, 1.25));
			f = smoothstep(0.20, 0.09, r) * step(0.45, h.x) * (1.0 - u.y) * beira;
			c = mix(m, k, 0.65); al = 0.55;
		} else if (es == 2) {                                            // faíscas: raios curtos que saltam para fora
			float p = floor(t * 11.0) + vc.r * 50.0, cel = floor(u.x * 9.0 + 0.5 * vc.r);
			float s = fract(sin((cel + p * 3.1) * 12.9898) * 43758.5);
			float z = fract(u.x * 9.0 + 0.5 * vc.r) - 0.5 - 0.42 * (fract(sin((floor(u.y * 4.0) + cel + p) * 78.233) * 43758.5) - 0.5) * u.y;
			f = (smoothstep(0.085, 0.02, abs(z)) + 0.25 * exp(-abs(z) * 9.0)) * step(0.62, s) * smoothstep(1.0, 0.35, u.y) * beira * 1.1;
			c = mix(m, k, 0.75); al = 0.10;
		} else {                                                         // riscos de ar que acompanham o pano
			float y = u.y - 0.45 - 0.22 * sin(u.x * 7.0 - t * 3.0 + vc.r * 9.0);
			f = (smoothstep(0.07, 0.0, abs(y)) + 0.6 * smoothstep(0.05, 0.0, abs(y - 0.25))) * smoothstep(0.1, 0.8, sin(u.x * 9.0 - t * 6.0 + vc.r * 5.0)) * beira * 0.75;
			c = mix(m, k, 0.6); al = 0.25;
		}
	} else if (elem > 0.5) f *= estilo.x + estilo.y == 0 ? 1.15 : 1.0;
	COLOR = vec4(c * f, f * al);      // luz: o cenário aparece através
}
