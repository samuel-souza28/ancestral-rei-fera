// Luz das árvores de âmbar à noite (drawAmberNight da v508), somada por cima da escuridão.
// cut = 1: a árvore está atrás do Jin; a luz é recortada pela silhueta do Jin (destination-out na v508).
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float cut = 0.0;
global uniform vec4 jin_cut;        // retângulo do quadro do Jin no mundo (x, y, w, h)
global uniform vec4 jin_cut_uv;     // região do quadro na textura (u0, v0, u1, v1)
global uniform sampler2D jin_cut_tex : filter_linear;
varying vec2 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 c = COLOR;   // no fragment, COLOR já vem com a textura vezes a cor do nó
	float k = 1.0;
	if (cut > 0.5 && jin_cut.z > 0.0) {
		vec2 q = (wpos - jin_cut.xy) / jin_cut.zw;
		if (q.x >= 0.0 && q.y >= 0.0 && q.x <= 1.0 && q.y <= 1.0) {
			vec2 uv = mix(jin_cut_uv.xy, jin_cut_uv.zw, q);
			k = 1.0 - texture(jin_cut_tex, uv).a;
		}
	}
	COLOR = vec4(c.rgb * c.a * k, 1.0);
}
