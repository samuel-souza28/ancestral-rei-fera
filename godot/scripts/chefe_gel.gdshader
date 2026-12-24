shader_type canvas_item;
// o gel do corpo: ondula de leve, mais embaixo na saia
uniform float t = 0.0;
uniform float forca = 1.0;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec2 u = UV;
	float b = smoothstep(0.25, 1.0, u.y);
	u.x += sin(u.y * 9.0 - t * 2.6) * 0.0045 * forca * (0.35 + b);
	u.y += sin(u.x * 13.0 + t * 2.1) * 0.0075 * forca * b * b;
	COLOR = texture(TEXTURE, clamp(u, vec2(0.0), vec2(1.0))) * vc;
}
