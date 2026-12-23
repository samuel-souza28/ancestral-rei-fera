// capim = false: o chão, parado. capim = true: faixas de fios presos pelo pé; o vento corre em ondas e dobra só as pontas.
shader_type canvas_item;
render_mode unshaded;
uniform bool capim = false;
uniform float t = 0.0;
uniform vec3 luz = vec3(1.0);
uniform float noite = 0.0;
uniform float k = 1.0;                         // px da tela por px lógico
varying vec4 vc;
varying float dobra;
varying float raj;
void vertex() {
	vc = COLOR;
	float x = VERTEX.x / k, y = VERTEX.y / k;
	raj = 0.5 + 0.5 * sin(x * 0.0125 + y * 0.010 - t * 1.25 + 1.6 * sin(x * 0.0043 - t * 0.33));
	raj = raj * raj;
	dobra = 0.05 + 0.24 * raj + 0.055 * sin(t * 2.7 + x * 0.045 + y * 0.31) + 0.025 * sin(t * 5.3 + x * 0.11);
}
void fragment() {
	vec3 l = luz;
	if (!capim) {
		vec4 a = texture(TEXTURE, UV);
		COLOR = vec4(mix(a.rgb, vec3(dot(a.rgb, vec3(0.30, 0.59, 0.11))), 0.30 * noite) * l, a.a);
	} else {
		float h = 1.0 - UV.y;
		vec4 a = texture(TEXTURE, UV - vec2(dobra * h * h * 0.080, -0.30 * dobra * dobra * h * h));
		vec3 c = vc.rgb * a.rgb * 1.72;
		c = mix(c, vec3(dot(c, vec3(0.30, 0.59, 0.11))), 0.30 * noite) * l * (0.90 + 0.30 * raj * h);
		COLOR = vec4(c, a.a * vc.a);
	}
}
