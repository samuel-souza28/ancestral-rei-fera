// Brilho do âmbar das árvores (amberGlowCombo da v508), somado à cena ('lighter'):
// borda (rim), gema chapada, rampa e ponto de luz, com pulsação em 24 passos.
// Na cor do nó: r = fase da folha (leafPhase, 0..1).
shader_type canvas_item;
render_mode blend_add, unshaded;
#include "res://scripts/tree_hole.gdshaderinc"
uniform sampler2D rim : filter_linear;
uniform sampler2D gem_flat : filter_linear;
uniform sampler2D gem_ramp : filter_linear;
uniform sampler2D gem_hi : filter_linear;
uniform float boost = 1.0;
varying flat vec4 pc;
void vertex() { pc = COLOR; TH_VERTEX }
vec3 pm(vec4 c) { return c.rgb * c.a; }
void fragment() {
	float p0 = pc.r;
	float pulse = 0.5 + 0.5 * sin(TIME * (1.25 + p0 * 0.4) + p0 * 6.283);
	float p = floor(clamp(pulse, 0.0, 1.0) * 23.0 + 0.5) / 23.0;
	float a = 0.12 + 0.10 * p;
	vec3 c = pm(texture(rim, UV)) * a * 0.55
		+ pm(texture(gem_flat, UV)) * a * (1.0 - 0.6 * p)
		+ pm(texture(gem_ramp, UV)) * a * p * 0.9
		+ pm(texture(gem_hi, UV)) * a * (0.5 + 0.5 * p);
	COLOR = vec4(c * boost * th_keep(), 1.0);
}
