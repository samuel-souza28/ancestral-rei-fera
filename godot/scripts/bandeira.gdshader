// Bandeiras do reino: poste, corrente, vara e pedra ficam parados (TEXTURE); só o pano balança por cima (tools/reino_bandeiras.py separa os dois).
shader_type canvas_item;
#include "res://scripts/bandeira.gdshaderinc"
uniform sampler2D pano : filter_linear, repeat_disable;
uniform int modo = 0;
uniform float preso = 0.1;
uniform vec2 jin = vec2(-99999.0);
varying float forca;
varying float fase;
varying vec2 w;
void vertex() {
	forca = COLOR.a;
	w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vec2 z = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	fase = mod(z.x * 0.021 + z.y * 0.013, 62.8318531);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 u = onda_pano(UV, modo, preso, fase, TIME);
	vec4 p = texture(pano, u.xy);
	p.a *= dentro_pano(u.xy);
	p.rgb *= 1.0 + u.z;
	float a = p.a + c.a * (1.0 - p.a);
	c = vec4((p.rgb * p.a + c.rgb * c.a * (1.0 - p.a)) / max(a, 0.001), a);
	float f = clamp((1.0 - forca) / 0.6, 0.0, 1.0);
	c.a *= 1.0 - 0.86 * f * (1.0 - smoothstep(0.55, 1.0, length((w - jin + vec2(0.0, 52.0)) / vec2(118.0, 132.0))));
	COLOR = c;
}
