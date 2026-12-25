shader_type canvas_item;
render_mode blend_premul_alpha;
// Chamas baixas que lambem as pontas do cachecol. UV.x corre pelo pano (0 pescoço, 1 franja), UV.y sobe do pano (0) à ponta da chama (1)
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
	COLOR = vec4(c * f, f * 0.30);      // luz: o cenário aparece através
}
