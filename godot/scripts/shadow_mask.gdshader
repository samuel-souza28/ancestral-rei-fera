// Máscara de sombra da v508 (gshMask): cor (24,38,40); alfa > 40 vira cheio, abaixo disso alfa * 4.
shader_type canvas_item;
render_mode unshaded;
uniform float strength = 1.0;
varying float va;
void vertex() { va = COLOR.a; }
void fragment() {
	float a = texture(TEXTURE, UV).a;
	float o = a > 40.0 / 255.0 ? 1.0 : min(1.0, a * 4.0);
	COLOR = vec4(24.0 / 255.0, 38.0 / 255.0, 40.0 / 255.0, o * strength * va);
}
