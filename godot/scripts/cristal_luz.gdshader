// Brilho dos cristais que estão atrás do Jin: soma por cima da escuridão, recortado pela silhueta dele.
shader_type canvas_item;
render_mode blend_add, unshaded;
global uniform vec4 jin_cut;
global uniform vec4 jin_cut_uv;
global uniform sampler2D jin_cut_tex : filter_linear;
varying vec2 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	float k = 1.0;
	if (jin_cut.z > 0.0) {
		vec2 q = (wpos - jin_cut.xy) / jin_cut.zw;
		if (q.x >= 0.0 && q.y >= 0.0 && q.x <= 1.0 && q.y <= 1.0) k = 1.0 - texture(jin_cut_tex, mix(jin_cut_uv.xy, jin_cut_uv.zw, q)).a;
	}
	COLOR.a *= k;
}
