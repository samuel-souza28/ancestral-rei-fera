// Peça da cidade. Quando o Jin passa por trás, abre-se um furo macio em volta dele (a força vem no alfa da cor: 1 = fechada).
shader_type canvas_item;
uniform vec2 jin = vec2(-99999.0);
varying vec2 w;
varying float k;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; k = clamp((1.0 - COLOR.a) / 0.6, 0.0, 1.0); }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 d = (w - jin + vec2(0.0, 52.0)) / vec2(118.0, 132.0);
	c.a *= 1.0 - 0.86 * k * (1.0 - smoothstep(0.55, 1.0, length(d)));
	COLOR = c;
}
