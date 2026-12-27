// Camadas de luz da v508 por cima do mundo, na mesma ordem: raios de sol (drawSunbeams),
// véu da noite, luz quente do amanhecer/pôr do sol, luar e o brilho do sol (drawAtmosphere).
// Tudo em "pontos do mundo" (vw x vh = tela / zoom), composto como no Canvas (source-over).
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform vec2 view_size = vec2(1124.0, 548.0);
uniform vec2 player_pos = vec2(562.0, 318.0);
uniform float nightness = 0.0;
uniform float warm = 0.0;
uniform float ambient = 0.0;
uniform float progress = 0.5;
uniform float elevation = 1.0;
uniform float moon_vis = 0.0;
uniform float night_progress = 0.0;
uniform float cloud = 0.0;
uniform float beam_op = 0.0;
uniform float beam_phase = 0.0;
uniform bool lighting = true;
// céu coberto (drawSkyCover, caminho do celular): duas texturas vizinhas somadas ('lighter')
uniform sampler2D sky_a : filter_linear, repeat_enable;
uniform sampler2D sky_b : filter_linear, repeat_enable;
uniform float sky_alpha = 0.0;     // A
uniform float sky_q = 0.0;         // peso da segunda textura
uniform vec2 sky_off = vec2(0.0);  // deslocamento do padrão, em pontos da tela
uniform float sky_tile = 700.7;    // 539 * 1,3
uniform vec2 screen_pts = vec2(787.0, 384.0);
// torchDark: com o Ignis aceso, a escuridão ganha buracos de luz (x, y, raio, força) em volta do Jin,
// no caminho à frente dele e em volta da chama
uniform vec4 th0 = vec4(0.0);
uniform vec4 th1 = vec4(0.0);
uniform vec4 th2 = vec4(0.0);
// fagulha na mão, bolas de fogo no ar e a explosão
uniform vec4 th3 = vec4(0.0);
uniform vec4 th4 = vec4(0.0);
uniform vec4 th5 = vec4(0.0);
uniform vec4 th6 = vec4(0.0);
uniform vec4 th7 = vec4(0.0);

// névoa da noite (Nevoa): dois lençóis que correm em sentidos diferentes e manchas grandes; presa ao chão do mundo, não à tela
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform float nevoa = 0.0;           // 0 a 1
uniform float nevoa_noite = 0.0;     // escurece junto com a noite
uniform vec2 nv1 = vec2(0.0);        // origem de cada lençol, já em voltas da textura
uniform vec2 nv2 = vec2(0.0);
uniform vec2 nv3 = vec2(0.0);

float torch_hole(vec2 p, vec4 h) {
	if (h.w == 0.0 || h.z <= 0.0) return 0.0;
	float t = length(p - h.xy) / h.z;
	if (h.w < 0.0) { float s = max(0.0, 1.0 - t * t); return -h.w * s * s; }     // cristais: borda bem macia
	float g = t < 0.5 ? mix(1.0, 0.72, t / 0.5) : (t < 0.8 ? mix(0.72, 0.3, (t - 0.5) / 0.3) : (t < 1.0 ? mix(0.3, 0.0, (t - 0.8) / 0.2) : 0.0));
	return g * h.w;
}

vec4 over(vec4 dst, vec3 c, float a) { return vec4(c * a + dst.rgb * (1.0 - a), a + dst.a * (1.0 - a)); }

// gradiente linear do Canvas entre paradas (cores em 0..255)
float lin(float t, float t0, float t1, float a0, float a1) { return a0 + (a1 - a0) * clamp((t - t0) / (t1 - t0), 0.0, 1.0); }

vec4 beam_sprite(vec2 q) {  // sprite de 56 x 300 de prepareSunbeams
	if (q.x < 0.0 || q.x > 56.0 || q.y < 0.0 || q.y > 300.0) return vec4(0.0);
	float u = q.x / 56.0, v = q.y / 300.0;
	vec3 c; float a;
	if (u < 0.24) { c = mix(vec3(255, 229, 150), vec3(255, 231, 157), u / 0.24); a = lin(u, 0.0, 0.24, 0.0, 0.025); }
	else if (u < 0.5) { c = mix(vec3(255, 231, 157), vec3(255, 237, 180), (u - 0.24) / 0.26); a = lin(u, 0.24, 0.5, 0.025, 0.30); }
	else if (u < 0.76) { c = mix(vec3(255, 237, 180), vec3(255, 231, 157), (u - 0.5) / 0.26); a = lin(u, 0.5, 0.76, 0.30, 0.025); }
	else { c = mix(vec3(255, 231, 157), vec3(255, 229, 150), (u - 0.76) / 0.24); a = lin(u, 0.76, 1.0, 0.025, 0.0); }
	float fade = v < 0.22 ? lin(v, 0.0, 0.22, 0.05, 1.0) : (v < 0.78 ? lin(v, 0.22, 0.78, 1.0, 0.78) : lin(v, 0.78, 1.0, 0.78, 0.0));
	return vec4(c / 255.0, a * fade);
}

void fragment() {
	vec2 p = SCREEN_UV * view_size;
	vec4 acc = vec4(0.0);
	if (lighting) {
		// raios de sol: max(6, round(vw / 64)) faixas, cada uma girada e esticada
		if (beam_op > 0.008) {
			int beams = max(6, int(floor(view_size.x / 64.0 + 0.5)));
			for (int i = 0; i < 40; i++) {
				if (i >= beams) break;
				float fi = float(i);
				float sx = view_size.x * fract(fi * 0.618034 + 0.07) + float((i % 3) - 1) * 10.0;
				float sy = -40.0 + float((i * 37) % 70);
				float ang = beam_phase + float((i % 5) - 2) * 0.035;
				vec2 sc = vec2(1.0 + float(i % 3) * 0.22, 1.0 + float(i % 4) * 0.10);
				vec2 d = p - vec2(floor(sx + 0.5), floor(sy + 0.5));
				float cs = cos(ang), sn = sin(ang);
				vec2 l = vec2(d.x * cs + d.y * sn, -d.x * sn + d.y * cs) / sc;
				vec4 s = beam_sprite(l + vec2(28.0, 0.0));
				acc = over(acc, s.rgb, s.a * beam_op);
			}
		}
		if (sky_alpha > 0.01) {
			vec2 uv = (SCREEN_UV * screen_pts - sky_off) / sky_tile;
			vec4 ta = texture(sky_a, uv);
			vec4 tb = texture(sky_b, uv);
			// 'lighter' numa camada vazia (o overlay da v508), depois colada com source-over: soma em
			// pré-multiplicado, com o alfa também somado
			acc.rgb += sky_alpha * (1.0 - sky_q) * ta.rgb * ta.a + sky_alpha * sky_q * tb.rgb * tb.a;
			acc.a = min(1.0, acc.a + sky_alpha * (1.0 - sky_q) * ta.a + sky_alpha * sky_q * tb.a);
		}
		// véu da noite e luz quente
		float night_a = 0.80 * nightness;
		night_a *= (1.0 - torch_hole(p, th0)) * (1.0 - torch_hole(p, th1)) * (1.0 - torch_hole(p, th2));
		night_a *= (1.0 - torch_hole(p, th3)) * (1.0 - torch_hole(p, th4)) * (1.0 - torch_hole(p, th5)) * (1.0 - torch_hole(p, th6)) * (1.0 - torch_hole(p, th7));
		if (night_a > 0.004) acc = over(acc, vec3(5, 12, 29) / 255.0, night_a);
		if (warm > 0.004) acc = over(acc, vec3(255, 145, 55) / 255.0, min(0.22, warm * 1.55));
		// luar: halo da lua no alto e a poça de luz em volta do Jin
		if (moon_vis > 0.02) {
			float a = moon_vis * (1.0 - clamp(cloud, 0.0, 1.0) * 0.5);
			float r = max(14.0, min(view_size.x, view_size.y) * 0.035);
			vec2 mc = vec2(view_size.x / 2.0 + 52.0 * cos(PI * night_progress), 48.0 - 36.0 * sin(PI * night_progress));
			float t = clamp((length(p - mc) - r * 0.5) / (r * 6.0 - r * 0.5), 0.0, 1.0);
			acc = over(acc, vec3(190, 212, 255) / 255.0, 0.40 * a * (1.0 - t));
			float pool = max(view_size.x, view_size.y) * 0.42;
			float tp = clamp(length(p - player_pos) / pool, 0.0, 1.0);
			acc = over(acc, mix(vec3(104, 136, 200), vec3(92, 122, 186), tp) / 255.0, 0.40 * a * (1.0 - tp));
		}
		// brilho do sol: gradiente radial a partir de onde o sol está no céu
		if (ambient > 0.015) {
			vec2 sc2 = vec2(view_size.x * (1.0 - progress), view_size.y * (0.10 + 0.18 * (1.0 - elevation)));
			float radius = max(view_size.x, view_size.y) * 0.72;
			float alpha = 0.19 * ambient;
			float dawn = min(1.0, abs(progress - 0.5) * 2.0);
			vec3 c = vec3(floor(226.0 + 25.0 * dawn + 0.5), floor(237.0 - 21.0 * dawn + 0.5), floor(239.0 - 63.0 * dawn + 0.5)) / 255.0;
			float t = clamp(length(p - sc2) / radius, 0.0, 1.0);
			float ga = t < 0.34 ? mix(alpha, alpha * 0.48, t / 0.34) : mix(alpha * 0.48, 0.0, (t - 0.34) / 0.66);
			acc = over(acc, c, ga);
		}
	}
	if (nevoa > 0.004) {
		float a1 = texture(ruido, p * vec2(1.0, 1.7) / 1150.0 + nv1).r;
		float a2 = texture(ruido, p * vec2(1.0, 1.5) / 520.0 + nv2).r;
		float a3 = texture(ruido, p * vec2(1.0, 1.3) / 3100.0 + nv3).r;
		float d = smoothstep(0.34, 0.68, a1 * 0.50 + a2 * 0.20 + a3 * 0.30);
		float a = nevoa * mix(0.13, 0.60, d) * mix(1.10, 0.92, SCREEN_UV.y);
		a *= 1.0 - 0.94 * (1.0 - smoothstep(70.0, 330.0, length((p - player_pos + vec2(0.0, 40.0)) * vec2(1.0, 1.2))));      // o Jin nunca some
		float fogo = min(1.0, max(max(torch_hole(p, th0), torch_hole(p, th1)), max(torch_hole(p, th2), torch_hole(p, th3))));
		vec3 c = mix(vec3(212, 219, 226), vec3(84, 101, 132), nevoa_noite) / 255.0;
		c = mix(c, vec3(196, 142, 96) / 255.0, clamp(fogo, 0.0, 1.0) * 0.45 * nevoa_noite);
		acc = over(acc, c * mix(0.92, 1.06, a2), clamp(a, 0.0, 0.80));
	}
	COLOR = acc;
}
