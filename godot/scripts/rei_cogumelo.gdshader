shader_type canvas_item;
render_mode unshaded;
// Rei Cogumelo: a arte é uma só e quem mexe é a malha. Raízes presas, tronco que balança, chapéu que respira como uma água-viva, coroa que treme e luz que corre pelos veios.
uniform sampler2D veios : filter_linear;
uniform sampler2D tex1 : filter_linear_mipmap;
uniform sampler2D tex2 : filter_linear_mipmap;
uniform sampler2D veios2 : filter_linear;
uniform float vira1 = 0.0;       // 1 espelha
uniform float vira2 = 0.0;
uniform float mistura = 0.0;     // 0 vista atual, 1 a próxima
uniform float gira = 0.0;        // torção do corpo enquanto se vira
uniform float inclina = 0.0;     // para onde ele se inclina no golpe
uniform vec2 tam = vec2(914.0, 889.0);
uniform float pe = 815.0;
uniform float escala = 0.5;      // px da arte -> mundo
uniform float t = 0.0;
uniform float vida = 1.0;        // 0 dormindo, 1 acordado
uniform float estufa = 0.0;      // -1 encolhido, 1 estufado
uniform float treme = 0.0;
uniform float murcha = 0.0;
uniform float carga = 0.0;       // brilho extra dos veios
uniform float corre = 0.0;       // fase da luz
uniform float apaga = 0.0;
uniform float fim = 0.0;         // desfaz em esporos
uniform vec4 pisca : source_color = vec4(1.0, 1.0, 1.0, 0.0);
varying float alt;
void vertex() {
	vec2 q = UV * tam;
	float x = q.x - tam.x * 0.5;
	float h = clamp((pe - q.y) / (pe - 40.0), 0.0, 1.0);
	alt = h;
	float s = h * h * (3.0 - 2.0 * h);
	float c = smoothstep(0.50, 0.62, h);
	float u = x / 336.0;
	float ab = c * u * u;
	float mov = mix(0.35, 1.0, vida);
	float enc = max(0.0, -estufa);
	float est = max(0.0, estufa);
	vec2 d = vec2(0.0);
	d.x += s * mov * (15.0 * sin(t * 0.83) + 6.0 * sin(t * 1.9 - h * 2.4));                 // o tronco balança
	d.y -= s * mov * (5.0 + 6.0 * sin(t * 1.35));                                             // e respira
	d.y += ab * mov * (15.0 * sin(t * 1.35 - 1.15) + 4.0 * sin(t * 2.7 - 1.6 + u * 2.0));    // a aba do chapéu vem atrasada
	d.x += c * u * mov * 7.0 * sin(t * 1.35 + 0.5);
	d.x += x * c * (0.13 * est - 0.10 * enc) + x * (1.0 - c) * smoothstep(0.05, 0.3, h) * 0.13 * enc;
	d.y += s * (62.0 * enc - 34.0 * est) + ab * (46.0 * enc - 46.0 * est);
	d.y -= c * est * 34.0 * (1.0 - u * u) * smoothstep(0.6, 0.85, h);
	float co = smoothstep(0.86, 1.0, h);
	d.x += co * mov * (4.5 * sin(t * 2.2 + x * 0.045) + 2.0 * sin(t * 3.9 + x * 0.09));
	float ra = 1.0 - smoothstep(0.0, 0.17, h);                                                  // as pontas das raízes se arrastam
	float lo = smoothstep(120.0, 400.0, abs(x));
	d.y += ra * lo * mov * 6.0 * sin(t * 1.7 + x * 0.035);
	d.x += ra * lo * mov * 5.0 * sin(t * 1.25 + x * 0.02);
	d.x += gira * 30.0 * sin(h * 3.1416) + inclina * s * 46.0;
	d.x += x * abs(gira) * -0.10 * smoothstep(0.05, 0.4, h);
	d.x += treme * (5.0 * sin(t * 61.0 + h * 9.0)) * smoothstep(0.02, 0.3, h);
	d.y += treme * 3.0 * sin(t * 47.0 + x * 0.05) * s;
	d.y += murcha * (s * 250.0 + ab * 120.0);
	d.x += murcha * (s * 70.0 + x * c * -0.12);
	VERTEX += d * escala;
}
float az(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float ru(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(az(i), az(i + vec2(1, 0)), f.x), mix(az(i + vec2(0, 1)), az(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 u1 = vec2(mix(UV.x, 1.0 - UV.x, vira1), UV.y);
	vec4 k = texture(tex1, u1);
	vec3 v = texture(veios, u1).rgb;                      // R veio, G caminho, B halo
	if (mistura > 0.0) {
		vec2 u2 = vec2(mix(UV.x, 1.0 - UV.x, vira2), UV.y);
		vec4 k2 = texture(tex2, u2);
		float r = smoothstep(0.0, 0.35, mistura * 1.35 - alt * 0.35);      // a virada sobe das raízes para o chapéu
		k = vec4(mix(k.rgb * k.a, k2.rgb * k2.a, r), mix(k.a, k2.a, r));
		k.rgb /= max(k.a, 0.001);
		v = mix(v, texture(veios2, u2).rgb, r);
	}
	float onda = pow(0.5 + 0.5 * sin((v.g * 2.6 - corre) * 6.2832), 4.0);
	float acende = mix(0.10, 0.55 + 0.9 * onda, vida) + carga * (0.9 + 0.5 * onda);
	acende *= 1.0 - apaga;
	vec3 luz = vec3(0.30, 1.0, 0.86);
	k.rgb = mix(k.rgb, k.rgb * mix(0.22, 1.0, clamp(acende * 1.3, 0.0, 1.0)), v.r);      // sem luz o veio escurece
	k.rgb += luz * v.r * acende * 0.62 + luz * v.b * acende * (0.16 + 0.20 * carga);
	k.rgb *= mix(vec3(0.62, 0.66, 0.70), vec3(1.0), max(vida, 0.25)) * (1.0 - 0.45 * apaga);
	k.rgb = mix(k.rgb, pisca.rgb, pisca.a);
	if (fim > 0.0) {
		float n = ru(UV * 38.0) * 0.6 + ru(UV * 90.0) * 0.4;
		float d = n * 0.5 + (1.0 - alt) * 0.5 - fim * 1.05 + 0.02;
		k.rgb = mix(k.rgb, vec3(0.62, 1.0, 0.78), exp(-d * d * 900.0) * step(0.0, d));
		k.a *= smoothstep(0.0, 0.03, d);
	}
	COLOR = k;
}
