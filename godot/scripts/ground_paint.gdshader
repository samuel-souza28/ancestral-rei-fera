// Chão por código da v508 (groundPaintChunk), portado pixel a pixel para a placa de vídeo.
// Cada bloco de 512 x 512 é pintado uma vez numa SubViewport e guardado como textura.
// Mesmas camadas, mesmas cores e o mesmo hash (Math.imul = multiplicação de 32 bits sem sinal com estouro).
shader_type canvas_item;
render_mode unshaded, blend_disabled;

const int SIZE = 512;
const float G = 4.0;
const float M = 12.0;
const int CW = 136;
const int MAXT = 24;

uniform ivec2 chunk_origin;
uniform int band_y = 0;          // a pintura vai em faixas de BAND linhas, uma por quadro
uniform int band_h = 512;
uniform vec4 trees[MAXT];      // cx, cy, rx, ry
uniform int tree_seed[MAXT];
uniform int tree_litter[MAXT];
uniform int tree_count = 0;
uniform sampler2D river_field : filter_nearest;  // R (136 x 136), só nos blocos do rio
uniform bool has_river = false;

const vec3 GSOIL[5] = vec3[](vec3(38,13,5), vec3(50,18,7), vec3(64,25,9), vec3(80,33,13), vec3(98,43,18));
const vec3 GFOREST[5] = vec3[](vec3(30,14,7), vec3(40,19,9), vec3(52,25,12), vec3(64,32,16), vec3(78,40,20));
const vec3 GGRASS[6] = vec3[](vec3(10,36,10), vec3(17,56,13), vec3(28,82,17), vec3(48,114,24), vec3(84,150,36), vec3(124,180,52));
const vec3 GCARPETS[3] = vec3[](vec3(14,38,10), vec3(19,50,13), vec3(25,61,16));
const vec3 GFLOWERS[4] = vec3[](vec3(244,226,120), vec3(236,236,220), vec3(200,170,226), vec3(246,180,90));
const vec3 GLEAF[9] = vec3[](vec3(96,54,24), vec3(132,78,30), vec3(166,104,42), vec3(176,94,14), vec3(232,148,20), vec3(252,204,60), vec3(70,82,24), vec3(104,110,34), vec3(138,124,46));

float ghash(int x, int y, int s) {
	uint n = (uint(x + 1) * 374761393u) ^ (uint(y + 1) * 668265263u) ^ (uint(s) * 1442695041u);
	n = (n ^ (n >> 13u)) * 1274126177u;
	n = n ^ (n >> 16u);
	return float(n) / 4294967295.0;
}

float gnoise(float x, float y, float cell, int seed) {
	float fx = x / cell, fy = y / cell;
	float ixf = floor(fx), iyf = floor(fy);
	int ix = int(ixf), iy = int(iyf);
	float tx = fx - ixf, ty = fy - iyf;
	float sx = tx * tx * (3.0 - 2.0 * tx), sy = ty * ty * (3.0 - 2.0 * ty);
	float a = ghash(ix, iy, seed), b = ghash(ix + 1, iy, seed), c = ghash(ix, iy + 1, seed), d = ghash(ix + 1, iy + 1, seed);
	float top = a + (b - a) * sx;
	return top + ((c + (d - c) * sx) - top) * sy;
}

float biome_at(float x, float y) {
	float wx = x + (gnoise(x, y, 300.0, 881) - 0.5) * 130.0;
	float wy = y + (gnoise(x, y, 300.0, 992) - 0.5) * 130.0;
	float v = gnoise(wx, wy, 440.0, 71931) * 0.52 + gnoise(wx, wy, 200.0, 71932) * 0.30 + gnoise(wx, wy, 96.0, 71933) * 0.18;
	v = (v - 0.5) * 1.75 + 0.5;
	return clamp(v, 0.0, 1.0);
}

vec2 ox_oy() { return vec2(chunk_origin) - M; }
vec2 cell_pos(ivec2 c) { vec2 o = ox_oy(); return vec2(o.x + (float(c.x) - 0.5) * G, o.y + (float(c.y) - 0.5) * G); }

float cell_b(ivec2 c) { vec2 w = cell_pos(c); return biome_at(w.x, w.y); }
float cell_r(ivec2 c) { return has_river ? texelFetch(river_field, c, 0).r : 0.0; }
// sombra das copas no chão (S) e tipo de folha caída (L)
vec2 cell_sl(ivec2 c) {
	vec2 w = cell_pos(c);
	float best = 0.0; float lit = 0.0;
	for (int t = 0; t < MAXT; t++) {
		if (t >= tree_count) break;
		vec4 q = trees[t];
		float dx = (w.x - q.x) / q.z, dy = (w.y - q.y) / q.w;
		float d = sqrt(dx * dx + dy * dy);
		if (d > 1.5) continue;
		d += (gnoise(w.x, w.y, 9.0, tree_seed[t]) - 0.5) * 0.42;
		float s = d >= 1.05 ? 0.0 : (d <= 0.55 ? 1.0 : 1.0 - (d - 0.55) / 0.5);
		float e = s * s * (3.0 - 2.0 * s);
		if (e > best) { best = e; lit = float(tree_litter[t]); }
	}
	return vec2(best, lit);
}
float cell_n2(ivec2 c) { vec2 w = cell_pos(c); return gnoise(w.x, w.y, 19.0, 3102) * 0.34 + gnoise(w.x, w.y, 57.0, 3103) * 0.20; }
float cell_cn(ivec2 c) { vec2 w = cell_pos(c); return gnoise(w.x, w.y, 13.0, 3105); }

// field(B/S/R, wx, wy): interpolação bilinear da grade de 4 px
struct Fw { ivec2 k; float tx; float ty; };
Fw fw(float wx, float wy) {
	vec2 o = ox_oy();
	float gx = (wx - o.x) / G + 0.5, gy = (wy - o.y) / G + 0.5;
	float i = floor(gx), j = floor(gy);
	return Fw(ivec2(int(i), int(j)), gx - i, gy - j);
}
float bil(float a, float b, float c, float d, Fw f) { return (a * (1.0 - f.tx) + b * f.tx) * (1.0 - f.ty) + (c * (1.0 - f.tx) + d * f.tx) * f.ty; }
float field_b(float wx, float wy) { Fw f = fw(wx, wy); return bil(cell_b(f.k), cell_b(f.k + ivec2(1, 0)), cell_b(f.k + ivec2(0, 1)), cell_b(f.k + ivec2(1, 1)), f); }
float field_s(float wx, float wy) { Fw f = fw(wx, wy); return bil(cell_sl(f.k).x, cell_sl(f.k + ivec2(1, 0)).x, cell_sl(f.k + ivec2(0, 1)).x, cell_sl(f.k + ivec2(1, 1)).x, f); }
float field_r(float wx, float wy) { if (!has_river) return 0.0; Fw f = fw(wx, wy); return bil(cell_r(f.k), cell_r(f.k + ivec2(1, 0)), cell_r(f.k + ivec2(0, 1)), cell_r(f.k + ivec2(1, 1)), f); }

float grass_at(float v, float sh, float rr) { float t = clamp((v - 0.34) / 0.30, 0.0, 1.0); return t * t * (3.0 - 2.0 * t) * (1.0 - sh) * (1.0 - rr); }

int jround(float v) { return int(floor(v + 0.5)); }  // Math.round do JavaScript

void fragment() {
	ivec2 lp = ivec2(int(floor(UV.x * float(SIZE))), band_y + int(floor(UV.y * float(band_h))));
	int X = chunk_origin.x + lp.x, Y = chunk_origin.y + lp.y;
	float wx = float(X), wy = float(Y);
	vec2 o = ox_oy();
	int x0 = chunk_origin.x, y0 = chunk_origin.y;

	// 1) terra com tons quantizados, solo de floresta junto às árvores e tapete de grama
	Fw f = fw(wx, wy);
	float w00 = (1.0 - f.tx) * (1.0 - f.ty), w10 = f.tx * (1.0 - f.ty), w01 = (1.0 - f.tx) * f.ty, w11 = f.tx * f.ty;
	ivec2 k00 = f.k, k10 = f.k + ivec2(1, 0), k01 = f.k + ivec2(0, 1), k11 = f.k + ivec2(1, 1);
	float v = cell_b(k00) * w00 + cell_b(k10) * w10 + cell_b(k01) * w01 + cell_b(k11) * w11;
	float sh = cell_sl(k00).x * w00 + cell_sl(k10).x * w10 + cell_sl(k01).x * w01 + cell_sl(k11).x * w11;
	float rr = cell_r(k00) * w00 + cell_r(k10) * w10 + cell_r(k01) * w01 + cell_r(k11) * w11;
	float g = grass_at(v, sh, rr);
	float n = gnoise(wx, wy, 7.0, 3101) * 0.46 + (cell_n2(k00) * w00 + cell_n2(k10) * w10 + cell_n2(k01) * w01 + cell_n2(k11) * w11) + (ghash(X, Y, 3104) - 0.5) * 0.10 - g * 0.20;
	n -= rr * 0.16;
	int ti = clamp(int(floor(n * 5.2)), 0, 4);
	vec3 col = GSOIL[ti] + (GFOREST[ti] - GSOIL[ti]) * sh;
	if (g > 0.30) {
		float a = min(1.0, (g - 0.30) / 0.45) * 0.94;
		float cn = (cell_cn(k00) * w00 + cell_cn(k10) * w10 + cell_cn(k01) * w01 + cell_cn(k11) * w11) * 0.6 + gnoise(wx, wy, 4.0, 3106) * 0.4;
		int ci = cn < 0.40 ? 0 : (cn < 0.62 ? 1 : 2);
		col += (GCARPETS[ci] - col) * a;
	}
	col = clamp(floor(col + 0.5), 0.0, 255.0);

	// 2) torrões e pedrinhas (células de 6 px), só onde a terra aparece
	{
		int lo_y = int(floor(o.y / 6.0)), hi_y = int(floor((o.y + float(SIZE) + 2.0 * M) / 6.0));
		int lo_x = int(floor(o.x / 6.0)), hi_x = int(floor((o.x + float(SIZE) + 2.0 * M) / 6.0));
		int cy0 = max(lo_y, int(floor(float(Y - 6) / 6.0))), cy1 = min(hi_y, int(floor(float(Y) / 6.0)));
		int cx0 = max(lo_x, int(floor(float(X - 2) / 6.0)) - 1), cx1 = min(hi_x, int(floor(float(X) / 6.0)));
		for (int cy = cy0; cy <= cy1; cy++) for (int cx = cx0; cx <= cx1; cx++) {
			int px = cx * 6 + int(floor(ghash(cx, cy, 3202) * 5.0)), py = cy * 6 + int(floor(ghash(cx, cy, 3203) * 5.0));
			int dx = X - px, dy = Y - py;
			if (dx < 0 || dx > 2 || dy < 0 || dy > 1) continue;
			float h = ghash(cx, cy, 3201);
			if (!(h < 0.07 || h > 0.985)) continue;
			float fv = field_b(float(px), float(py)), fs = field_s(float(px), float(py));
			if (grass_at(fv, fs, field_r(float(px), float(py))) > 0.55) continue;
			if (fs > 0.15) continue;
			if (h < 0.07) {
				if (dy == 0 && dx <= 1) col = GSOIL[4];
				else if (dy == 1 && dx == 0) col = GSOIL[3];
				else if (dy == 1) col = GSOIL[0];
			} else if (dx <= 1) {
				vec3 st = ghash(cx, cy, 3209) < 0.5 ? vec3(126, 110, 96) : vec3(104, 92, 82);
				if (dy == 0) col = st;
				else col = dx == 0 ? vec3(78, 68, 60) : vec3(52, 40, 32);
			}
		}
	}

	// 2b) solo de floresta junto às raízes: folhas caídas da espécie, musgo e gravetos (células de 4 px)
	if (tree_count > 0) {
		int lo_y = int(floor(o.y / 4.0)), hi_y = int(floor((o.y + float(SIZE) + 2.0 * M) / 4.0));
		int lo_x = int(floor(o.x / 4.0)), hi_x = int(floor((o.x + float(SIZE) + 2.0 * M) / 4.0));
		int cy0 = max(lo_y, int(floor(float(Y - 4) / 4.0))), cy1 = min(hi_y, int(floor(float(Y + 2) / 4.0)));
		int cx0 = max(lo_x, int(floor(float(X - 9) / 4.0))), cx1 = min(hi_x, int(floor(float(X) / 4.0)));
		for (int cy = cy0; cy <= cy1; cy++) for (int cx = cx0; cx <= cx1; cx++) {
			int px = cx * 4 + int(floor(ghash(cx, cy, 3401) * 3.0)), py = cy * 4 + int(floor(ghash(cx, cy, 3402) * 3.0));
			int dx = X - px, dy = Y - py;
			if (dx < 0 || dx > 7 || dy < -2 || dy > 2) continue;
			float s = field_s(float(px), float(py));
			if (s < 0.08) continue;
			float h = ghash(cx, cy, 3403);
			if (h < 0.62 * s) {
				ivec2 lc = ivec2(int(floor((float(px) - o.x) / G + 0.5)), int(floor((float(py) - o.y) / G + 0.5)));
				int li = int(cell_sl(lc).y);
				int k = int(floor(ghash(cx, cy, 3404) * 2.99)), shape = int(floor(ghash(cx, cy, 3405) * 3.0));
				vec3 pk = GLEAF[li * 3 + k], pk1 = GLEAF[li * 3 + min(2, k + 1)], pk0 = GLEAF[li * 3 + max(0, k - 1)];
				if (shape == 0) {
					if (dy == 0 && dx == 0) col = pk; else if (dy == 0 && dx == 1) col = pk1; else if (dy == 0 && dx == 2) col = pk;
					else if (dy == 1 && dx == 1) col = pk0; else if (dy == 1 && dx == 2) col = GFOREST[0];
				} else if (shape == 1) {
					if (dy == 0 && dx == 0) col = pk; else if (dy == 1 && dx == 0) col = pk1; else if (dy == 1 && dx == 1) col = pk;
					else if (dy == 2 && dx == 1) col = pk0; else if (dy == 2 && dx == 2) col = GFOREST[0];
				} else {
					if (dy == 0 && dx == 1) col = pk1; else if (dy == 1 && dx == 0) col = pk; else if (dy == 1 && dx == 1) col = pk;
					else if (dy == 1 && dx == 2) col = pk0; else if (dy == 2 && dx == 1) col = GFOREST[0];
				}
			} else if (h > 0.93 && s > 0.25) {
				vec3 m = ghash(cx, cy, 3406) < 0.5 ? vec3(34, 58, 20) : vec3(46, 74, 26);
				if (dy == 0 && dx <= 1) col = m; else if (dy == 1 && dx == 0) col = vec3(24, 40, 14);
			} else if (h > 0.88 && s > 0.4) {
				int len = 4 + int(floor(ghash(cx, cy, 3407) * 4.0));
				int sd = ghash(cx, cy, 3408) < 0.5 ? 1 : -1;
				for (int k = 0; k < 8; k++) {
					if (k >= len) break;
					if (dx == k && dy == jround(float(k) * 0.35 * float(sd))) col = (k % 3) != 0 ? vec3(112, 72, 38) : vec3(84, 50, 26);
				}
			}
		}
	}

	// 3) tufos de grama na escala do Jin: 2 a 5 fios em leque, pontas claras só no fio central; flores
	{
		int lo_y = int(floor(o.y / 5.0)), hi_y = int(floor((o.y + float(SIZE) + 2.0 * M) / 5.0));
		int lo_x = int(floor(o.x / 5.0)), hi_x = int(floor((o.x + float(SIZE) + 2.0 * M) / 5.0));
		int cy0 = max(lo_y, int(floor(float(Y - 1 - 4) / 5.0))), cy1 = min(hi_y, int(floor(float(Y + 7) / 5.0)));
		int cx0 = max(lo_x, int(floor(float(X - 8) / 5.0))), cx1 = min(hi_x, int(floor(float(X + 4) / 5.0)));
		for (int cy = cy0; cy <= cy1; cy++) for (int cx = cx0; cx <= cx1; cx++) {
			int bx = cx * 5 + int(floor(ghash(cx, cy, 3301) * 5.0)), by = cy * 5 + int(floor(ghash(cx, cy, 3302) * 5.0));
			if (bx < x0 - 5 || bx > x0 + SIZE + 5 || by < y0 || by > y0 + SIZE + 10) continue;
			int dx = X - bx, dy = Y - by;
			if (dx < -4 || dx > 4 || dy < -7 || dy > 1) continue;
			float fv = field_b(float(bx), float(by)), fs = field_s(float(bx), float(by));
			float gg = grass_at(fv, fs, field_r(float(bx), float(by)));
			if (gg <= 0.02) continue;
			float clump = 0.35 + 1.25 * gnoise(float(bx), float(by), 10.0, 3303);
			float dens = min(1.0, gg * clump * 1.1);
			if (ghash(cx, cy, 3304) >= dens) continue;
			float lush = clamp((fv - 0.6) / 0.3, 0.0, 1.0);
			int blades = 2 + int(floor(ghash(cx, cy, 3311) * (2.0 + 2.0 * dens)));
			int warm = ghash(cx, cy, 3308) < 0.5 ? 0 : 1;
			for (int q = 0; q < 6; q++) {
				if (q >= blades) break;
				int off = jround((float(q) - float(blades - 1) / 2.0) * 1.4);
				bool center = abs(off) < 1;
				int hgt = (center ? 4 : 3) + int(floor(ghash(cx * 7 + q, cy, 3305) * 3.0 + lush * 2.5 * ghash(cx, cy * 5 + q, 3306)));
				int lean = off < 0 ? -1 : (off > 0 ? 1 : 0);
				int yo = abs(off) > 1 ? 1 : 0;
				int k = yo - dy;  // linha do fio que cai neste pixel
				if (k < 0 || k >= hgt) continue;
				float s2 = float(k) / float(hgt - 1);
				if (dx != off + (s2 > 0.5 ? lean : 0)) continue;
				int ci = k == 0 ? 0 : 1 + warm + int(floor(s2 * 2.2));
				if (center && k == hgt - 1 && ghash(cx, cy + q, 3312) < 0.55) ci = 5;
				ci = min(ci, center ? 5 : 4);
				col = GGRASS[ci];
			}
			if (lush > 0.25 && ghash(cx, cy, 3309) < 0.02 * lush) {
				vec3 fc = GFLOWERS[int(floor(ghash(cx, cy, 3310) * 4.0))];
				if (dy == -6 && (dx == 0 || dx == 1)) col = fc;
				else if (dy == -7 && dx == 0) col = fc;
				else if (dy == -7 && dx == 1) col = vec3(250, 240, 190);
			}
		}
	}
	COLOR = vec4(col / 255.0, 1.0);
}
