shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Esfera de Plasma e Nuvem de Tempestade: a pintura do ícone ganha vida. modo 0 = plasma (os fios giram e se torcem), 1 = nuvem (os rolos se mexem e acendem por dentro).
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform float clarao = 0.0;
uniform int modo = 0;
uniform vec2 foco = vec2(0.5, 0.5);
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
		// nuvem: cor do vértice r = fase, g = claridade, b = quanto se revolve
		float f = vc.r * 7.0;
		vec2 p1 = UV * vec2(1.0, 0.55) * 0.75 + vec2(t * 0.060 + f, -t * 0.085 + f * 0.37);
		vec2 w = vec2(texture(ruido, p1).r, texture(ruido, p1.yx * 1.1 + 0.31).r) - 0.5;
		vec2 w2 = vec2(texture(ruido, UV * vec2(1.6, 0.9) + w * 0.35 - vec2(t * 0.11, t * 0.07) + f).r, texture(ruido, UV.yx * 1.5 + w * 0.35 + vec2(t * 0.09, -t * 0.10)).r) - 0.5;
		vec2 meio = vec2(1.0) - pow(abs(UV * 2.0 - 1.0), vec2(6.0));          // a beirada da textura fica presa
		q += (w * 0.17 + w2 * 0.085) * vec2(1.0, 1.25) * vc.b * meio.x * meio.y;
		c = texture(TEXTURE, clamp(q, 0.005, 0.995));
		c.a *= smoothstep(-0.32, -0.12, w2.x + (c.a - 0.55) * 0.9);            // a borda se desfia e se refaz
		c.rgb *= vc.g * (1.0 + 0.55 * (w.y + w2.y * 0.6));                     // sombra que corre pelos rolos
		float l = smoothstep(0.62, 0.0, distance(vec2(UV.x, UV.y * 0.6), vec2(foco.x + w.x * 0.4, foco.y * 0.6)));
		c.rgb += (vec3(0.60, 0.72, 1.0) * l * (0.30 + c.rgb * 1.4) + vec3(0.10, 0.12, 0.18)) * clarao;
	}
	c.a *= vc.a;
	COLOR = vec4(min(c.rgb, vec3(1.0)) * c.a, c.a);
}
