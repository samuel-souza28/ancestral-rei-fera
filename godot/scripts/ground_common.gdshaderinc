// Funções comuns do chão da v508 (hash de 32 bits e ruído suave).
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

