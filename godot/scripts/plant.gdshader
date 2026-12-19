// Plantas do chão balançando como na v508 (preparePlantSwayFrames + drawGroundPlant):
// 16 quadros por planta; cada linha desliza na horizontal, mais em cima, nada nas 3 ou 4 linhas da base.
// Por planta (na cor do nó): r = fase / 16, g = ritmo / 2, b = tipo / 255.
shader_type canvas_item;
render_mode unshaded;

uniform int cols = 4;
uniform vec2 cell = vec2(48.0, 32.0);
uniform float amp = 0.95;
uniform float fps = 5.0;
uniform bool animate = true;

varying flat vec4 pc;

void vertex() {
	pc = COLOR;
}

int jround(float v) { return int(floor(v + 0.5)); }

void fragment() {
	float phase = pc.r * 16.0;
	float rate = pc.g * 2.0;
	int type = int(round(pc.b * 255.0));
	ivec2 lp = ivec2(floor(UV / TEXTURE_PIXEL_SIZE));
	int f = animate ? ((int(floor(TIME * fps * rate + phase)) % 16) + 16) % 16 : 0;
	int fixed_rows = cell.y > 28.0 ? 4 : 3;
	float depth = clamp((cell.y - float(fixed_rows) - float(lp.y)) / (cell.y - float(fixed_rows)), 0.0, 1.0);
	float weight = depth * depth * (3.0 - 2.0 * depth);
	int shift = jround(sin(float(f) * PI / 8.0 + depth * 0.48) * amp * weight);
	int sx = lp.x - 1 - shift;
	if (sx < 0 || sx >= int(cell.x) || lp.y >= int(cell.y)) {
		COLOR = vec4(0.0);
	} else {
		ivec2 base = ivec2((type % cols) * int(cell.x), (type / cols) * int(cell.y));
		COLOR = texelFetch(TEXTURE, base + ivec2(sx, lp.y), 0);
	}
}
