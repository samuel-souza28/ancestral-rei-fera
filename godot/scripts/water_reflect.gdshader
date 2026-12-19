// Material do CanvasGroup dos reflexos (drawWaterReflectionsFx da v508):
// o grupo já tem os seres espelhados; aqui a imagem vira meia resolução (média de 2x2, ampliada sem
// suavizar), ondula em faixas horizontais, é recortada pela máscara da água e pela caixa dos reflexos
// e recebe o alfa do reflexo.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform float alpha = 0.7;
uniform vec4 box = vec4(0.0);          // x0, y0, x1, y1 no mundo
uniform float clock = 0.0;
uniform float dpr = 1.0;               // pixels da imagem por pixel do mundo
uniform float band_b = 3.0;            // altura da faixa em pixels do buffer (meia resolução)
uniform float box_top_dev = 0.0;       // topo da caixa, em pixels da imagem a partir do topo da tela
const float S = 0.5;
const vec2 MASK_SIZE = vec2(980.0, 575.0);
varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 px = SCREEN_UV / SCREEN_PIXEL_SIZE;          // pixel da imagem
	// faixa: linhas do buffer contadas a partir do topo da caixa
	float yb_buf = floor(px.y * S);
	float ey0 = box_top_dev * S;
	float yb = ey0 + floor((yb_buf - ey0) / band_b) * band_b;
	float off = floor(sin(clock * 1.6 + (yb / S) * 0.045) * 1.1 * dpr * S + 0.5);
	// o deslocamento é aplicado no buffer: o pixel do buffer x mostra o que estava em x - off
	float xb = floor(px.x * S) - off;
	vec2 src = (vec2(xb, yb_buf) / S + vec2(1.0)) * SCREEN_PIXEL_SIZE;   // canto entre 4 pixels = média 2x2
	vec4 c = textureLod(screen_texture, src, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	float m = texture(mask, wpos / (MASK_SIZE * 8.0)).r;
	float inbox = step(box.x, wpos.x) * step(wpos.x, box.z) * step(box.y, wpos.y) * step(wpos.y, box.w);
	COLOR = vec4(c.rgb, c.a * m * inbox * alpha);
}
