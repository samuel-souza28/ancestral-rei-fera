// O Jin (tipo 0) e o Lobo (tipo 1) sentados: respiração, cabeça, cabelo ao vento, orelhas, pelo e cauda; luz do céu no contorno
shader_type canvas_item;
render_mode unshaded;
uniform int tipo = 0;
uniform float t = 0.0;
uniform vec3 luz = vec3(1.0);
uniform vec3 horiz = vec3(1.0);
uniform float noite = 0.0;
uniform float lado = 1.0;
vec2 gira(vec2 p, vec2 o, float a) { p -= o; float c = cos(a), s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c) + o; }
void fragment() {
	vec2 tam = 1.0 / TEXTURE_PIXEL_SIZE, p = UV * tam, q = p;
	float raj = 0.6 + 0.4 * sin(t * 0.55) * sin(t * 0.23 + 1.0);
	if (tipo == 0) {
		float r = sin(t * 1.25);
		q.y += r * 2.6 * smoothstep(640.0, 330.0, p.y);
		q.x = mix(q.x, 316.0 + (q.x - 316.0) * (1.0 - 0.012 * r), smoothstep(310.0, 380.0, p.y) * smoothstep(560.0, 480.0, p.y) * smoothstep(210.0, 150.0, abs(p.x - 316.0)));
		float ca = smoothstep(322.0, 268.0, p.y);
		q = gira(q, vec2(316.0, 300.0), (0.030 * sin(t * 0.33) + 0.012 * sin(t * 0.81)) * ca);
		float d = length(q - vec2(316.0, 175.0));
		float pt = smoothstep(62.0, 165.0, d) * smoothstep(300.0, 255.0, q.y);
		float an = atan(q.y - 175.0, q.x - 316.0);
		q.x -= (sin(t * 2.3 + an * 2.0) * 3.4 + sin(t * 5.1 + an * 6.0) * 1.5 + 3.0) * pt * raj;
		q.y -= sin(t * 2.9 + an * 5.0) * 2.0 * pt * raj;
	} else {
		float r = sin(t * 1.0 + 0.8);
		q.y += r * 2.4 * smoothstep(620.0, 300.0, p.y);
		q.x = mix(q.x, 264.0 + (q.x - 264.0) * (1.0 - 0.012 * r), smoothstep(230.0, 330.0, p.y) * smoothstep(600.0, 480.0, p.y));
		float ca = smoothstep(262.0, 160.0, p.y);
		q = gira(q, vec2(264.0, 230.0), (0.036 * sin(t * 0.27 + 2.0) + 0.012 * sin(t * 0.7)) * ca);
		for (int k = 0; k < 2; k++) {               // orelhas que mexem de vez em quando
			float s = k == 0 ? -1.0 : 1.0, c = fract(t / (5.3 + 1.7 * float(k)) + 0.4 * float(k));
			float tw = sin(c * 70.0) * smoothstep(0.0, 0.02, c) * smoothstep(0.16, 0.05, c);
			q = gira(q, vec2(264.0 + s * 72.0, 100.0), 0.13 * tw * s * smoothstep(84.0, 28.0, p.y) * step(0.0, (p.x - 264.0) * s));
		}
		float pe = smoothstep(75.0, 150.0, abs(q.x - 264.0)) * smoothstep(130.0, 165.0, q.y) * smoothstep(330.0, 270.0, q.y);
		q.x -= (sin(t * 2.1 + q.y * 0.05) * 3.4 + 2.0) * pe * raj;
		float ab = 0.5 + 0.5 * sin(t * 0.9);        // a ponta da cauda sobe e desce
		float cd = smoothstep(150.0, 400.0, p.x) * smoothstep(625.0, 690.0, p.y);
		q.y += (ab * 15.0 - 3.0) * cd * cd;
		q.x += sin(t * 1.8 + p.x * 0.02) * 2.5 * smoothstep(560.0, 640.0, p.y);
	}
	vec4 a = texture(TEXTURE, q / tam);
	vec3 c = mix(a.rgb, vec3(dot(a.rgb, vec3(0.30, 0.59, 0.11))), (tipo == 0 ? 0.16 : 0.42) * noite) * luz * mix(1.0, 1.18, noite);
	float fora = 1.0 - texture(TEXTURE, (q + vec2(9.0 * lado, -9.0)) / tam).a;
	c += mix(horiz, vec3(0.60, 0.76, 1.0), noite) * fora * a.a * mix(0.42, 0.62, noite);
	c *= 1.0 - 0.34 * smoothstep(tam.y * 0.72, tam.y, p.y);     // o corpo escurece perto do chão
	COLOR = vec4(c, a.a);
}
