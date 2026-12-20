shader_type canvas_item;
render_mode blend_add;
// Olhar de costas: a luz do feixe que cai sobre o Jin é apagada (destination-out com a silhueta da folha)
uniform sampler2D jin_tex : filter_nearest;
uniform vec4 jin_rect;   // retângulo do quadro do Jin (coordenadas locais)
uniform vec4 jin_uv;     // recorte do quadro na folha (UV)
uniform float cut = 1.0;
varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 q = (lp - jin_rect.xy) / jin_rect.zw;
	float ja = 0.0;
	if (q.x >= 0.0 && q.y >= 0.0 && q.x <= 1.0 && q.y <= 1.0) {
		ja = texture(jin_tex, jin_uv.xy + q * jin_uv.zw).a;
	}
	c.a *= 1.0 - cut * ja;
	COLOR = c;
}
