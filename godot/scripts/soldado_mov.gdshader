// Soldado andando, golpeando, levando golpe ou caindo: quadro do atlas (tools/soldados/anda_luta.py) com a cor da patente. clarao = o branco do golpe recebido.
shader_type canvas_item;
#include "res://scripts/soldado_cor.gdshaderinc"
uniform sampler2D masc : filter_linear, repeat_disable;
uniform vec4 tunica = vec4(0.0);
uniform vec4 aco = vec4(0.0);
uniform float clarao = 0.0;
void fragment() {
	vec3 c = cor_da_patente(COLOR.rgb, texture(masc, UV).rg, tunica, aco);
	COLOR.rgb = mix(c, vec3(1.0, 0.96, 0.88), clarao);
}
