// Garça dentro d'água (wadingCellCanvas da v508): abaixo da linha d'água a pena fica azulada e
// transparente; a própria linha fica clara. Na cor do nó: r = linha d'água (fração da célula), g = 1 dentro d'água.
shader_type canvas_item;
uniform float sheet_h = 1024.0;
varying flat vec4 pc;
void vertex() { pc = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (pc.g > 0.5 && c.a > 0.0) {
		float cy = mod(UV.y * sheet_h, 128.0);
		float wy = floor(128.0 * pc.r + 0.5);
		float row = floor(cy);
		if (row == wy) {
			c.rgb = c.rgb * 0.5 + vec3(196.0, 236.0, 228.0) / 255.0 * 0.5;
			c.a = 1.0;
		} else if (row > wy) {
			float t = (row - wy) / max(1.0, 128.0 - wy);
			float keep = 0.50 - 0.38 * t;
			float tint = 0.50 + 0.30 * t;
			c.rgb = c.rgb * (1.0 - tint) + vec3(26.0, 104.0, 128.0) / 255.0 * tint;
			c.a *= keep;
		}
	}
	COLOR = c;
}
