shader_type canvas_item;
render_mode blend_add;
// brilho dos poderes depois da escuridão, recortado pela silhueta do Jin (como o SKG_EM da v508):
// keep = 0 apaga a luz onde o Jin está (parte de trás); keep = 1 deixa só sobre o Jin (véu da aura)
uniform sampler2D jin_tex : filter_nearest;
uniform vec4 jin_rect;   // retângulo do quadro do Jin em SCREEN_UV
uniform vec4 jin_uv;     // recorte do quadro na folha (UV)
uniform float keep = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 q = (SCREEN_UV - jin_rect.xy) / jin_rect.zw;
	float ja = 0.0;
	if (q.x >= 0.0 && q.y >= 0.0 && q.x <= 1.0 && q.y <= 1.0) {
		ja = texture(jin_tex, jin_uv.xy + q * jin_uv.zw).a;
	}
	c.a *= keep > 0.5 ? ja : 1.0 - ja;
	COLOR = c;
}
