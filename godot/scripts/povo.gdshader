// Cidadão parado: a figura fica inteira e só o desenho se move de leve. O peito sobe com a respiração, a cabeça acompanha, a roupa balança; pés no lugar.
// Quando o Jin está atrás de um prédio, o furo macio é o mesmo das peças (reino_peca).
shader_type canvas_item;
uniform sampler2D folha : filter_linear, repeat_disable;
uniform vec4 quadro;      // x, y, largura, altura do quadro na folha (0 a 1)
uniform vec4 faixa;       // y da faixa dos olhos no quadro, altura no quadro, y e altura dela na folha (0 a 1)
uniform float fecha = 0.0;
uniform vec4 corpo;       // topo da cabeça, ombro, barra da roupa, pés: tudo de 0 a 1 na altura do quadro
uniform float resp = 0.0; // -1 a 1
uniform float vento = 0.0;
uniform float pano = 0.0; // quanto a barra balança, em px da folha
uniform float cabeca = 0.0;
uniform vec2 tam;         // px do quadro
varying vec2 lugar;
varying float forca;      // no fragment, COLOR já vem multiplicado pela folha: usar direto cortaria tudo pela silhueta da vista de frente
void vertex() { lugar = VERTEX / tam; forca = COLOR.a; }      // de 0 a 1 no quadro (UV traria só o pedaço da folha)
void fragment() {
	vec2 q = lugar;
	float ombro = corpo.y;
	float quadril = mix(corpo.y, corpo.w, 0.42);
	float cima = 1.0 - smoothstep(ombro + 0.02, quadril, q.y);
	float peito = smoothstep(ombro - 0.04, ombro + 0.10, q.y) * (1.0 - smoothstep(quadril - 0.10, quadril, q.y));
	float cab = 1.0 - smoothstep(ombro - 0.07, ombro + 0.03, q.y);
	q.y += (1.3 * resp * cima) / tam.y;
	q.x += (0.5 - q.x) * 0.012 * resp * peito;
	q.x += cabeca * cab * (ombro - q.y) * tam.y / tam.x * 0.055;
	float b = smoothstep(quadril, corpo.z, q.y) * (1.0 - smoothstep(corpo.z + 0.005, corpo.z + 0.05, q.y));
	q.x += pano * vento * b * (0.75 + 0.25 * sin(q.x * 9.0)) / tam.x;
	vec4 c = vec4(0.0);
	if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
		vec2 uv = quadro.xy + q * quadro.zw;
		float v = (q.y - faixa.x) / faixa.y;
		if (fecha > 0.5 && v > 0.02 && v < 0.98) uv.y = faixa.z + v * faixa.w;
		c = texture(folha, uv);
	}
	COLOR = vec4(c.rgb, c.a * forca);
}
