// Capim alto da v508 (tgBent): cada linha desliza round(b * f^1.6), com f = 0 na base e 1 no topo.
// Na cor do nó: r = (b + 16) / 32 (b inteiro de -14 a 14).
shader_type canvas_item;
render_mode unshaded;
const float TW = 30.0;
const float TH = 50.0;
const float PAD = 16.0;
varying flat vec4 pc;
void vertex() { pc = COLOR; }
void fragment() {
	int b = int(round(pc.r * 32.0)) - 16;
	ivec2 lp = ivec2(floor(UV / TEXTURE_PIXEL_SIZE));   // 0..61 x 0..49 no quadro largo
	float f = (TH - 1.0 - float(lp.y)) / (TH - 1.0);
	int off = int(floor(float(b) * pow(f, 1.6) + 0.5));
	int sx = lp.x - int(PAD) - off;
	if (sx < 0 || sx >= int(TW)) {
		COLOR = vec4(0.0);
	} else {
		COLOR = texelFetch(TEXTURE, ivec2(sx, lp.y), 0);
	}
}
