// Um soldado só para a tropa inteira: a mesma folha, com a túnica e o aço na cor da patente. Um desenho por direção: o peito sobe com a respiração e a túnica balança, sem trocar de imagem (nada pisca).
shader_type canvas_item;
#include "res://scripts/soldado_cor.gdshaderinc"
uniform sampler2D folha : filter_linear, repeat_disable;
uniform sampler2D masc : filter_linear, repeat_disable;
uniform vec4 tunica = vec4(0.0);      // a = 0 deixa a cor original
uniform vec4 aco = vec4(0.0);
uniform float vista = 0.0;
uniform float resp = 0.0;             // -1 a 1
uniform float vento = 0.0;
uniform vec2 tam;                     // px do quadro
varying vec2 lugar;
varying float forca;                  // no fragment, COLOR já vem multiplicado pela folha
void vertex() { lugar = VERTEX / tam; forca = COLOR.a; }
void fragment() {
	vec2 q = lugar;
	q.y += 1.7 * resp * (1.0 - smoothstep(0.30, 0.58, q.y)) / tam.y;
	vec4 c = vec4(0.0);
	if (q.x > 0.004 && q.x < 0.996 && q.y > 0.0 && q.y < 1.0) {
		float barra = smoothstep(0.55, 0.78, q.y) * (1.0 - smoothstep(0.80, 0.86, q.y));
		vec2 u = vec2((q.x + vista) / 8.0, q.y);
		// só o pano anda: o peso vem da máscara da túnica, e escudo, espada e pernas ficam parados
		float pano = texture(masc, u).r * barra;
		u.x += 1.6 * vento * pano * (0.7 + 0.3 * sin(q.x * 14.0)) / (tam.x * 8.0);
		c = texture(folha, u);
		vec2 m = texture(masc, u).rg;
		c.rgb = cor_da_patente(c.rgb, m, tunica, aco);
	}
	COLOR = vec4(c.rgb, c.a * forca);
}
