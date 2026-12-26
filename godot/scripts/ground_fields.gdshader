// Passo 1 do chão: os campos da grade de 4 px (groundPaintChunk) de um bloco, numa textura 136 x 136.
// Cada campo vai em 16 bits (2 canais de 8). which = 0: bioma B e sombra S; 1: N2 e CN; 2: folha L e rio R.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

const float G = 4.0;
const float M = 12.0;
const int MAXT = 24;

uniform ivec2 chunk_origin;
uniform vec4 trees[MAXT];
uniform int tree_seed[MAXT];
uniform int tree_litter[MAXT];
uniform int tree_count = 0;
uniform sampler2D river_field : filter_nearest;
uniform bool has_river = false;
uniform int which = 0;
uniform float verde = 0.0;                  // mais grama e menos terra nua (Reino Nobre)

#include "res://scripts/ground_common.gdshaderinc"

vec2 enc(float v) { float q = floor(clamp(v, 0.0, 1.0) * 65535.0 + 0.5); return vec2(floor(q / 256.0), mod(q, 256.0)) / 255.0; }

void fragment() {
	ivec2 c = ivec2(floor(UV * 136.0));
	vec2 o = vec2(chunk_origin) - M;
	vec2 w = vec2(o.x + (float(c.x) - 0.5) * G, o.y + (float(c.y) - 0.5) * G);
	vec2 a; vec2 b;
	if (which == 0) {
		float best = 0.0;
		for (int t = 0; t < MAXT; t++) {
			if (t >= tree_count) break;
			vec4 q = trees[t];
			float dx = (w.x - q.x) / q.z, dy = (w.y - q.y) / q.w;
			float d = sqrt(dx * dx + dy * dy);
			if (d > 1.5) continue;
			d += (gnoise(w.x, w.y, 9.0, tree_seed[t]) - 0.5) * 0.42;
			float s = d >= 1.05 ? 0.0 : (d <= 0.55 ? 1.0 : 1.0 - (d - 0.55) / 0.5);
			float e = s * s * (3.0 - 2.0 * s);
			if (e > best) best = e;
		}
		a = enc(clamp(biome_at(w.x, w.y) + verde, 0.0, 1.0)); b = enc(best);
	} else if (which == 1) {
		a = enc((gnoise(w.x, w.y, 19.0, 3102) * 0.34 + gnoise(w.x, w.y, 57.0, 3103) * 0.20) / 0.54);
		b = enc(gnoise(w.x, w.y, 13.0, 3105));
	} else {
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
		a = enc(lit / 2.0);
		b = enc(has_river ? texelFetch(river_field, c, 0).r : 0.0);
	}
	COLOR = vec4(a, b);
}
