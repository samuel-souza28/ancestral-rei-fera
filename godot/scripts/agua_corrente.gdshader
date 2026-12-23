// Água que corre pela própria pintura: a queda desce, a espuma ferve, o lago se abre da base e o rio leva tudo embora.
// fluxo: R, G = direção (0,5 parado); B = queda; A = espuma. A pintura anda em duas camadas que se revezam, sem emenda.
shader_type canvas_item;
uniform sampler2D fluxo : filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float t = 0.0;
uniform vec2 tam = vec2(1551.0, 1449.0);
uniform vec2 pe = vec2(748.0, 690.0);        // onde a queda bate, em px do pedaço
uniform int n_ondas = 0;                    // ondinhas nas poças: x, y em px do pedaço, idade (s), força
uniform vec4 ondas[10];
uniform vec2 esc = vec2(1.0);               // pedaços pequenos: o ruído fica do tamanho do da caverna
uniform vec3 corpo = vec3(0.0);              // cortina: quem atravessa (x, topo da cabeça, força), em px do pedaço; a água abre em volta dele
varying vec4 mo;
void vertex() { mo = COLOR; }
vec3 anda(sampler2D tx, vec2 uv, vec2 d, float v, float n) {
	float a = fract(t * v + n), b = fract(a + 0.5);
	return mix(texture(tx, uv - d * a).rgb, texture(tx, uv - d * b).rgb, abs(1.0 - 2.0 * a));
}
void fragment() {
	float al = texture(TEXTURE, UV).a;
	if (al < 0.004) { discard; }
	vec4 f = texture(fluxo, UV);
	vec2 d = (f.rg * 2.0 - 1.0) / tam;
	float q = smoothstep(0.08, 0.92, f.b), n = texture(ruido, UV * esc * 2.3).r;
	vec3 c = vec3(0.0);
	vec2 uv = UV;
	float brilho = 0.0;
	if (n_ondas > 0) {
		vec2 px = UV * tam;
		uv += vec2(sin(px.y * 0.16 + t * 1.3 + n * 5.0), 0.4 * sin(px.x * 0.05 - t * 1.0)) * 1.5 * (1.0 - q) / tam;     // a água parada respira
		for (int i = 0; i < n_ondas; i++) {
			vec4 o = ondas[i];
			vec2 v = (px - o.xy) * vec2(1.0, 2.1);
			float l = length(v), z = l - 8.0 - o.z * 62.0;
			if (abs(z) > 30.0) { continue; }
			float h = sin(z * 0.42) * exp(-z * z / 190.0) * o.w * (1.0 - o.z / 1.7);
			uv -= v / (l + 1.0) * h * 5.0 / tam;
			brilho += h;
		}
	}
	if (q < 0.995) { c += anda(TEXTURE, uv, d * 58.0, 0.42, n * 0.7) * (1.0 - q); }
	if (q > 0.005) { c += anda(TEXTURE, uv, d * 128.0, 1.25, n * 0.5) * q; }
	// fios de água mais claros, que descem mais depressa
	float s = texture(ruido, vec2(UV.x * esc.x * 6.0, UV.y * esc.y * 0.75 - t * 0.62)).g * texture(ruido, vec2(UV.x * esc.x * 11.0 + 0.3, UV.y * esc.y * 1.10 - t * 0.90)).r;
	c += vec3(0.80, 0.95, 1.0) * smoothstep(0.26, 0.52, s) * 0.34 * q;
	// espuma que ferve na base
	float e = texture(ruido, UV * esc * vec2(4.0, 7.0) + vec2(t * 0.05, t * 0.10)).r * 0.55 + texture(ruido, UV * esc * vec2(7.0, 11.0) - vec2(t * 0.07, t * 0.16)).g * 0.55;
	c = mix(c, vec3(0.93, 0.985, 1.0), smoothstep(0.42, 0.74, e) * f.a * 0.78);
	// anéis que saem da base e cintilar da superfície
	vec2 p = (UV * tam - pe) * vec2(1.0, 1.9);
	float r = length(p);
	c += vec3(0.55, 0.78, 0.82) * 0.075 * sin(r * 0.075 - t * 3.0 + n * 5.0) * smoothstep(760.0, 160.0, r) * (1.0 - q);
	float g = texture(ruido, UV * esc * vec2(9.0, 46.0) + vec2(t * 0.020, -t * 0.10)).r * texture(ruido, UV * esc * vec2(6.4, 33.0) - vec2(t * 0.026, t * 0.07)).g * (0.55 + 0.9 * texture(ruido, UV * esc * vec2(2.0, 3.0) + vec2(t * 0.010, 0.0)).b);
	c += vec3(0.58, 0.82, 0.88) * smoothstep(0.38, 0.66, g) * 0.34 * (1.0 - q) * (1.0 - f.a);
	c += vec3(0.62, 0.90, 1.0) * brilho * (brilho > 0.0 ? 0.34 : 0.16);
	if (corpo.z > 0.0) {
		vec2 k = UV * tam - corpo.xy;
		float w = 17.0 + 1.6 * sin(k.y * 0.11 + t * 5.0) + 8.0 * smoothstep(0.0, 46.0, k.y), dentro = smoothstep(w + 2.0, w - 9.0, abs(k.x)) * smoothstep(-8.0, 6.0, k.y);
		float beira = exp(-pow((abs(k.x) - w) / 4.5, 2.0)) * smoothstep(-8.0, 0.0, k.y) + exp(-pow((k.y + 1.0 - k.x * k.x * 0.03) / 4.5, 2.0)) * smoothstep(w + 4.0, w - 2.0, abs(k.x));
		c = mix(c, vec3(0.94, 0.99, 1.0), clamp(beira, 0.0, 1.0) * 0.30 * corpo.z);
		al = al * (1.0 - 0.62 * dentro * corpo.z) + 0.12 * clamp(beira, 0.0, 1.0) * corpo.z * al;
	}
	COLOR = vec4(c, al) * mo;
}
