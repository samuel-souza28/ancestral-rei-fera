// À noite as pétalas brilham: soma por cima da escuridão, só nas cores vivas, atrás da silhueta do Jin quando ele está na frente.
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float noite = 0.0;
uniform float forca = 1.0;
uniform vec2 jin = vec2(-99999.0);          // pés do Jin: as flores abrem caminho e balançam mais
varying vec2 base;
global uniform vec4 jin_cut;
global uniform vec4 jin_cut_uv;
global uniform sampler2D jin_cut_tex : filter_linear;
varying vec2 wpos;
void vertex() {
	base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec2 brisa(vec2 u) {
	float h = 1.0 - u.y;
	float t = TIME;
	// rajadas que atravessam o jardim, da esquerda para a direita
	float raj = 0.55 + 0.45 * sin(t * 0.55 - base.x * 0.0042 + base.y * 0.003);
	float v = sin(t * 1.7 - base.x * 0.011 + base.y * 0.017) * 0.62 + sin(t * 2.9 + base.x * 0.031) * 0.24;
	vec2 d = (base - jin) / vec2(46.0, 24.0);
	float perto = exp(-dot(d, d));
	float x = (0.35 + v) * raj * 0.050 * forca + perto * (0.085 * (d.x < 0.0 ? -1.0 : 1.0) + 0.018 * sin(t * 11.0 + base.x));
	x += 0.009 * sin(t * 2.3 + u.x * 9.0 + base.x) * forca;
	u.x -= x * h * h * (1.0 + 0.4 * h);
	u.y -= 0.006 * sin(t * 1.9 + u.x * 6.0 + base.x) * h * forca;
	return u;
}

void fragment() {
	vec4 c = texture(TEXTURE, brisa(UV));
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float viva = smoothstep(0.34, 0.62, mx) * smoothstep(0.24, 0.46, mx - mn);
	float verde = smoothstep(0.02, 0.10, c.g - max(c.r, c.b)) * (1.0 - smoothstep(0.42, 0.58, c.b));     // folhas não brilham
	float branca = smoothstep(0.74, 0.88, mn);
	float p = max(viva * (1.0 - verde), branca);
	float pulsa = 0.78 + 0.22 * sin(TIME * 1.1 - base.x * 0.013 + base.y * 0.01);
	float a = c.a * p * noite * pulsa;
	if (jin.y > base.y && jin_cut.z > 0.0) {
		vec2 j = (wpos - jin_cut.xy) / jin_cut.zw;
		if (j.x >= 0.0 && j.y >= 0.0 && j.x <= 1.0 && j.y <= 1.0) {
			a *= 1.0 - texture(jin_cut_tex, mix(jin_cut_uv.xy, jin_cut_uv.zw, j)).a;
		}
	}
	COLOR = vec4(c.rgb * a * 0.80, 1.0);
}
