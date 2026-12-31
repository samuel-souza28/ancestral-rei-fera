shader_type canvas_item;
render_mode blend_premul_alpha;
// Labareda mansa em volta do pescoço, quando o cachecol renasce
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
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float forca = 0.0;
void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float n = texture(ruido, vec2(u.x * 0.16, u.y * 0.20 - t * 0.55)).r * 0.6 + texture(ruido, vec2(u.x * 0.33 + 0.4, u.y * 0.38 - t * 0.95)).r * 0.4;
	float x = u.x + (n - 0.5) * (0.35 + 0.75 * u.y);
	float corpo = 1.0 - abs(x) / mix(0.74, 0.26, u.y);
	float f = smoothstep(0.0, 0.55, corpo + (n - 0.60) * 2.4 * (0.45 + u.y)) * smoothstep(0.0, 0.30, u.y) * (1.0 - smoothstep(0.62, 0.95, abs(u.x))) * (1.0 - smoothstep(0.55, 0.98, u.y)) * forca;
	vec3 c = mix(vec3(0.90, 0.17, 0.03), vec3(1.0, 0.56, 0.12), smoothstep(0.15, 0.60, f));
	c = mix(c, vec3(1.0, 0.88, 0.52), smoothstep(0.60, 1.0, f) * (1.0 - u.y));
	c = tinge(c, 0.0);
	COLOR = vec4(c * f, f * 0.62) * 0.92;
}
