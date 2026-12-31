shader_type canvas_item;
render_mode unshaded;
// Lava que corre: a própria pintura desliza pelos rios (duas camadas que se revezam), com claros e escuros descendo. fluxo: rg = para onde corre, b = onde tem lava (tools/arte_vulcao_raizes.py)
uniform sampler2D fluxo : filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform vec2 passo = vec2(0.055, 0.084);     // quanto a pintura anda, em uv
uniform float vel = 0.62;
uniform float corte = 9.0;                   // enquanto brota: até onde já saiu do chão (some em curva, sem linha reta)
uniform float frio = 0.0;                    // 1 = virou pedra
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec4 f = texture(fluxo, UV);
	vec2 d = (f.rg * 2.0 - 1.0) * passo;
	float m = smoothstep(0.15, 0.65, f.b);
	float n0 = texture(ruido, UV * 1.7).r * 0.35;          // cada trecho no seu tempo
	float a = fract(t * vel + n0), b = fract(t * vel + n0 + 0.5);
	vec2 ua = UV - d * (a - 0.35), ub = UV - d * (b - 0.35);
	vec4 ca = texture(TEXTURE, ua), cb = texture(TEXTURE, ub);
	ca = mix(c, ca, smoothstep(0.10, 0.5, texture(fluxo, ua).b));
	cb = mix(c, cb, smoothstep(0.10, 0.5, texture(fluxo, ub).b));
	vec3 l = mix(ca.rgb, cb.rgb, abs(a * 2.0 - 1.0));
	float ra = texture(ruido, (UV - d * 2.4 * a) * vec2(5.5, 4.0)).r;
	float rb = texture(ruido, (UV - d * 2.4 * b) * vec2(5.5, 4.0) + 0.37).r;
	float r = mix(ra, rb, abs(a * 2.0 - 1.0));
	l *= 0.66 + 0.72 * smoothstep(0.25, 0.75, r);
	l += vec3(0.42, 0.24, 0.02) * smoothstep(0.58, 0.82, r) * smoothstep(0.35, 0.9, l.r);
	l = mix(l, vec3(0.15, 0.09, 0.08) + l * 0.12, frio * (0.55 + 0.45 * r));
	c.rgb = mix(mix(c.rgb, c.rgb * 0.6, frio * (1.0 - m)), l, m);
	float lx = UV.x * 2.0 - 1.0;
	float lk = lx / clamp(corte, 0.18, 1.0);
	float chao = corte - 0.13 * lk * lk * step(corte, 1.5);
	c.a *= 1.0 - smoothstep(chao - 0.10, chao, UV.y);
	COLOR = vec4(c.rgb, c.a * COLOR.a / max(c.a, 0.001));
}
