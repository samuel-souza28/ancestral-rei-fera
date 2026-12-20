shader_type canvas_item;
render_mode blend_add;
// monHaloDraw da v508: o quadro do monstro tingido de uma cor (source-in) e somado ('lighter') em
// 8 deslocamentos de raio rs (alfa .05 cada) mais uma cópia no lugar (alfa .12), tudo vezes amp.
uniform vec4 col : source_color = vec4(1.0, 0.48, 0.16, 1.0);
uniform float amp = 0.9;
uniform float rad = 3.0;          // em texels da folha
uniform vec4 region = vec4(0.0);  // x, y, w, h da célula em UV (não amostra a célula vizinha)

float al(sampler2D tex, vec2 uv) {
	vec2 lo = region.xy;
	vec2 hi = region.xy + region.zw;
	if (uv.x < lo.x || uv.y < lo.y || uv.x > hi.x || uv.y > hi.y) return 0.0;
	return texture(tex, uv).a;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * rad;
	float a = 0.0;
	a += al(TEXTURE, UV + vec2(px.x, 0.0));
	a += al(TEXTURE, UV + vec2(-px.x, 0.0));
	a += al(TEXTURE, UV + vec2(0.0, px.y));
	a += al(TEXTURE, UV + vec2(0.0, -px.y));
	a += al(TEXTURE, UV + vec2(0.71, 0.71) * px);
	a += al(TEXTURE, UV + vec2(-0.71, 0.71) * px);
	a += al(TEXTURE, UV + vec2(0.71, -0.71) * px);
	a += al(TEXTURE, UV + vec2(-0.71, -0.71) * px);
	float s = a * 0.05 + al(TEXTURE, UV) * 0.12;
	COLOR = vec4(col.rgb, clamp(s * amp, 0.0, 1.0));
}
