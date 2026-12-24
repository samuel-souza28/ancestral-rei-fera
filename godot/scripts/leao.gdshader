shader_type canvas_item;
// Leão ancestral: fantasma de luz âmbar. A parte de baixo se desfaz em névoa, as bordas ondulam e um brilho sobe pelo corpo
uniform float t = 0.0;
uniform float forca = 0.0;      // rugido pleno
uniform bool luz = false;       // a cópia somada (o clarão)
uniform vec2 grade = vec2(6.0, 4.0);
varying vec4 vc;
void vertex() { vc = COLOR; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 cel = UV * grade;
	vec2 q = fract(cel);
	float n = ruido(vec2(q.x * 9.0, q.y * 8.0 + t * 1.7));
	float solto = smoothstep(0.55, 1.0, q.y) * 0.6 + 0.25;
	vec2 d = vec2(n - 0.5, ruido(q.yx * 7.0 - t) - 0.5) * 0.022 * solto;
	vec2 uv = (floor(cel) + clamp(q + d, 0.004, 0.996)) / grade;
	vec4 c = texture(TEXTURE, uv);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float some = 1.0 - smoothstep(0.80, 1.0, q.y + (n - 0.5) * 0.22);
	float onda = smoothstep(0.86, 1.0, sin((q.y * 2.4 + t * 0.9) * 6.2831853) * 0.5 + 0.5);
	vec3 ouro = mix(vec3(0.62, 0.24, 0.03), vec3(1.0, 0.86, 0.50), smoothstep(0.10, 0.85, l));
	if (luz) {
		COLOR = vec4(ouro * (0.45 + 0.75 * forca + 0.55 * onda) * smoothstep(0.25, 0.9, l + 0.3 * forca), c.a * some) * vc;
	} else {
		vec3 k = mix(c.rgb, ouro, 0.46 + 0.12 * n) * (0.90 + 0.10 * forca);
		COLOR = vec4(k, c.a * some * (0.58 + 0.14 * forca + 0.12 * n)) * vc;
	}
}
