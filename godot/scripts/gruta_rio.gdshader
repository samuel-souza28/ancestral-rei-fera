shader_type canvas_item;
// riacho das cavernas: a água da cachoeira deitada e mais escura. UV = px (atravessado, ao longo); COLOR.r = 0 numa margem e 1 na outra;
// boca = onde (px ao longo) encontra a lagoa no começo e no fim (-1 = não encontra); quina = px entre a dobra da beirada e a água lá embaixo; nasce = 1 se começa no pé de uma queda.
#include "res://scripts/gruta_agua_padrao.gdshaderinc"
uniform float t = 0.0;
uniform float fase = 0.0;
uniform vec2 boca = vec2(-1.0);
uniform float quina = 0.0;
uniform float nasce = 0.0;
void fragment() {
	float x = abs(COLOR.r * 2.0 - 1.0);
	float arco = sqrt(max(0.0, 1.0 - x * x * 0.96));
	float rb = rabisco(UV, t);
	float tom = mix(0.50, 0.76, nasce * smoothstep(120.0, 0.0, UV.y));                  // sai clara da queda e vai escurecendo
	float fio = 0.62;
	float al = 1.0;
	float es = -1.0;
	float dobra = 0.0;
	float corre = UV.y;
	float d0 = boca.x < 0.0 ? 999.0 : UV.y - boca.x;                                     // px para dentro do riacho
	float d1 = boca.y < 0.0 ? 999.0 : boca.y - UV.y;
	if (boca.y >= 0.0) {
		float alto = clamp(quina / 30.0, 0.0, 1.0);
		float q = UV.y - (boca.y - quina) - 24.0 * (0.62 - x * x);                         // a dobra é um arco: o meio avança e as pontas ficam para trás
		dobra = alto * smoothstep(-26.0, 3.0, q) * (1.0 - smoothstep(3.0, 24.0, q));              // luz redonda, sem linha: sobe e desce devagar
		float cai = alto * smoothstep(-20.0, 14.0, q);
		tom *= 1.0 - 0.20 * alto * smoothstep(-52.0, -22.0, q) * (1.0 - smoothstep(-22.0, 0.0, q));
		tom = mix(tom, 0.62, cai * smoothstep(-8.0, 10.0, d1));                          // caindo, fica viva como a cachoeira
		fio = mix(fio, 0.95, cai);
		corre -= 26.0 * alto * smoothstep(-10.0, 30.0, q);
		es = 0.70 - abs(d1 + 21.0 * (1.0 - x * x) - 6.0) / 15.0 + rb * 1.15 - 0.22 * x;            // espuma no pé, em arco
		al = smoothstep(0.0, 1.0, (d1 + 34.0 + 13.0 * arco + 12.0 * rb) / 20.0) * mix(1.0, 1.0 - smoothstep(0.60, 1.0, x), smoothstep(-6.0, -30.0, d1));                 // e a corrente se desmancha na lagoa em leque
	}
	if (boca.x >= 0.0) al *= smoothstep(0.0, 1.0, (d0 + 42.0 * arco + 24.0 * rb) / 46.0);
	float lago = smoothstep(4.0, -34.0, min(d0, d1));
	tom = mix(tom, 0.36, lago);
	fio = mix(fio, 0.50, lago);
	vec3 c = agua(UV.x, corre, t, 92.0, fase, fio);
	float bo = (1.0 - x) * 36.0;
	c = mix(c, vec3(0.075, 0.215, 0.285), smoothstep(8.0, 0.0, bo) * 0.70 * (1.0 - lago));      // beira escura
	c = c * tom + vec3(0.16, 0.27, 0.30) * dobra * (0.35 + 0.9 * c.g) * (1.0 - 0.5 * x * x);
	c = espuma(c, max(es, smoothstep(6.0, 1.0, bo) * 0.42 + rb * 0.9 - 0.12 - 9.0 * step(min(d0, d1), 2.0)), 0.62);
	COLOR = vec4(c, al);
}
