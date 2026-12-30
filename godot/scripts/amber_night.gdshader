// Luz das árvores de âmbar à noite (drawAmberNight da v508), somada por cima da escuridão.
// cut = 1: a árvore está atrás do Jin; a luz é recortada pela silhueta do Jin (destination-out na v508).
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float cut = 0.0;
global uniform vec4 jin_cut;        // retângulo do quadro do Jin no mundo (x, y, w, h)
global uniform vec4 jin_cut_uv;     // região do quadro na textura (u0, v0, u1, v1)
global uniform sampler2D jin_cut_tex : filter_linear;
// profundidade das árvores (amber_depth.gdshader): a luz some onde há uma árvore mais da frente
global uniform sampler2D amber_depth_tex : filter_nearest;
global uniform vec4 amber_depth_view;   // retângulo do mapa de profundidade no mundo (x, y, w, h)
// pico da Torre: as luzes do fogo (b = 0 na cor do nó) só clareiam a pedra e o Jin, nunca a paisagem ao fundo
uniform bool chao_on = false;
uniform sampler2D chao_tex : filter_linear, repeat_disable;
uniform vec4 chao_rect = vec4(0.0, 0.0, 1.0, 1.0);
const float DEPTH_MAX = 8192.0;
varying vec2 wpos;
varying flat vec4 pc;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; pc = COLOR; }
float tapa(vec4 d, float eu) { return (d.a > 0.5 && (d.r + d.g / 255.0) * DEPTH_MAX > eu) ? 1.0 : 0.0; }
void fragment() {
	vec4 tx = texture(TEXTURE, UV);
	vec4 c = vec4(tx.rgb, tx.a * pc.a);   // a cor do nó leva o pé da árvore (r, g) e a força da luz (a)
	float k = 1.0;
	if (amber_depth_view.z > 0.0 && pc.r < 0.999) {
		vec2 dq = (wpos - amber_depth_view.xy) / amber_depth_view.zw;
		if (dq.x >= 0.0 && dq.y >= 0.0 && dq.x <= 1.0 && dq.y <= 1.0) {
			// quatro vizinhos misturados: a beira da folha recorta a luz sem degraus
			vec2 sz = vec2(textureSize(amber_depth_tex, 0));
			vec2 tq = dq * sz - 0.5;
			vec2 fr = fract(tq);
			ivec2 b = ivec2(floor(tq));
			ivec2 mx = ivec2(sz) - 1;
			float eu = (pc.r + pc.g / 255.0) * DEPTH_MAX + 3.0;
			float t00 = tapa(texelFetch(amber_depth_tex, clamp(b, ivec2(0), mx), 0), eu);
			float t10 = tapa(texelFetch(amber_depth_tex, clamp(b + ivec2(1, 0), ivec2(0), mx), 0), eu);
			float t01 = tapa(texelFetch(amber_depth_tex, clamp(b + ivec2(0, 1), ivec2(0), mx), 0), eu);
			float t11 = tapa(texelFetch(amber_depth_tex, clamp(b + ivec2(1, 1), ivec2(0), mx), 0), eu);
			k = 1.0 - smoothstep(0.2, 0.8, mix(mix(t00, t10, fr.x), mix(t01, t11, fr.x), fr.y));
		}
	}
	if (cut > 0.5 && jin_cut.z > 0.0) {
		vec2 q = (wpos - jin_cut.xy) / jin_cut.zw;
		if (q.x >= 0.0 && q.y >= 0.0 && q.x <= 1.0 && q.y <= 1.0) {
			vec2 uv = mix(jin_cut_uv.xy, jin_cut_uv.zw, q);
			k *= 1.0 - texture(jin_cut_tex, uv).a;
		}
	}
	if (chao_on && pc.b < 0.5) {
		vec2 q = (wpos - chao_rect.xy) / chao_rect.zw;
		float m = smoothstep(0.35, 0.75, texture(chao_tex, q).r);
		if (jin_cut.z > 0.0) {
			vec2 j = (wpos - jin_cut.xy) / jin_cut.zw;
			if (j.x >= 0.0 && j.y >= 0.0 && j.x <= 1.0 && j.y <= 1.0) m = max(m, texture(jin_cut_tex, mix(jin_cut_uv.xy, jin_cut_uv.zw, j)).a);
		}
		k *= m;
	}
	COLOR = vec4(c.rgb * c.a * k, 1.0);
}
