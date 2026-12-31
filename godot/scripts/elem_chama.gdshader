shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Labaredas da Muralha de Fogo: a pintura do ícone (4 pedaços, assets/elem/fogo_muro.png) ondula e sobe. A cor do vértice traz: r = semente, a = presença.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	float p = floor(UV.x * 4.0);
	vec2 u = vec2(fract(UV.x * 4.0), UV.y);
	float h = 1.0 - u.y, s = vc.r * 9.0;
	float a = texture(ruido, vec2(u.x * 0.30 + s, u.y * 0.55 + t * 0.55)).r - 0.5;
	float b = texture(ruido, vec2(u.x * 0.75 - s, u.y * 1.10 + t * 1.05)).r - 0.5;
	vec2 q = u;
	q.x += (a * 0.34 + b * 0.14 + 0.05 * sin(t * 5.5 + s + h * 5.0)) * h;
	q.y = 1.0 - h * (1.04 + 0.30 * a + 0.10 * sin(t * 6.3 + s * 2.0));      // a língua cresce e encolhe
	q.y += b * 0.10 * h;
	float dentro = step(0.0, q.x) * step(q.x, 1.0) * step(0.0, q.y) * step(q.y, 1.0);
	vec4 c = texture(TEXTURE, vec2((p + clamp(q.x, 0.01, 0.99)) / 4.0, q.y)) * dentro;
	c.a *= vc.a * smoothstep(0.0, 0.06, h);
	c.rgb *= 1.0 + 0.35 * max(b, 0.0);
	COLOR = vec4(c.rgb * c.a, c.a * 0.86);
}
