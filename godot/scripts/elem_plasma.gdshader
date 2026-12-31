shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Esfera de Plasma e Nuvem de Tempestade: a pintura do ícone ganha vida. modo 0 = plasma (os fios giram e se torcem), 1 = nuvem (os rolos se mexem e acendem por dentro).
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float clarao = 0.0;
uniform int modo = 0;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec2 q = UV;
	float a = texture(ruido, UV * 0.55 + vec2(t * 0.045, -t * 0.03)).r - 0.5;
	float b = texture(ruido, UV * 0.80 - vec2(t * 0.05, t * 0.025)).r - 0.5;
	vec4 c;
	if (modo == 0) {
		vec2 d = UV - 0.5;
		float r = length(d);
		float m = smoothstep(0.44, 0.36, r);                 // a casca de fora fica redonda e parada
		float g = (a * 2.6 + 0.35 * sin(t * 2.1)) * m * smoothstep(0.0, 0.16, r);
		float g2 = (b * -2.8 + t * 0.55) * 1.0;
		vec2 e = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * d;
		c = texture(TEXTURE, e + 0.5 + vec2(a, b) * 0.05 * m);
		vec2 h = mat2(vec2(cos(g2), sin(g2)), vec2(-sin(g2), cos(g2))) * d;    // segunda camada, girando devagar
		vec4 c2 = texture(TEXTURE, h * 1.12 + 0.5);
		c.rgb = max(c.rgb, c2.rgb * 0.85 * m);
		c.rgb *= 1.0 + 0.12 * sin(t * 17.0) + clarao;
	} else {
		q += vec2(a, b * 0.8) * 0.035 * smoothstep(0.0, 0.15, UV.y) ;
		c = texture(TEXTURE, clamp(q, 0.005, 0.995));
		float l = smoothstep(0.75, 0.0, distance(vec2(UV.x, UV.y * 0.6), vec2(0.5 + a * 0.5, 0.42)));
		c.rgb += vec3(0.55, 0.66, 0.95) * l * clarao * (0.35 + c.rgb);
	}
	c.a *= vc.a;
	COLOR = vec4(min(c.rgb, vec3(1.0)) * c.a, c.a);
}
