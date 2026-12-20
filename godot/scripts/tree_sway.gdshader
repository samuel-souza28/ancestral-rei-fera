// Balanço contínuo da copa das árvores comuns (drawTreeBase da v508): a folhagem é redesenhada em
// faixas de 6 linhas, cada uma deslocada na horizontal; o tronco fica parado.
// Na cor do nó: r = fase do vento (0..1), g = amplitude em pixels da arte / 4.
shader_type canvas_item;
#include "res://scripts/tree_hole.gdshaderinc"
uniform float fy0 = 0.0;
uniform float fy1 = 403.0;
uniform float art_h = 404.0;
uniform float art_w = 303.0;
global uniform float foliage_wind;   // 0..1 (windSpeed / 30 km/h)
uniform float band = 6.0;
global uniform float foliage_clock;   // foliageAnimationClock (o mesmo relógio usado nas sombras)      // swayBand: 6 nas comuns, 7 nas de âmbar
varying flat vec4 pc;
void vertex() { pc = COLOR; TH_VERTEX }
void fragment() {
	float wp = pc.r;
	float wind = foliage_wind;
	float amp = pc.g * 4.0 * (1.0 + wind);
	float sy = floor(UV.y * art_h);
	if (sy < fy0 || sy > fy1) {
		COLOR = vec4(0.0);
	} else {
		float bs = fy0 + floor((sy - fy0) / band) * band;
		float tt = foliage_clock * (1.05 + 0.5 * wind) + wp * 6.283;
		float ph = wp * 9.0;
		float dx = amp * (sin(tt + bs * 0.034 + ph) * 0.68 + sin(tt * 1.83 + bs * 0.097 + ph * 2.1) * 0.32);
		vec2 uv = vec2(UV.x - dx / art_w, UV.y);
		COLOR = (uv.x < 0.0 || uv.x > 1.0) ? vec4(0.0) : texture(TEXTURE, uv);
		COLOR.a *= th_keep();
	}
}
