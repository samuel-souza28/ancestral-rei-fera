// Flores do jardim escondido: balançam com a brisa e se afastam do Jin.
shader_type canvas_item;

uniform float forca = 1.0;
uniform vec2 jin = vec2(-99999.0);          // pés do Jin: as flores abrem caminho e balançam mais
varying vec2 base;
varying vec4 mo;

void vertex() {
	mo = COLOR;
	base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	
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
	COLOR = texture(TEXTURE, brisa(UV)) * mo;
}
