shader_type canvas_item;
render_mode blend_add, unshaded;
// luz dos veios do Besouro de Âmbar: uma onda de brilho corre devagar pelo casco
uniform float t = 0.0;
uniform float forca = 0.5;
varying vec2 p;
varying vec4 vc;
void vertex() { p = VERTEX; vc = COLOR; }
void fragment() {
	float o = 0.5 + 0.5 * sin(p.x * 0.055 + p.y * 0.085 - t * 2.4);
	float b = 0.62 + 0.55 * o * o * (0.6 + 0.6 * forca);
	COLOR = vec4(texture(TEXTURE, UV).rgb, texture(TEXTURE, UV).a * b) * vc;
}
