// estandarte: o tecido ondula de leve ao vento, preso em cima; a haste e o pé ficam parados
shader_type canvas_item;
uniform float vento = 0.4;
uniform float fase = 0.0;
void fragment() {
	float s = smoothstep(0.14, 0.72, UV.y) * (1.0 - smoothstep(0.80, 0.83, UV.y));
	float o = sin(UV.y * 9.0 - TIME * (2.2 + vento * 2.0) + fase) + 0.5 * sin(UV.x * 7.0 + UV.y * 5.0 - TIME * 3.1 + fase);
	COLOR = texture(TEXTURE, UV + vec2(o * s * TEXTURE_PIXEL_SIZE.x * (1.0 + 1.6 * vento), 0.0));
}
